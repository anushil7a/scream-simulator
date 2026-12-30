-- Separate atomic purchase ledger: gameplay profile snapshots never write it.
local Marketplace=game:GetService("MarketplaceService")
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local Catalog=require(game:GetService("ReplicatedStorage").Shared.ShopCatalog)
local Ledger=require(game:GetService("ReplicatedStorage").Shared.BoostLedger)
local Config=require(game:GetService("ReplicatedStorage").Shared.Config)
local Entitlements=require(script.Parent.Entitlements)
local Commerce={}
local cache,locks,promptAt={},{},{}
local loadAt,activateAt={},{}
local pendingXP={}
-- PlayerRemoving can precede Parent clearing; never admit that same object again.
local departed=setmetatable({},{__mode="k"})
local function live(player) return player.Parent~=nil and not departed[player] end
local allowed,changed,store,shutdownDeadline
local function database()
 if Run:IsStudio() then return end
 if not store then
  local ok,value=pcall(function() return game:GetService("DataStoreService"):GetDataStore("ScreamSimulator_Purchases_v1") end)
  if ok then store=value end
 end
 return store
end
-- Every transform returns a fresh, validated v1 ledger or cancels the write.
-- A successful call with a missing, truncated or unrelated value is not proof
-- that the final transform committed (including its deduplication markers).
local function confirmed(expected,result)
 if not expected or type(result)~="table" then return false end
 for section in pairs(result) do if not expected[section] then return false end end
 for section,entries in pairs(expected) do
  local actual=result[section]
  if type(actual)~="table" then return false end
  for key,value in pairs(entries) do if actual[key]~=value then return false end end
  for key in pairs(actual) do if entries[key]==nil then return false end end
 end
 return true
end
local function transact(player,transform)
 if not live(player) or not allowed(player) then return false end
 local db=database();if not db then return false end
 local id=player.UserId
 while locks[id] do
  if not live(player) or not allowed(player) then return false end
  task.wait(.05)
 end
 -- A leave, unavailable profile or test command may have happened while waiting.
 if not live(player) or not allowed(player) then return false end
 locks[id]=true
 local success,result,expected,unchanged
 local function update(raw)
  expected=transform(raw)
  -- An empty inventory or capacity refusal on exactly the last confirmed
  -- snapshot must not interrupt an unrelated paid timer. Never trust a new
  -- snapshot through this path, even when it appears to be well formed.
  unchanged=not expected and confirmed(cache[player],raw)
  return expected
 end
 for attempt=1,3 do
  if shutdownDeadline and os.clock()>=shutdownDeadline then break end
  expected,unchanged=nil,false
  success,result=pcall(function() return db:UpdateAsync("Player_"..id,update) end)
  if success or attempt==3 then break end
  local delay=shutdownDeadline and math.min(attempt,shutdownDeadline-os.clock()) or attempt
  if delay<=0 then break end
  task.wait(delay)
 end
 local ok=success and confirmed(expected,result)
 if ok then
  if live(player) and not shutdownDeadline then cache[player]=expected end
 elseif not (success and unchanged and result==nil) then
  cache[player]=nil -- never grant from an ambiguous write or incompatible read
 end
 locks[id]=nil
 return ok
end
function Commerce.Load(player)
 if not live(player) or not allowed(player) or not database() then return end
 if os.clock()<(loadAt[player] or 0) or locks[player.UserId] then return end
 loadAt[player]=os.clock()+15
 local ok=transact(player,Ledger.Normalize)
 if live(player) then
  if ok then changed(player) else changed(player,"Boost data unavailable. Please try again later.",nil,true) end
 end
end
local function permanentXP(player)
 return live(player) and Entitlements.HasDoubleXP and Entitlements.HasDoubleXP(player) or false
end
local function canSpendTimedXP(player)
 if pendingXP[player] and pendingXP[player].key=="DoubleXP" then return false end
 if permanentXP(player) then return false end
 if Entitlements.CanSpendTimedXP then return Entitlements.CanSpendTimedXP(player) end
 return Catalog.Get("DoubleXP").id==0
end
local function hasXPTime(data)
 return data.inventory.xp>0 or data.ends.xp>os.time()
end
function Commerce.Status(player)
 local d=live(player) and cache[player] or nil
 local ready=d~=nil and allowed(player)
 local permanent=permanentXP(player)
 local canSpend=ready and not pendingXP[player] and canSpendTimedXP(player)
 return {ready=ready,inventory=d and d.inventory or {xp=0,coins=0},ends=d and d.ends or {xp=0,coins=0},
  permanentXP=permanent,xpMultiplier=permanent and 2 or Ledger.Multiplier(d,"xp",os.time()),
  canSpendTimedXP=canSpend,canBuyDoubleXP=canSpend and not hasXPTime(d),
  canBuyDoubleSpeed=live(player) and allowed(player) and Entitlements.CanBuyTravelPass and Entitlements.CanBuyTravelPass(player,"DoubleSpeed") or false,
  canBuyEchoBoard=live(player) and allowed(player) and Entitlements.CanBuyTravelPass and Entitlements.CanBuyTravelPass(player,"EchoBoard") or false,
  voiceMasteryPass=live(player) and Entitlements.HasVoiceMastery and Entitlements.HasVoiceMastery(player) or false,
  canBuyVoiceMastery=live(player) and allowed(player) and Entitlements.CanBuyVoiceMastery and Entitlements.CanBuyVoiceMastery(player) or false,
  canBuyAuraCollection=live(player) and Entitlements.CanBuyAuraCollection and Entitlements.CanBuyAuraCollection(player) or false}
end
function Commerce.Multiplier(player,kind) return Ledger.Multiplier(live(player) and cache[player] or nil,kind,os.time()) end
function Commerce.Busy(player) return locks[player.UserId]==true end
function Commerce.BeginShutdown(deadline) shutdownDeadline=deadline end
function Commerce.HasTransactions() return next(locks)~=nil end
function Commerce.Activate(player,kind)
 if not live(player) or (kind~="xp" and kind~="coins") or not allowed(player) or not cache[player] then return end
 if kind=="xp" and not canSpendTimedXP(player) then
  changed(player,"Your XP token is saved. Permanent XP is active or still being checked.",nil,true)
  return
 end
 if os.clock()<(activateAt[player] or 0) or locks[player.UserId] then return end
 activateAt[player]=os.clock()+2
 local operation=Http:GenerateGUID(false);local started=os.time()
 local ok=transact(player,function(raw)
  if kind=="xp" and not canSpendTimedXP(player) then
   -- A lost reply may already have committed this operation. Reconcile it
   -- without consuming another token or starting a newly ineligible timer.
   local existing=Ledger.Normalize(raw)
   return existing and existing.operations[operation] and existing or nil
  end
  local data=Ledger.Activate(raw,kind,operation,started,os.time())
  return data -- UpdateAsync's second return is user IDs, not a status string.
 end)
 if live(player) then changed(player,ok and "Boost activated · 30 minutes added" or "Boost not activated. Check your inventory and try again.",nil,not ok) end
end
function Commerce.Prompt(player,key)
 if not live(player) then return end
 local item=Catalog.Get(key)
 if not item or Run:IsStudio() or not allowed(player) then changed(player,"Purchases are unavailable in this session.",nil,true);return end
 -- Keep retired IDs resolvable for existing owners, never for new prompts.
 if Catalog.IsRetired(item) then
  changed(player,"This pass is no longer sold in the shop.",nil,true)
  return
 end
 local id=Catalog.SaleId(item,Config.MovementPassId)
 if not id then changed(player,"This purchase is unavailable.",nil,true);return end
 if os.clock()<(promptAt[player] or 0) then return end
 promptAt[player]=os.clock()+3
 if (key=="DoubleSpeed" or key=="EchoBoard") and not Entitlements.CanBuyTravelPass(player,key) then
  changed(player,"Check your movement pass ownership before trying again.",nil,true)
  return
 end
 if key=="VoiceMastery" and not Entitlements.CanBuyVoiceMastery(player) then
  changed(player,"Voice Mastery is already owned or unavailable.",nil,true)
  return
 end
 if (item.kind=="product" or key=="DoubleXP") and not cache[player] then changed(player,"Loading your purchases. Please try again.",nil,true);task.spawn(Commerce.Load,player);return end
 if key=="XP" or key=="DoubleXP" then
  if permanentXP(player) then changed(player,"Permanent double XP is already active.",nil,true);return end
  if pendingXP[player] or locks[player.UserId] or not canSpendTimedXP(player) then
   changed(player,"Checking your XP purchases. Please try again.",nil,true);return
  end
  if key=="DoubleXP" and hasXPTime(cache[player]) then
   changed(player,"Use your saved XP boosts and let their timers finish before buying permanent double XP.",nil,true)
   return
  end
 end
 if item.kind=="product" then
  local count=0;for _ in pairs(cache[player].receipts) do count+=1 end
  if count>=Ledger.ReceiptLimit or math.max(os.time(),cache[player].ends[item.boost])>Ledger.MaxExpiry-Ledger.Duration then
   changed(player,"This purchase is currently unavailable.",nil,true);return
  end
 end
 if key=="AuraCollection" and not Entitlements.CanBuyAuraCollection(player) then
  changed(player,Entitlements.HasAuraCollection(player) and "You already have Aura Collection."
   or "Checking Aura Collection and City Glow ownership. Please try again.",nil,true)
  return
 end
 if item.key=="Spectrum" and Entitlements.HasSpectrum(player)
  or item.key=="Movement" and Entitlements.HasMovement(player)
  or item.key=="Encore" and Entitlements.HasEncore(player)
  or item.key=="Afterimage" and Entitlements.HasAfterimage(player)
  or item.key=="PremiumBeam" and Entitlements.HasPremiumBeam(player)
  or item.key=="Loadouts" and Entitlements.HasLoadouts(player)
  or item.key=="Finishers" and Entitlements.HasFinishers(player) then return end
 -- A cooldown alone cannot protect a buyer while a prompt is still open.
 local pending
 if key=="XP" or key=="DoubleXP" then
  pending={key=key,id=id,receipts=cache[player].receipts}
  pendingXP[player]=pending
 end
 local ok=pcall(function()
  if item.kind=="pass" then Marketplace:PromptGamePassPurchase(player,id)
  else Marketplace:PromptProductPurchase(player,id) end
 end)
 if not ok and pending and pendingXP[player]==pending then pendingXP[player]=nil end
 if not ok and live(player) then changed(player,"Roblox could not open this purchase. Please try again.",nil,true) end
end
function Commerce.Start(canPurchase,onChanged)
 assert(not allowed,"Commerce already started")
 allowed=function(player) return not shutdownDeadline and canPurchase(player) end
 changed=function(...)
  if not shutdownDeadline then onChanged(...) end
 end
 local function release(player,key,id)
  local pending=pendingXP[player]
  if pending and pending.key==key and pending.id==id then
   pendingXP[player]=nil
   if live(player) then changed(player) end
  end
 end
 Entitlements.OnDoubleXPPromptClosed=function(player,id) release(player,"DoubleXP",id) end
 if Marketplace.PromptProductPurchaseFinished then
  Marketplace.PromptProductPurchaseFinished:Connect(function(userId,id,purchased)
   -- A positive prompt is never a grant. Wait for a confirmed receipt.
   if purchased==false then release(Players:GetPlayerByUserId(userId),"XP",id) end
  end)
 end
 Marketplace.ProcessReceipt=function(receipt)
  local item=Catalog.Product(receipt.ProductId)
  local player=Players:GetPlayerByUserId(receipt.PlayerId)
  if not item or not player or not live(player) or Run:IsStudio() or not allowed(player) then return Enum.ProductPurchaseDecision.NotProcessedYet end
  -- A lock wait, store retry or conflicting write can span an ownership
  -- refresh. Re-evaluate inside every transform, without yielding. Unknown
  -- or permanent ownership preserves one token under the same receipt ID.
  local saved
  local ok=transact(player,function(raw)
   saved=false
   if item.boost=="xp" and not canSpendTimedXP(player) then
    local data,status=Ledger.Grant(raw,receipt.PurchaseId,item.boost)
    saved=status=="granted"
    return data
   end
   local data=Ledger.GrantActive(raw,receipt.PurchaseId,item.boost,os.time())
   return data
  end)
  if not ok then return Enum.ProductPurchaseDecision.NotProcessedYet end
  local pending=pendingXP[player]
  if pending and pending.key=="XP" and pending.id==receipt.ProductId and not pending.receipts[receipt.PurchaseId] then
   pendingXP[player]=nil
  end
  if live(player) then
   changed(player,saved and "XP boost saved. Permanent double XP is active or still being checked."
    or "Boost purchase processed. Check the shop for your current boost status.")
  end
  return Enum.ProductPurchaseDecision.PurchaseGranted
 end
 Players.PlayerRemoving:Connect(function(player) departed[player]=true;cache[player]=nil;promptAt[player]=nil;loadAt[player]=nil;activateAt[player]=nil;pendingXP[player]=nil end)
end
return Commerce

-- Server-owned entitlement cache. A zero ID disables purchases and paid benefits.
local Marketplace=game:GetService("MarketplaceService")
local Players=game:GetService("Players")
local Config=require(game.ReplicatedStorage.Shared.Config)
local Catalog=require(game.ReplicatedStorage.Shared.ShopCatalog)
local Entitlements={}
local spectrum={}
local owned={}
local testOwned={}
local refreshIdentity={}
local attributePasses={"Encore","Afterimage","CityGlow","SignalDeck","CityCrest","PulseFrame","RouteLights","HarborBadge","SprintRibbon",
 "PremiumBeam","DoubleXP","Loadouts","Finishers","AuraCollection","DoubleSpeed","EchoBoard","VoiceMastery"}
-- Removal may precede Parent becoming nil; queued refreshes must stay invalid.
local departed=setmetatable({},{__mode="k"})
-- A private playtest changes effective benefits only. Marketplace replies
-- continue to update the real cache, even while the owner is testing.
local passTests={}
function Entitlements.CanTestPasses(player)
 if departed[player] or player.Parent~=Players then return false end
 if game:GetService("RunService"):IsStudio() then
  return game.PlaceId==0 and game.GameId==0 and workspace:GetAttribute("LocalSustainedPrototype")==true
 end
 return game.GameId==10787608691 and (game.PlaceId==113152333117169 or game.PlaceId==140676738075387)
  and game.CreatorType==Enum.CreatorType.User and game.CreatorId==218290636 and player.UserId==game.CreatorId
end
function Entitlements.TestingPasses(player)
 return passTests[player]==true
end
function Entitlements.SetTestPasses(player,session,enabled)
 if not Entitlements.CanTestPasses(player) or type(session.testBaseline)~="table" or type(enabled)~="boolean" then return false end
 passTests[player]=enabled or nil
 player:SetAttribute("TestingPasses",enabled)
 return true
end
function Entitlements.SetStudioMovement(player,enabled)
 if not game:GetService("RunService"):IsStudio() then return false end
 testOwned[player]=enabled==true
 return true
end
function Entitlements.HasStudioMovement(player)
 return game:GetService("RunService"):IsStudio() and testOwned[player]==true
end
function Entitlements.Refresh(player)
 if not player.Parent or departed[player] then return false end
 -- Each request supersedes older yielding work without permanently latching ownership.
 local identity={};refreshIdentity[player]=identity
 -- A previous negative result cannot authorize a second purchase while
 -- a new ownership check is in flight. Keep the last confirmed benefits.
 identity.noCityGlow=Catalog.Get("CityGlow").id==0
 local function current() return player.Parent~=nil and refreshIdentity[player]==identity end
 local failed={}
 local function checkPass(id,apply)
  if not id then apply(false);return true end
  local success,result=pcall(Marketplace.UserOwnsGamePassAsync,Marketplace,player.UserId,id)
  if not current() then return false end
  if success and type(result)=="boolean" then apply(result)
  else table.insert(failed,{id=id,apply=apply}) end
  return true
 end
 local spectrumId=Catalog.OfferId(Catalog.Get("Spectrum"),Config.MovementPassId)
 if not checkPass(spectrumId,function(value) spectrum[player]=value end) then return false end
 local id=Catalog.OfferId(Catalog.Get("Movement"),Config.MovementPassId)
 if not checkPass(id,function(value) owned[player]=value end) then return false end
 for _,key in ipairs(attributePasses) do
  local passId=Catalog.OfferId(Catalog.Get(key),Config.MovementPassId)
  if not checkPass(passId,function(value)
   if key=="DoubleXP" and passId then identity.canSpendXP=not value end
   if key=="CityGlow" and passId then identity.noCityGlow=not value end
   if key=="AuraCollection" and passId then identity.noAuraCollection=not value end
   if (key=="DoubleSpeed" or key=="EchoBoard" or key=="VoiceMastery") and passId then identity[key]=not value and passId or nil end
   player:SetAttribute(key.."Pass",value)
  end) then return false end
 end
 -- Finish the first sweep before retrying only failed requests. A newer
 -- refresh or departure invalidates the whole batch, including a yielding call.
 if #failed>0 then
  task.delay(3,function()
   for _,request in ipairs(failed) do
    if not current() then return end
    local ok,result=pcall(Marketplace.UserOwnsGamePassAsync,Marketplace,player.UserId,request.id)
    if not current() then return end
    if ok and type(result)=="boolean" then request.apply(result) end
   end
  end)
 end
 return owned[player]==true
end
function Entitlements.HasSpectrum(player) return spectrum[player]==true end
function Entitlements.HasEncore(player) return not departed[player] and player:GetAttribute("EncorePass")==true end
function Entitlements.HasAfterimage(player) return not departed[player] and player:GetAttribute("AfterimagePass")==true end
function Entitlements.HasCityGlow(player) return not departed[player] and player:GetAttribute("CityGlowPass")==true end
function Entitlements.HasSignalDeck(player) return not departed[player] and player:GetAttribute("SignalDeckPass")==true end
function Entitlements.HasCityCrest(player) return not departed[player] and player:GetAttribute("CityCrestPass")==true end
function Entitlements.HasPulseFrame(player) return not departed[player] and player:GetAttribute("PulseFramePass")==true end
function Entitlements.HasRouteLights(player) return not departed[player] and player:GetAttribute("RouteLightsPass")==true end
function Entitlements.HasHarborBadge(player) return not departed[player] and player:GetAttribute("HarborBadgePass")==true end
function Entitlements.HasSprintRibbon(player) return not departed[player] and player:GetAttribute("SprintRibbonPass")==true end
function Entitlements.HasPremiumBeam(player) return not departed[player] and player:GetAttribute("PremiumBeamPass")==true end
function Entitlements.HasDoubleXP(player) return not departed[player] and player:GetAttribute("DoubleXPPass")==true end
function Entitlements.HasDoubleSpeed(player) return not departed[player] and player:GetAttribute("DoubleSpeedPass")==true end
function Entitlements.HasEchoBoard(player) return not departed[player] and player:GetAttribute("EchoBoardPass")==true end
-- Level-based access belongs to combat. It never grants pass cosmetics.
function Entitlements.HasVoiceMastery(player) return not departed[player] and player:GetAttribute("VoiceMasteryPass")==true end
-- Recheck against the latest completed negative for this exact offer. A failed
-- or superseded request cannot reopen checkout for an existing owner.
local function confirmedNonOwner(player,key)
 if passTests[player] then return false end
 local identity=refreshIdentity[player]
 return identity~=nil and identity[key]~=nil and identity[key]==Catalog.Get(key).id
  and player:GetAttribute(key.."Pass")==false
end
function Entitlements.CanBuyTravelPass(player,key)
 return (key=="DoubleSpeed" or key=="EchoBoard") and confirmedNonOwner(player,key)
end
function Entitlements.CanBuyVoiceMastery(player)
 return confirmedNonOwner(player,"VoiceMastery") and Catalog.SaleId(Catalog.Get("VoiceMastery"),Config.MovementPassId)~=nil
end
function Entitlements.HasLoadouts(player) return not departed[player] and player:GetAttribute("LoadoutsPass")==true end
function Entitlements.HasFinishers(player) return not departed[player] and player:GetAttribute("FinishersPass")==true end
function Entitlements.HasAuraCollection(player)
 return Entitlements.HasCityGlow(player) or (not departed[player] and player:GetAttribute("AuraCollectionPass")==true)
end
function Entitlements.CanSpendTimedXP(player)
 local identity=refreshIdentity[player]
 -- No overlapping permanent benefit exists in a timed-only catalog, even
 -- before the join refresh. A configured but ambiguous ID stays unresolved.
 return (Catalog.Get("DoubleXP").id==0 or (identity~=nil and identity.canSpendXP==true))
  and not Entitlements.HasDoubleXP(player)
end
function Entitlements.CanBuyAuraCollection(player)
 local identity=refreshIdentity[player]
 return identity~=nil and identity.noCityGlow==true and identity.noAuraCollection==true
  and not Entitlements.HasAuraCollection(player)
end
function Entitlements.HasMovement(player)
 return owned[player]==true or Entitlements.HasStudioMovement(player)
end
function Entitlements.CanUseMovement(player,_position)
 return Entitlements.HasMovement(player)
end
-- Exclude retired offers, legacy bundles and consumables. Never use the
-- replicated cosmetic flag as evidence of a server entitlement.
for _,key in {"Spectrum","Encore","Afterimage","PremiumBeam","Movement","DoubleXP",
 "DoubleSpeed","EchoBoard","Loadouts","Finishers","AuraCollection","VoiceMastery"} do
 local actual=Entitlements["Has"..key]
 Entitlements["Has"..key]=function(player)
  return passTests[player]==true or actual(player)
 end
end
Marketplace.PromptGamePassPurchaseFinished:Connect(function(player,id,purchased)
 local pass=Catalog.Pass(id,Config.MovementPassId)
 if purchased and pass then task.spawn(Entitlements.Refresh,player) end
 -- Refresh invalidates earlier negatives before yielding. Only hand the
 -- prompt back to commerce after that fence, or on an explicit cancellation.
 if Entitlements.OnDoubleXPPromptClosed and type(purchased)=="boolean"
  and pass and pass.key=="DoubleXP" then
  Entitlements.OnDoubleXPPromptClosed(player,id)
 end
end)
Players.PlayerRemoving:Connect(function(player) departed[player]=true;refreshIdentity[player]=nil;owned[player]=nil;testOwned[player]=nil;spectrum[player]=nil;passTests[player]=nil end)
return Entitlements

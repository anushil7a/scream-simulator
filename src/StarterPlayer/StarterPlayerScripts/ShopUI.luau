local Marketplace=game:GetService("MarketplaceService")
local UIS=game:GetService("UserInputService")
local Catalog=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ShopCatalog"))
local Config=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Shop={}
local connections,timers={},{}
local prices,priceViews={},{}
local priceInFlight=0
local PRICE_LIMIT=4
local PRICE_TIMEOUT=8
local PRICE_RETRY=10
local PRICE_TTL=60
local function validPrice(info)
 return type(info)=="table" and type(info.IsForSale)=="boolean"
  and (not info.IsForSale or type(info.PriceInRobux)=="number" and info.PriceInRobux==info.PriceInRobux
   and info.PriceInRobux>=0 and info.PriceInRobux<math.huge and info.PriceInRobux%1==0)
end
-- This yielding worker deliberately captures no GUI, callback or player snapshot.
local function fetchPrice(record,id,kind)
 local ok,info=pcall(Marketplace.GetProductInfoAsync,Marketplace,id,kind)
 priceInFlight-=1;record.pending=false
 local now=os.clock()
 if prices[record.itemKey]~=record then return end
 if ok and now<record.deadline and validPrice(info) then
  record.info={IsForSale=info.IsForSale,PriceInRobux=info.IsForSale and info.PriceInRobux or nil};record.expires=now+PRICE_TTL
 else record.info=nil;record.retryAt=now+PRICE_RETRY end
end
local function updatePrice(view)
 local record=view.record;local now=os.clock()
 if prices[record.itemKey]~=record then view.apply(nil,false);return end
 if record.info and now<record.expires then view.apply(record.info,false);return end
 record.info=nil
 if not record.pending and now>=(record.retryAt or 0) and priceInFlight<PRICE_LIMIT then
  record.pending=true;record.deadline=now+PRICE_TIMEOUT;priceInFlight+=1
  task.spawn(fetchPrice,record,view.id,view.kind)
 end
 if record.info and os.clock()<record.expires then view.apply(record.info,false);return end
 view.apply(nil,record.pending and now<record.deadline)
end
local generation=0
local accent=Color3.fromRGB(79,225,255)
local violet=Color3.fromRGB(173,139,255)
local gold=Color3.fromRGB(255,209,111)
local ink=Color3.fromRGB(9,14,28)
local soft=Color3.fromRGB(160,178,208)
local purchaseGreen=Color3.fromRGB(32,84,67)
local confirmation
local function cancelConfirmation()
 if confirmation and confirmation.button.Parent then confirmation.button.Text=confirmation.text end
 confirmation=nil
end
function Shop.Clear()
 generation+=1
 confirmation=nil
 for _,connection in ipairs(connections) do connection:Disconnect() end
 table.clear(connections);table.clear(timers);table.clear(priceViews)
end
local function stroke(parent,color,thickness)
 local edge=Instance.new("UIStroke");edge.Color=color;edge.Transparency=.65;edge.Thickness=thickness or 1;edge.Parent=parent
end
local function gradient(parent,colors,rotation)
 local g=Instance.new("UIGradient");g.Color=ColorSequence.new(colors);g.Rotation=rotation or 0;g.Parent=parent;return g
end
function Shop.PulseFrame(button,frame)
 local trim=frame(button,"PulseFrameTrim",UDim2.fromScale(1,1),UDim2.new(),ink)
 trim.BackgroundTransparency=1;trim.Visible=false
 trim.Active=false;trim.Interactable=false;trim.Selectable=false
 for _,side in ipairs({0,1}) do
  local rail=frame(trim,"PulseEdge",UDim2.new(0,2,1,-16),UDim2.new(side,side==0 and 5 or -7,0,8),violet)
  rail.Active=false;rail.Interactable=false;rail.Selectable=false
 end
 return trim
end
function Shop.SignalDeckSkin(card)
 card.BackgroundColor3=Color3.fromRGB(19,34,62)
 stroke(card,accent,2)
 local signal=Instance.new("Frame")
 signal.Name="SignalDeckTrim";signal.Size=UDim2.new(0,3,1,-20);signal.Position=UDim2.fromOffset(5,10)
 signal.BackgroundColor3=accent;signal.BorderSizePixel=0;signal.Interactable=false;signal.Active=false;signal.Parent=card
end
function Shop.CityCrestSkin(card,ui)
 card.BackgroundColor3=Color3.fromRGB(44,37,32);stroke(card,gold,2)
 local crest=ui.frame(card,"AcademyCrest",UDim2.fromOffset(12,12),UDim2.fromOffset(17,15),gold)
 crest.Rotation=45;crest.Interactable=false
 local name=ui.label(card,"ACADEMY CITY MAP",UDim2.new(1,-58,0,28),UDim2.fromOffset(38,7),12,gold)
 name.Font=Enum.Font.GothamBold
end
function Shop.Tick()
 if confirmation and os.clock()>=confirmation.deadline then cancelConfirmation() end
 for _,view in ipairs(priceViews) do updatePrice(view) end
 for _,timer in ipairs(timers) do
  local remaining=math.max(0,math.ceil(timer.ends-timer.serverNow-(os.clock()-timer.received)))
  local text=timer.message or not timer.ready and "Boost status unavailable" or remaining>0 and string.format("ACTIVE · %02d:%02d remaining",math.floor(remaining/60),remaining%60) or "Not active"
  if timer.label.Text~=text then
   timer.label.Text=text
   local active=timer.ready and remaining>0
   timer.label.TextColor3=active and Color3.fromRGB(112,230,174) or soft
   timer.band.BackgroundColor3=active and Color3.fromRGB(18,42,40) or ink
   timer.indicator.BackgroundColor3=active and Color3.fromRGB(112,230,174) or soft
  end
 end
end
local function purchaseButton(item,parent,owned,data,ui,action,size,pos)
 local board=item.key=="EchoBoard"
 local travel=board or item.key=="DoubleSpeed"
 if travel and owned and ui.player and (not board or not Config.ResonanceLayout) then
  local attribute=board and "EchoBoardRiding" or "DoubleSpeedOff"
  local revision=generation
  local b
  local function refresh()
   if revision~=generation or not b.Parent then return end
   local set=ui.player:GetAttribute(attribute)==true
   if board then b.Text=set and "DISMOUNT" or "RIDE BOARD"
   else b.Text=set and "USE 2× SPEED" or "USE 1× SPEED" end
   if data.testingPasses==true then b.Text="TEST · "..b.Text end
  end
  b=ui.button(parent,"Toggle"..item.key,"",size,pos,function()
   if revision==generation and b.Parent then action:FireServer(item.key) end
  end,Color3.fromRGB(32,75,73))
  b.TextSize=13;b.TextWrapped=true
  table.insert(connections,ui.player:GetAttributeChangedSignal(attribute):Connect(refresh))
  refresh()
  return
 end
 local id=Catalog.SaleId(item,Config.MovementPassId)
 local configured=id~=nil
 local shop=data.shop or {}
 local xp=item.key=="XP" or item.key=="DoubleXP"
 local locked=owned and "OWNED"
 if item.key=="VoiceMastery" and not owned and not configured and Catalog.OfferId(item,Config.MovementPassId) then
  locked="IN-GAME SALES OFF"
 end
 if (travel or item.key=="VoiceMastery") and configured and not owned and shop["canBuy"..item.key]~=true then locked="CHECKING" end
 -- Both the new pass and the retired City Glow grant must resolve before checkout.
 if item.key=="AuraCollection" and configured and not owned and shop.canBuyAuraCollection~=true then
  locked="CHECKING"
 end
 if xp and not owned then
  if data.level and data.level>=Config.MaxLevel then locked="MAX LEVEL"
  elseif item.key=="XP" and (shop.permanentXP or data.doubleXPPass) then locked="2× XP OWNED"
  elseif configured and shop.canSpendTimedXP==false then locked="CHECKING"
  elseif configured and item.key=="DoubleXP" and shop.canBuyDoubleXP~=true then
   locked=shop.canSpendTimedXP and "USE BOOSTS FIRST" or "CHECKING"
  end
 end
 if data.testingPasses==true then locked=owned and "TESTING" or "TEST MODE" end
 local text=locked or not configured and "UNAVAILABLE" or "CHECKING PRICE…"
 local available=false;local revision=generation
 local b
 b=ui.button(parent,"Buy"..item.key,text,size,pos,function()
  if revision==generation and b and b.Parent and available then action:FireServer("ShopPurchase",item.key) end
 end,owned and Color3.fromRGB(32,75,73) or ink)
 b.TextSize=13;b.TextWrapped=true
 -- Keep each offer readable by D-pad even when its checkout is unavailable.
 parent.Selectable=true
 b.Interactable=false;b.Selectable=false
 -- Disabled configuration is an identity change, even if the same ID returns later.
 if not configured or prices[item.key] and prices[item.key].key~=item.kind..":"..id then prices[item.key]=nil end
 if locked or not configured then b.AutoButtonColor=false;return end
 local function apply(info,pending)
  if revision~=generation or not b.Parent then return end
  available=info~=nil and info.IsForSale==true and data.savingAvailable==true
  b.Text=available and ("R$ "..tostring(info.PriceInRobux)) or data.savingAvailable~=true and "TEST / UNAVAILABLE" or pending and "CHECKING PRICE." or "UNAVAILABLE"
  -- A quote must never move the cursor onto a newly actionable purchase.
  local gui=ui.guiService
  local focus=gui and gui.SelectedObject
  parent.Selectable=not available or focus==parent
  if not available and focus==b and not gui.MenuIsOpen then gui.SelectedObject=parent end
  b.AutoButtonColor=available;b.Interactable=available;b.Selectable=available
  b.BackgroundColor3=available and purchaseGreen or ink
 end
 -- Only the fixed catalog creates records; changing an ID invalidates old results.
 local key=item.kind..":"..id;local record=prices[item.key]
 if not record or record.key~=key then record={itemKey=item.key,key=key};prices[item.key]=record end
 local view={record=record,id=id,kind=item.kind=="pass" and Enum.InfoType.GamePass or Enum.InfoType.Product,apply=apply}
 table.insert(priceViews,view);updatePrice(view)
end
function Shop.CompactLandscape(width,height)
 return width>=644 and height>=316 and height<=430
end
function Shop.FeatureLayout(width,height)
 if width>=448 and height>=150 and height<300 then return "short" end
 if Shop.CompactLandscape(width,height) then return "compact" end
end
local styles={
 Spectrum={field="pattern","Pulse","Helix"},
 PremiumBeam={field="style","Serrated","Twin Comet"},
 AuraCollection={field="aura","Solar","Frost"},
 Afterimage={field="dodge","Lightning","Ember"},
 Finishers={field="finisher","Starfall","Rift"},
}
local presetPitch=72
local function controlsHeight(key,owned)
 if key=="Movement" or key=="DoubleSpeed" or key=="EchoBoard" or key=="VoiceMastery" then return 0 end
 if owned and styles[key] then return 152 end
 if owned and key=="Loadouts" then return 76+4*presetPitch end
 return 80
end
local function passControls(card,y,key,owned,tint,kit,ui,action)
 local revision=generation
 local choices=styles[key]
 local function caption(text)
  local title=ui.label(card,text,UDim2.new(1,-28,0,20),UDim2.fromOffset(14,y),ui.narrow and 12 or 13,tint)
  title.Font=Enum.Font.GothamBold
 end
 local function control(name,text,index,count,callback,selected,confirm)
  local fraction=1/count
  -- Fourteen-pixel margins, six-pixel gutters, and a full-height touch target.
  local w=-(28+6*(count-1))*fraction
  local b
  b=ui.button(card,name,text,UDim2.new(fraction,w,0,44),UDim2.new((index-1)*fraction,14+(index-1)*(w+6),0,y+23),function()
   if revision~=generation or not b.Parent then return end
   local confirmed=confirmation and confirmation.button==b and os.clock()<confirmation.deadline
   cancelConfirmation()
   if confirm and not confirmed then
    confirmation={button=b,text=text,deadline=os.clock()+5}
    b.Text=confirm
    return
   end
   callback()
  end,selected and tint or ink)
  b.TextSize=ui.narrow and (count==3 and 11 or 12) or 14;b.TextWrapped=true
  b.TextColor3=selected and ink or tint
 end
 local function request(field,value)
  action:FireServer("StyleKit",{field=field,value=value})
 end
 caption(key=="Spectrum" and "FREE PREVIEW · PATTERNS" or "FREE PREVIEW")
 if choices then
  for i,name in ipairs(choices) do
   control("Preview"..key..i,"Try "..name,i,2,function() ui.preview(key,i) end)
  end
  if not owned then return end
  y+=72
  local selected=kit[choices.field] or 0
  caption("Equipped · "..(choices[selected] or "Default"))
  for i=0,2 do
   control("Equip"..key..i,choices[i] or "Default",i+1,3,function() request(choices.field,i) end,i==selected)
  end
  return
 end
 local toggle=key=="Encore" and owned
 local previewText=key=="Loadouts" and "See all four slots" or key=="DoubleXP" and "Compare XP rewards" or "Try VIP crest"
 control("Preview"..key.."1",previewText,1,toggle and 2 or 1,function() ui.preview(key,1) end)
 if toggle then
  control("ToggleVIP",kit.vip==false and "Show crest" or "Hide crest",2,2,function() request("vip",kit.vip==false) end)
 elseif key=="Loadouts" and owned then
  for i=1,4 do
   y+=presetPitch
   local slot=kit.slots and kit.slots[tostring(i)]
   if slot then
    local style=styles.PremiumBeam[slot.style] or "Default"
    local pattern=styles.Spectrum[slot.pattern] or "Base"
    local summary={style,pattern}
    if not ui.narrow then
     for _,pass in ipairs({"AuraCollection","Afterimage","Finishers"}) do
      local options=styles[pass]
      local name=options[slot[options.field]]
      if name then table.insert(summary,name) end
     end
     if slot.vip then table.insert(summary,"VIP") end
    end
    caption(i.."   "..table.concat(summary," · "))
    if slot.useCustomColor and type(slot.customColor)=="string" and slot.customColor:match("^%x%x%x%x%x%x$") then
     local swatch=ui.frame(card,"SlotColor"..i,UDim2.fromOffset(14,14),UDim2.new(1,-28,0,y+3),Color3.fromHex(slot.customColor))
     swatch.Interactable=false
    end
    control("LoadSlot"..i,"Load",1,3,function() request("load",i) end)
    control("SaveSlot"..i,"Replace",2,3,function() request("save",i) end,false,"Replace?")
    control("DeleteSlot"..i,"Delete",3,3,function() request("delete",i) end,false,"Delete?")
   else
    caption(i.."   Empty")
    control("SaveSlot"..i,"Save current look",1,1,function() request("save",i) end)
   end
  end
 end
end
function Shop.Render(data,ui,action)
 Shop.Clear()
 local testing=data.testingPasses==true
 local narrow=ui.narrow
 local revision=generation
 local function shortcut(parent,name,text,size,position,target,tint)
  local button
  button=ui.button(parent,name,text,size,position,function()
   if revision==generation then ui.jump(target,button) end
  end,ink)
  button.TextSize=12;button.TextColor3=tint
 end
 local compact=ui.featureLayout=="compact"
 local short=ui.featureLayout=="short"
 local function section(name,title,detail,tint,order,link,target)
  local c=ui.card(64);c.Name=name;c.LayoutOrder=order
  c.BackgroundColor3=Color3.fromRGB(18,29,48)
  local line=ui.frame(c,"SectionAccent",UDim2.fromOffset(3,28),UDim2.fromOffset(8,13),tint)
  line.Interactable=false
  local textWidth=target and -108 or -36
  local heading=ui.label(c,title,UDim2.new(1,textWidth,0,20),UDim2.fromOffset(20,7),14,tint)
  heading.Font=Enum.Font.GothamBlack
  ui.label(c,detail,UDim2.new(1,textWidth,0,32),UDim2.fromOffset(20,26),12,soft)
  if target then shortcut(c,"Browse"..target,link,UDim2.fromOffset(70,44),UDim2.new(1,-78,0,10),target,tint) end
 end
 local wide=not narrow and not compact and not short
 local split=wide or compact
 local kit=data.styleKit or {}
 local heroHeight=(short or compact) and 112 or narrow and 196 or 132
 local hero=ui.card(heroHeight+(ui.preview and controlsHeight("Spectrum",data.spectrumPass) or 0));hero.Name="SpectrumFeature";hero.LayoutOrder=10
 local textScale,textOffset=split and .48 or 1,split and -24 or -32
 local function heroLabel(text,height,y,size,color)
  return ui.label(hero,text,UDim2.new(textScale,textOffset,0,height),UDim2.fromOffset(16,y),size,color)
 end
 hero.BackgroundColor3=Color3.new(1,1,1)
 gradient(hero,{ColorSequenceKeypoint.new(0,Color3.fromRGB(30,49,76)),ColorSequenceKeypoint.new(1,Color3.fromRGB(39,24,61))},25)
 stroke(hero,accent)
 if short then
  local heading=ui.label(hero,"SPECTRUM",UDim2.fromOffset(120,26),UDim2.fromOffset(16,5),19)
  heading.Font=Enum.Font.GothamBlack
  heroLabel(testing and "Test mode · No purchase" or "Permanent color pass · More ↓",22,84,12,soft)
 else
  heroLabel(testing and "TEST MODE · NO PURCHASE" or "PERMANENT PASS · BEAM COLOR",18,compact and 6 or 10,12,accent)
  local heading=heroLabel("SPECTRUM",compact and 28 or 34,compact and 22 or 28,compact and 24 or 28)
  heading.Font=Enum.Font.GothamBlack
  heroLabel(testing and "Temporary pass effects" or "One pass. Choose your beam hue.",compact and 16 or 21,compact and 50 or 62,compact and 12 or 14)
  if not compact then heroLabel(testing and "Test changes are not saved." or "Yellow base. Saved colors are kept.",22,83,13,soft) end
 end
 local beam=ui.frame(hero,"SpectrumBeam",UDim2.new(split and .52 or 1,short and -162 or -48,0,12),
  UDim2.new(split and .48 or 0,short and 146 or 24,0,short and 12 or split and 29 or 117),Color3.new(1,1,1))
 local keys={};for i=0,6 do table.insert(keys,ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,.8,1))) end
 gradient(beam,keys)
 ui.frame(beam,"HotCore",UDim2.new(1,0,0,3),UDim2.fromOffset(0,4),Color3.new(1,1,1))
 if not short then
  for i=1,4 do
   local h=split and 40 or 26
   local ring=ui.frame(beam,"EnergyRing",UDim2.fromOffset(12,h),UDim2.new(i/5,-6,0,6-h/2),accent)
   ring.Rotation=22;ring.BackgroundTransparency=1;stroke(ring,Color3.fromHSV(i/5,.5,1),2)
  end
 end
 local actionY=short and 36 or compact and 68 or narrow and 138 or 74
 purchaseButton(Catalog.Get("Spectrum"),hero,data.spectrumPass,data,ui,action,
  UDim2.new(split and .52 or 1,short and -108 or compact and -32 or -114,0,44),
  UDim2.new(split and .48 or 0,16,0,actionY))
 shortcut(hero,"BrowseTimedBoosts","BOOSTS ↓",UDim2.fromOffset(short and 68 or 74,44),
  compact and UDim2.fromOffset(16,actionY) or UDim2.new(1,short and -84 or -90,0,actionY),"BoostsSection",violet)
 local passes={
  {key="Movement",owned=data.movementPass,tint=accent},
  {key="Encore",owned=data.encorePass,tint=gold,detail="+10% base XP and coins, VIP title and gold crest."},
  {key="Afterimage",owned=data.afterimagePass,tint=violet},
 }
 if ui.preview then
  passControls(hero,heroHeight,"Spectrum",data.spectrumPass,accent,kit,ui,action)
  table.insert(passes,1,{key="PremiumBeam",owned=data.premiumBeamPass,tint=accent})
  table.insert(passes,3,{key="DoubleSpeed",owned=data.doubleSpeedPass,tint=Color3.fromRGB(159,239,143)})
  table.insert(passes,4,{key="EchoBoard",owned=data.echoBoardPass,tint=Color3.fromRGB(93,214,255)})
  table.insert(passes,{key="AuraCollection",owned=data.auraCollectionPass or data.cityGlowPass,tint=Color3.fromRGB(104,234,201),
   detail="Personal aura styles. Included with City Glow."})
  table.insert(passes,{key="Finishers",owned=data.finishersPass,tint=Color3.fromRGB(255,150,141)})
  table.insert(passes,{key="Loadouts",owned=data.loadoutsPass,tint=violet,detail="Save four looks with your unlocked styles and colors."})
  local shop=data.shop or {}
  local level=Config.VoiceMasteryLevel or 50
  local unlocked=data.level and data.level>=level
  local benefit=unlocked and ("You already have full-power Hold for free at level "..level..". This pass adds only a signature charge effect and aura.")
   or ("Full-power Hold in PvP, solo and party PvE, and duels. Free at level "..level.." or early with this pass. Basic solo Hold stays free. Pass-only charge effect and aura.")
  table.insert(passes,5,{key="VoiceMastery",owned=shop.voiceMasteryPass,tint=Color3.fromRGB(145,226,251),detail=benefit})
  table.insert(passes,{key="DoubleXP",owned=data.doubleXPPass or shop.permanentXP,tint=gold,
   detail=data.level and data.level>=Config.MaxLevel and "XP stops at max level." or "Permanent 2× base XP. Does not stack with timed XP."})
 end
 for index,pass in ipairs(passes) do
  local item=Catalog.Get(pass.key)
  local mastery=pass.key=="VoiceMastery"
  local height=mastery and (narrow and 252 or 166) or (narrow and 156 or 92)
  local extra=ui.preview and controlsHeight(pass.key,pass.owned) or 0
  local c=ui.card(height+extra);c.Name=pass.key.."Feature";c.LayoutOrder=10+index*(ui.preview and 3 or 10)
  c.BackgroundColor3=Color3.new(1,1,1)
  gradient(c,{ColorSequenceKeypoint.new(0,pass.tint),ColorSequenceKeypoint.new(1,Color3.fromRGB(16,26,44))},20)
  local wash=ui.frame(c,"Shade",UDim2.fromScale(1,1),UDim2.new(),ink)
  wash.BackgroundTransparency=.16;wash.Interactable=false
  stroke(c,pass.tint)
  local badge=ui.frame(c,"Emblem",UDim2.fromOffset(40,40),UDim2.fromOffset(14,narrow and 8 or 26),ink)
  if pass.key=="Encore" then
   for i=-1,1 do
    local prong=ui.frame(badge,"Crown",UDim2.fromOffset(7,i==0 and 18 or 13),UDim2.fromOffset(17+i*9,i==0 and 7 or 12),gold)
    prong.Rotation=i*20
   end
   ui.frame(badge,"Band",UDim2.fromOffset(22,4),UDim2.fromOffset(9,27),gold)
  elseif mastery then
   for i=-2,2 do
    local h=28-9*math.abs(i)
    ui.frame(badge,"Wave",UDim2.fromOffset(4,h),UDim2.fromOffset(18+i*7,20-h/2),i==0 and gold or pass.tint)
   end
  elseif pass.key=="DoubleSpeed" then
   for i=0,1 do
    for _,side in {-1,1} do
     local dash=ui.frame(badge,"Chevron",UDim2.fromOffset(5,16),UDim2.fromOffset(12+12*i,12+side*5),pass.tint)
     dash.Rotation=side*38
    end
   end
  elseif pass.key=="EchoBoard" then
   for i=0,2 do
    local rail=ui.frame(badge,"Wake",UDim2.fromOffset(28-6*i,5-i),UDim2.fromOffset(6+2*i,11+i*7),pass.tint)
    rail.Rotation=-18;rail.BackgroundTransparency=i*.28
   end
  elseif pass.key=="DoubleXP" then
   local mark=ui.label(badge,"2×",UDim2.fromScale(1,1),UDim2.new(),20,gold)
   mark.Font=Enum.Font.GothamBlack;mark.TextXAlignment=Enum.TextXAlignment.Center
  elseif pass.key=="Loadouts" then
   for i=0,3 do ui.frame(badge,"Slot",UDim2.fromOffset(10,10),UDim2.fromOffset(8+14*(i%2),8+14*math.floor(i/2)),pass.tint) end
  elseif pass.key=="Finishers" then
   for i=0,3 do
    local ray=ui.frame(badge,"Burst",UDim2.fromOffset(4,i%2==0 and 28 or 18),UDim2.fromOffset(18,i%2==0 and 6 or 11),pass.tint)
    ray.Rotation=i*45
   end
  elseif pass.key=="AuraCollection" then
   for i=1,2 do
    local rim=ui.frame(badge,"Halo",UDim2.fromOffset(10*i,10*i),UDim2.fromOffset(20-5*i,20-5*i),ink)
    rim.Rotation=45;rim.BackgroundTransparency=1;stroke(rim,pass.tint,2)
   end
  elseif pass.key=="PremiumBeam" then
   for i=-1,1 do
    local ray=ui.frame(badge,"Flare",UDim2.fromOffset(i==0 and 6 or 2,i==0 and 32 or 18),UDim2.fromOffset(17+7*i,i==0 and 4 or 11),pass.tint)
    ray.Rotation=35
   end
  else
   local speed=pass.key=="Movement"
   for i=0,2 do
    local streak=ui.frame(badge,"Trail",UDim2.fromOffset(5,12+5*i),UDim2.fromOffset(9+9*i,speed and 20-5*i or 6+4*i),speed and accent or i==2 and Color3.fromRGB(111,255,208) or violet)
    streak.Rotation=speed and 24 or 42;streak.BackgroundTransparency=.2*(2-i)
   end
  end
  local heading=ui.label(c,item.name,UDim2.new(1,narrow and -72 or -244,0,narrow and 42 or 26),UDim2.fromOffset(64,narrow and 6 or 10),narrow and 15 or 18,pass.tint)
  heading.Font=Enum.Font.GothamBlack
  local description=pass.detail or item.description
  if testing and pass.key=="DoubleSpeed" then description="Test 2× walk and sprint in both worlds."
  elseif testing and pass.key=="DoubleXP" and (not data.level or data.level<Config.MaxLevel) then description="Test 2× base XP. No timed stacking."
  elseif testing and pass.key=="Loadouts" then description="Try four presets for this visit." end
  local detailHeight=mastery and (narrow and 142 or 116) or (narrow and 46 or 42)
  ui.label(c,description,UDim2.new(1,narrow and -28 or -244,0,detailHeight),UDim2.fromOffset(narrow and 14 or 64,narrow and 50 or 36),narrow and ui.preview and 13 or 14,soft)
  purchaseButton(item,c,pass.owned,data,ui,action,narrow and UDim2.new(1,-28,0,44) or UDim2.fromOffset(152,44),
   narrow and UDim2.fromOffset(14,height-56) or UDim2.new(1,-166,0,(height-44)/2))
  if extra>0 then passControls(c,height,pass.key,pass.owned,pass.tint,kit,ui,action) end
 end
 section("BoostsSection","TIMED BOOSTS","30 min · Counts down offline",violet,45,"PASSES ↑","SpectrumFeature")
 for index,key in ipairs({"XP","Coins"}) do
  local item=Catalog.Get(key);local tint=key=="XP" and violet or gold
  local c=ui.card(narrow and 262 or 242);c.Name="Boost"..key;c.LayoutOrder=(index+4)*10;stroke(c,tint)
  local badge=ui.frame(c,"Multiplier",UDim2.fromOffset(54,54),UDim2.fromOffset(16,16),tint)
  local badgeText=ui.label(badge,"2×",UDim2.fromScale(1,1),UDim2.new(),27,ink);badgeText.TextXAlignment=Enum.TextXAlignment.Center;badgeText.Font=Enum.Font.GothamBlack
  ui.label(c,item.tag,UDim2.new(1,-100,0,20),UDim2.fromOffset(84,13),12,tint)
  ui.label(c,item.name,UDim2.new(1,-100,0,32),UDim2.fromOffset(84,34),narrow and 18 or 22)
  local capped=key=="XP" and data.level and data.level>=Config.MaxLevel
  local shop=data.shop or {};local inventory=shop.inventory or {};local ends=shop.ends or {}
  local permanent=key=="XP" and (shop.permanentXP or data.doubleXPPass)
  local blocked=testing or capped or permanent or key=="XP" and shop.canSpendTimedXP==false
  local detail=capped and "XP stops at max level. Saved boosts stay in your inventory." or permanent and "Timed XP cannot stack. Saved boosts stay in your inventory." or item.description.." Starts automatically on confirmed delivery."
  ui.label(c,detail,UDim2.new(1,-32,0,narrow and 56 or 40),UDim2.fromOffset(16,80),14,soft)
  -- A passive status band separates the live countdown from purchase actions.
  local band=ui.frame(c,"BoostStatus",UDim2.new(1,-32,0,40),UDim2.fromOffset(16,narrow and 148 or 128),ink)
  band.Active=false;band.Selectable=false;band.Interactable=false
  local indicator=ui.frame(band,"StateIndicator",UDim2.fromOffset(3,18),UDim2.fromOffset(8,11),soft)
  indicator.Active=false;indicator.Selectable=false;indicator.Interactable=false
  local message=testing and "Test mode · Boosts locked" or permanent and (capped and "Max level" or "Permanent 2× XP")
  local status=ui.label(band,message or shop.ready==true and "Not active" or "Boost status unavailable",UDim2.new(1,-32,1,0),UDim2.fromOffset(20,0),14,soft)
  status.Name="BoostStatusText";status.Font=Enum.Font.GothamBold
  table.insert(timers,{label=status,band=band,indicator=indicator,message=message,ready=shop.ready==true,ends=ends[item.boost] or 0,serverNow=shop.serverNow or os.time(),received=shop.receivedAt or os.clock()})
  local y=narrow and 202 or 182
  local count=inventory[item.boost] or 0
  purchaseButton(item,c,false,data,ui,action,UDim2.new(count>0 and .5 or 1,count>0 and -22 or -32,0,44),UDim2.fromOffset(16,y))
  if count>0 then
   local revision=generation;local b
   b=ui.button(c,"Activate"..key,(blocked and "SAVED (" or "USE SAVED (")..count..")",UDim2.new(.5,-22,0,44),UDim2.new(.5,6,0,y),function()
    if not blocked and revision==generation and b and b.Parent and shop.ready then action:FireServer("ActivateBoost",item.boost) end
   end,ink);b.TextSize=13;b.TextColor3=tint
   if ui.preview then b.TextWrapped=true end
   local ready=shop.ready==true and not blocked
   b.AutoButtonColor=ready;b.Interactable=ready;b.Selectable=ready
  end
 end
 local footer=ui.info("New boosts activate automatically on confirmed delivery and stack time, not multiplier. Previously saved boosts remain usable.")
 if footer then footer.Name="BoostTerms";footer.LayoutOrder=70;footer.Selectable=true end
 local legacyPasses={
  {key="CityGlow",owned=data.cityGlowPass,tint=gold},
  {key="SignalDeck",owned=data.signalDeckPass,tint=accent},
  {key="CityCrest",owned=data.cityCrestPass,tint=gold},
  {key="PulseFrame",owned=data.pulseFramePass,tint=violet},
  {key="RouteLights",owned=data.routeLightsPass,tint=accent},
  {key="HarborBadge",owned=data.harborBadgePass,tint=accent},
  {key="SprintRibbon",owned=data.sprintRibbonPass,tint=violet},
 }
 local hasCollection=false
 for index,pass in ipairs(legacyPasses) do
  if not pass.owned then continue end
  if not hasCollection then
   section("OwnedSection",testing and "TEST MODE" or "YOUR COLLECTION",testing and "Temporary effects" or "Previously unlocked cosmetics",gold,80)
   hasCollection=true
  end
  local item=Catalog.Get(pass.key)
  local c=ui.card(narrow and 132 or 104);c.Name=pass.key.."Feature";c.LayoutOrder=80+index*10;c.Selectable=true
  c.BackgroundColor3=Color3.new(1,1,1)
  gradient(c,{ColorSequenceKeypoint.new(0,Color3.fromRGB(28,43,75)),ColorSequenceKeypoint.new(1,Color3.fromRGB(44,27,65))},25)
  stroke(c,pass.tint)
  local trim=ui.frame(c,"CardTrim",UDim2.fromOffset(3,76),UDim2.fromOffset(6,12),pass.tint)
  trim.Active=false;trim.Interactable=false;trim.Selectable=false
  local name=ui.label(c,item.name,UDim2.new(1,-32,0,26),UDim2.fromOffset(16,10),18)
  name.Font=Enum.Font.GothamBlack
  ui.label(c,testing and "TESTING" or "OWNED",UDim2.fromOffset(62,18),UDim2.fromOffset(16,36),12,pass.tint)
  ui.label(c,item.description,UDim2.new(1,-32,0,narrow and 56 or 48),UDim2.fromOffset(16,55),14,soft)
 end
 Shop.Tick()
end
function Shop.ColorMixer(data,ui,action)
 local revision=generation
 local c=ui.card(292);c.Name="ColorMixer";stroke(c,violet)
 ui.label(c,"SIGNATURE COLOR",UDim2.new(1,-32,0,28),UDim2.fromOffset(16,12),20,violet)
 ui.label(c,data.spectrumPass and "Choose a hue, then equip it. Saved shades stay unchanged until you move the hue control." or "Preview a hue. Spectrum is required to equip it; yellow is the base color.",UDim2.new(1,-32,0,60),UDim2.fromOffset(16,44),14,soft)
 -- Preserve a saved custom shade exactly until an explicit hue edit.
 local color=data.customColor and Color3.fromHex(data.customColor) or Config.Auras[data.aura] or Config.Auras.Gold
 local hue=color:ToHSV()
 ui.label(c,"HUE",UDim2.new(1,-32,0,20),UDim2.fromOffset(16,110),12,soft)
 local bar=ui.frame(c,"HUE",UDim2.new(1,-136,0,44),UDim2.fromOffset(68,134),Color3.new(1,1,1));bar.Active=true
 local colors={};for j=0,6 do table.insert(colors,ColorSequenceKeypoint.new(j/6,Color3.fromHSV(j/6,1,1))) end
 gradient(bar,colors)
 local knob=ui.frame(bar,"Thumb",UDim2.fromOffset(10,44),UDim2.new(),Color3.new(1,1,1));stroke(knob,ink)
 local swatch=ui.frame(c,"ColorSwatch",UDim2.fromOffset(24,24),UDim2.fromOffset(16,186),color)
 swatch.Active=false;swatch.Selectable=false;swatch.Interactable=false;stroke(swatch,ink)
 local code=ui.label(c,"",UDim2.new(1,-64,0,24),UDim2.fromOffset(48,186),13,soft);code.Name="SelectedColor"
 local function update()
  code.Text="Selected color #"..color:ToHex():upper()
  swatch.BackgroundColor3=color
  knob.Position=UDim2.new(hue,-10*hue,.5,-22)
 end
 local dragInput
 local function setHue(value)
  hue=value
  color=Color3.fromHSV(hue,1,1);update()
 end
 local function setPointerHue(input)
  setHue(math.clamp((input.Position.X-bar.AbsolutePosition.X)/math.max(1,bar.AbsoluteSize.X),0,1))
 end
 local previous=ui.button(c,"HuePrevious","‹",UDim2.fromOffset(44,44),UDim2.fromOffset(16,134),function()
  if revision==generation then setHue((hue-1/24)%1) end
 end,ink)
 local nextHue=ui.button(c,"HueNext","›",UDim2.fromOffset(44,44),UDim2.new(1,-60,0,134),function()
  if revision==generation then setHue((hue+1/24)%1) end
 end,ink)
 previous.TextSize=24;nextHue.TextSize=24
 previous.NextSelectionRight=nextHue;nextHue.NextSelectionLeft=previous
 stroke(previous,violet);stroke(nextHue,violet)
 table.insert(connections,bar.InputBegan:Connect(function(input)
  if revision~=generation or dragInput then return end
  if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
   dragInput=input;setPointerHue(input)
  end
 end))
 table.insert(connections,UIS.InputChanged:Connect(function(input)
  if revision==generation and dragInput and (input==dragInput or input.UserInputType==Enum.UserInputType.MouseMovement and dragInput.UserInputType==Enum.UserInputType.MouseButton1) then setPointerHue(input) end
 end))
 table.insert(connections,UIS.InputEnded:Connect(function(input) if input==dragInput then dragInput=nil end end))
 local equip=ui.button(c,"EquipCustom",data.spectrumPass and "EQUIP COLOR" or "PASS REQUIRED",UDim2.new(1,-32,0,44),UDim2.fromOffset(16,232),function()
  if revision==generation and data.spectrumPass then action:FireServer("SetCustomColor",color:ToHex()) end
 end,ink);equip.TextSize=13;stroke(equip,violet)
 update()
end
return Shop

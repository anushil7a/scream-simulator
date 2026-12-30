"""Actual ShopUI rendering, callbacks and synthetic button bounds. No native UI or live commerce."""
import ast
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
source = (ROOT / "src/StarterPlayer/StarterPlayerScripts/ShopUI.luau").read_text(encoding="utf-8")
source = source[:source.index("function Shop.ColorMixer(")]
# Reuse the same isolated Marketplace, UI and clock doubles as the existing price tests.
tree = ast.parse((ROOT / "tests/shop_price_requests.py").read_text(encoding="utf-8"))
fixture = {node.targets[0].id: ast.literal_eval(node.value) for node in tree.body
           if isinstance(node, ast.Assign) and isinstance(node.value, ast.Constant)}
setup = fixture["setup"].replace("HISTORICAL_FIXTURE", "false")
endsetup = fixture["endsetup"].replace("return f\nend", """
f.actions={};f.previews={};f.config.MovementPassId=0;f.config.MaxLevel=100
f.swatches={}
Color3.fromHex=function(hex)table.insert(f.swatches,hex);return hex end
for _,item in ipairs(Catalog.Items)do item.id=0 end
ui.preview=function(key,i)table.insert(f.previews,{key,i})end
f.attrs={};f.changes={}
ui.player={
 GetAttribute=function(_,key)return f.attrs[key] end,
 GetAttributeChangedSignal=function(_,key)
  return {Connect=function(_,fn)
   f.changes[key]=fn
   return {Disconnect=function()f.changes[key]=nil end}
  end}
 end,
}
function action:FireServer(verb,payload)table.insert(f.actions,{verb,payload})end
return f
end""")

checks = r"""
local function buttons(f,width)
 local list={}
 for _,b in ipairs(f.buttons)do
  check(not list[b.Name],b.Name..' duplicate')
  list[b.Name]=b
  local left=b.pos.xs*width+b.pos.x
  local right=left+b.size.xs*width+b.size.x
  check(right-left>=44 and b.size.y>=44 and left>=0 and right<=width+.001,b.Name..' width')
  check(b.pos.y>=0 and b.pos.y+b.size.y<=b.holder.height,b.Name..' height')
  for _,prev in ipairs(f.buttons)do
   if prev==b then break end
   if prev.holder~=b.holder then continue end
   local x=prev.pos.xs*width+prev.pos.x
   check(left>=x+prev.size.xs*width+prev.size.x+4 or right<=x-4
     or b.pos.y>=prev.pos.y+prev.size.y+4 or b.pos.y+b.size.y<=prev.pos.y-4,b.Name..' overlaps '..prev.Name)
  end
 end
 return list
end
local keys={Spectrum='pattern',PremiumBeam='style',Afterimage='dodge',AuraCollection='aura',
 Finishers='finisher',Encore=true,Loadouts=true,DoubleXP=true}
local function expect(f,field,value)
 local request=table.remove(f.actions)
 check(request and request[1]=='StyleKit' and request[2].field==field and request[2].value==value and #f.actions==0,field..' payload')
end
for _,layout in ipairs({{true,'short',208},{true,false,284},{false,'compact',488},{false,false,662}}) do
 local f=fixture()
 local d={level=20,savingAvailable=true,shop={ready=true,canSpendTimedXP=true,canBuyDoubleXP=true,inventory={xp=0}}}
 local function draw()
  f.render(layout[1],layout[2],d)
  return buttons(f,layout[3])
 end
 local b=draw()
 for _,k in {'DoubleSpeed','EchoBoard','VoiceMastery'} do
  local buy=b['Buy'..k]
  check(buy and buy.Text=='UNAVAILABLE' and not buy.Interactable,k..' unavailable')
  buy.callback()
  check(#f.actions==0,k..' activated with zero ID')
 end
 local function copyHas(text)
  for label in pairs(f.labels) do if label:find(text,1,true) then return true end end
 end
 check(copyHas('Full-power Hold is free at level 50') and copyHas('Get it early for PvE, parties, PvP and duels.') and copyHas('Basic solo Hold is free.') and copyHas('Exclusive charge effect and aura.'),'Early unlock missing disclosures')
 check(not b.PreviewVoiceMastery1 and not b.BuyVoiceMastery.Selectable,'Unavailable pass had an active or unrelated control')
 d.level=50;f.labels={};b=draw()
 check(copyHas('You unlocked full-power Hold at level 50') and copyHas('only the charge effect and aura.') and b.BuyVoiceMastery.Text=='UNAVAILABLE','Free unlock misrepresented as a purchase')
 d.shop.voiceMasteryPass=true;b=draw()
 check(b.BuyVoiceMastery.Text=='OWNED' and not b.BuyVoiceMastery.Interactable,'Mastery owner offer')
 d.level=20;d.shop.voiceMasteryPass=nil
 d.doubleSpeedPass=true;d.echoBoardPass=true
 b=draw()
 check(b.ToggleDoubleSpeed.Text=='USE 1× SPEED' and b.ToggleEchoBoard.Text=='RIDE BOARD','owned movement controls')
 for k,attr in {DoubleSpeed='DoubleSpeedOff',EchoBoard='EchoBoardRiding'} do
  b['Toggle'..k].callback()
  local request=table.remove(f.actions)
  check(request[1]==k and request[2]==nil,k..' supplied client authority')
  f.attrs[attr]=true;f.changes[attr]()
 end
 check(b.ToggleDoubleSpeed.Text=='USE 2× SPEED' and b.ToggleEchoBoard.Text=='DISMOUNT','replicated movement state')
 local staleBoard=b.ToggleEchoBoard.callback
 f.config.ResonanceLayout={}
 b=draw()
 staleBoard()
 check(not b.ToggleEchoBoard and b.BuyEchoBoard.Text=='OWNED' and b.ToggleDoubleSpeed and #f.actions==0,'Hall board or stale action')
 f.config.ResonanceLayout=nil;d.doubleSpeedPass=nil;d.echoBoardPass=nil
 b=draw()
 check(next(f.changes)==nil,'movement listeners leaked after rerender')
 for key,field in pairs(keys)do
  local buy=b['Buy'..key]
  check(buy.Text=='UNAVAILABLE' and not buy.Selectable and not buy.Interactable,key..' unavailable')
  buy.callback()
  for i=1,field==true and 1 or 2 do
   b['Preview'..key..i].callback()
   local preview=table.remove(f.previews)
   check(preview[1]==key and preview[2]==i,key..' preview')
   check(not b['Equip'..key..i],key..' unowned equip')
  end
 end
 check(#f.actions==0 and #f.jobs==0 and not b.ToggleVIP and not b.SaveSlot1,'unowned actions')
 local guest=b.PreviewSpectrum1.callback
 d.spectrumPass=true;d.cityGlowPass=true;d.premiumBeamPass=true;d.encorePass=true
 d.finishersPass=true;d.afterimagePass=true;d.doubleXPPass=true;d.loadoutsPass=true
 d.styleKit={pattern=1,style=2,aura=0,finisher=1,dodge=0,vip=true,slots={}}
 d.shop.permanentXP=true;d.shop.canSpendTimedXP=false;d.shop.canBuyDoubleXP=false;d.shop.inventory.xp=2
 d.testingPasses=true;d.movementPass=true;d.doubleSpeedPass=true;d.echoBoardPass=true
 d.shop.voiceMasteryPass=true
 d.shop.inventory.coins=1
 for _,hall in {false,true} do
  f.config.ResonanceLayout=hall and {} or nil
  f.labels={}
  b=draw()
  for key in pairs(keys)do
   check(b['Buy'..key].Text=='TESTING' and not b['Buy'..key].Interactable,key..' test mode claimed ownership')
  end
  check(b.BuyMovement.Text=='TESTING' and b.ToggleDoubleSpeed.Text:find('TEST',1,true),'Movement preview unlabeled')
  check(b.BuyVoiceMastery.Text=='TESTING' and not b.BuyVoiceMastery.Interactable,'Simulated Voice Mastery appeared owned')
  check(hall and b.BuyEchoBoard.Text=='TESTING' or not hall and b.ToggleEchoBoard.Text:find('TEST',1,true),'Test board unlabeled')
  check(not f.labels.OWNED and not f.labels['Permanent 2× XP'] and f.labels.TESTING,'Test collection claimed ownership')
  b.BuyXP.callback();b.BuyCoins.callback();b.ActivateCoins.callback()
  check(b.BuyXP.Text=='TEST MODE' and not b.ActivateCoins.Interactable and #f.actions==0,'Test mode spent a purchase or boost')
 end
 d.testingPasses=false;d.movementPass=nil;d.doubleSpeedPass=nil;d.echoBoardPass=nil
 d.shop.inventory.coins=nil;f.config.ResonanceLayout=nil
 b=draw()
 guest();check(#f.previews==0,'stale preview')
 for key,field in pairs(keys)do
  check(b['Buy'..key].Text=='OWNED',key..' ownership')
  if field==true then continue end
  for i=0,2 do b['Equip'..key..i].callback();expect(f,field,i)end
 end
 b.ToggleVIP.callback();expect(f,'vip',false)
 b.BuyXP.callback();b.ActivateXP.callback()
 check(not b.ActivateXP.Interactable and not b.BuyXP.Interactable and #f.actions==0,'permanent XP stacking')
 for i=1,4 do
  check(not b['LoadSlot'..i] and not b['DeleteSlot'..i],'empty slot')
  b['SaveSlot'..i].callback();expect(f,'save',i)
  d.styleKit.slots[tostring(i)]={style=i%3,pattern=1,dodge=1,finisher=2,aura=2,vip=true,
   customColor=i==4 and 'C19DEE' or 'invalid',useCustomColor=true}
 end
 local stale=b.EquipSpectrum1.callback
 d.styleKit.vip=false
 d.cityGlowPass=false;d.auraCollectionPass=true
 b=draw()
 stale();check(#f.actions==0 and b.EquipAuraCollection1,'stale equip or new aura entitlement')
 check(#f.swatches==1 and f.swatches[1]=='C19DEE','preset swatch')
 if not layout[1] then
  check(b.LoadSlot4.pos.y+44<=460,'fourth slot below desktop viewport')
  check(f.labels['2   Twin Comet · Pulse · Frost · Lightning · Rift · VIP'],'preset summary')
 end
 b.ToggleVIP.callback();expect(f,'vip',true)
 for i=1,4 do
  b['LoadSlot'..i].callback();expect(f,'load',i)
  local save=b['SaveSlot'..i];local delete=b['DeleteSlot'..i]
  save.callback();delete.callback()
  check(#f.actions==0 and save.Text=='Replace','unconfirmed preset overwrite or removal')
  f.now+=6;f.shop.Tick()
  check(delete.Text=='Delete','delete did not expire')
  delete.callback();check(#f.actions==0,'expired delete')
  delete.callback();expect(f,'delete',i)
  save.callback();save.callback();expect(f,'save',i)
 end
 b.DeleteSlot1.callback();f.shop.Clear();b.DeleteSlot1.callback()
 check(#f.actions==0,'stale confirmation')
end
local f=fixture()
for _,item in ipairs(f.items)do
 if item.key=='DoubleXP' then item.id=99 elseif item.key=='XP'then item.id=100 end
end
f.sync={IsForSale=true,PriceInRobux=42}
local d={level=20,savingAvailable=true,shop={ready=true,canSpendTimedXP=false,canBuyDoubleXP=false,inventory={xp=1}}}
local function draw()
 f.render(false,false,d)
 return buttons(f,616)
end
local b=draw()
check(#f.jobs==0 and b.BuyXP.Text=='CHECKING' and b.BuyDoubleXP.Text=='CHECKING' and not b.ActivateXP.Interactable,'pending status')
d.shop.canSpendTimedXP=true
b=draw()
check(b.BuyDoubleXP.Text=='USE BOOSTS FIRST' and b.BuyXP.Text=='R$ 42' and b.ActivateXP.Interactable,'timed priority')
d.shop.canBuyDoubleXP=true;d.shop.inventory.xp=0
b=draw()
check(b.BuyDoubleXP.Text=='R$ 42' and b.BuyDoubleXP.Interactable,'dynamic price')
b.BuyDoubleXP.callback();check(f.actions[1][1]=='ShopPurchase' and f.actions[1][2]=='DoubleXP','checkout wiring')
d.level=100
b=draw()
check(b.BuyDoubleXP.Text=='MAX LEVEL' and b.BuyXP.Text=='MAX LEVEL','cap status')
local aura=fixture()
for _,item in ipairs(aura.items)do if item.key=='AuraCollection' then item.id=123 end end
aura.sync={IsForSale=true,PriceInRobux=12}
local state={savingAvailable=true,shop={ready=true}}
local function auraBuy()
 aura.render(false,false,state)
 return buttons(aura,644).BuyAuraCollection
end
check(auraBuy().Text=='CHECKING' and #aura.jobs==0,'unknown legacy entitlement queried')
state.shop.canBuyAuraCollection=false
local pending=auraBuy()
pending.callback()
check(not pending.Interactable and #aura.jobs==0 and #aura.actions==0,'pending legacy entitlement prompted')
state.shop.canBuyAuraCollection=true
local priced=auraBuy()
check(priced.Text=='R$ 12' and priced.Interactable,'cleared aura offer unavailable')
state.cityGlowPass=true
check(auraBuy().Text=='OWNED','legacy ownership did not supersede checkout')
priced.callback()
check(#aura.actions==0,'stale priced aura callback')
do
 local mastery=fixture()
 for _,item in mastery.items do if item.key=='VoiceMastery' then item.id=131 end end
 mastery.sync={IsForSale=true,PriceInRobux=499}
 local state={level=49,savingAvailable=true,shop={ready=true,canBuyVoiceMastery=true}}
 mastery.render(false,false,state)
 local buy=buttons(mastery,644).BuyVoiceMastery
 buy.callback()
 check(buy.Text=='IN-GAME SALES OFF' and not buy.Interactable and #mastery.jobs==0 and #mastery.actions==0,
  'A mapped pass bypassed disabled in-game checkout')
end
for i,k in {'DoubleSpeed','EchoBoard'} do
 local travel=fixture()
 for _,item in travel.items do if item.key==k then item.id=150+i end end
 travel.sync={IsForSale=true,PriceInRobux=100+i}
 local state={savingAvailable=true,shop={ready=true}}
 travel.render(false,false,state)
 check(buttons(travel,644)['Buy'..k].Text=='CHECKING' and #travel.jobs==0,k..' unresolved ownership queried Marketplace')
 state.shop['canBuy'..k]=true
 travel.render(false,false,state)
 local purchase=buttons(travel,644)['Buy'..k]
 check(purchase.Text=='R$ '..(100+i) and purchase.Interactable,k..' player quote')
 purchase.callback()
 check(travel.actions[1][1]=='ShopPurchase' and travel.actions[1][2]==k,k..' checkout request')
end
print('PASS',n,'ShopUI style, preview, preset, gate and modeled bounds checks. Mocked Roblox and Marketplace APIs.')
"""
with tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".luau", dir=ROOT / "tests", delete=False) as script:
    script.write(setup + source + endsetup + checks)
try:
    subprocess.run(["luau", script.name], check=True, cwd=ROOT)
finally:
    Path(script.name).unlink()

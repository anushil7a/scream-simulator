"""Private pass mapping and failure-closed boundaries; mocked, no network."""
from pathlib import Path
import subprocess
import tempfile
root=Path(__file__).resolve().parents[1]
catalog=(root/'src/ReplicatedStorage/Shared/ShopCatalog.luau').read_text(encoding='utf-8')
config=(root/'src/ReplicatedStorage/Shared/Config.luau').read_text(encoding='utf-8')
entitlements=(root/'src/ServerScriptService/Entitlements.luau').read_text(encoding='utf-8')
start=config.index('Config.MovementPassId =')
end=config.index('\nConfig.Gear=', start)
movement=config[start:end]
program=r'''
local catalogSource=CATALOG
local movementSource=MOVEMENT
local ids={Spectrum=2105957023,Movement=2108824383,Encore=2104061126,Afterimage=2105771067,CityGlow=2104421091,SignalDeck=2108344544,CityCrest=2104961025,PulseFrame=2104583069,RouteLights=2108890379,HarborBadge=2104433057,SprintRibbon=2108716407}
local function setup(universe,studio,fixture,place)
 local services={RunService={IsStudio=function() return studio end},Workspace={GetAttribute=function(_,name) assert(name=='LocalSustainedPrototype');return fixture end}}
 local game={GameId=universe,PlaceId=place,GetService=function(_,name) return services[name] end}
 local function run(source,env) local fn=assert(loadstring(source));setfenv(fn,setmetatable(env,{__index=getfenv()}));return fn() end
 local catalog=run(catalogSource,{game=game})
 local config={};run(movementSource,{game=game,Config=config})
 return catalog,config.MovementPassId,services,game,run,config
end
local function verify(universe,studio,fixture,active)
 local catalog,movement=setup(universe,studio,fixture)
 local n=0
 for key,id in pairs(ids) do
  n+=1; local offer=assert(catalog.Get(key));local expected=active and id or nil
  assert(catalog.OfferId(offer,movement)==expected,key..' mapping incorrect')
  if expected then assert(catalog.Pass(id,movement)==offer,key..' reverse lookup incorrect') end
 end
 assert(n==11 and catalog.Get('XP').id==0 and catalog.Get('Coins').id==0)
 for _,key in ipairs({'PremiumBeam','DoubleXP','Loadouts','Finishers','AuraCollection','DoubleSpeed','EchoBoard','VoiceMastery'}) do
  local item=assert(catalog.Get(key),key..' missing')
  assert(item.kind=='pass' and item.id==0 and not catalog.OfferId(item,movement)
   and not catalog.SaleId(item,movement),key..' must stay unconfigured')
 end
 for _,key in ipairs({'CityGlow','SignalDeck','CityCrest','PulseFrame','RouteLights','HarborBadge','SprintRibbon'}) do
  local item=catalog.Get(key)
  assert(catalog.IsRetired(item) and not catalog.SaleId(item,movement),key..' unretired')
 end
 local mastery=catalog.Get('VoiceMastery')
 assert(mastery.suggestedPrice==499 and mastery.saleDisabled==true and not catalog.IsRetired(mastery))
 assert(#catalog.Items==21 and catalog.Pass(0,movement)==nil)
 for _,key in ipairs({'Spectrum','Movement','Encore','Afterimage'}) do
  assert(catalog.SaleId(catalog.Get(key),movement)==(active and ids[key] or nil))
 end
 assert(catalog.OfferId(catalog.Get('XP'),movement)==nil and catalog.Product(0)==nil)
 return catalog,movement
end
local c,m=verify(10776634121,false,false,true)
c.SalesEnabled=false
for key,id in pairs(ids) do
 local item=c.Get(key)
 assert(not c.SaleId(item,m) and c.OfferId(item,m)==id and c.Pass(id,m)==item,'Sales pause lost ownership or permitted checkout')
end
c.SalesEnabled=true
c.Get('Spectrum').saleDisabled=true
assert(not c.SaleId(c.Get('Spectrum'),m) and c.OfferId(c.Get('Spectrum'),m)==ids.Spectrum and c.SaleId(c.Get('Encore'),m)==ids.Encore)
verify(10776634120,false,false,false);verify(0,false,false,false);verify(10776634121,true,false,false);verify(10776634121,false,true,false)
c.Get('Encore').id=c.Get('Spectrum').id
assert(not c.OfferId(c.Get('Encore'),m) and not c.OfferId(c.Get('Spectrum'),m) and not c.Pass(c.Get('Encore').id,m),'Duplicate mapping did not fail closed')
c.Get('Encore').id=0;assert(not c.OfferId(c.Get('Encore'),m),'Zero ID accepted')
c.Get('Encore').id=m;assert(not c.OfferId(c.Get('Movement'),m) and not c.OfferId(c.Get('Encore'),m),'Movement collision accepted')
local dec14={Finishers=2133757626,Loadouts=2133809323,AuraCollection=2134095130,Afterimage=2133667768,
 Movement=2134272289,EchoBoard=2134184989,DoubleXP=2134095129,Encore=2133629421,
 PremiumBeam=2133803383,Spectrum=2134188927,DoubleSpeed=2133555812,VoiceMastery=2134762111}
local function verifyDec14(universe,place,studio,fixture,active)
 local shop,movement,services,game,run,config=setup(universe,studio,fixture,place)
 if active then assert(shop.SalesEnabled==false,'Dec14 in-game sales enabled') end
 local mastery=assert(shop.Get('VoiceMastery'))
 assert(mastery.kind=='pass' and mastery.suggestedPrice==499 and mastery.saleDisabled==true)
 assert(mastery.id==(active and dec14.VoiceMastery or 0) and not shop.SaleId(mastery,movement))
 assert(shop.Pass(dec14.VoiceMastery,movement)==(active and mastery or nil) and not shop.Product(dec14.VoiceMastery))
 local expected={}
 for _,item in ipairs(shop.Items) do
  local id=active and dec14[item.key] or nil
  assert(shop.OfferId(item,movement)==id,'Unexpected Dec14 ID for '..item.key)
  assert(not shop.SaleId(item,movement),'Unexpected checkout for '..item.key)
  if id then
   assert(item.kind=='pass' and shop.Pass(id,movement)==item and not shop.Product(id),'Invalid pass '..item.key)
   expected[id]=item.key
  else assert(item.id==0,'Unexpected legacy or developer product ID') end
 end
 local queried={}
 local signal={Connect=function()end}
 services.Players={PlayerRemoving=signal}
 services.MarketplaceService={PromptGamePassPurchaseFinished=signal,UserOwnsGamePassAsync=function(_,uid,id)
  assert(expected[id] and uid==82,'Unknown offer queried')
  queried[id]=(queried[id] or 0)+1
  return queried[id]==1
 end}
 game.ReplicatedStorage={Shared={ShopCatalog=shop,Config=config}}
 local e=run(ENTITLEMENTS,{game=game,require=function(module)return module end})
 local p={Parent={},UserId=82,SetAttribute=function(self,k,v)self[k]=v end,GetAttribute=function(self,k)return self[k] end}
 for round=1,2 do
  e.Refresh(p)
  assert(p.VoiceMasteryPass==(active and round==1) and not e.CanBuyVoiceMastery(p),
   'Voice Mastery ownership escaped its scope or enabled checkout')
  for key,id in pairs(dec14) do
   assert(e['Has'..key](p)==(active and round==1),key..' incorrect ownership')
   assert(queried[id]==(active and round or nil),key..' incorrect lookup count')
  end
 end
end
for _,place in {113152333117169,140676738075387} do
 verifyDec14(10787608691,place,false,false,true)
 verifyDec14(10787608691,place,true,false,false)
 verifyDec14(10787608691,place,false,true,false)
 verifyDec14(10784958849,place,false,false,false)
end
verifyDec14(10787608691,92579552592229,false,false,false)
verifyDec14(10787608691,0,false,false,false)
print('PASS Dec14 two-place ownership-only mappings, twelve server checks per refresh, Voice Mastery catalog price, revocations and disabled checkout')
print('PASS private universe pass mapping, preview/Studio guards, duplicates and zero IDs')
'''
def lit(s): return '[====['+s+']====]'
program=program.replace('CATALOG',lit(catalog)).replace('MOVEMENT',lit(movement)).replace('ENTITLEMENTS',lit(entitlements))
with tempfile.NamedTemporaryFile('w',suffix='.luau',encoding='utf-8',delete=False,dir=root/'tests') as f:
 f.write(program); path=Path(f.name)
try: subprocess.run(['luau',str(path)],cwd=root,check=True)
finally: path.unlink()

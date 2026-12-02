"""Private pass mapping and failure-closed boundaries; mocked, no network."""
from pathlib import Path
import subprocess
import tempfile
root=Path(__file__).resolve().parents[1]
catalog=(root/'src/ReplicatedStorage/Shared/ShopCatalog.luau').read_text(encoding='utf-8')
config=(root/'src/ReplicatedStorage/Shared/Config.luau').read_text(encoding='utf-8')
start=config.index('Config.MovementPassId =')
end=config.index('\nConfig.Gear=', start)
movement=config[start:end]
program=r'''
local catalogSource=CATALOG
local movementSource=MOVEMENT
local ids={Spectrum=2105957023,Movement=2108824383,Encore=2104061126,Afterimage=2105771067,CityGlow=2104421091,SignalDeck=2108344544,CityCrest=2104961025,PulseFrame=2104583069,RouteLights=2108890379,HarborBadge=2104433057,SprintRibbon=2108716407}
local function setup(universe,studio,fixture)
 local services={RunService={IsStudio=function() return studio end},Workspace={GetAttribute=function(_,name) assert(name=='LocalSustainedPrototype');return fixture end}}
 local game={GameId=universe,GetService=function(_,name) return services[name] end}
 local function run(source,env) local fn=assert(loadstring(source));setfenv(fn,setmetatable(env,{__index=getfenv()}));return fn() end
 local catalog=run(catalogSource,{game=game})
 local config={};run(movementSource,{game=game,Config=config})
 return catalog,config.MovementPassId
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
 assert(catalog.OfferId(catalog.Get('XP'),movement)==nil and catalog.Product(0)==nil)
 return catalog,movement
end
local c,m=verify(10776634121,false,false,true)
verify(10776634120,false,false,false);verify(0,false,false,false);verify(10776634121,true,false,false);verify(10776634121,false,true,false)
c.Get('Encore').id=c.Get('Spectrum').id
assert(not c.OfferId(c.Get('Encore'),m) and not c.OfferId(c.Get('Spectrum'),m) and not c.Pass(c.Get('Encore').id,m),'Duplicate mapping did not fail closed')
c.Get('Encore').id=0;assert(not c.OfferId(c.Get('Encore'),m),'Zero ID accepted')
c.Get('Encore').id=m;assert(not c.OfferId(c.Get('Movement'),m) and not c.OfferId(c.Get('Encore'),m),'Movement collision accepted')
print('PASS private universe pass mapping, preview/Studio guards, duplicates and zero IDs')
'''
def lit(s): return '[====['+s+']====]'
program=program.replace('CATALOG',lit(catalog)).replace('MOVEMENT',lit(movement))
with tempfile.NamedTemporaryFile('w',suffix='.luau',encoding='utf-8',delete=False,dir=root/'tests') as f:
 f.write(program); path=Path(f.name)
try: subprocess.run(['luau',str(path)],cwd=root,check=True)
finally: path.unlink()

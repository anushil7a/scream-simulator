"""Run the cosmetic controller with mocked engine objects and events."""
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
source = (ROOT / 'src/StarterPlayer/StarterPlayerScripts/PassCosmetics.client.luau').read_text(encoding='utf-8')
setup = r'''
local function signal()
 local callback
 return {Connect=function(self,fn)callback=fn;self.Listener=fn;return {Disconnect=function()callback=nil;self.Listener=nil end}end,
  Fire=function(_,...)if callback then callback(...)end end}
end
local V={}
V.__sub=function(a,b)return setmetatable({Magnitude=math.abs(a.X-b.X)},V)end
local Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},V)end}
local function typeof(v)return getmetatable(v)==V and 'Vector3' or type(v)end
local function n(...)return {...}end
local Vector2={new=n};local ColorSequenceKeypoint={new=n}
local Color3={fromRGB=n};local ColorSequence={new=n};local NumberSequence={new=n};local NumberSequenceKeypoint={new=n}
local UDim2={fromOffset=n,fromScale=n};local UDim={new=n};local Enum={ApplyStrokeMode={Border=1},Font={GothamBlack=1,GothamBold='bold'},HighlightDepthMode={Occluded='occluded'}}
local nodes={}
local Instance={new=function(kind)
 local obj=setmetatable({ClassName=kind,Enabled=true},{__newindex=function(self,k,v)
  if k=='Parent' and v and self.Name then v[self.Name]=self end
  rawset(self,k,v)
 end})
 function obj:Destroy()self.destroyed=true;self.Parent=nil end
 function obj:Clear()assert(self.ClassName=='Trail');self.clears=(self.clears or 0)+1 end
 table.insert(nodes,obj);return obj
end}
local function alive(name)
 for i=#nodes,1,-1 do local obj=nodes[i];if obj.Name==name and not obj.destroyed then return obj end end
end
local settings={EncorePass=false,AfterimagePass=false,CityGlowPass=false}
local root={Position=Vector3.new(-12,0,0)};local health={Health=100};local head={Size=Vector3.new(2,1,1)}
local character={FindFirstChild=function(_,key)return key=='Head' and head or root end,FindFirstChildOfClass=function()return health end}
head.Parent=character;root.Parent=character;health.Parent=character
local owner={UserId=1,Character=character,GetAttribute=function(_,name)return settings[name] end}
local viewerSettings={}
local gui={}
local viewer={UserId=2,Character=character,GetAttribute=function(_,name)
 if name=='CityGlowPass' then return settings.CityGlowPass end
 return viewerSettings[name]
end,WaitForChild=function()return gui end}
local players={LocalPlayer=viewer,PlayerRemoving=signal(),GetPlayers=function()return {owner,viewer}end,
 GetPlayerByUserId=function(_,id)if id==1 then return owner elseif id==2 then return viewer end end}
local run={Heartbeat=signal(),IsStudio=function()return false end}
local effect={OnClientEvent=signal()}
local remotes={WaitForChild=function()return effect end}
local shared={WaitForChild=function(_,key)return key end}
local storage={WaitForChild=function(_,key)return key=='Shared' and shared or remotes end}
local guiService={ReducedMotionEnabled=false}
local services={Players=players,RunService=run,ReplicatedStorage=storage,GuiService=guiService}
local game={PlaceId=1,GameId=1,GetService=function(_,name)return services[name]end}
local Config={CompactCity=true,DodgeDuration=.6,InArena=function(v)return v.X>=0 end}
local Catalog={Get=function()return {id=1}end}
local lowQuality=false
local quality=signal()
local Style={WatchQuality=function(update)
 update(lowQuality)
 return quality:Connect(update)
end}
local function require(key)return key=='Config' and Config or key=='BeamStyle' and Style or Catalog end
local script={Destroying=signal()}
local elapsed=0;local os={clock=function()return elapsed end}
do
'''
checks = r'''
end
local count=0
local function check(v,message)assert(v,message);count+=1 end
local function step(seconds)elapsed+=seconds;run.Heartbeat:Fire()end
local function dodge(x,id)effect.OnClientEvent:Fire('Dodge',Vector3.new(x,0,0),id or 1)end
step(1);dodge(-12);check(not alive('EncorePassTitle') and not alive('AfterimagePassTrail'),'Unowned cosmetics enabled')
settings.EncorePass=true;settings.AfterimagePass=true
local distant={Position=Vector3.new(-70,0,0)}
viewer.Character={FindFirstChild=function()return distant end,FindFirstChildOfClass=function()return health end}
step(1);dodge(-12)
check(not alive('EncorePassTitle') and not alive('AfterimagePassTrail'),'Distant observer saw effects')
distant.Position=Vector3.new(-20,0,0);step(1);dodge(-12)
check(alive('EncorePassTitle') and alive('EncorePassTitle').Adornee==head and alive('AfterimagePassTrail') and alive('AfterimagePassTrail').Parent==root,'Nearby observer missed owner effects')
settings.EncorePass=false;settings.AfterimagePass=false;step(.01)
check(not alive('EncorePassTitle') and not alive('AfterimagePassTrail'),'Observer retained revoked effects')
viewer.Character=character;settings.EncorePass=true;settings.AfterimagePass=true;step(1)
local plate=alive('EncorePassTitle');check(plate and plate.Adornee==head and not plate.AlwaysOnTop,'Title missing or visible through cover')
check(alive('Title').Text=='VIP','Former Encore owners lack VIP title')
step(.25);check(math.abs(plate.Title.GoldSweep.Offset[1]+.48)<.001,'VIP sweep missing')
guiService.ReducedMotionEnabled=true;step(.1)
check(plate.Title.GoldSweep.Offset[1]==0,'VIP sweep ignored reduced motion')
guiService.ReducedMotionEnabled=false
dodge(-12,2);check(not alive('AfterimagePassTrail'),'Non-owner move got a trail')
dodge(2);check(alive('AfterimagePassTrail'),'PvP origin lost a trail')
step(1)
guiService.ReducedMotionEnabled=true;dodge(-12)
check(not alive('AfterimagePassTrail') and alive('EncorePassTitle'),'Reduced motion did not suppress only the trail')
guiService.ReducedMotionEnabled=false
dodge(-12);local trail=alive('AfterimagePassTrail');check(trail and trail.Parent==root,'Owned safe dodge missed trail')
step(.35);check(trail.Parent and trail.Enabled,'Dodge trail vanished mid-move')
step(.28);check(trail.Parent and not trail.Enabled,'Trail kept emitting after the move')
step(.30);check(not alive('AfterimagePassTrail') and not alive('AfterimageBottom'),'Trail or attachments leaked after expiry')
dodge(-12);root.Position=Vector3.new(1,0,0);step(.2)
check(alive('AfterimagePassTrail') and alive('EncorePassTitle'),'Entering combat stripped owned effects')
root.Position=Vector3.new(-12,0,0);step(1);dodge(-12);settings.AfterimagePass=false;step(.01)
check(not alive('AfterimagePassTrail'),'Lost entitlement retained trail')
health.Health=0;step(.01);check(not alive('EncorePassTitle'),'Dead player kept title')
health.Health=100;settings.AfterimagePass=true;step(1);dodge(-12)
check(not alive('CityGlowPassOutline'),'Unowned glow appeared')
settings.CityGlowPass=true;step(.01)
local glow=alive('CityGlowPassOutline')
check(glow and glow.Adornee==character and glow.DepthMode=='occluded' and glow.FillTransparency==1,'Owned glow is missing or fills/shows through walls')
step(.01);check(alive('CityGlowPassOutline')==glow,'Glow duplicated while standing still')
root.Position=Vector3.new(1,0,0);step(.2)
check(alive('CityGlowPassOutline')==glow,'Glow dropped inside PvP')
root.Position=Vector3.new(-12,0,0);step(.01)
check(alive('CityGlowPassOutline')~=nil,'Glow did not return in safety')
settings.CityGlowPass=false;step(.01)
check(not alive('CityGlowPassOutline'),'Glow remained after entitlement cleared')
settings.HarborBadgePass=true;settings.SprintRibbonPass=true;settings.Sprinting=true;step(.01)
check(not alive('HarborBadgePassIcon') and not alive('SprintRibbonPassTrail'),'Other player ownership created personal cosmetics')
viewerSettings.HarborBadgePass=true;step(.01)
local badge=alive('HarborBadgePassIcon')
check(badge and badge.Adornee==head and badge.Parent==gui and not badge.AlwaysOnTop,'Owned personal Harbor Badge missing or visible through cover')
check(not alive('SprintRibbonPassTrail'),'Harbor Badge ownership granted Sprint Ribbon')
viewerSettings.SprintRibbonPass=true;step(.01)
check(not alive('SprintRibbonPassTrail'),'Owned ribbon emitted without a sprint')
viewerSettings.Sprinting=true;step(.01)
local ribbon=alive('SprintRibbonPassTrail')
check(ribbon and ribbon.Parent==root and ribbon.Attachment0.Parent==root and ribbon.Attachment1.Parent==root,'Owned safe sprint missed its ribbon')
step(.01)
check(alive('SprintRibbonPassTrail')==ribbon and alive('HarborBadgePassIcon')==badge,'Cosmetics duplicated during steady state')
guiService.ReducedMotionEnabled=true;step(.01)
check(not alive('SprintRibbonPassTrail') and not alive('SprintRibbonBottom') and alive('HarborBadgePassIcon')==badge,'Reduced motion did not clean up only the ribbon')
guiService.ReducedMotionEnabled=false;step(.01)
root.Position=Vector3.new(1,0,0);step(.2)
check(alive('SprintRibbonPassTrail') and alive('HarborBadgePassIcon'),'Personal cosmetics lost in PvP')
root.Position=Vector3.new(-12,0,0);step(.01)
check(alive('SprintRibbonPassTrail') and alive('HarborBadgePassIcon'),'Owned cosmetics did not return in safety')
viewerSettings.Sprinting=false;step(.01)
check(not alive('SprintRibbonPassTrail') and not alive('SprintRibbonTop'),'Sprint end left ribbon or attachment')
viewerSettings.HarborBadgePass=false;step(.01)
check(not alive('HarborBadgePassIcon'),'Harbor Badge remained after entitlement cleared')
viewerSettings.Sprinting=true;step(.01)
viewerSettings.SprintRibbonPass=false;step(.01)
check(not alive('SprintRibbonPassTrail'),'Sprint Ribbon remained after entitlement cleared')
viewerSettings.HarborBadgePass=true;viewerSettings.SprintRibbonPass=true;step(.01)
health.Health=0;step(.01)
check(not alive('HarborBadgePassIcon') and not alive('SprintRibbonPassTrail'),'Dead avatar retained personal effects')
health.Health=100;step(.01)
local oldBadge,oldRibbon=alive('HarborBadgePassIcon'),alive('SprintRibbonPassTrail')
head={};root={Position=Vector3.new(-12,0,0)};step(.01)
check(oldBadge.destroyed and oldRibbon.destroyed and alive('HarborBadgePassIcon').Adornee==head and alive('SprintRibbonPassTrail').Parent==root,'Replacement avatar did not cleanly replace effects')
settings.CityGlowPass=true;step(.01);script.Destroying:Fire()
check(not alive('HarborBadgePassIcon') and not alive('SprintRibbonPassTrail') and not alive('SprintRibbonBottom'),'Destroy left personal cosmetics')
check(not alive('CityGlowPassOutline'),'Destroy left an outline')
check(not alive('AfterimagePassTrail') and not alive('EncorePassTitle'),'Destroy did not clean effects')
step(1);dodge(-12);check(not alive('EncorePassTitle') and not alive('AfterimagePassTrail'),'Destroy left callbacks')
print('PASS '..count..' actual pass cosmetic checks; mocked engine only')
'''

def run(code, expected=None):
    with tempfile.TemporaryDirectory() as directory:
        fixture = Path(directory) / 'PassCosmetics.luau'
        fixture.write_text(code, encoding='utf-8')
        result = subprocess.run(['luau', str(fixture)], text=True, capture_output=True)
    if expected:
        assert result.returncode and expected in result.stderr, result.stderr
        print('PASS negative control:', expected)
    else:
        assert not result.returncode, result.stderr
        print(result.stdout.strip())

run(setup + source + checks)
# Reproduce active Dec 14 trial and Afterimage-only ownership with no
# retired SprintRibbon or CityGlow offer. Use both independent purchase
# attributes and the temporary presentation flag.
wake_setup=setup.replace("Catalog={Get=function()return {id=1}end}",
                         "Catalog={Get=function(key)return {id=key=='Afterimage' and 2133667768 or 0}end}")
wake_checks=r'''
end
local function step(dt)elapsed+=dt;run.Heartbeat:Fire()end
local function active(kind)
 local count=0
 for _,o in nodes do if o.ClassName==kind and not o.destroyed then count+=1 end end
 return count
end
local function dodge(p)effect.OnClientEvent:Fire('Dodge',root.Position,p.UserId)end
viewerSettings.Sprinting=true;viewerSettings.KitDodge=1;step(.1)
assert(active('Trail')==0,'A saved style alone granted a trail')
viewerSettings.AfterimagePass=true;step(.1)
local bolt=assert(alive('SprintRibbonPassTrail'),'Current Afterimage offer cannot sprint')
local edge=assert(alive('EchoTailPassTrail'),'Missing second edge')
assert(active('Trail')==2 and alive('LightningFork') and bolt.MaxLength==12,'Lightning sprint missing')
local before=bolt.Attachment0.Position
local pool=#nodes
for i=1,120 do step(1/60) end
assert(#nodes==pool and bolt.Attachment0.Position~=before,'Sprint geometry stalled or recreated')
root.Position=Vector3.new(30,0,0);step(.01)
assert(bolt.clears==1 and edge.clears==1,'Warp streak left on sprint trail')
viewerSettings.KitDodge=2;step(.1)
assert(bolt.destroyed and edge.destroyed and not alive('LightningFork') and alive('EmberTongue'),'Live trail switch kept old effects')
assert(active('Trail')==2 and alive('EmberTailPassTrail'),'Ember streamer missing')
dodge(viewer)
assert(active('Trail')==2 and not alive('SprintRibbonPassTrail'),'Double trail budget on dodge event')
step(.01)
assert(active('Trail')==2 and alive('AfterimagePassTrail') and not alive('SprintRibbonPassTrail'),'Dodge doubled sprint ribbons')
step(1);step(.02);assert(active('Trail')==2 and alive('SprintRibbonPassTrail'),'Held sprint did not resume')
viewerSettings.AfterimagePass=false;step(.1)
assert(active('Trail')==0 and active('Beam')==0,'Revocation retained a wake')
viewerSettings.TestingPasses=true;step(.1)
assert(active('Trail')==2 and alive('EmberTongue'),'Owner trial did not light sprint')
viewerSettings.TestingPasses=false;step(.1)
assert(active('Trail')==0 and active('Beam')==0,'Owner trial left a wake')
viewerSettings.SprintRibbonPass=true;step(.1);dodge(viewer)
assert(alive('SprintRibbonPassTrail') and not alive('AfterimagePassTrail') and not alive('EmberTongue'),'Legacy access changed')
viewerSettings.Sprinting=false;viewerSettings.SprintRibbonPass=false;step(.1)
viewerSettings.AuraCollectionPass=true
for i,name in {'SolarEmber','FrostShadow'} do
 viewerSettings.KitAura=i;step(.1)
 assert(alive(name) and active('Beam')==24,'Aura identity or beam budget drifted')
 local edge=assert(alive(i==1 and 'SolarFlare' or 'FrostSpire'))
 local first=edge.Color
 if i==1 then
  assert(alive('SolarSpiral') and not alive('FrostFacet'),'Solar lost the curved rising ribbon')
 else
  assert(alive('FrostFacet') and not alive('SolarSpiral'),'Frost lost its split crystal silhouette')
 end
 viewerSettings.AfterimagePass=true;viewerSettings.KitDodge=i;viewerSettings.Sprinting=true;step(.05)
 assert(active('Trail')==2 and active('Beam')==30,'Sprint and aura exceeded the combined budget')
 local pool=#nodes
 for j=1,90 do
  root.Position=Vector3.new(root.Position.X+70/60,0,0);step(1/60)
  assert(alive(name) and alive('SprintRibbonPassTrail') and not alive('SprintRibbonPassTrail').clears,'Sprint lost its aura or cleared a valid trail')
  if j==24 then assert(edge.Color~=first,'Aura highlight never travelled') end
 end
 assert(#nodes==pool,'Aura allocated during steady state')
 viewerSettings.Sprinting=false;viewerSettings.AfterimagePass=false;step(.1)
 assert(active('Beam')==24 and active('Trail')==0,'Sprint end removed aura or retained trails')
end
viewerSettings.KitAura=0;step(.1)
local others={}
players.GetPlayerByUserId=function(_,id)return id==2 and viewer or others[id]end
for id=3,10 do
 local p={Character=character,UserId=id,GetAttribute=function(_,key)return key=='AfterimagePass' end}
 others[id]=p;dodge(p)
end
assert(active('Trail')==6,'Exceeded three observer wake slots')
viewerSettings.AfterimagePass=true;dodge(viewer)
assert(active('Trail')==8,'Remote wakes suppressed local dodge')
step(1);script.Destroying:Fire()
assert(active('Trail')+active('Beam')+active('Attachment')==0,'Wake lifecycle leak')
print('PASS Afterimage-only sprint, transition, trial, warp, observer cap and 24-stroke aura budgets')
'''
run(wake_setup+source+wake_checks)
if '--negative-controls' in sys.argv:
    for old,new,message in (
        ('local afterimage=activePass(localPlayer,"AfterimagePass")','local afterimage=false','Current Afterimage offer cannot sprint'),
        ('record.trail:Clear();record.tail.trail:Clear()','','Warp streak left on sprint trail'),
        ('nearby>=3','nearby>=4','Exceeded three observer wake slots'),
        ('elseif sprintRibbon then','elseif false then','Double trail budget on dodge event'),
        ('local phase=math.floor(now*8)%16','local phase=0','Aura highlight never travelled'),
        ('solar and 3 or 6','solar and 4 or 6','Aura identity or beam budget drifted'),
    ):
        assert source.count(old)==1
        run(wake_setup+source.replace(old,new)+wake_checks,message)
kit_checks=r'''
end
local function step(dt)elapsed+=dt;run.Heartbeat:Fire()end
local function dodge()effect.OnClientEvent:Fire('Dodge',root.Position,1)end
local function absent()
 for _,name in {'SolarFlare','FrostSpire','VIPCrown','VIPStage','AfterimagePassTrail','LightningFork','EmberTailPassTrail'} do
  assert(not alive(name),'Leaked '..name)
 end
end
viewerSettings.KitAura=1;settings.KitVIP=true;settings.KitDodge=1
step(.2);dodge();absent()
viewerSettings.TestingPasses=true;settings.TestingPasses=true;step(.2);dodge()
assert(alive('SolarFlare') and alive('VIPCrown') and alive('AfterimagePassTrail'),'Pass trial missed cosmetics')
viewerSettings.TestingPasses=false;settings.TestingPasses=false;step(.2);absent()
viewerSettings.AuraCollectionPass=true;viewerSettings.KitAura=0;step(.2)
assert(not alive('CityGlowPassOutline'),'New collection silently enabled legacy outline')
absent()
viewerSettings.KitAura=1;step(.2)
local sun=assert(alive('SolarFlare'),'Missing solar aura')
local first=sun.Attachment0.Position;local allocated=#nodes
step(.25)
assert(sun.Attachment0.Position~=first and #nodes==allocated,'Solar orbit allocates or stalls')
viewerSettings.KitAura=2;step(.2)
assert(sun.destroyed and alive('FrostSpire'),'Aura switch did not replace geometry')
viewerSettings.KitAura=77;step(.2);absent()
viewerSettings.AuraCollectionPass=false;settings.CityGlowPass=true;viewerSettings.KitAura=1;step(.2)
assert(alive('SolarFlare'),'Legacy glow cannot equip themes')
settings.EncorePass=true;settings.AfterimagePass=true;step(.2);dodge()
assert(alive('EncorePassTitle') and alive('VIPCrown') and alive('VIPBand') and not alive('VIPStage'),'Missing crown or unwanted spotlight')
assert(alive('LightningFork') and alive('AfterimagePassTrail'),'Lightning dodge missing fork')
settings.KitVIP=false;step(.01)
assert(alive('EncorePassTitle') and not alive('VIPCrown') and not alive('VIPStage'),'Premium toggle removed title or kept crown')
settings.KitVIP=true;step(.2)
settings.KitDodge=2;dodge()
assert(not alive('LightningFork') and alive('EmberTailPassTrail'),'Ember dodge did not replace lightning')
step(.61);assert(not alive('EmberTailPassTrail').Enabled,'Ember emission overran dodge')
step(.3);assert(not alive('EmberTailPassTrail'),'Ember trail survived expiry')
viewerSettings.BossReducedEffects=true;step(.2);dodge()
assert(not alive('AfterimagePassTrail') and not alive('VIPStage') and not alive('SolarFlare'),'Reduced setting leaked effects')
assert(alive('EncorePassTitle') and alive('VIPCrown') and alive('CityGlowPassOutline'),'Static cues disappeared in reduced mode')
viewerSettings.BossReducedEffects=false;step(.2);dodge()
guiService.ReducedMotionEnabled=true;step(.01)
assert(not alive('VIPStage') and not alive('SolarFlare') and not alive('EmberTailPassTrail'),'System motion setting ignored')
guiService.ReducedMotionEnabled=false;step(.2)
root.Position=Vector3.new(1,0,0);step(.01);dodge()
assert(alive('VIPCrown') and alive('SolarFlare') and alive('EmberTailPassTrail'),'PvP removed active pass effects')
assert(alive('EncorePassTitle'),'VIP title lost in combat')
root.Position=Vector3.new(-12,0,0);step(.2);dodge()
settings.EncorePass=false;settings.AfterimagePass=false;settings.CityGlowPass=false;step(.01);absent()
settings.EncorePass=true;settings.AfterimagePass=true;settings.CityGlowPass=true;step(.2);dodge()
local oldCrown,oldAura,oldTail=alive('VIPCrown'),alive('SolarFlare'),alive('EmberTailPassTrail')
head={Size=Vector3.new(1,1,1),Parent=character};root={Position=Vector3.new(-10,0,0),Parent=character};step(.2)
assert(oldCrown.destroyed and oldAura.destroyed and oldTail.destroyed,'Old rig retained themed visuals')
assert(alive('VIPCrown').Parent==head and alive('SolarFlare').Parent==root,'Respawn missed new rig')
settings.KitDodge=1;dodge()
script.Destroying:Fire();absent()
for _,node in nodes do
 if node.ClassName=='Beam' or node.ClassName=='Trail' or node.ClassName=='Attachment' then assert(node.destroyed,'Leaked '..node.Name) end
 assert(node.ClassName~='Part' and node.ClassName~='PointLight','Cosmetics changed physical geometry or lighting')
end
print('PASS themed cosmetics gates, switching, motion settings, PvP and cleanup')
'''
run(setup+source+kit_checks)
if '--negative-controls' in sys.argv:
    for old,new,expected in (
        ('activePass(localPlayer,"AuraCollectionPass")','true','Leaked SolarFlare'),
        ('localPlayer:GetAttribute("BossReducedEffects")==true','false','Reduced setting leaked effects'),
        ('player:GetAttribute("KitVIP")~=true','false','Premium toggle removed title or kept crown'),
        ('record.tail.trail.Enabled=false','record.tail.trail.Enabled=true','Ember emission overran dodge'),
        ('aura.root~=viewer','false','Old rig retained themed visuals'),
    ):
        assert source.count(old)==1
        run(setup+source.replace(old,new)+kit_checks,expected)
hall=setup.replace('CompactCity=true','CompactCity=false,ResonanceLayout={}')
hall_checks=r'''
end
settings.EncorePass=true;settings.AfterimagePass=true;settings.CityGlowPass=true;settings.KitVIP=true
viewerSettings.KitAura=2;viewerSettings.AuraCollectionPass=true;settings.KitDodge=1
run.Heartbeat:Fire()
assert(alive('EncorePassTitle') and alive('CityGlowPassOutline'),'Hall spawn VIP and glow')
assert(alive('VIPCrown') and not alive('VIPStage') and alive('FrostSpire'),'Hall missing owned cosmetics')
effect.OnClientEvent:Fire('Dodge',root.Position,1)
assert(alive('AfterimagePassTrail'),'Hall missing owned trail')
root.Position=Vector3.new(2,0,0);elapsed+=1;run.Heartbeat:Fire()
assert(alive('EncorePassTitle') and not alive('EncorePassTitle').AlwaysOnTop,'Hall PvP title missing')
print('PASS Hall VIP, aura, glow and dodge effects')
'''
run(hall+source+hall_checks)

# Count actual rig queries and property assignments, not elapsed Studio time.
# One local observer and 24 nearby VIPs. Each case runs for 10 simulated seconds.
crowd_checks=r'''
end
local lookups,writes=0,0
local all={viewer}
local function rig()
 local c={}
 c.Head={Name='Head',Size=Vector3.new(2,1,1),Parent=c}
 c.root={Name='HumanoidRootPart',Position=Vector3.new(-10,0,0),Parent=c}
 c.h={Health=100,Parent=c}
 function c:FindFirstChild(key)
  lookups+=1
  return key=='Head' and self.Head or self.root
 end
 function c:FindFirstChildOfClass()lookups+=1;return self.h end
 return c
end
for i=1,24 do
 all[i+1]={Character=rig(),UserId=i+2,GetAttribute=function(_,k)return k=='EncorePass' or k=='KitVIP' end}
end
function players:GetPlayers()return all end
local new=Instance.new
function Instance.new(kind)
 local node=new(kind)
 if kind=='UIGradient' then
  local mt=getmetatable(node)
  local set=mt.__newindex
  function mt.__newindex(self,key,value)
   if key=='Offset' then writes+=1;rawset(self,'lastOffset',value) else set(self,key,value) end
  end
  function mt.__index(self,key)
   if key=='Offset' then return rawget(self,'lastOffset') end
  end
 end
 return node
end
local function plate(head)
 for _,node in nodes do
  if node.ClassName=='BillboardGui' and not node.destroyed and node.Adornee==head then return node end
 end
end
local function step(dt)elapsed+=dt;run.Heartbeat:Fire()end
guiService.ReducedMotionEnabled=quietTest
step(.2)
local marker=assert(plate(all[2].Character.Head))
local total=#nodes
lookups=0;writes=0
for i=1,10*hz do step(1/hz) end
assert(not marker.destroyed and #nodes==total,'Stationary VIP roster churned')
print('VIP workload',Config.ResonanceLayout and 'Hall' or 'Overworld',hz,quietTest and 'reduced' or 'animated','rig queries',lookups,'gradient writes',writes)
assert(lookups<=24*3*68,'Unbounded VIP rig polling')
assert(writes<=(quietTest and 0 or 24*96),'Repeated writes during VIP rest')
assert(quietTest or writes>=24*30,'VIP sweep no longer animates')
local old=all[2].Character
old.Head.Parent=nil
old.Head=nil
step(.001)
assert(marker.destroyed,'Detached head kept a VIP title')
local fresh=rig()
all[2].Character=fresh
step(.2)
local replacement=assert(plate(fresh.Head),'Fresh avatar missing VIP')
assert(replacement.Title.GoldSweep.Offset,'Fresh title lacks current sweep')
fresh.h.Health=0
step(.001)
assert(replacement.destroyed,'Stale VIP retained on death')
all[2].Character=rig()
step(.2)
local alivePlate=assert(plate(all[2].Character.Head))
players.PlayerRemoving:Fire(all[2])
assert(alivePlate.destroyed,'Removed VIP retained')
script.Destroying:Fire()
for _,node in nodes do if node.ClassName=='BillboardGui' then assert(node.destroyed) end end
'''
for environment in (setup,hall):
    for hz in (60,120):
        for quiet in ('true','false'):
            run(f'local hz,quietTest={hz},{quiet}\n'+environment+source+crowd_checks)
if '--negative-controls' in sys.argv:
    for old,new,reason in (
        ('nextTitleUpdate=now+.15','nextTitleUpdate=now','Unbounded VIP rig polling'),
        ('if x~=sweepX then','if true then','Repeated writes during VIP rest'),
        ('if x~=sweepX then','if false then','VIP sweep no longer animates'),
    ):
        assert source.count(old)==1
        run('local hz,quietTest=60,false\n'+setup+source.replace(old,new)+crowd_checks,reason)

# Test the production Heartbeat path. Holds and speech share the same
# accepted server sequence; client-side input and level alone are inert.
mastery_checks=r'''
end
local function rig()
 root={Position=Vector3.new(4,0,0)}
 head={Position=Vector3.new(4,2,0),Size=Vector3.new(2,1,1.2),LocalTransparencyModifier=0,
  IsA=function(_,name)return name=="BasePart"end}
end
rig()
local function inspect(class)
 local total=0
 for _,o in ipairs(nodes) do
  if o.ClassName==class and not o.destroyed and o.Name and o.Name:sub(1,7)=="Mastery" then total+=1 end
 end
 return total
end
local function step(dt)elapsed+=dt;run.Heartbeat:Fire()end
local function none(msg)
 assert(inspect("Beam")==0 and inspect("Attachment")==0,msg)
end
local function start(seq,hold)
 viewerSettings.SustainedActive=true;viewerSettings.HoldPvEActive=hold
 viewerSettings.SustainedSequence=seq;viewerSettings.SustainedEndsAt=elapsed+4
end
viewerSettings.VoiceMasteryReady=true;viewerSettings.VoiceMasteryPass=true
viewerSettings.TestingPasses=true;settings.VoiceMasteryCosmetic=true
start(1,true);step(.1);none("Free ability, remote owner or raw trial flag granted charge")
viewerSettings.TestingPasses=nil
viewerSettings.VoiceMasteryCosmetic=true;viewerSettings.SustainedActive=false
step(.2);none("An unaccepted attempt triggered charge")
start(2,true);viewerSettings.SustainedEndsAt=nil;step(.1);none("Incomplete acceptance ran")
viewerSettings.KitAura=2
start(3,true);step(.04)
local edge=assert(alive("MasteryCharge"),"Accepted Hold lacked charge")
assert(edge.Attachment1.Parent==head and edge.Attachment0.Parent==root,"Charge detached from rig")
assert(edge.Width1==0 and edge.LightEmission<.15 and edge.Segments==1)
local mouth=edge.Attachment1.Position
assert(math.abs(mouth.Z+.576)<.0001 and math.abs(mouth.Y+.15)<.0001 and math.abs(mouth.X)>.26,"Mouth plane or clearance changed")
assert(not alive("FrostSpire") and alive("MasteryMantle").Color[1][1]==179,"Unearned aura palette used")
local count=#nodes
for i=1,50 do step(.016) end
assert(math.abs(edge.Attachment1.Position.X)<math.abs(mouth.X)-.20 and #nodes==count,"Charge stalled or reallocated")
assert(inspect("Beam")==10 and inspect("Attachment")==12)
viewerSettings.AuraCollectionPass=true;step(.05)
assert(alive("FrostSpire") and alive("MasteryMantle").Color[1][1]==90,"Owned frost did not coordinate")
viewerSettings.KitAura=1;step(.05)
assert(alive("SolarFlare") and alive("MasteryMantle").Color[1][1]==224,"Owned solar did not coordinate")
viewerSettings.SustainedActive=false;step(.001);none("Stop retained charge")
assert(alive("SolarFlare") and alive("CityGlowPassOutline"),"Stopping charge removed an existing aura")
viewerSettings.SustainedActive=true;step(.01);none("Old sequence replayed")
start(4,false);step(.1);assert(alive("MasteryCharge"),"Accepted mic lacked charge")
viewerSettings.BossReducedEffects=true;step(.01)
local still=assert(alive("MasteryMark"))
local pose=still.Attachment1.Position
assert(inspect("Beam")==4 and inspect("Attachment")==6 and not alive("MasteryEcho"),"Reduced charge retained aura motion")
step(.4);assert(pose==still.Attachment1.Position,"Reduced mark moved")
viewerSettings.BossReducedEffects=false;guiService.ReducedMotionEnabled=true
step(.01);assert(alive("MasteryMark") and not alive("MasteryCharge"))
guiService.ReducedMotionEnabled=false;step(.01);assert(alive("MasteryCharge"))
head.LocalTransparencyModifier=1;step(.01);none("First person masked the camera")
head.LocalTransparencyModifier=0;step(.01);assert(alive("MasteryCharge"))
viewerSettings.VoiceMasteryCosmetic=nil;step(.01);none("Expired cosmetic remained")
viewerSettings.VoiceMasteryCosmetic=true;start(5,true);step(.01);assert(alive("MasteryCharge"))
rig();step(.01);step(.10);none("Charge followed a replacement avatar")
start(6,true);step(.01);assert(alive("MasteryCharge"))
health.Health=0;step(.01);none("Defeated player retained charge")
health.Health=100;start(7,false);step(.01);assert(alive("MasteryCharge"))
step(4);none("Expired sequence retained charge")
start(8,true);step(.01);assert(alive("MasteryCharge"))
script.Destroying:Fire();step(.2);none("Destroyed controller retained charge")
print("PASS Voice Mastery gates, Hold and mic states, animated mouth, aura rights, comfort and cleanup")
'''
quality_checks=r'''
end
local function step(dt)elapsed+=dt;run.Heartbeat:Fire()end
local remoteCharacter={}
local remoteHead={Size=Vector3.new(2,1,1),Parent=remoteCharacter}
local remoteRoot={Position=Vector3.new(9,0,0),Parent=remoteCharacter}
local remoteHealth={Health=100,Parent=remoteCharacter}
function remoteCharacter:FindFirstChild(key)return key=="Head" and remoteHead or remoteRoot end
function remoteCharacter:FindFirstChildOfClass()return remoteHealth end
owner.Character=remoteCharacter
root.Position=Vector3.new(4,0,0)
head.Position=Vector3.new(4,2,0)
head.LocalTransparencyModifier=0
function head:IsA(kind)return kind=="BasePart" end
settings.EncorePass=true;settings.KitVIP=true
viewerSettings.TestingPasses=true;viewerSettings.KitVIP=true
viewerSettings.KitAura=1;viewerSettings.KitDodge=1;viewerSettings.Sprinting=true
viewerSettings.VoiceMasteryCosmetic=true;viewerSettings.SustainedActive=true
viewerSettings.SustainedSequence=1;viewerSettings.SustainedEndsAt=4
local function find(name,head,property)
 for _,node in nodes do
  if node.Name==name and node[property]==head and not node.destroyed then return node end
 end
end
step(.2)
local title=assert(find("EncorePassTitle",remoteHead,"Adornee"))
local selfCrown=assert(find("VIPCrown",head,"Parent"))
assert(not find("VIPCrown",remoteHead,"Parent"),"Startup low quality built a remote crown")
quality:Fire(false)
step(.2)
local remoteCrown=assert(find("VIPCrown",remoteHead,"Parent"),"Normal quality did not restore remote crown")
local watched={
 assert(alive("SolarFlare")).Attachment0,
 assert(alive("SprintRibbonPassTrail")).Attachment0,
 assert(alive("MasteryCharge")).Attachment0,
}
local function positions()
 return {watched[1].Position,watched[2].Position,watched[3].Position}
end
local function expectPose(previous,moved)
 for i,node in watched do
  assert((node.Position~=previous[i])==moved,"Wrong graphics cadence for "..node.Name)
 end
 return positions()
end
local pose=positions()
step(.02);expectPose(pose,false)
step(.03);pose=expectPose(pose,true)
quality:Fire(true)
step(.05);expectPose(pose,false)
assert(remoteCrown.destroyed and not title.destroyed and not selfCrown.destroyed,
 "Low quality missed remote-only crown cleanup")
step(.04);pose=expectPose(pose,true)
quality:Fire(false)
step(.05);expectPose(pose,true)
step(.2)
assert(find("VIPCrown",remoteHead,"Parent") and not title.destroyed and not selfCrown.destroyed,
 "Normal quality did not restore crown while preserving the title and local crown")
script.Destroying:Fire()
assert(not quality.Listener,"Destroy left graphics listener")
print("PASS graphics transitions, VIP crown lifecycle and 24/12 Hz aura, trail and charge poses")
'''
for env in (setup,hall):
    env=env.replace('local function require(key)return',
        'local function require(key)if key=="SustainedAttack" then return {MaxDuration=4} end;return')
    env=env.replace('local Catalog={Get=function()return {id=1}end}',
                    'local Catalog={Get=function(key)return {id=key=="VoiceMastery" and 1 or 0}end}')
    env+='\nlocal workspace={GetServerTimeNow=function()return elapsed end,CurrentCamera={CFrame={Position=Vector3.new(14,0,0)}}}\n'
    run(env+source+mastery_checks)
    quality_env=env.replace('local lowQuality=false', 'local lowQuality=true')
    run(quality_env+source+quality_checks)
if '--negative-controls' in sys.argv:
    for old,new,message in (
        ('frameInterval=low and 1/12 or 1/24','frameInterval=1/24','Wrong graphics cadence for'),
        ('or (lowQuality and player~=localPlayer)','','Low quality missed remote-only crown cleanup'),
        ('if qualityConnection then qualityConnection:Disconnect() end','','Destroy left graphics listener'),
    ):
        assert source.count(old)==1,old
        run(quality_env+source.replace(old,new)+quality_checks,message)
    for old,new,message in (
        ('localPlayer:GetAttribute("VoiceMasteryCosmetic")~=true','false','Free ability, remote owner or raw trial flag granted charge'),
        ('localPlayer:GetAttribute("SustainedActive")~=true','false','An unaccepted attempt triggered charge'),
        ('-size.Z*.48','-size.Z*.28','Mouth plane or clearance changed'),
        ('remaining>0 and remaining<=duration+.25','remaining<=duration+.25','Expired sequence retained charge'),
        ('head.LocalTransparencyModifier>.75','false','First person masked the camera'),
    ):
        assert source.count(old)==1,old
        run(env+source.replace(old,new)+mastery_checks,message)
if '--negative-controls' in sys.argv:
    run(hall+source.replace('local titleViewer=livingRoot','local titleViewer=city and livingRoot')+hall_checks,'Hall spawn VIP and glow')
    run(setup+source.replace('local viewer=titleViewer','local viewer=titleViewer and not Config.InArena(titleViewer.Position) and titleViewer')+checks,'Entering combat stripped owned effects')
for key, object_name in (('HarborBadge', 'HarborBadgePassIcon'), ('SprintRibbon', 'SprintRibbonPassTrail')):
    single_pass = setup.replace('local Catalog={Get=function()return {id=1}end}',
                                f"local Catalog={{Get=function(key) return {{id=key=='{key}' and 1 or 0}} end}}")
    configured_check = f"""
end
viewerSettings['{key}Pass']=true
viewerSettings.Sprinting=true
run.Heartbeat:Fire()
assert(alive('{object_name}'),'An independently configured pass did not start its controller')
print('PASS independently configured {key}')
"""
    run(single_pass + source + configured_check)
if '--negative-controls' in sys.argv:
    for old, new, expected in (
        ('not quiet and phase<1','phase<1','VIP sweep ignored reduced motion'),
        ('Magnitude<=42','Magnitude<=100','Distant observer saw effects'),
        ('Magnitude>55','Magnitude>100','Distant observer saw effects'),
        ('Players:GetPlayers()', '{localPlayer}', 'Nearby observer missed owner effects'),
        ('localPlayer:GetAttribute("HarborBadgePass")==true', 'true', 'Other player ownership created personal cosmetics'),
        ('localPlayer:GetAttribute("SprintRibbonPass")==true', 'true', 'Sprint Ribbon remained after entitlement cleared'),
        ('localPlayer:GetAttribute("Sprinting")==true', 'true', 'Owned ribbon emitted without a sprint'),
        ('viewer and not reduced()', 'viewer', 'Reduced motion did not clean up only the ribbon'),
        ('updateGlow(nil);updatePersonalExtras(nil)', 'updateGlow(nil)', 'Destroy left personal cosmetics'),
    ):
        assert source.count(old) == 1
        run(setup + source.replace(old, new) + checks, expected)

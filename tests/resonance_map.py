"""Execute the guarded Hall map renderer with GUI doubles."""
from pathlib import Path
import subprocess
import sys
import tempfile

root=Path(__file__).resolve().parents[1]
arena=root/'prototypes/resonance-arena'
layout=(arena/'Layout.luau').read_text()
source=(arena/'Map.luau').read_text()
world_source=(arena/'CombatWorld.luau').read_text()
setup=r'''
local function equal(a,b)return math.abs(a-b)<.00001 end
local count=0
local function check(ok,reason)assert(ok,reason);count+=1 end
local Color3={fromRGB=function(r,g,b)return {r=r,g=g,b=b}end}
local UDim={new=function(...)return {...}end}
local Vector2={new=function(...)return {...}end}
local UDim2={fromScale=function(x,y)return {x=x,y=y}end,fromOffset=function(x,y)return {x=x,y=y}end}
local Enum={Font={GothamBold=true},AspectType={FitWithinMaxSize=true}}
local all={}
local Instance={new=function(kind)local node={kind=kind};table.insert(all,node);return node end}
-- Access through WaitForChild can discover modules that have not replicated yet.
local function delayed(children)
 return setmetatable({WaitForChild=function(_,name)return assert(children[name],name) end},
  {__index=function(_,name) error(name.." read before replication") end})
end
local game={GetService=function()return delayed({Shared=delayed({Config="Config"})}) end}
local script={Parent=delayed({CityMapBase="Base"})}
local layout=(function()
'''
bridge=r'''
end)()
local function require(name)
 if name=="Config" then return {ResonanceLayout=layout,ResonanceTravel=travelOnly} end
 assert(name=="Base")
 return {MiniLayout=function()end}
end
local map=(function()
'''
checks=r'''
end)()
local view=map.create({},false)
local projected={}
local speakers,records={},{}
for _,node in ipairs(all)do
 if node.Name then
  projected[node.Name]=node
  if node.Name=="SpeakerCover" then table.insert(speakers,node) end
  if node.Name=="BayRecord" then table.insert(records,node) end
 end
end
check(#speakers==#layout.Speakers and #speakers==66 and projected.MixingDesk,"Missing speaker or desk footprint")
check(#records==9 and #layout.Bays==9 and projected.RallyPoint,"Missing record or rally landmark")
-- Compare the wall footprint with the previous 550 x 660 Hall. The
-- four-stud clearance target is checked separately by StudioHallFootprint.
local bounds=layout.Combat
local ratio=(bounds.maxX-bounds.minX)*(bounds.maxZ-bounds.minZ)/(546*656)
-- Walls alone exclude neither the fixed-width cabinets nor avatar padding.
check(equal(ratio,456*558/(546*656)),"Hall falls outside playable footprint target")
check(bounds.maxX==layout.Hall.width/2-2 and bounds.minX==-bounds.maxX
 and bounds.maxZ==layout.Hall.depth/2-2 and bounds.minZ==-bounds.maxZ,"Combat bounds left the walls")
local function pin(node,location)
 local floor=projected.HallFloor
 check(equal(node.Position.x+node.Size.x/2,floor.Position.x+floor.Size.x*(.5+location.x/layout.Hall.width))
  and equal(node.Position.y+node.Size.y/2,floor.Position.y+floor.Size.y*(.5+location.z/layout.Hall.depth)),
  "Incorrect landmark coordinates")
end
pin(projected.RallyPoint,layout.Rally)
local counts={duel=0,stage=0,cabinet=0}
for i,s in ipairs(layout.Speakers) do
 pin(speakers[i],s)
 local kind=s.role or "cabinet"
 counts[kind]+=1
 check(kind=="cabinet" and ((s.width==16 and s.height==12 and s.depth==7)
  or (s.width==13 and s.height==10 and s.depth==5))
  or kind=="duel" and s.width==12 and s.height==9 and s.depth==4
  or kind=="stage" and s.width==16 and s.height==10 and s.depth==6,"Resized speaker")
 -- Leave the center and perimeter lanes, turn and crossings walkable.
 local x,z=math.abs(s.x),math.abs(s.z)
 check(x-s.width/2>=20 and x+s.width/2<=layout.Hall.width/2-32
  and (s.role=="stage" and s.z<0 and z+s.depth/2<=layout.Combat.maxZ-2 or z+s.depth/2<=layout.HallEntry.z-2)
  and math.abs(z-layout.CrossingZ)>=s.depth/2+2,"Cover blocks a marked route")
end
check(counts.duel==16 and counts.stage==4 and counts.cabinet==46,"Wrong cover mix")
for i,bay in ipairs(layout.Bays) do
 pin(records[i],bay)
 for j=1,i-1 do
  local other=layout.Bays[j]
  check((bay.x-other.x)^2+(bay.z-other.z)^2>(layout.OuterGroove*2+2)^2,"Record inlays overlap")
 end
 local coverCount=0
 for _,speaker in ipairs(layout.Speakers) do
  if math.abs(speaker.x-bay.x)<85 and math.abs(speaker.z-bay.z)<85 then coverCount+=1 end
  check(layout.Contains(layout.Hall,{X=speaker.x,Z=speaker.z})
   and not layout.IsSafeApron({X=speaker.x,Z=speaker.z}),"Cover sits outside playable combat")
 end
 check(coverCount>=4,"A combat bay lost its nearby cover")
end
check(not projected.TimberPier and not projected.Beach and projected.HallLabel.Text=="HALL","Legacy city map leaked")
local hall,practice=projected.HallFloor,projected.TrainingLanding
local portal,apron=projected.TrainingPortal,projected.SafeApron
local pin=assert(projected.TrainingPortalPin)
check(pin.Size.x>=6 and equal(pin.Position.x,portal.Position.x+portal.Size.x/2)
 and equal(pin.Position.y,portal.Position.y+portal.Size.y/2),"Portal pin did not retain a readable true position")
check(equal(hall.Size.x*map.aspectRatio/hall.Size.y,layout.Hall.width/layout.Hall.depth),
 "The Hall map distorts authored travel distances")
if travelOnly then
 check(not practice and not projected.ReturnPortal and not projected.TrainingLabel,
  "Travel Hall map still advertises the absent practice deck")
else
 check(hall.Position.x+hall.Size.x<practice.Position.x,"Map visually connects the two floors")
end
check(portal.Position.x>=apron.Position.x and portal.Position.x+portal.Size.x<=apron.Position.x+apron.Size.x
 and portal.Position.y>=apron.Position.y and portal.Position.y+portal.Size.y<=apron.Position.y+apron.Size.y,"Portal outside protected map area")
local edge,start=layout.Apron.halfWidth,layout.Apron.startZ
check(layout.IsSafeApron({Z=start,X=edge}) and not layout.IsSafeApron({Z=start-.01,X=edge})
 and not layout.IsSafeApron({Z=start,X=edge+.01})
 and not layout.IsSafeApron({Z=layout.Combat.maxZ+.01,X=0}),"Safe boundaries drifted")
local dimensions=layout.ApronFootprint()
check(dimensions.width==2*layout.Apron.halfWidth and dimensions.z-dimensions.depth/2==layout.Apron.startZ
 and dimensions.z+dimensions.depth/2==layout.Combat.maxZ,"Apron footprint drifted from the PvP boundary")
check(layout.IsSafeApron({X=layout.HallEntry.x,Z=layout.HallEntry.z}) and
 math.abs(layout.HallPortal.z-3-layout.HallEntry.z)<10,"Hall arrival cannot reach the local portal")
local avatar={Parent=true,Position={X=layout.HallPortal.x,Z=layout.HallPortal.z},CFrame={LookVector={X=0,Z=-1}}}
map.update(view,avatar)
check(view.dot.Visible and equal(view.dot.Position.x,portal.Position.x+portal.Size.x/2) and
 equal(view.dot.Position.y,portal.Position.y+portal.Size.y/2),"Player did not project onto Hall portal")
avatar.Position.Z=layout.PracticePortal.z
map.update(view,avatar)
local back=projected.ReturnPortal
if travelOnly then
 check(not view.dot.Visible,"Travel Hall map marked an absent training floor")
else
 check(view.dot.Visible and equal(view.dot.Position.x,back.Position.x+back.Size.x/2) and
  equal(view.dot.Position.y,back.Position.y+back.Size.y/2),"Player did not project onto return portal")
end
avatar.Position.Z=(layout.Hall.depth/2+layout.Practice.z-layout.Practice.depth/2)/2
map.update(view,avatar)
check(not view.dot.Visible,"A player in the gap was drawn inside a floor")
map.MiniUpdate(view,avatar,1,false)
check(not view.dot.Visible and not view.nextUpdate,"Hidden map retained a player marker")
print("PASS "..count.." Hall map geometry, portal and player projection assertions")
'''
recovery_setup=r'''
local world=(function()
 local Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z} end}
 local CFrame={lookAt=function(position,target)return {Position=position,Target=target} end}
 local studio={IsStudio=function()return true end}
 local gate={}
 local script={Parent={FindFirstChild=function()return travelOnly and gate or nil end}}
 local storage={Shared={ResonanceLayout={}}}
 local game={PlaceId=0,GameId=0,GetService=function(_,name)
  if name=="RunService" then return studio end
  assert(name=="ReplicatedStorage");return storage
 end}
 local function require(module)
  if module==gate then return {} end
  assert(module==storage.Shared.ResonanceLayout);return layout
 end
'''
recovery_checks=r'''
end)()
check(layout.Practice.railHeight>=12,'Practice rail is lower than the native-validated height')
local fromHall=world.FallRescue({X=0,Z=layout.HallEntry.z})
check(fromHall==nil,'Hall fall redirected to practice')
check(world.SafeSpawnLabel==(travelOnly and 'the overworld portal' or 'the training landing portal'),
 'Hall return notice does not name the signed portal')
check(world.TestArenaSpawn~=nil,'Missing Hall Arena destination')
local rally=world.TestArenaSpawn.Position
check(rally.X==0 and rally.Z==layout.HallEntry.z-33 and rally.Y>=3 and rally.Y<=5,'Hall Arena did not land at the Pulse Rally')
check(layout.Contains(layout.Hall,rally) and not layout.IsSafeApron(rally)
 and rally.Y>=layout.Combat.minY and rally.Y<=layout.Combat.maxY,'Hall Arena landed outside playable combat')
check(math.abs(rally.X-layout.Desk.x)>layout.Desk.width/2+3
 or math.abs(rally.Z-layout.Desk.z)>layout.Desk.depth/2+3,'Hall Arena landed in the mixing desk')
for _,speaker in ipairs(layout.Speakers) do
 check(math.abs(rally.X-speaker.x)>speaker.width/2+3
  or math.abs(rally.Z-speaker.z)>speaker.depth/2+3,'Hall Arena landed in a speaker')
end
check(world.TestArenaSpawn.Target.Z<rally.Z,'Hall Arena arrival did not face into the combat floor')
local fromPractice,text=world.FallRescue({X=42,Z=layout.Practice.z})
if travelOnly then
 check(fromPractice==nil and layout.IsSafeApron(world.SafeSpawn.Position),
  "Travel Hall fall routed to the missing practice deck")
else
 check(fromPractice and fromPractice.Position.Z==layout.PracticeEntry.z
  and fromPractice.Target.Z==layout.PracticePortal.z and text:find('training landing',1,true),
  'Practice fall did not recover facing the practice portal')
 local gap=(layout.Hall.z+layout.Hall.depth/2+layout.Practice.z-layout.Practice.depth/2)/2
 check(world.FallRescue({X=0,Z=gap-.1})==nil and world.FallRescue({X=0,Z=gap+.1})~=nil,'Fall midgap split drifted')
end
print('PASS Hall and practice fall routing and rail height checks')
'''
def run(metadata, expected=None, world=world_source, map_source=source, travel=False):
    with tempfile.NamedTemporaryFile(mode='w',encoding='utf-8',suffix='.luau',dir=root/'tests',prefix='tmp_hall_',delete=False) as file:
        file.write(f"local travelOnly={str(travel).lower()}\n"+setup+metadata+bridge+map_source+checks+recovery_setup+world+recovery_checks)
        path=Path(file.name)
    try:
        result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True)
    finally:
        path.unlink()
    if expected:
        assert result.returncode and expected in result.stderr, result.stderr
        print('PASS control:',expected)
    else:
        assert result.returncode==0,result.stderr
        print(result.stdout.strip())

run(layout)
run(layout,travel=True)
if '--negative-controls' in sys.argv:
    run(layout,'Hall return notice does not name the signed portal',
        world_source.replace('World.SafeSpawnLabel=hasPractice and "the training landing portal" or "the overworld portal"',''),travel=True)
    run(layout,'Travel Hall fall routed to the missing practice deck',
        world_source.replace('if hasPractice and position.Z>=gapMiddle','if position.Z>=gapMiddle'),travel=True)
    old='if not travel then frame(map,"TrainingLanding",practice.x,practice.y,practice.w,practice.h,slate) end'
    assert source.count(old)==1
    run(layout,'Travel Hall map still advertises the absent practice deck',
        map_source=source.replace(old,old.removeprefix('if not travel then ').removesuffix(' end')),travel=True)
    for old,new,expected in [
        ('local startZ,endZ=Layout.Apron.startZ,','local startZ,endZ=Layout.Apron.startZ+1,','Apron footprint drifted from the PvP boundary'),
        ('HallEntry={x=0,z=halfDepth-27}','HallEntry={x=0,z=halfDepth-29}','Hall arrival cannot reach the local portal'),
        ('width=460,depth=562','width=550,depth=660','Hall falls outside playable footprint target'),
        ('CrossingZ=68','CrossingZ=94','Cover blocks a marked route'),
        ('16,12,7','15,12,7','Resized speaker'),
        ('OuterGroove=54','OuterGroove=67','Record inlays overlap'),
        ('railHeight=12','railHeight=9','Practice rail is lower than the native-validated height'),
    ]:
        assert layout.count(old)==1
        run(layout.replace(old,new),expected)
    run(layout,'Practice fall did not recover facing the practice portal',world_source.replace('position.Z>=gapMiddle','position.Z>Layout.Practice.z'))
    for name in ('Shared', 'Config', 'CityMapBase'):
        wait=':WaitForChild("'+name+'")'
        assert source.count(wait)==1
        run(layout,name+' read before replication',map_source=source.replace(wait,'.'+name))

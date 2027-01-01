"""Check staged city PvP and the server target rule using the actual patched Luau."""
import ast
import re
from pathlib import Path
from shutil import copytree
from tempfile import TemporaryDirectory
import subprocess

from build import prepare_overworld

HERE = Path(__file__).resolve().parent
SRC = HERE.parents[1] / "src"


def run():
    with TemporaryDirectory() as temp:
        work = Path(temp)
        staged = work / "src"
        copytree(SRC, staged)
        prepare_overworld(work, local_review=True)
        shared = staged / "ReplicatedStorage/Shared"
        server = staged / "ServerScriptService"
        client = staged / "StarterPlayer/StarterPlayerScripts"
        map_ui = (client / "CityMap.luau").read_text()
        for source in (shared / "CompactLayout.luau", shared / "Config.luau", client / "CityMap.luau",
                       client / "Client.client.luau", server / "Arena.luau", server / "CompactCity.luau",
                       server / "Market.luau"):
            subprocess.run(["luau-compile", str(source)], stdout=subprocess.DEVNULL, check=True)
        config = (shared / "Config.luau").read_text()
        dialogue = (server / "Bootstrap.server.luau").read_text(encoding="utf-8")
        assert "PvP is active in Meridian Bowl and on marked lower Garden terraces." in dialogue
        assert "PvP is active in the stadium arena" not in dialogue
        predicate = next(line for line in config.splitlines() if line.startswith("function Config.HasGardenPvp()"))
        predicate += "\n" + config[config.index("function Config.InGardenPvp(p)"):config.index("return Config\n")]
        layout = (shared / "CompactLayout.luau").read_text()
        world = (server / "World.luau").read_text(encoding="utf-8")
        apprentice = world[world.index("local tideTier="):world.index("tideBot.trainingSurfaceY=.12")]
        expedition = (server / "Expedition.luau").read_text(encoding="utf-8")
        deck = re.search(r'"Tide-school sparring deck",Vector3\.new\(([^)]+)\),CFrame\.new\(([^)]+)\)', expedition)
        assert deck, "Missing Tide-school collision deck"
        art = (server / "Map10FinishGeometry.luau").read_text()
        assert 'require(script.Parent.Market)(stage)' in dialogue and "NorthCafe" not in art, "Staged market trim is missing or duplicated"
        city = (server / "CompactCity.luau").read_text()
        jobs = city[city.index("local function station("):city.index(" return {walk=walk,activities=activities")]
        rules = (server / "CombatRules.luau").read_text().split("local Rules={}", 1)[1]
        harness = """local Vector3={new=vector.create};local Color3={fromRGB=vector.create}
local CompactLayout=(function()
""" + layout + """
end)()
local Config={CompactCity=true,ZoneMin=CompactLayout.ZoneMin,ZoneMax=CompactLayout.ZoneMax}
do
 Config.CityLayout=CompactLayout
 local TrainingRules={Tiers={{id='rookie'}}}
 local parent,World={}, {Bots={}}
 local size=Vector3.new(""" + deck[1] + """)
 local center=Vector3.new(""" + deck[2] + """)
 local function makeBot(_,_,x,z,role,_,tier)
    assert(role=='Fighter' and tier.id=='rookie' and x==tier.x and z==tier.z)
    assert(x==center.X and z==center.Z-5.5 and math.abs(center.Y+size.Y/2-tier.y)<.15,
        'apprentice missing the sparring deck')
    return {}
 end
""" + apprentice + """
 assert(tideBot,'apprentice not spawned')
end
""" + predicate + """
local Rules=(function() local Rules={}
""" + rules.replace("(targetPosition-attackerPosition).Magnitude", "vector.magnitude(targetPosition-attackerPosition)") + """
end)()
local center=CompactLayout.MasterArenaCenter
assert(center.X==-92 and center.Z==20)
local specs={}
for _,p in CompactLayout.PartSpecs do specs[p.id]=p end
-- The pitch shares a sideline with the timed sprint. Check the finishing
-- geometry too, since the solid seats are absent from CompactLayout.
do
 local finish=(function()
""" + art + """
 end)()
 local start,last
 for _,mark in CompactLayout.QuestMarkers do
  if mark.id=='BoardwalkStart' then start=mark.position end
  if mark.id=='PierFinish' then last=mark.position end
 end
 assert(start.Z==last.Z and last.X>start.X)
 -- Use the actual staged worker stations. Districts.anthemColosseum extends
 -- each tier down to ground, including the rotated bank beside the dash.
 local Layout,V,g=CompactLayout,vector.create,CompactLayout.Soccer.practiceGoal
""" + jobs + """
 local runner
 for _,job in jobs do
  if job.quests and table.find(job.quests,'sprint') then runner=job.stations[1] end
 end
 assert(runner and runner.lookAt.X==start.X and runner.lookAt.Z==start.Z,'runner must face the dash')
 local work=runner.position
 local road=specs.CoastalWalk
 local bank=assert(specs.ArenaTier41)
 assert(bank.collidable and bank.position.Y+bank.size.Y/2>work.Y)
 local delta=work-bank.position
 local angle=math.rad(bank.rotation.Y)
 local dx=math.abs(delta.X*math.cos(angle)-delta.Z*math.sin(angle))-bank.size.X/2
 local dz=math.abs(delta.X*math.sin(angle)+delta.Z*math.cos(angle))-bank.size.Z/2
 -- Project a four-stud square in world space onto the gallery axes.
 local radius=2*(math.abs(math.cos(angle))+math.abs(math.sin(angle)))
 assert(math.max(dx,dz)>radius,'Boardwalk runner overlaps ArenaTier41')
 assert(work.Y==3 and math.abs(work.X-road.position.X)+2<=road.size.X/2
  and math.abs(work.Z-road.position.Z)+2<=road.size.Z/2
  and start.Z-work.Z>=10 and vector.magnitude(work-start)<20,'runner must stand beside the start, clear of the race lane')
 print('PASS Boardwalk runner has a clear 4x4 station beside the dash')
 local checked=0
 for _,row in finish do
  local id,pos,size=row[1],row[2],row[3]
  if row[8] and (id:match('^CoastBench') or id:match('^CoastPlanter')) then
   local radius=row[7]=='Cylinder' and size.Z/2 or math.sqrt(size.X^2+size.Z^2)/2
   assert(pos.X+radius<start.X or pos.X-radius>last.X or math.abs(pos.Z-start.Z)>8+size.Z/2,
    'boardwalk race obstructed: '..id)
   local boss=CompactLayout.BossHomes.leviathan
   assert((pos.X-boss.x)^2+(pos.Z-boss.z)^2>(38+radius)^2,'seating in Captain arena: '..id)
   checked+=1
  end
 end
 assert(checked==30,'missing solid furniture')
 print('PASS all 30 pitch seats, feet and planters clear the dash and Captain ring')
end
-- The visible paths are thin, noncolliding strips. An unsupported corner of
-- CoastalWalk used to look walkable from shore until the avatar fell through.
do
 local shelves={}
 local function overlap(a,b)
  local lo=vector.max(a.position-a.size/2,b.position-b.size/2)
  local hi=vector.min(a.position+a.size/2,b.position+b.size/2)
  return math.max(0,hi.X-lo.X)*math.max(0,hi.Z-lo.Z)
 end
 for id,p in specs do
  if id:match('^IslandCore') then
   assert(p.collidable and p.position.Y+p.size.Y/2==0 and p.rotation==vector.zero, id)
   for _,other in shelves do assert(overlap(p,other)==0,'overlapping foundations: '..id..'/'..other.id) end
   table.insert(shelves,p)
  end
 end
 local checked=0
 for id,p in specs do
  if id:match('Plateau') or id:match('^CentralGardenTerrace') or id=='CoastalWalk' or id=='PierLanding'
    or id=='FootballLawn' or id=='BeachVolleySand' or id:match('^SportsApproach') then
   local covered=0
   for _,shelf in shelves do covered+=overlap(p,shelf) end
   assert(p.rotation==vector.zero and covered==p.size.X*p.size.Z, 'unsupported footprint: '..id)
   checked+=1
  end
 end
 -- The route to the coast can route across a shelf lip. Require the
 -- walkable corner to remain flush from the west aisle to the boardwalk.
 local bend={position=vector.create(-338,0,288.5),size=vector.create(44,0,21)}
 local support=0
 for _,shelf in shelves do support+=overlap(bend,shelf) end
 assert(support==44*21,'arena exit drops onto cliff facets')
 local lawn=specs.FootballLawn
 for _,id in {'SportsApproach','SportsApproachNorth'} do
  local pad=assert(specs[id],id)
  assert(overlap(pad,lawn)==0,'paving crosses the football lawn')
  local side=id=='SportsApproach' and 1 or -1
  local neighbor=if side==1 then specs.CoastalWalk else specs.VolcanoPlateau0
  assert(not pad.collidable and pad.size.X==30 and pad.position.X==lawn.position.X
   and pad.position.Z-side*pad.size.Z/2==lawn.position.Z+side*lawn.size.Z/2
   and pad.position.Z+side*pad.size.Z/2==neighbor.position.Z-side*neighbor.size.Z/2,
   'pitch paving leaves a gap at '..id)
 end
 assert(checked>=19 and specs.CoastalWalk and specs.PierLanding and specs.AcademyPlateau0)
 local deck=specs.AcademyGarden
 local west=specs.AcademyPlateau0.position.X+specs.AcademyPlateau0.size.X/2
 local east=specs.AcademyPlateau1.position.X-specs.AcademyPlateau1.size.X/2
 local descent
 for _,r in ipairs(CompactLayout.MapRoads) do
  if r.name=="Garden descent" then assert(not descent,"Duplicate descent");descent=r end
 end
 assert(descent and descent.width==deck.size.X and descent.x==deck.position.X
  and descent.x-descent.width/2==west and descent.x+descent.width/2==east
  and descent.z-descent.depth/2==-170 and descent.z+descent.depth/2==-70,
  "Garden descent minimap must match both ramp walls and landings")
 local road,landing=specs.CoastalWalk,specs.PierLanding
 assert(road.position.X-road.size.X/2==landing.position.X+landing.size.X/2
   and landing.position.Z-landing.size.Z/2>=266 and road.position.X-road.size.X/2>=-262,
   'promenade crosses the stadium seats')
 assert(specs.StallCanopy3.position.X+specs.StallCanopy3.size.X/2<specs.GardenWest.position.X-specs.GardenWest.size.X/2,
   'fruit stand covers west garden walk')
 -- The market keeps its old map and quest anchors. Measure the real colliders,
 -- including the two supports, instead of inferring height from decorative trim.
 for i,site in ipairs({{-182,150,0},{-122,150,0},{-62,150,0},{-215,-20,1}}) do
  local prefix=tostring(i-1)
  local counter,canopy=specs["StallCounter"..prefix],specs["StallCanopy"..prefix]
  local ground=specs["CentralGardenTerrace"..site[3]]
  local base=ground.position.Y+ground.size.Y/2
  local center=counter.position
  assert(counter.collidable and center.X==site[1] and center.Z==site[2]
   and math.abs(center.Y-counter.size.Y/2-base)<.001
   and counter.size.Y>=2.5 and counter.size.Y<=3 and counter.size.X<=12 and counter.size.Z<=5,
   "Counter is not at avatar service height: "..prefix)
  assert(canopy.collidable and canopy.position.X==center.X and canopy.position.Z==center.Z
   and math.abs(center.X-ground.position.X)+canopy.size.X/2<ground.size.X/2
   and math.abs(center.Z-ground.position.Z)+4.5<ground.size.Z/2
   and canopy.size.X<=14 and canopy.position.Y-base<9 and canopy.position.Y-base>7,
   "Canopy is oversized or misplaced: "..prefix)
  for _,side in {-1,1} do
   local post=specs["StallPost"..prefix..tostring(side*12)]
   assert(post.collidable and post.position.Z==center.Z
    and math.abs((post.position.X-center.X)*side-(counter.size.X+post.size.X)/2)<.001
    and math.abs(post.position.Y-post.size.Y/2-base)<.001
    and math.abs(post.position.Y+post.size.Y/2-(canopy.position.Y-canopy.size.Y/2))<.001,
    "Unsupported market awning: "..prefix)
  end
 end
 assert(CompactLayout.CafePickup==vector.create(-122,18,116),"The coffee pickup moved")
 print("PASS four player-scale market stalls, eight supports and unchanged pickup")
 print('PASS dry foundations for '..checked..' staged terraces, paths and sports surfaces')
end
local function at(id,x,z)
 local part=specs[id];assert(part and math.abs(part.position.X-x)<.01 and math.abs(part.position.Z-z)<.01,id)
end
at('FountainBasin',-300,-300)
at('ArenaFloor',-330,120)
at('FootballLawn',CompactLayout.Soccer.center.X,CompactLayout.Soccer.center.Z)
at('BeachVolleySand',CompactLayout.Volley.center.X,CompactLayout.Volley.center.Z)
at('DockMain',CompactLayout.DeliveryStops[2].position.X,363)
at('DockCross',-68,CompactLayout.DeliveryStops[3].position.Z)
assert(CompactLayout.Volley.center.X==(CompactLayout.Volley.netMinX+CompactLayout.Volley.netMaxX)/2)
assert(CompactLayout.Volley.netZ==CompactLayout.Volley.center.Z)
assert(CompactLayout.CafePickup.X==specs.StallCounter1.position.X)
for _,mark in CompactLayout.MapLandmarks do
 assert(mark.x>=CompactLayout.BoundsMin.X and mark.x<=CompactLayout.BoundsMax.X and mark.z>=CompactLayout.BoundsMin.Z and mark.z<=CompactLayout.BoundsMax.Z)
end
for _,home in CompactLayout.BossHomes do
 assert(not Config.InArena(vector.create(home.x,home.y+3,home.z)), 'relocated boss inside PvP')
end
local inside=CompactLayout.Teleports.Arena
local v=vector.create
assert(Config.InArena(vector.create(-210,19,-95)), 'legacy northwest Garden grass lost PvP')
for _,p in ipairs({v(-168,19,60),v(-220,19,160),v(17,19,155),v(-25,19,75)}) do
 assert(Config.InGardenPvp(p) and Config.InArena(p), 'legacy terrace lost PvP')
end
local area=0
for _,r in ipairs(CompactLayout.GardenPvpRects) do area+=(r.maxX-r.minX)*(r.maxZ-r.minZ) end
assert(Config.InArena(v(-168,16,60)) and Config.InArena(v(-168,30,60)))
assert(not Config.InArena(v(-168,15.99,60)) and not Config.InArena(v(-168,30.01,60)), 'terrace height band')
assert(Config.InArena(inside) and not Config.InArena(CompactLayout.Spawn))
assert(not Config.InArena(CompactLayout.MasterArenaCoach) and CompactLayout.MasterArenaCoach.Z<center.Z)
assert(vector.magnitude(CompactLayout.MasterArenaCoach-center)<75)
for _,p in ipairs({v(0,19,-60),v(-185,19,-74),v(16,19,-46),v(-62,19,-45.75),v(-92,19,-40.5),v(-105,19,-48)}) do
 assert(not Config.InArena(p), 'north walk or coach approach exposed to PvP')
end
for _,p in ipairs({v(-65,19,-75),v(-92,19,-38.8),v(-97.2,19,-42),v(-86.8,19,-42),v(-60.4,19,-45.75)}) do
 assert(Config.InArena(p) and not Config.InMeridianBowl(p), 'north walk cut consumed neighboring grass')
end
assert(math.abs(area-60593.88)<.02, string.format('compacted footprint has unexpected area: %.2f',area))
for _,p in ipairs({CompactLayout.CafePickup,v(-100,19,95),v(19,19,125),v(4,19,40),v(-90,19,-100),v(-239,10,110),v(-9,10,185)}) do
 assert(not Config.InArena(p), 'cafe crosswalk or connector exposed to PvP')
end
assert(CompactLayout.MapLandmarks[3].x==center.X and CompactLayout.MapLandmarks[3].z==center.Z)
for _,a in ipairs({0,45,90,135,180,225,270,315}) do
 local ray=vector.create(math.cos(math.rad(a)),0,math.sin(math.rad(a)))
 local up=v(0,75,0)
 assert(Config.InArena(inside+ray*57.9+up) and not Config.InArena(inside+ray*58.1+up), 'upper Bowl radial boundary')
 assert(Config.InArena(inside+ray*57.9) and Config.InArena(inside+ray*58.1), 'interior rim separates fighting terraces')
 assert(not Config.InArena(v(-330,4,120)+ray*38), 'Aurelia encounter perimeter exposed to PvP')
end
assert(not Config.InArena(v(-34,95,78)), 'upper box corner must be safe')
assert(Config.InArena(v(-92,15,20)) and Config.InArena(v(-92,96,20)), 'Bowl height band narrowed')
assert(not Config.InArena(v(-92,14,20)) and not Config.InArena(v(-92,97,20)), 'Bowl height band expanded')
assert(not Config.InArena(v(-330,4,120)), 'Aurelia encounter center exposed to PvP')
for _,pos in ipairs(CompactLayout.QuestMarkers) do assert(not Config.InArena(pos.position)) end
local target=inside+v(12,0,0)
assert(Rules.CanTarget(inside,target,1,2,20))
assert(not Rules.CanTarget(inside,target,3,2,20) and not Rules.CanTarget(inside,target,1,2,10))
local garden=v(-210,19,-95)
assert(Rules.CanTarget(garden,garden+v(5,0,0),1,2,20))
for _,p in ipairs({CompactLayout.Spawn,CompactLayout.CafePickup,CompactLayout.MasterArenaCoach,v(-92,19,-40.5),v(-330,4,120)}) do
 assert(not Rules.CanTarget(p,garden,1,2,1000) and not Rules.CanTarget(garden,p,1,2,1000), 'safe area target denial')
end
print(string.format('PASS %.2f square studs of staged Garden PvP, Meridian rim and airspace, safe approaches, quest markers and target denial',area))
"""
        # Reuse the existing GUI doubles without launching its legacy Garden suite.
        reference = ast.parse((SRC.parent / "tests/garden_pvp_map.py").read_text(encoding="utf-8"))
        constants = {node.targets[0].id: node.value.value for node in reference.body
                     if isinstance(node, ast.Assign) and isinstance(node.targets[0], ast.Name)
                     and isinstance(node.value, ast.Constant) and isinstance(node.value.value, str)}
        ui_pre = constants["PRE"].split("local Vector2=", 1)[1].split("local Layout=(function()", 1)[0]
        ui_bridge = constants["BRIDGE2"].splitlines()
        harness += "\nlocal Vector2=" + ui_pre + "\nlocal Layout=CompactLayout\nConfig.CompactCity=true\nConfig.MapMin=Layout.BoundsMin\nConfig.MapMax=Layout.BoundsMax\n"
        harness += "\n".join(line for line in ui_bridge if "local TrainingRules=require" not in line)
        harness += "\n" + map_ui + """
end)()
local function near(x,y) return math.abs(x-y)<1e-5 end
local function find(parent,name)
 for _,obj in ipairs(objects) do if obj.Parent==parent and obj.Name==name then return obj end end
end
for _,small in ipairs({false,true}) do
 local view=CityMap.create({},small)
 local rim=find(view.map,"MeridianBowl")
 local corner,stroke
 for _,obj in ipairs(objects) do if obj.Parent==rim and obj.ClassName=="UICorner" then corner=obj end end
 for _,obj in ipairs(objects) do if obj.Parent==rim and obj.ClassName=="UIStroke" then stroke=obj end end
 assert(rim and corner and corner.CornerRadius.Scale==.5)
 assert(rim.BackgroundTransparency==1 and stroke and stroke.Color[2]>180, 'interior rim painted as combat boundary')
 local spanX=Config.MapMax.X-Config.MapMin.X
 local spanZ=Config.MapMax.Z-Config.MapMin.Z
 assert(near(rim.Size.X.Scale*spanX,2*Layout.MasterArenaRadius))
 assert(near(rim.Size.Y.Scale*spanZ,2*Layout.MasterArenaRadius))
 local pin=CityMap.Project(center.X,center.Z)
 assert(near(rim.Position.X.Scale+rim.Size.X.Scale/2,pin.X.Scale))
 assert(near(rim.Position.Y.Scale+rim.Size.Y.Scale/2,pin.Y.Scale))
 assert(near(rim.Size.X.Scale*CityMap.aspectRatio,rim.Size.Y.Scale))
 assert(CityMap.activityHelp:find("north promenade are safe",1,true))
 assert(find(view.map,"GardenNorth"), 'safe north paving missing from map')
  for _,id in {'SportsApproach','SportsApproachNorth','CoastalWalk','PierLanding'} do
  local pad=specs[id]
   local f=assert(find(view.map,id),'missing coastal paving')
  local from=pad.position-pad.size/2
  local pin=CityMap.Project(from.X,from.Z)
  assert(near(f.Position.X.Scale,pin.X.Scale) and near(f.Position.Y.Scale,pin.Y.Scale)
   and near(f.Size.X.Scale,pad.size.X/spanX) and near(f.Size.Y.Scale,pad.size.Z/spanZ),
    'coastal map diverges at '..id)
 end
 local rects={}
 for i,r in ipairs(Layout.GardenPvpRects) do
  local f=assert(find(view.map,'GardenPvp_'..i),'missing staged PvP fill')
  local a,b=CityMap.Project(r.minX,r.minZ),CityMap.Project(r.maxX,r.maxZ)
  assert(near(f.Position.X.Scale,a.X.Scale) and near(f.Position.Y.Scale,a.Y.Scale))
  assert(near(f.Size.X.Scale,b.X.Scale-a.X.Scale) and near(f.Size.Y.Scale,b.Y.Scale-a.Y.Scale))
  rects[i]=f
 end
 for i,e in ipairs(Layout.GardenPvpEdges) do
  local f=assert(find(view.map,'GardenPvpEdge_'..i),'missing staged PvP edge')
  local a=CityMap.Project(math.min(e.x1,e.x2),math.min(e.z1,e.z2))
  local b=CityMap.Project(math.max(e.x1,e.x2),math.max(e.z1,e.z2))
  assert(near(f.Position.X.Scale,a.X.Scale) and near(f.Position.Y.Scale,a.Y.Scale))
  assert(near(f.Size.X.Scale,b.X.Scale-a.X.Scale) and near(f.Size.Y.Scale,b.Y.Scale-a.Y.Scale))
  local x,z=(e.x1+e.x2)/2,(e.z1+e.z2)/2
  assert(Config.InArena(v(x+e.inX*.1,19,z+e.inZ*.1)) and not Config.InArena(v(x-e.inX*.1,19,z-e.inZ*.1)), 'false interior edge')
 end
 for x=-253.5,193.5,3 do for z=-182.3,211.7,3 do
  local p=CityMap.Project(x,z)
  local painted=false
  for _,f in ipairs(rects) do
   if p.X.Scale>=f.Position.X.Scale and p.X.Scale<=f.Position.X.Scale+f.Size.X.Scale
    and p.Y.Scale>=f.Position.Y.Scale and p.Y.Scale<=f.Position.Y.Scale+f.Size.Y.Scale then painted=true;break end
  end
  assert(painted==Config.InArena(v(x,19,z)), 'projected fill diverges from combat at terrace height')
 end end
end
print("PASS actual full and compact minimaps: projected PvP fills and exterior edges, neutral Bowl rim and safe route (GUI doubles)")
"""
        client_script = (client / "Client.client.luau").read_text()
        hud = client_script.split("function academy.refreshZone()", 1)[1].split("\nend\n", 1)[0]
        harness += """
local zone={FindFirstChild=find}
local shade=Instance.new('UIGradient');shade.Name='AcademyDepth';shade.Parent=zone
local root={}
local character={FindFirstChild=function() return root end,GetAttribute=function() return nil end}
local p={Character=character,GetAttribute=function() return nil end}
local academy={TrainingRules={WarningTimeOpen=function() return false end}}
local gameplayAudio={}
local function playGameplayCue()error("Zone samples must not play trainer sounds")end
local workspace={GetServerTimeNow=function() return 0 end}
function academy.updateStrikeClock(boss) assert(boss==nil, "Unexpected boss in zone-only check") end
function academy.refreshZone()""" + hud + """
end
for _,sample in ipairs({{inside,'ARENA • PvP ON'},{garden,'GARDEN • PvP ON'},
                        {v(-92,19,-40.5),'SAFE • PvP OFF'},{Layout.CafePickup,'SAFE • PvP OFF'}}) do
 root.Position=sample[1];academy.refreshZone()
 assert(gameplayAudio.trainingThreat==false,"Zone sample ducked the game mix")
 assert(zone.Text==sample[2], 'staged HUD label changed at '..tostring(root.Position))
 assert(shade.Enabled and zone.Font==Enum.Font.GothamMedium, 'arena or safe status retained the strike style')
end
print('PASS actual staged zone HUD uses the existing Arena, Garden and safe labels')
"""
        script = work / "check.luau"
        script.write_text(harness, encoding="utf-8")
        subprocess.run(["luau", str(script)], check=True)
        for original, changed, expected in (
            ("local center=counter.position", "counter.size=vector.create(22,8,10);local center=counter.position", "Counter is not at avatar service height"),
            ("local post=specs[\"StallPost\"", "specs.StallPost012.position+=vector.create(0,.2,0);local post=specs[\"StallPost\"", "Unsupported market awning"),
            ("Layout.CafePickup=V(-122,18,116)", "Layout.CafePickup=V(-40,18,116)", "The coffee pickup moved"),
            ("deck.x,0,deck.z-5.5", "162,0,637", "apprentice missing the sparring deck"),
            ("local lawn=specs.FootballLawn", "specs.SportsApproach.size=vector.create(30,.2,132);local lawn=specs.FootballLawn", "paving crosses the football lawn"),
            ('name="SportsApproach",x=144,z=255', 'name="SportsApproach",x=144,z=192', "coastal map diverges at SportsApproach"),
            ('name="PierLanding",x=-273,z=280', 'name="PierLanding",x=-273,z=270', "coastal map diverges at PierLanding"),
            ("station(-258,0,261,-268,276", "station(-268,0,261,-268,276", "Boardwalk runner overlaps ArenaTier41"),
            ("table.insert(shelves,p)", "if id~='IslandCoreBoardwalk' then table.insert(shelves,p) end", "unsupported footprint: CoastalWalk"),
            ("table.insert(shelves,p)", "if id~='IslandCoreArenaExit' then table.insert(shelves,p) end", "arena exit drops onto cliff facets"),
            (" or Config.InGardenPvp(p)", "", "legacy northwest Garden grass lost PvP"),
            (' or part.id=="GardenNorth"', "", "north walk or coach approach exposed to PvP"),
            ("\n CityMap.GardenPvp(map,compact)\n", "\n", "missing staged PvP fill"),
        ):
            assert harness.count(original) == 1
            script.write_text(harness.replace(original, changed), encoding="utf-8")
            result = subprocess.run(["luau", str(script)], capture_output=True, encoding="utf-8")
            assert result.returncode != 0 and expected in result.stderr, result.stdout + result.stderr
            print(f"PASS negative control: {expected}")


if __name__ == "__main__":
    run()

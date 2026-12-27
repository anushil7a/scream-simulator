"""Map10 and staged Meridian quest guidance with mock Instances and server timing."""
from pathlib import Path
import argparse, ast, shutil, subprocess, sys, tempfile
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'staging/master-overworld'))
from build import prepare_overworld
p=argparse.ArgumentParser();p.add_argument('--negative-controls',action='store_true');args=p.parse_args()
def read(name):return (ROOT/name).read_text(encoding='utf-8')
# The Map10 constructor composes rotations for every part. Reuse its existing
# vector/CFrame doubles while keeping the guidance checks independent of rendering.
tree=ast.parse(read('tests/garden_pvp.py'))
setup=next(ast.literal_eval(n.value) for n in tree.body if isinstance(n,ast.Assign)
           and any(isinstance(t,ast.Name) and t.id=='setup' for t in n.targets))
pre="""
-- Meridian computes its bounds using vector addition and subtraction.
local Vector3={new=vector.create,zero=vector.zero}
local StyleKit=require('../src/ReplicatedStorage/Shared/StyleKit');local GearCatalog=require('../src/ReplicatedStorage/Shared/GearCatalog');local Healing=require('../src/ReplicatedStorage/Shared/Healing');local VoiceCombat=require('../src/ReplicatedStorage/Shared/VoiceCombat');local Progression=require('../src/ReplicatedStorage/Shared/Progression')
local Layout=(function()
"""
bridge="""
end)()
local script={Parent={WaitForChild=function(_,name)return name end}}
local game={GetService=function()return {Shared={CompactLayout='CompactLayout'}}end}
local require=function(name)return ({StyleKit=StyleKit,GearCatalog=GearCatalog,Healing=Healing,VoiceCombat=VoiceCombat,Progression=Progression,CompactLayout=Layout})[name]end
local function makeConfig(compact)
"""
citybridge="""
end
local Config=makeConfig(true)
local City=(function()
"""
checks="""
end)()
local built=City.Build({})
check(Layout.MapId=="Map10" and (Layout.MasterArenaCenter~=nil)==staged,"Wrong guidance layout")
local coach=staged and "Arena coach · Meridian Bowl north entrance" or "Arena coach · west arena gate"
local expected={crowd='Eric Sol · west courtyard',sprint='Boardwalk runner · west promenade',dodge=coach,arena=coach}
local start,finish
for _,marker in Layout.QuestMarkers do
 if marker.id=="BoardwalkStart" then start=marker.position end
 if marker.id=="PierFinish" then finish=marker.position end
end
check(start and finish and finish.X-start.X==440 and start.Z==finish.Z,"Race must run east along the promenade")
local function beside(pos,anchor,distance)
 return (pos.X-anchor.X)^2+(pos.Z-anchor.Z)^2<=distance^2
end
for id,text in pairs(expected)do
 check(Config.GetQuest(id).giver==text,'Compact giver label wrong:'..id)
 local found
 for _,job in ipairs(built.jobs)do for _,qid in ipairs(job.quests or {})do if qid==id then found=job end end end
 check(found and text:find(found.name,1,true)==1,'Guidance names absent quest giver:'..id)
 local pos=found.stations[1].position
 local inDistrict
 if id=='crowd' then
  inDistrict=pos==Layout.Ambience.buskerPosition and pos.X<Layout.Spawn.X and beside(pos,Layout.CrowdApproach,13)
 elseif id=='sprint' then
  inDistrict=pos.Y==3 and pos.X<0 and pos.Z<=start.Z-10 and beside(pos,start,20)
   and pos==Vector3.new(staged and -258 or -220,3,staged and 261 or 405)
 elseif staged then
  local center=Layout.MasterArenaCenter
  inDistrict=pos==Layout.MasterArenaCoach+Vector3.new(0,3,0)
   and pos.Z<center.Z-Layout.MasterArenaRadius and beside(pos,center,75)
 else
  inDistrict=pos==Vector3.new(-225,3,140) and beside(pos,Layout.Teleports.Arena,110)
 end
 check(inDistrict and not Config.InArena(pos),'Giver is outside described compact district:'..id)
end
local old=makeConfig(false)
local expectedLegacy={crowd='Busker · west gardens',sprint='Commuter · Plaça del Sol',dodge='Fighter · Rambla Gardens',arena='Fighter · Rambla Gardens'}
for id,text in pairs(expectedLegacy)do check(old.GetQuest(id).giver==text,'Legacy giver fallback changed:'..id)end
check(#Config.Quests==10 and #old.Quests==10,'Quest count changed')
-- Map10 deliberately changes directions and warns about Garden PvP. Keep
-- exact copy checks for these variants and parity for every other objective.
local descriptions={
 sprint="Use Start 25s dash on the west promenade and follow the promenade east to the finish in 25 seconds.",
 beach="Collect 6 washed-up bottles on the beach. Use the interaction prompt beside each bottle. Watch for PvP on the marked lower Garden terraces on the way.",
 dodge="Dodge 3 enemy beams in a PvP zone.",
 arena="Knock out a player whose level is at least yours in a PvP zone.",
 arena_assist="Help knock out an equal- or higher-level player in a PvP zone. Deal at least 10% of their max HP without landing the final hit. Credit expires after 25 seconds without a hit. Repeat opponents may not count.",
}
local legacyDescriptions={
 sprint="Start beside the lifeguard tower and follow the promenade east to the finish in 25 seconds.",
 beach="Collect 6 washed-up bottles on the beach. Use the interaction prompt beside each bottle.",
 dodge="Dodge 3 enemy beams in the central arena.",
 arena="Knock out a player whose level is at least yours in the central arena.",
 arena_assist="Help knock out an equal- or higher-level player in the arena. Deal at least 10% of their max HP without landing the final hit. Credit expires after 25 seconds without a hit. Repeat opponents may not count.",
}
for id,text in pairs(legacyDescriptions)do check(old.GetQuest(id).description==text,'Legacy directions changed:'..id)end
for _,q in ipairs(Config.Quests) do
 local prior=assert(old.GetQuest(q.id))
 for _,field in ipairs({'id','goal','event','xp','coins'}) do
  check(q[field]==prior[field],'Quest identity/reward changed:'..q.id..'.'..field)
 end
 check(q.description==(descriptions[q.id] or prior.description),'Quest objective changed:'..q.id)
end
local now=100;local os={clock=function()return now end};local s={};local p={};local messages={}
local function state(_,message)table.insert(messages,message)end
local function startRace()
__RACE__
end
startRace()
check(s.raceStart==100 and s.questDeadline==125,'Race timing changed')
check(messages[1]=='Go! Follow the promenade east to the finish · 25s','Race start has stale destination')
now=102;startRace()
check(s.raceStart==100 and s.questDeadline==125,'Repeat start extended race')
check(#messages==2 and messages[2]=='Your race is already running. Follow the boardwalk to the finish.','Repeat race response changed')
print('PASS '..checks..' compact navigation-copy assertions; mocked modules/snippet only')
"""
def run(body,error=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=ROOT/'tests',encoding='utf-8',delete=False)as f:f.write(body);path=Path(f.name)
 try:r=subprocess.run(['luau',str(path)],text=True,capture_output=True)
 finally:path.unlink()
 out=r.stdout+r.stderr
 if error:assert r.returncode and error in out,out;print('PASS negative control:',error)
 else:assert r.returncode==0,out;print(out.strip())
def exercise(root, staged):
    shared = root/'src/ReplicatedStorage/Shared'
    server = root/'src/ServerScriptService'
    layout = read(shared/'CompactLayout.luau')
    city = read(server/'CompactCity.luau')
    config = read(shared/'Config.luau').replace('Config.CompactCity=true','Config.CompactCity=compact')
    bootstrap = read(server/'Bootstrap.server.luau')
    start = bootstrap.index('  elseif kind=="RaceStart" and s.activeQuest=="sprint" then')
    race = bootstrap[bootstrap.index('\n',start)+1:bootstrap.index('  elseif kind=="RaceFinish"',start)]
    def fixture(config=config, city=city, race=race):
        return (setup+'\nlocal staged='+str(staged).lower()+pre+layout+bridge+config+citybridge+city
                +checks.replace('__RACE__',race))
    print('Staged Meridian' if staged else 'Map10')
    run(fixture())
    if not args.negative_controls:
        return
    coach = "Arena coach · Meridian Bowl north entrance" if staged else "Arena coach · west arena gate"
    for before, after, error in (
        ('questGivers.crowd="Eric Sol · west courtyard"','questGivers.crowd="Busker · west gardens"','Compact giver label wrong:crowd'),
        ('questGivers.sprint="Boardwalk runner · west promenade"','questGivers.sprint="Commuter · Plaça del Sol"','Compact giver label wrong:sprint'),
        (f'questGivers.dodge="{coach}"','questGivers.dodge="Fighter · Rambla Gardens"','Compact giver label wrong:'),
        ('Watch for PvP on the marked lower Garden terraces','Ignore the marked lower Garden terraces','Quest objective changed:beach'),
        ('Start beside the lifeguard tower','Start beside the pier','Legacy directions changed:sprint'),
    ):
        assert config.count(before)==1, before
        run(fixture(config=config.replace(before,after)),error)
    run(fixture(race=race.replace('Follow the promenade east to the finish · 25s',
                                  'Follow the boardwalk to the pier finish · 25s')),'Race start has stale destination')
    station = 'station(-258,0,261' if staged else 'station(-220,0,405'
    run(fixture(city=city.replace(station,'station(-268,0,261')),'Giver is outside described compact district:sprint')

exercise(ROOT, False)
with tempfile.TemporaryDirectory() as directory:
    work=Path(directory)
    shutil.copytree(ROOT/'src',work/'src')
    prepare_overworld(work,local_review=True)
    exercise(work, True)

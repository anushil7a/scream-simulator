"""Exercise the production boss visual heartbeat and streaming controller with service doubles."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
scripts = root / "src/StarterPlayer/StarterPlayerScripts"
client = (scripts / "BossVisuals.client.luau").read_text()
controller = (scripts / "BossVisualController.luau").read_text()

fixture = r"""
local counts={clock=0,gui=0,attr=0,poses=0,heartbeat=0,appearance=0}
local elapsed=0
local tick,stop,finishBuild,visual,pose
local pauseAt,lastStage
local function startup(stage)
 lastStage=stage
 if stage==pauseAt then coroutine.yield(stage) end
end
local boss
local vector={X=0,Y=0,Z=-1,Magnitude=1}
local mt={__add=function(a,b)return a end,__sub=function(a,b)return a end}
setmetatable(vector,mt)
local core={Parent=true,Position=vector,CFrame={LookVector=vector},IsA=function()return true end}
local makeBoss=function()
 return {Name="test",Parent=true,FindFirstChild=function()return core end,GetAttribute=function(_,key)
  if key=="BossState" then return "Idle" end
 end}
end
local function container(child)return {FindFirstChild=function()return child end}end
local encounters={GetChildren=function()return {boss} end}
local workspace=container(container(encounters))
function workspace:GetServerTimeNow()counts.clock+=1;return elapsed+100 end
local assets={
 Config={},
 BossAppearance={FromCore=function()return vector,1 end,Build=function()return true end},
 BossVisualController=Controller,
 BossCatalog={Entries={{id="test",x=0,z=0}}},
 BossPose={new=function(model)
  return {
   Step=function(_,_,_,now,dt,reduced)
    if counts.poses==0 then assert(model.Parent~=workspace,"first pose ran after reveal") end
    counts.poses+=1;pose={now=now,dt=dt,reduced=reduced}
    return true
   end,
   Destroy=function()model.motionDestroyed=true end,
  }
 end},
}
local player={Character=container({Position=vector}),GetAttribute=function(_,key)
 assert(key=="BossReducedEffects")
 counts.attr+=1;return false
end}
local services={
 Players={LocalPlayer=player},
 GuiService=setmetatable({},{__index=function(_,key)
  assert(key=="ReducedMotionEnabled")
  counts.gui+=1;return true
 end}),
 RunService={Heartbeat={Connect=function(_,fn)
  counts.heartbeat+=1
  tick=fn;return {Disconnect=function()tick=nil end}
 end}},
 ReplicatedStorage={WaitForChild=function(self,key)
  startup(key)
  if key=="Shared" then return self end
  return key
 end},
}
local game={GetService=function(_,name)return services[name] end}
local script={Parent={WaitForChild=function(_,key)startup(key);return key end},Destroying={Connect=function(_,fn)stop=fn end}}
local require=function(key)
 startup("require "..key)
 if key=="BossAppearance" then counts.appearance+=1 end
 return assert(assets[key])
end
local task={wait=coroutine.yield,spawn=function(fn)finishBuild=fn end}
local Vector3={new=function()return vector end}
local CFrame={lookAt=function()return true end}
local Instance={new=function()
 visual={Destroy=function(self)self.Parent=nil end}
 return visual
end}
"""

checks = r"""
local thread=coroutine.create(startClient)
local function scan()
 local ok,message=coroutine.resume(thread)
 assert(ok,message)
end
local frame=1/60
local function heartbeat(dt)
 elapsed+=dt
 tick(dt)
end

scan()
for _=1,600 do heartbeat(frame) end
print(string.format("600 idle ticks: %d clock calls, %d motion reads, %d attribute reads",counts.clock,counts.gui,counts.attr))
local idleCalls=counts.clock+counts.gui+counts.attr
counts.clock,counts.gui,counts.attr=0,0,0

heartbeat(frame)
boss=makeBoss()
scan()
assert(visual.Parent==script and finishBuild,"built model was not staged")
heartbeat(frame)
assert(visual.Parent==script and counts.poses==0,"unready visual animated")
boss.Parent=nil
heartbeat(frame*2)
assert(visual.Parent==nil,"unready visual survived stream-out until the next scan")
finishBuild()

boss=makeBoss()
scan()
finishBuild()
assert(visual.Parent==script,"first pose was published before its heartbeat")
heartbeat(frame)
assert(counts.poses==0,"pose ran before the next 30 Hz slot")
heartbeat(frame)
assert(visual.Parent==workspace and counts.poses==1,"ready rig did not show on its first pose")
assert(pose.now==elapsed+100 and pose.reduced and pose.dt==frame*2,"pose lost clock, comfort or cadence")
heartbeat(frame*15)
assert(counts.poses==2 and pose.dt==.1,"long frame changed animation smoothing cap")
core.Parent=nil
heartbeat(frame*2)
assert(visual.Parent==nil and visual.motionDestroyed,"active visual survived core stream-out")
local lastCalls=counts.clock+counts.gui+counts.attr
heartbeat(frame*2)
local postTeardownCalls=counts.clock+counts.gui+counts.attr-lastCalls
stop()
scan()
assert(not tick and coroutine.status(thread)=="dead","script destroy left scheduler connected")
print(string.format("Build, pose and teardown: %d clock calls, %d motion reads, %d attribute reads and %d poses",
 counts.clock,counts.gui,counts.attr,counts.poses))
assert(idleCalls==0,"idle service reads were not skipped")
assert(postTeardownCalls==0,"service reads continued after teardown")
assert(counts.clock==5 and counts.gui==5 and counts.attr==5,"visual lifecycle skipped an active update")
print("PASS boss visual heartbeat cadence, first pose, comfort and stream teardown")
"""

startup_checks = r"""
local function resume(thread)
 local ok,stage=coroutine.resume(thread)
 assert(ok,stage)
 return stage
end
assets.Config.ResonanceLayout={}
local hall=coroutine.create(startClient)
resume(hall)
assert(coroutine.status(hall)=="dead" and lastStage=="require Config" and counts.heartbeat==0 and counts.appearance==0,
 "Hall started boss visuals")
assets.Config.ResonanceLayout=nil
for _,stage in {"Shared","Config","require Config"} do
 pauseAt=stage
 stop=nil
 local thread=coroutine.create(startClient)
 assert(resume(thread)==stage and stop,"Startup did not register destruction before yielding at "..stage)
 stop()
 resume(thread)
 assert(coroutine.status(thread)=="dead" and lastStage==stage and counts.heartbeat==0 and counts.appearance==0,
  "Destroyed script continued boss visual startup at "..stage)
end
print("PASS Hall skips boss appearance, heartbeat and polling; destruction stops each Config yield")
"""


def run(source, expected_failure=None, scenario=checks):
    code = f"local Controller=(function()\n{controller}\nend)()\n{fixture}\nlocal function startClient()\n{source}\nend\n{scenario}"
    with tempfile.TemporaryDirectory() as directory:
        script = Path(directory) / "boss_visual_scheduler.luau"
        script.write_text(code)
        result = subprocess.run(["luau", str(script)], capture_output=True, text=True)
    print(result.stdout.strip())
    if expected_failure:
        assert result.returncode != 0 and expected_failure in result.stderr, result.stderr
        print(f"PASS negative control caught: {expected_failure}")
    else:
        assert result.returncode == 0, result.stderr


run(client)
run(client, scenario=startup_checks)
hall_guard = "if stopped or Config.ResonanceLayout then return end"
assert client.count(hall_guard) == 1
run(client.replace(hall_guard, "if stopped then return end"), "Hall started boss visuals", startup_checks)
run(client.replace(hall_guard, "if Config.ResonanceLayout then return end"),
    "Destroyed script continued boss visual startup at require Config", startup_checks)
guard = "if not controller.current then return end"
assert client.count(guard) == 1
run(client.replace(guard, ""), "idle service reads were not skipped")
run(client.replace(guard, "if not controller.current or not controller.current.ready then return end"),
    "unready visual survived stream-out until the next scan")

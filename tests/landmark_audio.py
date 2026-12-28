"""Run the real landmark client with mocked streaming, mix and playback services."""
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CLIENT = ROOT / "src/StarterPlayer/StarterPlayerScripts/LandmarkAudio.client.luau"
LAYOUT = ROOT / "prototypes/resonance-arena/Layout.luau"

FIXTURE = r"""
local Vector3={new=vector.create,zero=vector.zero}
local Enum={RollOffMode={InverseTapered="3d"}}
local Random={new=function()return {NextNumber=function(_,a,b)return (a+b)/2 end}end}
local function signal()
 local e={}
 function e:Connect(fn)
  self.callback=fn
  return {Disconnect=function()self.disconnected=true end}
 end
 return e
end
local function scenario(hall,delay)
 local config={CompactCity=true,CityLayout={MapId="Map10"}}
 if hall then config.ResonanceLayout=layout end
 local script={Destroying=signal()}
 local run={Heartbeat=signal()}
 local objects={}
 local Instance={}
 function Instance.new(kind)
  local obj={ClassName=kind,IsLoaded=true,plays=0}
  function obj:Play()
   assert(not self.Parent.dead);self.plays+=1
   if self.Name=="SpillwayDrops" then
    assert(self.Volume==0 and self.TimePosition>=1.02 and self.TimePosition<=1.16,"splash transient escaped")
    assert(self.PlaybackSpeed>=1.05 and self.PlaybackSpeed<=1.38,"water tail speed")
   end
  end
  function obj:Stop() assert(self.Volume==0,"hard cut") end
  function obj:Destroy()self.dead=true;self.Parent=nil end
  table.insert(objects,obj)
  return obj
 end
 local find=function(self,key)return self[key] end
 local group={Name="CityAmbience",Volume=.55}
 local audio={CityAmbience=group,FindFirstChild=find}
 local player={Character={FindFirstChild=find,HumanoidRootPart={Position=vector.zero}},GetAttribute=find}
 local rs={WaitForChild=function(self)return self end}
 local services={SoundService=audio,RunService=run,ReplicatedStorage=rs,Players={LocalPlayer=player}}
 local game={GetService=function(_,id)return assert(services[id],id)end}
 local require=function()if delay then coroutine.yield()end;return config end
 local parts={}
 local bay={GetChildren=function()return parts end}
 local world={FindFirstChild=find,Hall={FindFirstChild=find,CombatBay_0_0=bay}}
 -- CombatWorld renames the standalone arena before paired gameplay starts.
 local workspace={FindFirstChild=find,ScreamSimulatorWorld=world}
 local function add(x,index)
  local p={Name=hall and "SpeakerCover" or "DockPile"..index,Position=vector.create(x,hall and 0 or -15,0)}
  function p:IsA(t)return t=="BasePart"end
  function p:IsDescendantOf(w)return w==workspace and not self.gone end
  table.insert(parts,p)
  world[p.Name]=p
  return p
 end
 local function live()
  local sounds={}
  for _,o in objects do
   if o.ClassName=="Sound" and not o.Parent.dead then table.insert(sounds,o) end
  end
  assert(#sounds<=2,"source budget exceeded")
  return sounds
 end
 local function startClient()
 -- CLIENT HERE
 end
 local thread=coroutine.create(startClient)
 local ok,err=coroutine.resume(thread);assert(ok,err)
 if delay then
  script.Destroying.callback()
  assert(coroutine.resume(thread))
  assert(not run.Heartbeat.callback and #objects==0,"late startup after destruction")
  return
 end
 local step=run.Heartbeat.callback
 local near=add(5,0)
 step(.2);assert(#live()==0,"unknown preference must be silent")
 player.BossAudioEnabled=true;player.BossAudioSuppressed=false
 step(.2)
 local first=live()[1]
 assert(first.Parent.Parent==near and first.Parent.Position.Y==(hall and 0 or 15))
 assert(first.RollOffMode=="3d" and first.RollOffMinDistance==(hall and 20 or 10) and first.RollOffMaxDistance==(hall and 64 or 48))
 if hall then
  assert(first.SoundId=="rbxasset://sounds/action_falling.ogg" and first.Looped and first.plays==1)
  local base=first.Volume
  player.BossAudioVoiceActive=true;step(.25)
  assert(math.abs(first.Volume-base*.42)<1e-5,"voice duck")
  player.BossAudioVoiceActive=false;player.SustainedActive=true;step(.25)
  assert(math.abs(first.Volume-base*.42)<1e-5,"sustained duck")
  player.SustainedActive=false;step(.18)
  assert(math.abs(first.Volume-base*.42)<1e-5,"voice gap pumping")
  player.HallCombatLock=true;step(.25)
  assert(math.abs(first.Volume-base*.24)<1e-5,"combat cabinet gain")
  player.HallCombatLock=false
  for _=1,50 do step(.1) end
  assert(math.abs(first.Volume-base)<1e-5 and first.plays==1,"loop restarted")
  near.Position=vector.create(28,5,layout.HallEntry.z-27)
  player.Character.HumanoidRootPart.Position=vector.create(0,3,layout.HallEntry.z)
  step(.2);assert(live()[1]==first,"Hall entry cabinet unavailable")
  player.Character.HumanoidRootPart.Position=vector.zero
  near.Position=vector.create(5,0,0)
  add(19,3);add(12,6);step(.2)
  local current=live()
  assert(#current==2 and current[2].Parent.Parent.Position.X==12,"wrong nearest pair")
 else
  assert(first.SoundId=="rbxasset://sounds/action_get_up.mp3" and not first.Looped and first.plays==0)
  assert(first.SoundGroup==group and first.Volume==.04,"bypassed city volume or exceeded mooring budget")
  step(1);assert(first.plays==1)
  step(5);assert(first.plays==1)
  step(4);assert(first.plays==2,"mooring repeat interval")
  add(8,3);step(.2)
  local pair=live()
  assert(#pair==2 and pair[1].Volume+pair[2].Volume<=.08,"stacking mooring voices")
  local creaks=pair[1].plays+pair[2].plays
  for _=1,36 do step(.1) end
  assert(pair[1].plays+pair[2].plays==creaks,"paired moorings sound too close together")
  group.Volume=0;step(.02);assert(#live()==0 and group.Volume==0,"city mute")
  group.Volume=.32;step(.2);assert(live()[1].SoundGroup==group)
  audio.CityAmbience=nil;step(.02);assert(#live()==0,"orphaned city mixer")
  audio.CityAmbience=group;step(.2)
  -- The working fountain owns a continuous bed and one quiet detail.
  local pool=vector.create(-300,34,-300)
  local function waterPart(x)
   local p={Name="Water landing ripple",Position=pool+vector.create(x,0,0)}
   p.IsA=near.IsA;p.IsDescendantOf=near.IsDescendantOf
   return p
  end
  local outlets={waterPart(8),waterPart(-8),waterPart(12),waterPart(-12)}
  world.FountainWater=waterPart(0)
  world.FountainWater.Name="FountainWater"
  player.Character.HumanoidRootPart.Position=pool
  step(.2);assert(#live()==0,"water sound without spillways")
  world.MasterOverworld={FindFirstChild=find,NexusCity={FindFirstChild=find,AcademySpillways={GetChildren=function()return outlets end}}}
  step(.2)
  local water=live();assert(#water==2,"missing fountain")
  local bed,drops=water[1],water[2]
  assert(bed.Name=="FountainFlow" and bed.Looped and bed.SoundId=="rbxasset://sounds/action_falling.ogg")
  assert(drops.Name=="SpillwayDrops" and not drops.Looped and drops.SoundId=="rbxasset://sounds/impact_water.mp3")
  local plays,last=0,-1000
  for i=1,900 do
   step(1/60)
   for _,v in water do
    assert(v.SoundGroup==group and v.Parent.Position==vector.zero and not v.Parent.dead and v.Volume>=0)
   end
   assert(bed.plays==1 and bed.Volume<=.080001 and drops.Volume<=.008001,"water budget")
   if i>60 then assert(bed.Volume>.079,"pulsing bed") end
   if drops.plays~=plays then
    assert(i-last>=108,"periodic splash pulse")
    last=i;plays=drops.plays
   end
  end
  assert(plays>=3 and plays<=9,"water details stalled")
  player.BossAudioVoiceActive=true
  for i=1,24 do step(.05) end
  assert(bed.Volume<.034 and drops.Volume<=.0034,"spillways masked speech")
  player.BossAudioVoiceActive=false
  for i=1,42 do step(.05) end
  assert(bed.Volume>.079 and bed.plays==1,"fountain failed to recover")
  for x=1,63 do
   local before=bed.Volume
   player.Character.HumanoidRootPart.Position=pool+vector.create(-x,0,0)
   step(.05)
   assert(not bed.Parent.dead and bed.plays==1 and math.abs(before-bed.Volume)<.006,"abrupt basin edge")
  end
  assert(bed.Volume<.005,"basin leak")
  player.Character.HumanoidRootPart.Position=pool;step(.2)
  player.BossAudioSuppressed=true;step(.01);assert(#live()==0,"water leaked during calibration")
  player.BossAudioSuppressed=false;step(.2);assert(#live()==2)
  world.MasterOverworld=nil;step(.2);assert(#live()==0,"water orphaned")
  player.Character.HumanoidRootPart.Position=vector.zero;step(.2)
 end
 near.gone=true;world[near.Name]=nil;table.remove(parts,1);step(.02)
 for _,s in live()do assert(s.Parent.Parent~=near,"stale streamed object")end
 add(3,0);step(.2);assert(#live()>0,"stream-in")
 player.Character.HumanoidRootPart.Position=vector.create(0,0,70)
 step(.2);assert(#live()==0,"out of range")
 player.Character.HumanoidRootPart.Position=vector.zero
 for _,key in {"BossAudioEnabled","BossAudioSuppressed"} do
  step(.2);assert(#live()>0)
  player[key]=not player[key];step(.01);assert(#live()==0,"mute or calibration")
  player[key]=not player[key]
 end
 step(.2);local char=player.Character;player.Character=nil;step(.01)
 assert(#live()==0,"character removed")
 player.Character=char;step(.2);assert(#live()>0)
 script.Destroying.callback();step(.5)
 assert(run.Heartbeat.disconnected and #live()==0 and not group.dead,"cleanup")
end
scenario(true,false)
scenario(false,false)
scenario(true,true)
print("PASS landmark audio for Hall, spillways and dock with simulated services. No playback verified.")
"""


if __name__ == "__main__":
    source = CLIENT.read_text(encoding="utf-8").replace(
        "(part.Position + offset - origin).Magnitude", "vector.magnitude(part.Position + offset - origin)"
    ).replace("(pool.Position - origin).Magnitude", "vector.magnitude(pool.Position - origin)").replace(
        "(part.Position - root.Position).Magnitude", "vector.magnitude(part.Position - root.Position)")
    layout = LAYOUT.read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as folder:
        script = Path(folder) / "landmarks.luau"
        script.write_text("local layout=(function()\n" + layout + "\nend)()\n"
                          + FIXTURE.replace("-- CLIENT HERE", source), encoding="utf-8")
        subprocess.run(["luau", str(script)], check=True, timeout=15)

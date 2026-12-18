"""Actual Roblox audio adapter with mocked instances; no asset loading/listening."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root/'src/StarterPlayer/StarterPlayerScripts/AttackAudio.luau').read_text()
position_source=(root/'src/StarterPlayer/StarterPlayerScripts/CombatAudioPosition.luau').read_text()
source=source.replace('require(script.Parent:WaitForChild("CombatAudioPosition"))','(function()\n'+position_source+'\nend)()')
setup = '''
local RealMix=(function()
__MIX__
end)()
local settings=require("../src/ReplicatedStorage/Shared/AttackAudioConfig")
local nodes={}
local Instance={new=function(class)
 local node={class=class,plays=0,stops=0,IsLoaded=class=="Sound",IsPlaying=false}
 if class=="Sound" then
  node.Ended={Once=function(_,handler)node.finish=handler end}
 end
 function node:Play()self.plays+=1;self.IsPlaying=true end
 function node:Stop()self.stops+=1;self.IsPlaying=false end
 function node:Destroy()self.destroyed=true;self.Parent=nil end
 table.insert(nodes,node);return node
end}
local soundService={};local workspace={}
local game={GetService=function(_,name)
 if name=="SoundService" then return soundService end
 return {
  WaitForChild=function(_,child)
   assert(child=="Shared")
   return {WaitForChild=function(_,key)assert(key=="AttackAudioConfig");return "settings" end}
  end,
 }
end}
local script={Parent={WaitForChild=function()return "mix" end}}
local require=function(name)return name=="settings" and settings or RealMix end
local Enum={RollOffMode={InverseTapered="tapered"}}
local NumberRange={new=function(min,max)return {Min=min,Max=max}end}
local Vector3={one={}}
local Audio=(function()
'''
checks = '''
end)()
local checks=0;local function check(ok,message)assert(ok,message);checks+=1 end
local mixer=Audio.new()
check(#nodes==2 and nodes[1].class=="SoundGroup" and nodes[2].Parent==nodes[1],"Effects escaped their group")
check(nodes[1].Volume==settings.GroupVolume and nodes[2].MidGain<0 and nodes[2].HighGain<0,"Voice-space mix missing")
local starter=mixer:Pulse(90,0,10,true,1)
mixer:Step(.12,.12,false)
local starterSound=mixer.entries[90] and mixer.entries[90].sound.sound
check(starter and starterSound.plays==1 and starterSound.Volume>0 and starterSound.SoundId:find("^rbxasset://sounds/"),
 "Starter tier has no audible bundled effect")
mixer:Clear();for _=1,3 do table.remove(nodes) end
check(mixer:Pulse(1,0,10,true,10),"Configured tier not allocated")
local anchor,sound=nodes[3],nodes[4]
check(anchor.CanQuery==false and anchor.CanTouch==false and anchor.CanCollide==false,"Audio changed combat geometry")
check(sound.Volume==0 and not sound.Looped and sound.PlaybackSpeed==1 and sound.PlayOnRemove==false and sound.plays==0,"Sound started before its first mix update")
check(sound.SoundId=="rbxassetid://112589551277234","Wrong level-10 recording")
check(sound.SoundGroup==nodes[1] and sound.RollOffMaxDistance==settings.Range,"Unbounded or ungrouped sound")
mixer:Pulse(1,.1,20,true,100);mixer:Step(.1,.1,false)
check(sound.plays==1 and anchor.Position==20 and sound.Volume>0,"Updates restarted sound")
check(sound.SoundId=="rbxassetid://112589551277234","In-flight style change replaced the recording")
mixer:SetEnabled(false)
check(anchor.destroyed and sound.stops==1 and mixer.count==0,"Mute left sound playing")
mixer:SetEnabled(true);check(mixer:Pulse(2,1,10,false,100),"Level-100 sound did not start")
check(nodes[6].SoundId=="rbxassetid://79853512837585","Remote attacker tier used listener's style")
local pending=nodes[6];pending.IsLoaded=false
mixer:Step(1.05,.05,false)
check(pending.plays==0,"Unloaded sound was queued for playback")
mixer:Stop(2,1.06);pending.IsLoaded=true
mixer:Step(1.08,.03,false)
check(pending.plays==0,"A late load started after the beam stopped")
mixer:Step(1.23,.15,false)
check(mixer.count==0 and nodes[5].destroyed,"Cancelled pending sound leaked")
check(mixer:Pulse(3,2,10,false,100),"Next beam was rejected")
local delayed=nodes[8];delayed.IsLoaded=false
mixer:Step(2.05,.05,false);delayed.IsLoaded=true
mixer:Step(2.10,.05,false,true)
check(delayed.plays==0,"A sound started during calibration")
mixer:Step(2.11,.01,false)
local gain=delayed.Volume
check(delayed.plays==1 and gain>0,"Live beam failed to start when loaded")
mixer:Step(2.12,.01,false)
check(delayed.plays==1,"Live beam restarted on a later mix step")
mixer:Stop(3,2.12);mixer:Step(2.20,.08,false)
check(delayed.plays==1 and delayed.Volume>0 and delayed.Volume<gain,"A playing beam lost its normal fade")
mixer:Clear()
local start=#nodes
check(mixer:Pulse(4,3,10,false,10) and mixer:Pulse(5,3,10,false,20),"Concurrent beams rejected")
local audible,loading=nodes[start+2],nodes[start+4]
loading.IsLoaded=false
mixer:Step(3.13,.13,false)
check(audible.plays==1 and math.abs(audible.Volume-settings.TotalVolume)<1e-6 and loading.Volume==0,"Unloaded beam took a share of the mix")
loading.IsLoaded=true
mixer:Step(3.14,.01,false)
check(loading.plays==1 and math.abs(audible.Volume-settings.TotalVolume/2)<1e-6 and math.abs(audible.Volume+loading.Volume-settings.TotalVolume)<1e-6,"Newly loaded beam did not share the bounded mix")
check(mixer:Pulse(6,3.14,10,false,30),"Third beam rejected")
local canceled=nodes[start+6]
mixer:Stop(6,3.15)
mixer:Step(3.16,.02,false)
check(canceled.plays==0 and canceled.Volume==0 and math.abs(audible.Volume+loading.Volume-settings.TotalVolume)<1e-6,"Stopped unplayed beam took a share of the mix")
mixer:Step(3.17,.01,true)
check(audible.Volume+loading.Volume<=settings.LowVolume*mixer.duck+1e-6,"Loaded beams exceeded the voice-active ceiling")
audible.IsPlaying=false -- natural completion does not stop the beam pulse stream
check(mixer:Pulse(4,3.18,14,false,10) and mixer:Pulse(5,3.18,20,false,20),"Live casts lost their entries")
mixer:Step(3.18,.01,true)
check(audible.Volume==0 and math.abs(loading.Volume-settings.LowVolume*mixer.duck)<1e-6,"Completed beam still took a share of the mix")
mixer:Step(3.19,.01,false)
check(audible.plays==1 and not audible.IsPlaying and loading.plays==1,"Natural completion or mix recovery restarted a recording")
check(math.abs(loading.Volume-settings.TotalVolume*mixer.duck)<1e-6,"Remaining beam did not regain its normal budget")
mixer:Step(3.20,.01,false,true)
check(loading.Volume==0 and loading.IsPlaying,"Calibration did not mute current playback")
mixer:Clear()
local edgeStart=#nodes
check(not mixer:Pulse(11,4,71,false,10,71) and #nodes==edgeStart,"Distant first pulse allocated audio")
check(mixer:Pulse(11,4,69,false,10,69) and mixer:Pulse(12,4,6,false,20,6),"Nearby casts not admitted")
mixer:Step(4.13,.13,false)
local edge=mixer.entries[11].sound
local close=mixer.entries[12].sound.sound
check(edge.sound.plays==1 and close.plays==1,"Initial clips did not start")
check(mixer:Pulse(11,4.14,71,false,10,71),"Range exit lost the live clip")
mixer:Step(4.14,.01,false)
check(edge.anchor.Position==71 and edge.sound.Volume==0 and edge.sound.IsPlaying,"Distant clip was not silently advanced at its new position")
check(math.abs(close.Volume-settings.TotalVolume*mixer.duck)<1e-6,"Distant clip took a share of nearby gain")
check(mixer:Pulse(11,4.15,69,false,10,69),"Reentry rejected continuing clip")
mixer:Step(4.15,.01,false)
check(edge==mixer.entries[11].sound and edge.sound.plays==1 and edge.sound.Volume>0,"Range reentry restarted the recording")
mixer:Stop(11,4.16)
check(not mixer:Pulse(11,4.17,69,false,10,69),"Range reentry revived stopped audio")
mixer:Step(4.33,.16,false)
check(not mixer.entries[11] and edge.anchor.destroyed,"Stopped range-tracked audio did not release its handle")
mixer:Clear()
for id=21,24 do check(mixer:Pulse(id,5,20,false,10,20),"Base slot not admitted") end
check(not mixer:Pulse(25,5,10,false,20,10) and mixer.count==4,"All-nearby cap changed")
for id=21,24 do check(mixer:Pulse(id,5.05,id+60,false,10,id+60),"Distant existing handle lost") end
local evicted=mixer.entries[24].sound.anchor
check(not mixer:Pulse(25,5.06,20,false,15,20) and not evicted.destroyed and mixer.count==4,"Unassigned tier evicted a live handle")
check(mixer:Pulse(25,5.07,20,false,20,20) and mixer.count==4 and evicted.destroyed and not mixer.entries[24],"Nearby clip did not reclaim the farthest slot")
mixer:Step(5.13,.13,false)
check(mixer.entries[25].sound.sound.plays==1,"Reclaimed slot did not play")
mixer:Step(5.74,.25,false)
check(mixer.count==0,"Distant entries escaped normal timeout cleanup")
-- A later local cast must still receive its own audio when all four slots are nearby.
for id=31,34 do check(mixer:Pulse(id,6,id-21,false,10,id-21),"Nearby slot missing") end
local displaced=mixer.entries[34].sound
check(not mixer:Pulse(7,6.02,1,true,15,1) and not displaced.anchor.destroyed,"Unassigned local clip displaced an audible remote")
check(mixer:Pulse(7,6.03,1,true,100,1),"Four nearby remote beams starved the local clip")
check(mixer.count==settings.Limit and not mixer.entries[34] and displaced.anchor.destroyed,"Local priority did not replace only the farthest remote")
mixer:Step(6.16,.13,true)
local own=mixer.entries[7].sound
local total=0;for _,entry in pairs(mixer.entries) do total+=entry.sound.sound.Volume end
check(own.sound.plays==1 and own.sound.Volume>0 and total<=settings.LowVolume*mixer.duck+1e-6,"Local priority broke gain or voice headroom")
check(not mixer:Pulse(35,6.17,2,false,10,2) and mixer.entries[7].sound==own,"Remote arrival displaced the local clip")
check(mixer:Pulse(7,6.18,1,true,100,1),"Local pulse rejected after priority admission")
mixer:Step(6.18,.01,false)
check(own.sound.plays==1 and mixer.entries[7].sound==own,"Local priority restarted the recording")
-- Even temporarily silent local audio keeps its slot until normal cast cleanup.
check(mixer:Pulse(7,6.19,71,true,100,71),"Existing local range update was rejected")
check(not mixer:Pulse(35,6.20,2,false,10,2) and mixer.entries[7].sound==own,"Remote arrival evicted a range-muted local cast")
mixer:Clear()
-- A normal local cast can displace a played remote while its server cast stays active.
local ranges={10,20,68,69}
for id,d in ipairs(ranges) do check(mixer:Pulse(id,7,d,false,20,d,1),"Sequence fixture allocation") end
mixer:Step(7.14,.14,false)
local played=mixer.entries[4].sound
check(played.sound.plays==1 and mixer:Pulse(5,7.21,1,true,30,1,1),"Local priority fixture did not start")
check(played.anchor.destroyed and not mixer.entries[4],"Local priority kept the farthest clip")
mixer:Remove(4,7.41) -- A clipped beam update removes only its current emitter.
check(mixer:Pulse(3,7.42,71,false,20,71,1),"Range-muted remote pulse was rejected")
check(not mixer:Pulse(4,7.42,69,false,20,69,1) and not mixer.entries[4] and mixer.entries[3],
 "Evicted live sequence restarted from the beginning")
-- Admit a distinct sequence immediately, without using a Stop or cooldown as a fence.
check(mixer:Pulse(4,7.43,69,false,30,69,2) and mixer.count==settings.Limit,
 "Next sequence was blocked by the evicted sequence")
local nextCast=mixer.entries[4].sound
mixer:Stop(4,7.44,1)
mixer:Step(7.47,.05,false)
check(not mixer.entries[4].stopped and nextCast.sound.plays==1 and nextCast.sound.SoundId==settings.AssetForLevel(30),
 "Old end blocked the new sequence")
mixer:Clear()
local function evict(now,loaded)
 for id,d in ipairs(ranges) do mixer:Pulse(id,now,d,false,20,d,10) end
 mixer.entries[4].sound.sound.IsLoaded=loaded
 mixer:Step(now+.14,.14,false)
 mixer:Pulse(5,now+.21,1,true,30,1,10)
end
evict(8,false)
mixer:Pulse(3,8.42,71,false,20,71,10)
check(mixer:Pulse(4,8.42,69,false,20,69,10),"Never-played evicted asset could not take a freed slot")
mixer:Clear();evict(9,true)
mixer:Remove(4)
check(not mixer.retired[4],"Departed player kept an evicted playback record")
mixer:Clear();evict(10,true)
mixer:Stop(4,10.3,10)
check(not mixer.retired[4],"Matching beam end kept an evicted playback record")
mixer:Clear();evict(11,true)
mixer:Step(15.6,.25,false)
check(not mixer.retired[4],"Missing end leaked an evicted playback record")
mixer:Clear();evict(16,true)
mixer:SetLevel("OFF")
check(not mixer.retired[4] and mixer.count==0,"Mute kept evicted playback state or emitters")
mixer:SetLevel("NORMAL")
local function clipEmitter(id,now) __CLIP_CALL__ end
-- A clipped ray yields an explicit visual emitter drop. Distance can instead
-- suppress updates entirely until the mixer's inactivity fade completes.
for i,mode in ipairs({"clip","timeout"}) do
 local t=20+i*2
 check(mixer:Pulse(9,t,10,false,20,10,20),"Emitter-loss fixture allocation failed")
 mixer:Step(t+.14,.14,false)
 local first=mixer.entries[9].sound
 check(first.sound.plays==1,"Emitter-loss fixture did not start playback")
 if mode=="clip" then clipEmitter(9,t+.5)
 else mixer:Step(t+.51,.25,false);mixer:Step(t+.68,.17,false) end
 check(first.anchor.destroyed and mixer.count==0,"Emitter loss kept an active slot")
 check(not mixer:Pulse(9,t+.7,10,false,20,10,20),"Playback replayed after "..mode)
 check(mixer:Pulse(9,t+.7,10,false,20,10,21),"Emitter loss suppressed a distinct sequence")
 mixer:Clear()
 check(mixer:Pulse(9,t+1,10,false,20,10,30),"Never-played loss fixture allocation failed")
 mixer.entries[9].sound.sound.IsLoaded=false
 mixer:Step(t+1.14,.14,false)
 if mode=="clip" then clipEmitter(9,t+1.5)
 else mixer:Step(t+1.51,.25,false);mixer:Step(t+1.68,.17,false) end
 check(mixer:Pulse(9,t+1.7,10,false,20,10,30),"Never-played emitter could not resume after "..mode)
 mixer:Clear()
end
local signatures={}
for _,tier in ipairs({1,10,20,30,40,50,60,70,80,90,100}) do
 local scheduled=30+tier
 local deadline=scheduled+settings.OwnerLoadGrace
 check(mixer:Pulse(90,scheduled,10,true,tier,10,5),"Missing fallback allocation at tier "..tier)
 local handle=mixer.entries[90].sound
 local sound=handle.sound
 local cue=settings.FallbackForLevel(tier)
 if tier~=1 then
  sound.IsLoaded=false
  mixer:Step(deadline-.02,.05,false)
  check(sound.plays==0 and sound.SoundId==settings.AssetForLevel(tier),"Owner asset never got its load window")
  mixer:Step(deadline+.02,.04,false)
  check(sound.SoundId==cue.Asset and sound.plays==0 and sound.Volume==0,"Cold tier did not select or wait for fallback")
  sound.IsLoaded=true
 end
 local start=deadline+.04
 mixer:Step(start,.02,false)
 check(sound.SoundId==cue.Asset and sound.plays==1 and sound.Volume>0 and sound.PlaybackSpeed==cue.StartSpeed,"Fallback onset was missing or wrong")
 local filter=nodes[#nodes]
 check(sound.Looped and sound.PlaybackRegionsEnabled and sound.LoopRegion.Min<sound.LoopRegion.Max
  and filter.class=="FlangeSoundEffect" and filter.Parent==sound and filter.Rate==cue.FlangeRate,
  "Bundled sound did not build a held, processed energy cue")
 local signature=table.concat({cue.StartSpeed,cue.EndSpeed,cue.SweepTime,cue.FlangeRate,cue.PulseRate,cue.PulseDepth},":")
 check(not signatures[signature],"Fallback reused another tier's cue and contour")
 signatures[signature]=true
 mixer:Pulse(90,start+.25,10,true,tier,10,5);mixer:Step(start+.25,.25,false)
 check(sound.plays==1 and sound.PlaybackSpeed~=cue.StartSpeed and sound.Volume<=settings.TotalVolume*settings.LocalMultiplier,
  "Fallback pulse restarted, exceeded mix or did not shape sustained playback")
 mixer:SetLevel("LOW");mixer:Step(start+.26,.01,false)
 check(sound.Volume>0 and sound.Volume<=settings.LowVolume*settings.LocalMultiplier,"LOW did not cap fallback")
 mixer:Step(start+.27,.01,true)
 check(sound.Volume>0 and sound.Volume<=settings.LowVolume*settings.LocalMultiplier*mixer.duck,"Voice did not duck fallback")
 mixer:Step(start+.28,.01,true,true)
 check(sound.Volume==0 and sound.plays==1,"Calibration did not silence fallback")
 mixer:SetLevel("OFF")
 check(handle.anchor.destroyed and sound.stops==1 and not mixer:Pulse(91,start+.29,10,true,tier),"OFF left fallback alive")
 mixer:SetLevel("NORMAL")
end
check(mixer:Pulse(90,150,10,true,10,10,6),"Cancellation fixture did not start")
local canceledFallback=mixer.entries[90].sound.sound
canceledFallback.IsLoaded=false
mixer:Step(150+settings.OwnerLoadGrace+.01,.2,false)
mixer:Stop(90,150+settings.OwnerLoadGrace+.02,6);canceledFallback.IsLoaded=true
mixer:Step(150+settings.OwnerLoadGrace+.04,.03,false)
check(canceledFallback.plays==0,"Fallback played after cancellation during load")
mixer:Clear()
-- A real Ended event and a fresh pulse are both required to sustain a short recording.
local function shortCast(t)
 mixer:Clear()
 mixer:Pulse(12,t,10,true,10,10,8)
 mixer:Step(t+.12,.12,false)
 local h=mixer.entries[12].sound
 local s=h.sound
 check(s.plays==1 and s.SoundId==settings.AssetForLevel(10),"Opening clip missing")
 s.IsPlaying=false
 if s.finish then s.finish() end
 mixer:Step(t+.3,.18,false)
 check(s.plays==1 and s.SoundId==settings.AssetForLevel(10),"Sustain started without a fresh pulse")
 return s,h
end
local short,held=shortCast(160)
mixer:Pulse(12,160.34,12,true,10,10,8)
mixer:Step(160.35,.05,false)
check(short.SoundId==held.fallback.Asset and short.plays==1,"Short beam never handed off to sustain")
short.IsLoaded=false
mixer:Step(160.37,.02,false)
check(short.Volume==0 and short.plays==1,"Unloaded sustain was queued")
short.IsLoaded=true
mixer:Step(160.39,.02,false,true)
check(short.plays==1 and short.Volume==0,"Calibration started sustain")
mixer:Step(160.41,.02,true)
check(short.plays==2 and short.Looped and short.Volume>0 and short.Volume<=settings.LowVolume*settings.LocalMultiplier,
 "Held beam did not sustain inside voice budget")
for i=1,4 do
 mixer:Pulse(12,160.41+i*.09,12,true,10,10,8)
 mixer:Step(160.41+i*.09,.09,false)
end
check(short.plays==2 and short.SoundId==held.fallback.Asset and mixer.count==1,"Sustain replayed or layered a clip")
mixer:SetLevel("OFF")
check(held.anchor.destroyed and not short.IsPlaying,"OFF retained sustain")
mixer:SetLevel("NORMAL")
local stopped=shortCast(170)
mixer:Pulse(12,170.34,12,true,10,10,8)
mixer:Stop(12,170.35,8)
mixer:Step(170.36,.06,false)
check(stopped.SoundId==settings.AssetForLevel(10) and stopped.plays==1,"Stopped cast switched to sustain")
local clipped=shortCast(180)
mixer:Pulse(12,180.34,12,true,10,10,8)
mixer:Step(180.35,.05,false)
clipEmitter(12,180.36)
check(not mixer:Pulse(12,180.4,10,true,10,10,8),"Sustain load lost recording retirement")
-- A lost end packet must not allow a newly loaded or unmuted tail to start on a stale pulse.
for i,mode in ipairs({"load","calibration"}) do
 local t=180+i*10
 local s,h=shortCast(t)
 mixer:Pulse(12,t+.34,12,true,10,10,8)
 mixer:Step(t+.35,.05,false)
 s.IsLoaded=mode=="calibration"
 mixer:Step(t+.4,.05,false,true)
 s.IsLoaded=true
 mixer:Step(t+.57,.17,false)
 mixer:Step(t+.59,.02,false)
 check(s.plays==1 and s.Volume==0,"Stale pulse started sustain after "..mode)
 mixer:Step(t+1.1,.25,false)
 check(h.anchor.destroyed and not mixer:Pulse(12,t+1.11,12,true,10,10,8),"Stale sustain replayed after timeout")
end
-- Keep pulses fresh while the bundled sample loads across the cutoff.
local late=shortCast(210)
mixer:Pulse(12,210.34,12,true,10,10,8)
mixer:Step(210.35,.05,false)
late.IsLoaded=false
for i=4,37 do
 mixer:Pulse(12,210+i*.1,12,true,10,10,8)
 mixer:Step(210+i*.1,.1,false)
end
late.IsLoaded=true
mixer:Step(213.73,.03,false)
mixer:Step(213.75,.02,false)
mixer:Step(213.78,.03,false)
check(late.plays==1 and late.Volume==0,"Sustain started at or after cutoff")
-- A pending opener must also have a fresh pulse before it can become audible.
for index,mode in ipairs({"starter", "recording", "fallback", "calibration"}) do
 local t=220+index*2
 local tier=mode=="starter" and 1 or 40
 mixer:Clear()
 check(mixer:Pulse(12,t,10,true,tier,10,9),"Opening fixture did not allocate")
 local h=mixer.entries[12].sound
 local s=h.sound
 s.IsLoaded=mode=="calibration"
 if mode=="fallback" then
  mixer:Step(t+.23,.23,false)
  check(s.SoundId==h.fallback.Asset and s.plays==0,"Opening fixture did not select fallback")
 else
  mixer:Step(t+.12,.12,false,mode=="calibration")
 end
 s.IsLoaded=true
 mixer:Step(t+.35,.12,false)
 check(s.plays==0 and s.Volume==0,"Stale pulse started opening after "..mode)
 check(mixer:Pulse(12,t+.40,12,true,tier,10,9),"Fresh opening pulse rejected")
 mixer:Step(t+.41,.06,false)
 local asset=(mode=="starter" or mode=="fallback") and h.fallback.Asset or settings.AssetForLevel(tier)
 check(s.plays==1 and s.SoundId==asset and s.Volume>0,"Fresh pulse lost opening tier after "..mode)
end
local function preparedCount()
 local count=0
 for _,node in ipairs(nodes) do
  if node.class=="Sound" and node.Parent==soundService then
   check(node.plays==0 and node.Volume==0 and not node.IsPlaying,"Prepared recording made sound")
   count+=1
  end
 end
 return count
end
do
 local attackAudio=mixer
 local data={sound="Equipped",level=99,devAccess=false,testBeamAvailable=true}
 local capability=true
 local remotes={GetAttribute=function()return capability end}
 local Config={GetSound=function(id)return id=="Equipped" and {level=20} or {level=1} end}
 local academy={layoutTestCommands=function()end}
 local localFlightTools=false
 local previewControls={}
 local function clearTestAim()end
 local testBeam={Stop=function()end}
 local testAim,testAimHint={},{}
 __PREPARE_CLIENT__
 academy.refreshTesterTools()
 local equipped=nodes[#nodes]
 check(preparedCount()==1 and equipped.Parent==soundService and equipped.SoundId==settings.AssetForLevel(20),
  "An unauthorized preview displaced or added to the equipped recording")
 data.devAccess=true
 academy.refreshTesterTools()
 local preview=nodes[#nodes]
 check(preparedCount()==2 and preview.SoundId==settings.AssetForLevel(90),"Preview did not prepare the temporary cast level")
 local count=#nodes
 academy.refreshTesterTools()
 check(#nodes==count,"Unchanged State replaced prepared recordings")
 data.level=29
 academy.refreshTesterTools()
 check(preparedCount()==1 and preview.destroyed and equipped.Parent==soundService,"Shared audio ID was retained twice")
 data.level=100
 academy.refreshTesterTools()
 preview=nodes[#nodes]
 capability=false
 academy.refreshTesterTools()
 check(preparedCount()==1 and preview.destroyed,"Capability revocation kept preview audio")
 capability=true;data.testBeamAvailable=false
 academy.refreshTesterTools()
 check(preparedCount()==1,"Unavailable Test Beam prepared audio")
 data.testBeamAvailable=true
 academy.refreshTesterTools()
 preview=nodes[#nodes]
 mixer:SetLevel("LOW")
 check(preparedCount()==2 and nodes[#nodes]==preview,"LOW replaced a prepared recording")
 mixer:SetLevel("OFF")
 check(preparedCount()==0 and preview.destroyed and equipped.destroyed,"OFF kept prepared audio")
 data.sound="Starter"
 academy.refreshTesterTools()
 check(preparedCount()==0,"State prepared audio while OFF")
 mixer:SetEnabled(true)
 check(preparedCount()==1 and nodes[#nodes].SoundId==settings.AssetForLevel(100),"Turning sound back on did not restore current preview")
 mixer:Clear()
 check(mixer:Pulse(2,300,10,false,70),"Remote test cast failed")
 check(preparedCount()==1,"Remote cast prepared a recording")
end
mixer:Destroy();check(nodes[1].destroyed and preparedCount()==0,"Teardown leaked SoundGroup or prepared audio")
mixer:PrepareLocal(50,60)
check(preparedCount()==0,"Destroyed adapter prepared audio")
check(not mixer:Pulse(2,1,10,true),"Destroyed adapter recreated audio")
do
 local zoom=Audio.new()
 local origin=vector.create(0,2,0)
 local front=origin-vector.create(0,0,40)
 local side=origin+vector.create(32,0,-24)
 workspace.CurrentCamera={CFrame={Position=vector.create(126,2,168)},Focus={Position=origin}}
 zoom:Pulse(1,0,origin,true,10,2,1)
 zoom:Pulse(2,0,side,false,20,40,1)
 zoom:Pulse(3,0,front,false,10,40,1)
 zoom:Step(.15,.15,false)
 local own,remote=zoom.entries[1].sound,zoom.entries[2].sound
 local eye=workspace.CurrentCamera.CFrame.Position
 local axis=vector.normalize(origin-eye)
 check(vector.magnitude(own.anchor.Position-(eye+axis*14))<.001,"Zoom silenced own cast")
 check(vector.magnitude(remote.anchor.Position-(eye+vector.normalize(side-eye)*40))<.001,"Zoom changed remote bearing or distance")
 check(zoom.entries[2].position==side and not zoom:Pulse(4,.16,origin,false,30,71,1),"Zoom changed range admission")
 workspace.CurrentCamera.CFrame.Position=vector.create(0,2,12)
 zoom:Step(.17,.02,false)
 check(zoom.entries[3].sound.anchor.Position==front,"Normal zoom boosted remote sound")
 check(own.anchor.Position==origin and remote.anchor.Position==side and own.sound.plays==1,"Zoom return displaced or replayed cue")
 workspace.CurrentCamera.CFrame.Position=vector.create(0,2,15)
 zoom:Step(.19,.02,false)
 check(zoom.entries[3].sound.anchor.Position==front+vector.create(0,0,1),"Small zoom caused a gain jump")
 zoom:Destroy()
end
print("PASS "..checks.." actual attack audio adapter checks with mocked instances")
'''
mix = (root/'src/StarterPlayer/StarterPlayerScripts/BeamAudioMix.luau').read_text()
client = (root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
clip_branch = client[client.index(' if kind=="SustainedBeam" then'):client.index(' local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart");if not root or (root.Position-pos).Magnitude>180 then return end')]
clip_call = clip_branch.split("sustainedBeams:Remove(id);")[1].split(";return")[0]
capability = client[client.index('function academy.testToolsAllowed()'):client.index('\ndevPanel=frame')]
refresh_preview = client[client.index('  function academy.refreshTesterTools()'):client.index('  connectClient(remotes:GetAttributeChangedSignal("TestToolsAvailable")')]

def run(mixer_source, clip=clip_call, audio_source=source, prepare_client=capability + refresh_preview):
    clip = clip.replace("attackAudio:", "mixer:").replace("os.clock()", "now")
    fixture = checks.replace('__CLIP_CALL__', clip).replace('__PREPARE_CLIENT__', prepare_client)
    with tempfile.NamedTemporaryFile(mode='w', suffix='.luau', prefix='.attack_audio_', dir=root/'tests', delete=False) as f:
        path = Path(f.name)
        f.write(setup.replace('__MIX__', mixer_source) + audio_source + fixture)
    try:
        return subprocess.run(['luau', str(path)], cwd=root, capture_output=True, text=True)
    finally:
        path.unlink()

result = run(mix)
assert result.returncode == 0, result.stderr
print(result.stdout.strip())
if '--negative-controls' in sys.argv:
    for old, new, diagnostic in (
        ('now-entry.stopped>=self.settings.FadeOut then self:Remove(id,now) end',
         'now-entry.stopped>=self.settings.FadeOut then self:Remove(id) end', 'Playback replayed after timeout'),
        ('if retired.sequence==sequence and now<retired.expires then return false end', '', 'Evicted live sequence restarted from the beginning'),
        ('retired.sequence==sequence and now<retired.expires', 'now<retired.expires', 'Next sequence was blocked by the evicted sequence'),
        ('  if distance and distance>self.settings.Range then return false end' , '', 'Distant first pulse allocated audio'),
        ('(not entry.distance or entry.distance<=self.settings.Range)\n   and ', '', 'Distant clip was not silently advanced'),
        (' or not self.canCreate(tier)', '', 'Unassigned tier evicted a live handle'),
        ('isLocal and -math.huge or self.settings.Range', 'self.settings.Range', 'Four nearby remote beams starved the local clip'),
        ('not other.isLocal and otherDistance>farthest', 'otherDistance>farthest', 'Remote arrival evicted a range-muted local cast'),
    ):
        assert mix.count(old) == 1, old
        result = run(mix.replace(old, new))
        assert result.returncode and diagnostic in result.stderr, result.stderr
    print('PASS 9 audio range, priority, emitter loss and sequence negative controls')
    for old, new, diagnostic in (
        ('sound.SoundId=handle.fallback.Asset', '', 'Cold tier did not select or wait for fallback'),
        ('sound.Looped=true', 'sound.Looped=false', 'Bundled sound did not build a held, processed energy cue'),
        ('pitch=cue.StartSpeed+(cue.EndSpeed-cue.StartSpeed)*progress', 'pitch=cue.StartSpeed',
         'Fallback pulse restarted, exceeded mix or did not shape sustained playback'),
        ('  if pulseAge>openingPulseWindow then return false end\n', '', 'Stale pulse started opening after starter'),
        (' or pulseAge>sustainPulseWindow', '', 'Stale pulse started sustain after load'),
        ('age>=sustainCutoff or pulseAge', 'age>sustainCutoff or pulseAge', 'Sustain started at or after cutoff'),
        ('return handle.everStarted end', 'return handle.started end', 'Sustain load lost recording retirement'),
    ):
        assert source.count(old) == 1, old
        result = run(mix, audio_source=source.replace(old, new))
        assert result.returncode and diagnostic in result.stderr, (diagnostic, result.stderr)
    print('PASS 7 fallback, startup timing and recording retirement negative controls')
    for old, new, diagnostic in (
        ('not asset or prepared[asset]', 'not asset', 'Preview did not prepare the temporary cast level'),
        ('local equipped=enabled and equippedAsset', 'local equipped=equippedAsset', 'OFF kept prepared audio'),
        ('refreshPrepared(self.enabled) end', 'refreshPrepared(false) end', 'Turning sound back on did not restore current preview'),
    ):
        assert source.count(old) == 1, old
        result = run(mix, audio_source=source.replace(old, new))
        assert result.returncode and diagnostic in result.stderr, (diagnostic, result.stderr)
    without_auth = refresh_preview.replace('allowed and data.testBeamAvailable==true and ', '')
    result = run(mix, prepare_client=capability + without_auth)
    assert result.returncode and 'An unauthorized preview displaced or added to the equipped recording' in result.stderr, result.stderr
    print('PASS 4 prepared recording and preview authorization negative controls')
    for old, new, error in (
        ('if depth>limit then', 'if false then', 'Zoom silenced own cast'),
        ('math.max(14,distance,depth-extra)', '14', 'Zoom changed remote bearing or distance'),
        ('if extra>0 then', 'extra=500 if true then', 'Normal zoom boosted remote sound'),
        ('14,distance,depth-extra', '14,distance', 'Small zoom caused a gain jump'),
    ):
        assert source.count(old)==1
        result=run(mix,audio_source=source.replace(old,new))
        assert result.returncode and error in result.stderr, (error,result.stderr)
    print('PASS 4 zoom audio negative controls')

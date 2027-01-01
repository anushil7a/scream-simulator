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
local task,content
local queued,preloads={},{}
local function enablePreloads()
 task={spawn=function(callback)table.insert(queued,callback) end}
 content={PreloadAsync=function(_,sounds)table.insert(preloads,sounds) end}
end
local game={GetService=function(_,name)
 if name=="SoundService" then return soundService end
 if name=="ContentProvider" and content then return content end
 assert(name=="ReplicatedStorage")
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
mixer:Step(.1,.1,false,false,true)
check(nodes[2].MidGain< -5 and nodes[2].HighGain< -5 and nodes[2].LowGain==-3,"Warning did not carve out the beam's midrange")
mixer:Step(.2,.1,false,false,false)
check(nodes[2].MidGain< -5,"Warning filter lifted at impact")
for i=1,32 do mixer:Step(.2+i*.1,.1,false,false,false) end
check(nodes[2].MidGain==-3 and nodes[2].HighGain==-4,"Warning filter stuck on exploration")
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
 mixer:Remove(90) -- independent fixture session, reset the repeated sequence five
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
prepared_preload_checks = r'''
end)()
enablePreloads()
local mixer=Audio.new()
mixer:PrepareLocal(10,10)
local equipped=nodes[#nodes]
mixer:PrepareLocal(10,20)
local released=nodes[#nodes]
mixer:PrepareLocal(10,nil)
mixer:PrepareLocal(10,20)
local preview=nodes[#nodes]
mixer:PrepareLocal(10,20)
mixer:SetLevel("LOW")
assert(released.destroyed and #queued==3 and #preloads==0,"Expected deferred preload once per new prepared cue")
for _,callback in queued do callback() end
assert(#preloads==2 and #preloads[1]==1 and preloads[1][1]==equipped
 and #preloads[2]==1 and preloads[2][1]==preview,"Released cue was preloaded or live cue was omitted")
table.clear(queued)
mixer:PrepareLocal(10,30)
local pending=nodes[#nodes]
assert(#queued==1,"Changing preview did not queue a preload")
mixer:Destroy()
queued[1]()
assert(pending.destroyed and #preloads==2,"Destroyed mixer preloaded a cue")
for _,sound in {equipped,released,preview,pending} do
 assert(sound.Name=="PreparedBeamCue" and sound.plays==0 and sound.Volume==0,"Preload played a prepared cue")
end
print("PASS held beam preload is deferred, skips released cues, and runs once per retained sound")
'''
mix = (root/'src/StarterPlayer/StarterPlayerScripts/BeamAudioMix.luau').read_text()
client = (root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
clip_branch = client[client.index(' if kind=="SustainedBeam" then'):client.index(' local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart");if not root or (root.Position-pos).Magnitude>180 then return end')]
clip_call = clip_branch.split("sustainedBeams:Remove(id);")[1].split(";return")[0]
capability = client[client.index('function academy.testToolsAllowed()'):client.index('\ndevPanel=frame')]
refresh_preview = client[client.index('  function academy.refreshTesterTools()'):client.index('  connectClient(remotes:GetAttributeChangedSignal("TestToolsAvailable")')]

def run(mixer_source, clip=clip_call, audio_source=source, prepare_client=capability + refresh_preview, cases=checks):
    clip = clip.replace("attackAudio:", "mixer:").replace("os.clock()", "now")
    fixture = cases.replace('__CLIP_CALL__', clip).replace('__PREPARE_CLIENT__', prepare_client)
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
result=run(mix,cases=prepared_preload_checks)
assert result.returncode==0,result.stderr
print(result.stdout.strip())
accent_source=(root/'src/StarterPlayer/StarterPlayerScripts/BeamAccents.luau').read_text()
accent_source=accent_source.replace('require(script.Parent:WaitForChild("CombatAudioPosition"))',
                                    '(function()\n'+position_source+'\nend)()')
accent_checks=r'''
end)()
local beam={enabled=true,level="NORMAL"}
local gameMix={enabled=true,voiceActive=false,suppressed=false}
local fx=Audio.new(beam,gameMix)
local function plays()
 local count=0
 for _,v in fx.voices do count+=v.sound.plays end
 return count
end
local function sample(now)
 fx:Step(now)
 local volume=0
 for _,v in fx.voices do volume+=v.sound.Volume end
 assert(volume>=0 and volume<=.044001,"Accent exceeded shared budget")
 return volume
end
local signatures={}
for i=0,10 do
 local level=math.max(1,i*10)
 local at=i*6
 local prior=plays()
 fx:Pulse(44,at,12,true,level,8,i+1)
 local signature={}
 local regions,previous=0,0
 for frame=1,36 do
  local volume=sample(at+frame/120)
  local v=fx.voices[1]
  if previous==0 and volume>0 then regions+=1 end
  previous=volume
  table.insert(signature,string.format("%.4f/%.3f/%d/%d/%d",volume,v.sound.PlaybackSpeed,
   v.eq.LowGain,v.eq.MidGain,v.eq.HighGain))
 end
 assert(regions>0 and previous==0,"Silent or lingering accent")
 if i==3 then assert(regions==2,"Expected double crack") end
 if i==7 then assert(regions==3,"Expected three clicks") end
 local key=table.concat(signature,",")
 assert(not signatures[key],"Duplicate tier envelope and filtering")
 signatures[key]=true
 fx:Pulse(44,at+.35,14,true,level,8,i+1)
 assert(plays()==prior+(i==10 and 2 or 1),"Pulse replayed an onset")
end
local count=plays()
fx:Pulse(45,68,12,false,100,50,11)
fx:Pulse(45,68.1,12,false,100,10,11)
assert(plays()==count,"Distant cast played late")
fx:Pulse(46,69,12,false,100,26,11)
assert(plays()==count+1,"Remote helix should simplify to one layer")
fx:Pulse(47,69,12,false,20,9,11)
fx:Pulse(48,69,12,false,20,9,11)
fx:Pulse(49,69,12,false,20,9,11)
assert(plays()==count+3,"Unbounded remote voices")
fx:Pulse("test:9",69,12,true,100,2,1)
assert(plays()==count+5,"Remote voices starved local helix")
local normal=sample(69.09)
beam.warningGain=.49
assert(normal>0 and math.abs(sample(69.09)-normal*.49)<1e-6,"Accent masked boss warning")
beam.warningGain=nil
beam.level="LOW"
local low=sample(69.09)
gameMix.voiceActive=true
assert(sample(69.09)<low and low<normal,"Duck or LOW ignored")
gameMix.voiceActive=false
beam.enabled=false
assert(sample(69.1)==0,"Beam mute retained accents")
beam.enabled=true
beam.level="NORMAL"
fx:Pulse(55,70,12,true,30,1,4)
fx:Stop(55,70,3)
assert(sample(70.02)>0,"Stale end stopped current accent")
fx:Stop(55,70.02,4)
assert(sample(70.03)==0,"Matching end ignored")
local s=fx.feedback.sound
fx:Interrupt("SustainedNoHit",1,71)
assert(s.plays==0,"Empty air made a sound")
fx:Interrupt("SustainedCover",1,71)
fx:Interrupt("SustainedCover",1,71.05)
sample(71.06)
assert(s.plays==1 and s.Volume>0 and s.PlaybackSpeed<1,"Cover knock duplicated or missing")
fx:Interrupt("SustainedEvaded",1,71.2)
sample(71.3)
assert(s.plays==2 and s.Volume>0 and s.PlaybackSpeed>1,"Evaded sound indistinguishable from cover")
gameMix.enabled=false
sample(71.31)
fx:Interrupt("SustainedCover",2,72)
assert(s.Volume==0 and s.plays==2,"Game sounds OFF ignored")
gameMix.enabled=true
gameMix.suppressed=true
count=plays()
fx:Pulse(66,73,12,true,100,1,7)
fx:Interrupt("SustainedCover",3,73)
assert(s.plays==2 and plays()==count,"Calibration leaked an accent")
gameMix.suppressed=false
fx:Clear()
fx.voices[1].sound.IsLoaded=false
fx:Pulse(66,74,12,true,30,1,8)
fx.voices[1].sound.IsLoaded=true
fx:Pulse(66,74.1,12,true,30,1,8)
assert(plays()==count,"Cold load queued a late transient")
fx:Destroy()
fx:Destroy()
for _,n in nodes do
 if n.class=="Sound" then
  if n==fx.feedback.sound then
   assert(n.SoundId=="rbxasset://sounds/impact_explosion_03.mp3" and not n.Looped,"Changed cover feedback")
  else
   assert(n.SoundId=="rbxasset://sounds/impact_explosion_03.mp3" and n.Looped and n.PlaybackRegionsEnabled
    and n.LoopRegion.Min==.5090930 and n.LoopRegion.Max==.6034921,"Launch must omit both the menu and impact onset")
  end
  assert(n.destroyed,"Leaked accent")
 elseif n.class=="Part" then
  assert(n.destroyed and not n.CanQuery and not n.CanTouch and not n.CanCollide,"Leaked or physical anchor")
 end
end
print("PASS eleven accent envelopes, interruption identity, settings, concurrency, range, teardown. Mocked sounds only.")
'''
normal=client[client.index('  attackAudio:Pulse(id,os.clock(),pos,'):client.index('\n  return',client.index('  attackAudio:Pulse(id,os.clock(),pos,'))]
preview=client[client.index('   attackAudio:Pulse(key,now,pos,'):client.index('\n  end',client.index('   attackAudio:Pulse(key,now,pos,'))]
interruption=client[client.index(' if kind=="SustainedCover" or'):client.index(' if kind=="SustainedHit" then')]
accent_checks+=r'''
local attackAudio={accents=Audio.new(beam,gameMix)}
local selected={}
function attackAudio:Pulse(_,_,_,_,tier) table.insert(selected,tier) end
local p={UserId=9,GetAttribute=function(_,name)if name=="SustainedActive" then return true end return 3 end}
local style={level=1}
local id,pos,attackLevel,distance,audioSequence=9,12,100,8,3
'''+normal+r'''
assert(selected[1]==1 and attackAudio.accents.voices[2].sound.plays==1,"Milestone replaced equipped style or lost second sweep")
local key,now,tier="test:9",os.clock(),30
'''+preview+r'''
assert(selected[2]==30 and attackAudio.accents.voices[3].sound.plays==1,"Test Beam lost preview tier")
local hitFeedback={sequence=1,discardedThrough=1,total=0}
local academy={}
local function receive(kind,id,aura)
'''+interruption+r'''
end
receive("SustainedCover",2,0)
receive("SustainedNoHit",3,0)
assert(attackAudio.accents.feedback.sound.plays==0,"Stale or empty contact produced feedback")
receive("SustainedCover",3,0)
receive("SustainedCover",3,0)
receive("SustainedEvaded",3,0)
assert(attackAudio.accents.feedback.sound.plays==2,"Interruptions duplicated or lost")
attackAudio.accents:Destroy()
print("PASS live client source slices with mocked mixer and events")
'''
result=run(mix,audio_source=accent_source,cases=accent_checks)
assert result.returncode == 0,result.stderr
print(result.stdout.strip())
bank_env=r'''
local platformType=typeof
local function typeof(x) return if x==game then "Instance" else platformType(x) end
local shared={WaitForChild=function(_,name)assert(name=="SoundBank");return "bank"end}
local services=game.GetService
game.GetService=function(self,name)
 if name=="ReplicatedStorage" then return {WaitForChild=function(_,n)assert(n=="Shared");return shared end} end
 return services(self,name)
end
local function require(name)
 assert(name=="bank")
 return {asset=function(key)
  assert(key:match("^beam%d%d%d$"))
  return "rbxassetid://9000"..key:sub(-3)
 end}
end
'''
bank_tests=r'''
end)()
enablePreloads()
local beam={enabled=true,level="NORMAL"}
local gameMix={enabled=true}
local fx=Audio.new(beam,gameMix)
assert(#queued==1 and #preloads==0,"Expected one deferred launch preload")
queued[1]()
assert(#preloads==1 and #preloads[1]==11,"Expected all prepared beam accents in one preload")
local loaded={}
for _,sound in preloads[1] do
 assert(sound.Name=="PreparedBeamAccent" and sound.Parent==soundService and sound.plays==0
  and sound.Volume==0 and not loaded[sound],"Unexpected sound or playback in launch preload")
 loaded[sound]=true
end
local function step(t)
 fx:Step(t)
 local audible,total=0,0
 for _,sound in nodes do
  if sound.IsPlaying then audible+=1;total+=sound.Volume end
 end
 assert(audible<=3 and total<=.044001,"Authored launch bypassed shared budget")
 return total
end
for i=0,10 do
 local level=math.max(1,i*10)
 local source=fx.samples[level]
 assert(loaded[source],"A prepared beam accent was not preloaded")
 assert(source.SoundId==string.format("rbxassetid://9000%03d",level),"Incorrect beam key")
 assert(source.Parent==soundService and source.Volume==0 and source.plays==0)
 source.TimeLength=.32+.05*i
 local now=i*6
 fx:Pulse(10,now,12,true,level,7,i)
 local v=fx.voices[1]
 assert(v.sound==source and v.fallback and not v.fallback.IsPlaying)
 assert(source.Parent==v.anchor and source.PlaybackSpeed==1 and source.TimePosition==0 and not source.Looped and not source.PlaybackRegionsEnabled)
 assert(source.plays==1 and step(now+.06)>.04399,"Dry sample missing or competing with another layer")
 fx:Pulse(10,now+.1,13,true,level,7,i)
 assert(source.plays==1 and source.Parent.Position==13,"Pulse replayed or failed to spatialize")
 local tail=step(now+source.TimeLength-.025)
 assert(tail>.020 and tail<.024,"Sample cut off at procedural life or missing release")
 assert(step(now+source.TimeLength+.005)==0 and not source.IsPlaying and source.Parent==soundService)
 fx:Pulse(10,now+.98,14,true,level,7,i)
 assert(source.plays==1,"Expired sample played late")
end
local cold=fx.samples[20]
cold.IsLoaded=false
fx:Pulse(11,90,12,true,20,8,1)
local fallback=fx.voices[1].sound
assert(fallback.SoundId=="rbxasset://sounds/impact_explosion_03.mp3" and step(90.06)>0)
cold.IsLoaded=true
fx:Pulse(11,90.08,12,true,20,8,1)
assert(fx.voices[1].sound==fallback and not cold.IsPlaying,"Late clip replaced active fallback")
fx:Stop(11,90.09,1)
fx:Pulse(11,91,12,true,20,8,2)
assert(cold.IsPlaying and not fallback.IsPlaying)
fx:Pulse(12,91,12,false,20,8,1)
assert(fx.voices[2].sound~=cold and cold.Parent==fx.voices[1].anchor,"Remote stole local clip")
fx:Pulse(13,91,12,false,70,8,1)
assert(step(91.08)>0)
beam.level="LOW"
assert(step(91.09)<=.026001)
gameMix.voiceActive=true
assert(step(91.10)<=.010401)
beam.warningGain=.5
assert(step(91.11)<=.005201)
gameMix.suppressed=true
assert(step(91.12)==0 and not cold.IsPlaying)
gameMix.suppressed=false
fx:Pulse(11,92,12,true,20,8,3)
assert(cold.IsPlaying)
fx:Stop(11,92.05,3)
assert(not cold.IsPlaying and cold.Parent==soundService)
fx:Pulse(11,93,12,true,20,8,4)
fx:Remove(11)
assert(not cold.IsPlaying and cold.Volume==0)
fx.samples[40].TimeLength=0
fx:Pulse(12,94,12,true,40,8,2)
assert(fx.voices[1].sound==fallback,"Denied clip did not fall back")
fx:Clear()
fx:Pulse(11,95,12,true,20,8,5)
beam.enabled=false
assert(step(95.05)==0 and not cold.IsPlaying)
fx:Destroy()
for _,obj in nodes do
 if obj.class=="Part" or obj.class=="Sound" then assert(obj.destroyed and not obj.IsPlaying,"Leaked prepared launch") end
end
local cancelled=Audio.new(beam,gameMix)
assert(#queued==2,"Expected a deferred preload for a new accent pool")
cancelled:Destroy()
queued[2]()
assert(#preloads==1,"Destroyed accent pool ran its preload")
print("PASS 11 original beam keys, deferred preload and teardown, release tails, denials, cold fallback, shared budget, speech, warning and mute")
'''
result=run(mix,audio_source=bank_env+accent_source,cases=bank_tests)
assert result.returncode==0,result.stderr
print(result.stdout.strip())
contour_checks='''
end)()
local Accents=(function()
'''+accent_source+r'''
end)()
local beam=Audio.new()
local fx=Accents.new(beam,{enabled=true})
-- Isolate the held signal from launch accents, so deliberately different
-- launch weights and sustained colour must come from the body itself.
local bodies={}
for i=0,10 do
 local level=math.max(1,i*10)
 local peak,late,lateTreble=0,0,0
 local trace={}
 for frame=0,216 do
  local now=frame/60
  if frame%6==0 then
   assert(beam:Pulse(83,now,12,true,10,8,i+10))
   beam:SetBeamTier(83,i+10,level,nil)
  end
  beam:Step(now,1/60,false)
  local h=beam.entries[83].sound
  if frame>3 and frame<=18 then
   peak=math.max(peak,h.sound.Volume)
   if frame%3==0 then table.insert(trace,string.format("%.2f",h.tone.LowGain)) end
  elseif frame>156 then
   late+=h.sound.Volume
   lateTreble+=h.tone.HighGain
  end
 end
 local profile=table.concat(trace,"/")
 assert(peak>0 and late/60<peak*.79,"Sustained beam never yielded to the launch at level "..level)
 assert(lateTreble/60< -2.5,"Extended beam stayed too bright at level "..level)
 assert(not bodies[profile],"Tiers share an identical low-band launch at level "..level)
 bodies[profile]=true
 beam:Clear()
end
local signatures={}
local function fire(id,now,tier,sequence)
 assert(beam:Pulse(id,now,12,true,10,8,sequence))
 fx:Pulse(id,now,12,true,tier,8,sequence)
end
for i=0,10 do
 local level=math.max(1,10*i)
 local at=6*i
 fire(44,at,level,i)
 local h=beam.entries[44].sound
 assert(h.tone and h.tone.Parent==h.sound,"Missing per-cast filter")
 local samples={}
 for frame=1,90 do
  local now=at+frame/60
  if frame%6==0 then fire(44,now,level,i) end
  beam:Step(now,1/60,false)
  fx:Step(now)
  assert(h.sound.PlaybackSpeed==1 and h.sound.SoundId==settings.AssetForLevel(10),"Recording changed")
  assert(h.sound.Volume>0 and h.sound.Volume<=settings.TotalVolume*settings.LocalMultiplier+.00001,"Unsafe contour gain")
  assert(h.tone.LowGain<=0 and h.tone.MidGain<=0 and h.tone.HighGain<=0,"Filter boosted signal")
  if frame>24 then table.insert(samples,string.format("%.2f",h.sound.Volume)) end
 end
 local key=table.concat(samples,",")
 assert(not signatures[key] and h.sound.plays==1,"Held tier lost rhythm or replayed")
 signatures[key]=true
 local prior=h.sound.Volume
 beam:Stop(44,at+1.5,i)
 for frame=1,8 do
  beam:Step(at+1.5+frame/60,1/60,false)
  assert(h.sound.Volume<prior,"Release pumped")
  prior=h.sound.Volume
 end
 beam:Clear()
 fx:Clear()
end
fire(44,70,80,71)
fx.voices[2].sound.IsLoaded=false
fire(45,70,80,71)
local a,b=beam.entries[44].sound,beam.entries[45].sound
fx:Step(70.22)
beam:Step(70.23,.01,false)
assert(a.sound.Volume<b.sound.Volume*.6,"Live onset failed to open space")
fx:Step(70.31)
fire(44,70.31,80,71)
fire(45,70.31,80,71)
fx:Pulse(46,70.32,12,true,80,8,1)
fx:Step(70.54)
beam:Step(70.55,.01,false)
assert(a.sound.Volume==b.sound.Volume,"Reused voice ducked unrelated beam")
beam:Clear()
fx:Clear()
local prior=fx.voices[1].sound.plays
local function remote(now,level,distance)
 beam:Pulse(88,now,12,false,10,distance,72)
 fx:Pulse(88,now,12,false,level,distance,72)
 beam:Step(now+.04,.04,false,fx.gameplay.suppressed)
 fx:Step(now+.04)
end
remote(80,80,50)
local held=beam.entries[88].sound
assert(held.tone and held.tone.MidGain==-2 and held.sound.plays==1,"Distant held filter missing")
remote(80.1,10,10)
assert(held.tone.MidGain==-2 and held.sound.plays==1,"Moving closer lost the original tier")
beam:SetEnabled(false)
remote(80.2,10,10)
beam:SetEnabled(true)
remote(80.3,10,10)
assert(beam.entries[88].sound.tone.MidGain==-2,"Unmute lost original tier")
assert(fx.voices[1].sound.plays==prior,"Late transient after entering range or unmuting")
beam:Clear()
fx:Clear()
fx.gameplay.suppressed=true
remote(81,80,10)
assert(beam.entries[88].sound.tone and beam.entries[88].sound.sound.plays==0,"Calibration lost filter or started audio")
fx.gameplay.suppressed=false
remote(81.1,80,10)
assert(fx.voices[1].sound.plays==prior and beam.entries[88].sound.sound.plays==1,"Late transient or missing body after calibration")
beam:Clear();fx:Clear()
-- Reordered and duplicate updates are deliberately injected here. Ended
-- casts must not displace a newer body or play another launch accent.
do
 local function send(id,t,seq)
  local result=beam:Pulse(id,t,12,true,1,6,seq)
  fx:Pulse(id,t,12,true,1,6,seq)
  return result
 end
 local function finish(id,t,seq)
  beam:Stop(id,t,seq)
  fx:Stop(id,t,seq)
 end
 local function advance(t)
  beam:Step(t,.08,false);fx:Step(t)
 end
 local function launches()
  local sum=0
  for _,voice in fx.voices do sum+=voice.sound.plays end
  return sum
 end
 assert(send(8,0,1));advance(.1)
 finish(8,.15,1);advance(.5)
 assert(not send(8,.6,1),"Duplicate pulse replayed an ended cast")
 assert(send(8,1,3));advance(1.1)
 local live=beam.entries[8];local played=launches()
 assert(not send(8,1.2,2) and beam.entries[8]==live and launches()==played,"Older pulse replaced current cast")
 finish(8,1.3,2)
 assert(send(8,1.31,3) and not live.stopped,"Old stop silenced current cast")
 finish(8,1.4,3);advance(7)
 assert(not send(8,7.1,3) and launches()==played,"Expired accent replayed")
 assert(send("test:8",7.2,1),"Test and regular beam share a sequence")
 finish(9,7.3,2)
 assert(not send(9,7.4,2),"Missed opening bypassed end")
 for i=0,50 do send(8,8+i*.1,4);advance(8+i*.1+.01) end
 assert(not beam.entries[8] and not send(8,13.2,4),"Continuous pulses escaped maximum lifetime")
 assert(send(8,14,5));advance(14.1)
 played=launches()
 beam:SetEnabled(false);advance(14.2);beam:SetEnabled(true)
 assert(send(8,14.3,5) and launches()==played,"Unmute lost the live body or repeated the launch")
 beam:SetEnabled(false);finish(8,14.4,5);beam:SetEnabled(true)
 assert(not send(8,14.5,5),"Mute erased server stop")
 assert(send(8,15,6));advance(15.1)
 beam:SetEnabled(false);advance(15.2);beam:SetEnabled(true)
 assert(send(8,19.35,6));advance(19.8)
 assert(not beam.entries[8] and not send(8,19.9,6),"Unmute extended absolute lifetime")
 beam:Remove(8);fx:Remove(8)
 assert(send(8,20,1) and launches()>played,"Fresh player could not restart at sequence one")
 assert(send("test:8",20,2))
 assert(beam:Pulse(11,20,12,false,1,6,17))
 advance(20.1)
 beam:Clear("respawn");fx:Clear(true)
 assert(not send(8,20.2,1) and not send("test:8",20.2,2),"Respawn revived old character audio")
 assert(beam:Pulse(11,20.2,12,false,1,6,17),"Respawn blocked a live remote cast")
 assert(send(8,20.3,2) and send("test:8",20.3,3),"Respawn blocked fresh casts")
 finish(8,20.5,2);advance(20.8)
 assert(not send(8,20.4,2),"Old timestamp bypassed stop")
 assert(send(8,21,3))
 assert(not beam:Pulse(8,21.1,12,true,1,6),"Legacy event displaced sequenced sound")
 finish(8,22,3);advance(22)
 assert(not beam.entries[8],"Late Stop extended an expired voice")
 beam:Clear("respawn",8,4)
 assert(not send(8,22.2,4) and send(8,22.3,5),"Pre-acknowledgement respawn guard failed")
 beam:Clear();fx:Clear()
 assert(not next(beam.casts) and not next(fx.seen),"Hard reset leaked sequence history")
end
-- Quiet input precedes the server stop. Keep the speaking budget across
-- that interval, and release it again when the local cast leaves the mix.
for step=1,24 do
 local time=82+step/60
 if step==1 or step%6==0 then
  beam:Pulse(81,time,12,true,1,5,15)
  fx:Pulse(81,time,12,true,60,5,15)
 end
 local speaking=step<=15
 fx.gameplay.voiceActive=speaking
 beam:Step(time,1/60,speaking);fx:Step(time)
 if step>=16 then
  assert(beam.entries[81].sound.sound.Volume<=settings.LowVolume*settings.LocalMultiplier*.41,"Body surged before end")
  assert(fx.voices[1].sound.Volume<=.010401,"Harmonic surged before end")
 end
end
beam:Stop(81,82.41,15);fx:Stop(81,82.41,15)
beam:Step(82.65,.24,false);fx:Step(82.65)
assert(not beam.voiceHeld and beam.count==0,"Voice hold leaked past the local cast")
beam:Pulse(81,82.8,12,true,1,5,16)
beam:Step(82.83,.03,true,false,false,false)
assert(beam.voiceHeld,"Missing conservative duck before Hold replication")
local quietDuck=beam.duck
beam:Step(82.95,.12,false,false,false,true)
assert(quietDuck<1 and not beam.voiceHeld and beam.duck>quietDuck,"Hold latched speech for the whole cast")
beam:Clear();fx:Clear()
-- A slow or short equipped recording must resolve its held texture from
-- the actual beam. A cold starter may join the existing sweep, never replay it.
for i,mode in ipairs({"slow","short","starter","late"}) do
 local t=84+3*i
 local function cast(time)
  beam:Pulse(20,time,12,true,if i<3 then 10 else 1,5,i)
  fx:Pulse(20,time,12,true,90,5,i)
 end
 cast(t)
 local h=beam.entries[20].sound
 local s=h.sound
 s.IsLoaded=mode=="short"
 beam:Step(t+.05,.05,false);fx:Step(t+.05)
 if mode=="short" then
  assert(s.SoundId==settings.AssetForLevel(10) and s.PlaybackSpeed==1)
  s.IsPlaying=false;s.finish()
  beam:Step(t+.11,.06,false);fx:Step(t+.11)
 end
 if mode=="late" then
  for pulse=1,19 do
   cast(t+pulse*.2);beam:Step(t+pulse*.2,.2,false);fx:Step(t+pulse*.2)
  end
  s.IsLoaded=true;beam:Step(t+3.86,.06,false);fx:Step(t+3.86)
  assert(s.plays==0 and not fx.voices[1].sound.IsPlaying,"Late fallback started at cutoff")
 else
  if mode=="starter" then s.IsLoaded=true end
  cast(t+.12);beam:Step(t+.12,.07,false);fx:Step(t+.12)
  cast(t+.24);beam:Step(t+.24,.12,false);fx:Step(t+.24)
  s.IsLoaded=true
  beam:Step(t+.27,.03,false);fx:Step(t+.27)
  cast(t+.36);beam:Step(t+.36,.09,false);fx:Step(t+.36)
  assert(h.fallback==settings.FallbackForLevel(90) and s.Looped and s.IsPlaying,"Incorrect held tier: "..mode)
  if mode=="starter" then assert(fx.voices[1].sound.Volume>0,"Cold starter lost its harmonic") end
 end
 beam:Clear();fx:Clear()
end
local timbres={}
for i=0,10 do
 local level=math.max(1,i*10)
 local at=100+i*6
 local function pulse()
  assert(beam:Pulse(22,at,12,true,1,6,i))
  fx:Pulse(22,at,12,true,level,6,i)
 end
 pulse()
 local handle=beam.entries[22].sound
 local tone=fx.voices[1].sound
 local count=tone.plays
 local pitches={}
 for frame=1,65 do
  at+=1/60
  if frame%6==0 then pulse() end
  beam:Step(at,1/60,false);fx:Step(at)
  assert(handle.sound.Volume<=settings.TotalVolume*settings.LocalMultiplier and tone.Volume<=.044001,"Excess gain")
  if frame%6==0 then table.insert(pitches,string.format("%.3f",handle.sound.PlaybackSpeed)) end
 end
 local key=table.concat(pitches,",")
 assert(not timbres[key],"Starter ignored the visual unlock level")
 timbres[key]=true
 local span=handle.sound.LoopRegion
 assert(span.Max-span.Min<.11 and span.Min>.1,"Legacy explosion loop still audible")
 assert(tone.plays==count and tone.Volume>0 and tone.IsPlaying,"Missing or retriggered harmonic layer")
 local prior=handle.sound.Volume
 beam:Stop(22,at,i);fx:Stop(22,at,i)
 local previousTone=tone.Volume
 for frame=1,9 do
  fx.gameplay.voiceActive=frame==1
  beam:Step(at+frame/60,1/60,false);fx:Step(at+frame/60)
  assert(handle.sound.Volume<prior,"Fallback release pumped")
  assert(tone.Volume<=previousTone,"Harmonic rebounded when voice ducking ended")
  previousTone=tone.Volume
  prior=handle.sound.Volume
 end
 assert(not tone.IsPlaying and tone.Volume==0,"Stuck harmonic layer")
 beam:Clear();fx:Clear()
end
beam:Destroy()
fx:Destroy()
print("PASS eleven distinct held rhythms, starter sweeps, EQ limits, release and isolated onset ducking (mock)")
'''
result=run(mix,cases=contour_checks)
assert result.returncode==0,result.stderr
print(result.stdout.strip())
if '--negative-controls' in sys.argv:
    result=run(mix,audio_source=source.replace(' or prepared[asset]~=sound',''),cases=prepared_preload_checks)
    assert result.returncode and 'Released cue was preloaded or live cue was omitted' in result.stderr,result.stderr
    result=run(mix,audio_source=bank_env+accent_source.replace('    if self.destroyed then return end\n',''),cases=bank_tests)
    assert result.returncode and 'Destroyed accent pool ran its preload' in result.stderr,result.stderr
    print('PASS 2 prepared beam preload lifecycle negative controls')
    for old,new,error in (
        ('old and old.sequence==sequence','false','Pulse replayed an onset'),
        ('distance<=RANGE','distance<=100','Distant cast played late'),
        ('self.interruptions[kind]==sequence','false','Cover knock duplicated or missing'),
    ):
        assert accent_source.count(old)==1
        result=run(mix,audio_source=accent_source.replace(old,new),cases=accent_checks)
        assert result.returncode and error in result.stderr,result.stderr
    print('PASS 3 accent replay, distance and interruption negative controls')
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
        ('handle.lastSpeed=pitch;handle.lastGain=power', 'pitch=cue.StartSpeed;handle.lastSpeed=pitch;handle.lastGain=power',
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

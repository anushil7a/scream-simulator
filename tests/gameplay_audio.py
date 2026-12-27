"""Actual gameplay audio adapter with mocked Roblox instances, not real playback."""
from pathlib import Path
import subprocess
import tempfile
root=Path(__file__).resolve().parents[1]
source=(root/'src/StarterPlayer/StarterPlayerScripts/GameplayAudio.luau').read_text()
setup='''local RealMix=require("../src/StarterPlayer/StarterPlayerScripts/CueAudioMix")
local original=require("../src/ReplicatedStorage/Shared/GameplayAudioConfig")
local settings=table.clone(original)
settings.Asset=function(kind)return settings.Cues[kind] and "rbxassetid://123" end
local nodes={}
local Instance={new=function(class)
 local node={class=class,plays=0,stops=0,destroys=0}
 function node:Play()
  self.plays+=1;self.playing=true;self.volumeAtPlay=self.Volume;self.totalAtPlay=0
  for _,other in ipairs(nodes)do if other.playing then self.totalAtPlay+=other.Volume end end
 end
 function node:Stop()self.stops+=1;self.playing=false end
 function node:Destroy()self.destroys+=1;self.Parent=nil end
 table.insert(nodes,node);return node
end}
local soundService={};local workspace={}
local jobs={};local waits=0;local attempts=0;local failAll=false;local duringLoad
local task={spawn=function(fn)table.insert(jobs,fn)end,wait=function()waits+=1 end}
local content={PreloadAsync=function(_,assets,callback)
 attempts+=1
 if duringLoad then local fn=duringLoad;duringLoad=nil;fn() end
 callback(assets[1],failAll and "Failure" or "Success")
end}
local function loadJobs()
 local pending=jobs;jobs={}
 for _,fn in ipairs(pending)do fn()end
end
local game={GetService=function(_,name)
 if name=="SoundService" then return soundService end
 if name=="ContentProvider" then return content end
 local shared={GameplayAudioConfig="settings",WaitForChild=function(self,key)return assert(self[key],key) end}
 return {Shared=shared,WaitForChild=function(self,key)return assert(self[key],key) end}
end}
local script={Parent={WaitForChild=function()return "mix" end}}
local require=function(name)return name=="settings" and settings or RealMix end
local Enum={RollOffMode={InverseTapered="tapered"},AssetFetchStatus={Success="Success"}}
local Vector3={one={}}
local originalTypeof=typeof
local typeof=function(value)return value==game and "Instance" or originalTypeof(value) end
local Audio=(function()
'''
checks='''
end)()
local checks=0;local function check(ok,msg)assert(ok,msg);checks+=1 end
local mixer=Audio.new()
check(#nodes==2 and nodes[1].class=="SoundGroup" and nodes[2].Parent==nodes[1],"Cue group/EQ missing")
check(nodes[1].Volume==settings.GroupVolume and nodes[2].MidGain<0,"Voice-friendly mix missing")
check(settings.Cues.Launch and settings.Fallbacks.Launch and not settings.Cues.Launch.Spatial,
 "Beam ignition bypassed the shared gameplay mixer")
check(not mixer:Play("Hit",0) and #nodes==2,"Cold cue allocated before preload")
local cueCount=0
for _ in pairs(settings.Cues) do cueCount+=1 end
loadJobs();check(attempts==cueCount,"Configured cues not preloaded once")
check(mixer:Play("Hit",0),"Nonspatial hit did not play")
local hit=nodes[3]
check(hit.Parent==soundService and hit.SoundGroup==nodes[1],"Hit used a world emitter")
check(hit.volumeAtPlay>0 and hit.volumeAtPlay<=settings.TotalVolume,"Short cue started silently pending a render frame")
mixer:Step(.1,.1)
check(hit.plays==1 and hit.volumeAtPlay>0,"Long frame restarted or erased cue onset")
check(hit.SoundId=="rbxassetid://123" and hit.plays==1 and not hit.Looped and hit.PlaybackSpeed==1 and hit.PlayOnRemove==false,"Cue playback defaults")
check(mixer:Play("Dodge",.1,42),"Dodge did not play")
local anchor,sound=nodes[4],nodes[5]
check(anchor.Position==42 and anchor.CanQuery==false and anchor.CanTouch==false and anchor.CanCollide==false and anchor.CastShadow==false,"Emitter altered geometry")
check(sound.Parent==anchor and sound.SoundGroup==nodes[1] and sound.RollOffMaxDistance==settings.Range,"Spatial cue unbounded/ungrouped")
check(sound.volumeAtPlay>0 and sound.totalAtPlay<=settings.TotalVolume+.000001,"New playback escaped gain budget before older cues were reduced")
mixer:Step(.12,.02);check(hit.plays==1 and sound.plays==1,"Gain updates restarted recordings")
mixer:SetContext(false,true)
check(hit.stops==1 and hit.destroys==1 and sound.stops==1 and anchor.destroys==1,"Suppression leaked cue nodes")
mixer:SetContext(false,false);mixer:Play("LevelUp",1);local reward=nodes[6]
mixer:SetEnabled(false)
check(reward.stops==1 and reward.destroys==1,"Mute retained reward")
mixer:Destroy();mixer:Destroy()
check(nodes[1].destroys==1,"Group cleanup was missing or repeated")
check(not mixer:Play("Hit",10),"Queued call revived adapter")
failAll=true;local failed=Audio.new();local before=attempts;local previousWaits=waits
loadJobs();check(attempts-before==cueCount*3 and waits-previousWaits==cueCount*2,"Failed preload retries were not bounded")
check(not failed:Play("Hit",10) and #failed.entries==0,"Failed asset allocated a sound")
failed:Destroy();failAll=false
local cancelled=Audio.new();before=attempts;cancelled:Destroy();loadJobs()
check(attempts==before,"Queued preload ran after teardown")
local interrupted=Audio.new();duringLoad=function()interrupted:Destroy()end;before=attempts;loadJobs()
check(attempts==before+1 and not interrupted:Play("Hit",10),"Late successful preload revived destroyed audio")
local muted=Audio.new();muted:SetEnabled(false);before=#nodes;loadJobs()
check(#nodes==before and not muted:Play("Hit",20),"Late preload played despite mute")
muted:SetEnabled(true);check(muted:Play("Hit",21),"Muted preload could not serve a fresh request")
muted:Destroy()
local suppressed=Audio.new();suppressed:SetContext(false,true);before=#nodes;loadJobs()
check(#nodes==before and not suppressed:Play("Hit",30),"Late preload played during calibration")
suppressed:SetContext(false,false);check(suppressed:Play("Hit",31),"Calibrated preload could not serve a fresh request")
suppressed:Destroy()
settings.Asset=function(kind)
 if kind=="Hit" then return settings.Fallbacks.Hit.Asset end
end
local fallback=Audio.new()
check(fallback:Play("Hit",40),"Packaged hit fallback did not play")
local fallbackSound=nodes[#nodes]
check(fallbackSound.SoundId==settings.Fallbacks.Hit.Asset and fallbackSound.PlaybackSpeed==settings.Fallbacks.Hit.Speed,
 "Packaged fallback lost its tuned playback speed")
fallback:Destroy()
settings.Asset=function(kind)return settings.Fallbacks[kind] and settings.Fallbacks[kind].Asset end
local ignition=Audio.new()
ignition:SetContext(true,false)
check(ignition:Play("Launch",50),"Ready ignition was not played")
local launch=nodes[#nodes]
check(launch.SoundGroup and launch.SoundGroup.Name=="QuietGameplayEffects" and launch.Parent==soundService
 and launch.SoundId==settings.Fallbacks.Launch.Asset and launch.PlaybackSpeed==1.28,"Ignition lost the grouped stock sound")
check(math.abs(launch.volumeAtPlay-settings.TotalVolume*settings.VoiceDuck)<.000001,"Ignition did not duck before Play")
check(ignition:Play("Hit",50.02),"Launch exhausted the mix")
local layered=nodes[#nodes]
check(layered.totalAtPlay<=settings.TotalVolume*settings.VoiceDuck+.000001,"Ignition and confirmed hit exceeded the shared ducked limit")
ignition:SetContext(true,true)
check(launch.stops==1 and layered.stops==1 and not ignition:Play("Launch",51),"Calibration did not silence ignition")
ignition:SetContext(false,false);ignition:SetEnabled(false)
check(not ignition:Play("Launch",52),"Muted ignition played")
ignition:Destroy()
local interaction=Audio.new()
interaction:SetContext(true,false,true)
check(interaction:Play("MenuClick",60),"Packaged menu cue did not play without a mic")
local click=nodes[#nodes]
check(click.SoundId==settings.Fallbacks.MenuClick.Asset and click.SoundGroup and click.Parent==soundService
 and click.PlaybackSpeed==1.46 and click.volumeAtPlay<=settings.TotalVolume*settings.VoiceDuck*.17,"Menu cue escaped the quiet local mix")
check(interaction:ObserveReceipt("bossReceipt","Boss reward",60.02),"Confirmed receipt did not play")
local receipt=nodes[#nodes]
check(receipt.PlaybackSpeed==.88 and receipt.totalAtPlay<=settings.TotalVolume*settings.VoiceDuck+.000001,"Receipt was indistinct or escaped the shared mix")
interaction:SetEnabled(false)
check(click.stops==1 and receipt.stops==1,"Gameplay mute left an interaction cue playing")
interaction:SetEnabled(true)
local pitches={[click.PlaybackSpeed]=true}
for i,kind in ipairs({"MenuOpen","MenuClose","MenuTab"}) do
 local now=61+i
 check(interaction:Play(kind,now),"Missing navigation sound "..kind)
 local sound=nodes[#nodes]
 check(not pitches[sound.PlaybackSpeed] and sound.SoundId==click.SoundId and sound.volumeAtPlay>0 and sound.volumeAtPlay<=settings.TotalVolume*settings.VoiceDuck*.21,"Navigation sound repeated or exceeded voice budget")
 local pitch=sound.PlaybackSpeed
 pitches[pitch]=true
 interaction:Step(now+.05,.05)
 check((kind=="MenuOpen" and sound.PlaybackSpeed>pitch or kind~="MenuOpen" and sound.PlaybackSpeed<pitch) and sound.plays==1,"Directional pitch bend missing")
 check(not interaction:Play("MenuClick",now+.03),"Shared navigation cooldown bypassed")
 interaction:Step(now+.25,.25)
 check(sound.stops==1,"Navigation tail outlived cooldown")
end
check(interaction:Play("MenuOpen",65),"Opening cue unavailable")
check(not interaction:Play("MenuTab",65.03),"Rapid tab bypassed opening cooldown")
check(interaction:Play("MenuTab",65.23),"Tab did not recover after opening cooldown")
check(interaction:Play("DailyOpen",65.24),"Recent click swallowed Daily")
local gift=nodes[#nodes]
interaction:Step(65.35,.11)
check(gift.PlaybackSpeed==1.79 and gift.plays==1 and gift.Volume>0,"Daily lost its soft rising cue")
check(interaction:Play("DailyClaim",66),"Daily confirmation silent without microphone")
check(interaction:Play("Dodge",66,12),"Remote roll suppressed without microphone")
check(interaction:Play("SelfDodge",66.01),"Other player swallowed my dodge")
local dash=nodes[#nodes]
check(dash.Parent==soundService and dash.TimePosition==.55 and dash.plays==1,"Local dodge audible only at camera or played raw transient")
interaction:Step(66.08,.07)
check(dash.PlaybackSpeed<1.77 and dash.Volume>dash.volumeAtPlay,"Dodge lacks swish envelope")
for _,kind in {"Sprint","Takeoff","Touchdown"} do
 check(interaction:Play(kind,66.11),"Missing movement cue "..kind)
end
interaction:SetContext(false,true)
check(#interaction.entries==0 and not interaction:Play("SelfDodge",66.9),"Calibration bypassed action mute")
interaction:SetContext(false,false,true)
interaction:SetEnabled(false)
check(not interaction:Play("MenuClose",67) and not interaction:Play("DailyOpen",67) and not interaction:Play("SelfDodge",67),"Mute allowed feedback")
interaction:Destroy()
local tier=Audio.new()
tier:SetContext(false,false,true)
check(not tier:ObserveLevel(9,false,70),'Profile played an unlock')
check(tier:ObserveLevel(10,false,71),'Earned Beam was silent without mic')
local chime=nodes[#nodes]
check(chime.Name=='GameplayBeamUnlock' and chime.plays==1 and chime.volumeAtPlay>0,'Unlock used ordinary level cue')
check(not tier:ObserveLevel(10,false,71.05),'Repeated state replayed unlock')
local pitch=chime.PlaybackSpeed
for i=1,3 do
 tier:Step(71+i*.14+.01,.14)
 check(chime.plays==i+1 and chime.stops==i and chime.PlaybackSpeed>pitch,'Unlock chime lost rising note')
 pitch=chime.PlaybackSpeed
end
tier:Step(71.6,.17)
check(chime.plays==4,'Unlock kept ringing')
for i,t in {71.69,71.82,71.97} do
 tier:Step(t,.14)
 check(chime.plays==i+4 and chime.stops==i+3,'Unlock lost closing cadence')
end
tier:Step(72.5,.53)
check(chime.destroys==1,'Unlock emitter leaked')
check(tier:ObserveLevel(22,false,73),'Skipped threshold missed unlock')
local nextChime=nodes[#nodes]
tier:SetEnabled(false);tier:Step(73.2,.2);tier:SetEnabled(true)
check(nextChime.plays==1 and nextChime.destroys==1,'Muted unlock kept playing')
tier:SetContext(false,true)
check(not tier:ObserveLevel(30,false,75),'Unlock played during calibration')
tier:SetContext(false,false);check(not tier:ObserveLevel(30,false,76),'Suppressed unlock replayed')
tier:Destroy()
print("PASS "..checks.." actual gameplay audio adapter checks with mocked instances")
'''
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.gameplay_audio_',dir=root/'tests',delete=False) as f:
    path=Path(f.name);f.write(setup+source+checks)
try:
    subprocess.run(['luau',str(path)],cwd=root,check=True)
finally:
    path.unlink()
client=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
hit=client[client.index(' if kind=="SustainedHit" then'):client.index(' if kind=="SustainedBeamEnd" then')]
assert ' '.join(hit.split()).startswith('if kind=="SustainedHit" then if hitFeedback:Accept(id,aura,os.clock()) then playGameplayCue("Hit");beamScreenFeedback:Hit(os.clock(),screenFeedbackAllowed())')
assert 'local levelCuePlayed=gameplayAudio:ObserveLevel(nextData.level,nextData.testSession,cueTime)' in client
assert 'pcall(gameplayAudio.ObserveReceipt,gameplayAudio,nextData.messageKey,nextData.message,cueTime,levelCuePlayed)' in client
assert 'playGameplayCue("Dodge",pos)' in client and 'playGameplayCue("Break",pos)' in client
assert 'gameplayAudio:Clear()' in client and 'gameplayAudio:Destroy()' in client
assert 'gameplayAudioSettings.Range' in client
assert client.index('gameplayAudio:Step(os.clock(),dt)')<client.index('elapsed+=dt;if elapsed<.15')
launch=client[client.index(' function academy.onLaunchFeedback()'):client.index(' function academy.stepCombatFeedback(')]
assert 'if windowFocused and not beamBlocked() then playGameplayCue("Launch") end' in launch and 'BeamLaunchCue' not in client
keyboard = client[client.index('connectClient(UIS.InputBegan,function(input,processed)'):client.index('connectClient(UIS.InputEnded,function(input)')]
assert keyboard.index('if processed or GuiService.MenuIsOpen or UIS:GetFocusedTextBox() then return end') < keyboard.index('buttonFeedback.play()')
assert 'ButtonY then buttonFeedback.play();toggle()' in keyboard
assert 'if modal.Visible then buttonFeedback.play();closeMenu()' in keyboard
assert 'KeyCode.B then buttonFeedback.play();toggle()' in keyboard
assert 'KeyCode.M and not academy.hideMap then buttonFeedback.play("MiniMap");toggleTab("Map",true)' in keyboard
overlay=(root/'staging/master-overworld/nexus_overlay.py').read_text(encoding='utf-8')
assert 'if actor~=p or modal.Visible or GuiService.MenuIsOpen or not render then return end' in overlay
assert 'if nexus and prompt:IsDescendantOf(nexus) then buttonFeedback.play();toggleTab(tab,true) end' in overlay
assert 'button=button,' in client.split('ShopUI.Render(data,{',1)[1].split('preview=',1)[0]
print('PASS 16 client hookup source-contract checks; not native event execution')

# Inject the real attribute listeners and button dispatch, without networking.
start = client.index('connectClient(p:GetAttributeChangedSignal("Sprinting"),function()')
motion = client[start:client.index('\nend\n', start)+5]
start = client.index('connectClient(p:GetAttributeChangedSignal("StagedDailySignalDay"),function()')
daily = client[start:client.index('\nend)', start)+5]
start = client.index('function buttonFeedback.play(name)')
click = client[start:client.index('\nend\n', start)+5]
assert 'buttonFeedback.play("DailyGift");academy.openDaily()' in client
events = r'''
local now,heard,signals,attrs=10,{},{},{}
local os={clock=function() return now end}
local workspace={GetServerTimeNow=function() return 40*86400+1 end}
local p={Character={},GetAttribute=function(_,name)return attrs[name]end,GetAttributeChangedSignal=function(_,name)return name end}
local function connectClient(name,fn) signals[name]=fn end
local function change(name,v) attrs[name]=v;signals[name]() end
local buttonFeedback={}
local function playGameplayCue(kind)table.insert(heard,kind)end
''' + motion + click + daily + r'''
change("StagedDailySignalDay",40)
change("TestFlight",false);change("EchoBoardRiding",false)
buttonFeedback.play("Sprint");buttonFeedback.play("Dodge")
assert(#heard==0,"Login or unconfirmed button played feedback")
change("Sprinting",true);change("Sprinting",false)
for _,key in {"TestFlight","EchoBoardRiding"} do
 change(key,true);change(key,true);change(key,false)
end
assert(table.concat(heard,",")=="Sprint,Takeoff,Touchdown,Takeoff,Touchdown","Incorrect movement cue dispatch")
table.clear(heard)
buttonFeedback.play("ClaimDailySignal")
change("StagedDailySignalDay",39)
buttonFeedback.play("ClaimDailySignal")
now+=6;change("StagedDailySignalDay",40)
buttonFeedback.play("ClaimDailySignal")
change("StagedDailySignalDay",40);change("StagedDailySignalDay",40)
assert(table.concat(heard,",")=="MenuClick,MenuClick,MenuClick,DailyClaim","Stale or duplicate daily confirmation")
print("PASS simulated action and claim transitions, no login or stale claim cues")
'''
with tempfile.TemporaryDirectory() as directory:
    path=Path(directory)/'actual_events.luau'
    path.write_text(events,encoding='utf-8')
    subprocess.run(['luau',str(path)],cwd=root,check=True)

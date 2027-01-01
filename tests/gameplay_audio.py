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
local bank={}
local task={spawn=function(fn)table.insert(jobs,fn)end,wait=function()waits+=1 end}
local content={PreloadAsync=function(_,assets,callback)
 attempts+=1
 if duringLoad then local fn=duringLoad;duringLoad=nil;fn() end
 if type(assets[1])=="table" then
  assets[1].IsLoaded=not failAll;assets[1].TimeLength=failAll and 0 or .25
 end
 callback(assets[1],failAll and "Failure" or "Success")
end}
local function loadJobs()
 local pending=jobs;jobs={}
 for _,fn in ipairs(pending)do fn()end
end
local game={GetService=function(_,name)
 if name=="SoundService" then return soundService end
 if name=="ContentProvider" then return content end
 local shared={GameplayAudioConfig="settings",SoundBank="bank",WaitForChild=function(self,key)return assert(self[key],key) end}
 return {Shared=shared,WaitForChild=function(self,key)return assert(self[key],key) end}
end}
local script={Parent={WaitForChild=function()return "mix" end}}
local require=function(name)
 if name=="bank" then return {asset=function(k)return bank[k]end} end
 return name=="settings" and settings or RealMix
end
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
local busy=Audio.new();loadJobs()
busy:SetContext(false,false,true,true)
check(busy:Play("Receipt",30) and busy:Play("SelfDodge",30),"No-mic warning dropped critical actions")
local receipt,dodge=busy.entries[1],busy.entries[2]
check(math.abs(receipt.weight-settings.Cues.Receipt.Gain*.28)<.0001,"Reward covered personal warning")
check(dodge.weight==settings.Cues.SelfDodge.Gain,"Local dodge lost priority")
busy:SetContext(false,false,true,false)
busy:Step(30.21,.21)
check(busy:Play("Sprint",30.21) and busy.entries[3].underTell,"Impact gap lost priority")
busy:Step(30.5,.25)
check(busy:Play("SelfDodge",30.5) and not busy.entries[1].underTell,"Self dodge lost after warning")
check(busy:Play("Receipt",30.5) and not busy.entries[2].underTell,"Post-warning feedback never recovered")
busy:Destroy()
local suppressed=Audio.new();suppressed:SetContext(false,true);before=#nodes;loadJobs()
check(#nodes==before and not suppressed:Play("Hit",30),"Late preload played during calibration")
suppressed:SetContext(false,false);check(suppressed:Play("Hit",31),"Calibrated preload could not serve a fresh request")
suppressed:Destroy()
local custom=Audio.new()
loadJobs()
for i,kind in {"BoardMount","BoardStow","Rise","Land","Sprint","SelfDodge","Receipt","DailyClaim","LevelUp","DoubleJump"} do
 local count=#nodes
 check(custom:Play(kind,31+i),"Custom action unavailable: "..kind)
 custom:Step(31+i+.11,.11)
 local s=nodes[#nodes]
 check(#nodes==count+1 and s.SoundId=="rbxassetid://123" and s.PlaybackSpeed==1 and s.TimePosition==nil,"Fallback treatment leaked to uploaded "..kind)
end
custom:Destroy()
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
check(launch.volumeAtPlay>0 and launch.volumeAtPlay<=settings.TotalVolume*settings.VoiceDuck*settings.Cues.Launch.Gain,"Ignition did not duck before Play")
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
local liveNodes=#nodes
for _,kind in {"MenuClick","MenuOpen","MenuClose","MenuTab","DailyOpen"} do
 check(not settings.Cues[kind] and not settings.Fallbacks[kind] and not interaction:Play(kind,60) and #nodes==liveNodes,"Retired UI sound still available: "..kind)
end
check(interaction:ObserveReceipt("bossReceipt","Boss reward",60.02),"Confirmed receipt did not play")
local receipt=nodes[#nodes]
check(receipt.PlaybackSpeed==.88 and receipt.totalAtPlay<=settings.TotalVolume*settings.VoiceDuck+.000001,"Receipt was indistinct or escaped the shared mix")
interaction:SetEnabled(false)
check(receipt.stops==1,"Gameplay mute left an interaction cue playing")
interaction:SetEnabled(true)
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
local tactile=Audio.new()
tactile:SetContext(false,false,true)
check(tactile:Play("BoardMount",80),"Missing mount")
local mount,accent=nodes[#nodes],nodes[#nodes-1]
check(accent.Name=="GameplayBoardMountAccent" and accent.plays==0 and mount.TimePosition==1.23,"Unexpected mount onset")
tactile:Step(80.085,.085)
check(mount.PlaybackSpeed>.58 and accent.plays==1 and accent.SoundGroup==mount.SoundGroup,"Mount layers lost sweep or offset")
check(accent.totalAtPlay<=settings.TotalVolume+.00001,"Layer exceeded gain ceiling")
for _,kind in {"Sprint","LandSoft","BoardCruise","Dodge","DoubleJump"} do
 check(tactile:Play(kind,80.09,11),"Layer blocked "..kind)
end
check(accent.destroys==1 and accent.stops==1 and #tactile.entries==6,"Accent occupied a required slot")
local function voiceCount()
 local count,sum=0,0
 for _,node in nodes do if node.playing then count+=1;sum+=node.Volume end end
 return count,sum
end
local n,total=voiceCount()
check(n==settings.Limit and total<=settings.TotalVolume+.00001,"Six-source gain or concurrency violated")
tactile:SetContext(true,false,true)
tactile:Step(80.1,.01)
n,total=voiceCount()
check(n==settings.Limit and total<=settings.TotalVolume*settings.VoiceDuck+.00001,"Crowded actions masked speech")
tactile:SetContext(false,true,true)
check(voiceCount()==0,"Muted mount or accent still playing")
tactile:SetContext(false,false,false)
check(tactile:Play("Hit",81),"Hit missing")
local pitch=nodes[#nodes].PlaybackSpeed
check(not tactile:Play("Hit",81.20),"Repeated thump on every server tick")
check(tactile:Play("Hit",81.40) and pitch~=nodes[#nodes].PlaybackSpeed,"Hit repeated identically")
local body=nodes[#nodes-1]
tactile:Step(81.53,.13)
check(body.plays==0 and body.destroys==1,"Stalled frame replayed stale impact")
tactile:Destroy()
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
local keys={SelfDodge="dodge",Sprint="sprint",Rise="jump",Land="landing",BoardMount="board",
 BoardStow="board_off",DailyClaim="daily",GearReceipt="gear"}
local number=541
for kind,key in keys do
 check(settings.BankKeys[kind]==key,"Wrong authored cue mapping: "..kind)
 number+=1;bank[key]="rbxassetid://"..number
end
local count=0;for _ in settings.BankKeys do count+=1 end
check(count==8,"Unexpected bank cue")
local mapped=Audio.new()
check(mapped:Play("SelfDodge",100),"Cold bank lost immediate fallback")
local cold=mapped.entries[1].handle
loadJobs()
check(cold.sound.SoundId==settings.Fallbacks.SelfDodge.Asset and cold.sound.plays==1,"Late asset replaced an active fallback")
local clock=101
for kind,key in keys do
 local ok
 if kind=="GearReceipt" then ok=mapped:ObserveReceipt("gearReceipt","Micro-speaker",clock,false)
 else ok=mapped:Play(kind,clock) end
 check(ok,"Loaded bank sample missing: "..kind)
 local handle=mapped.entries[1].handle
 local voice=handle.sound
 check(voice.SoundId==bank[key] and voice.IsLoaded and voice.plays==1,"Wrong bank asset: "..kind)
 check(voice.PlaybackSpeed==1 and voice.TimePosition==0 and not handle.shape and not handle.accent,"Stock treatment leaked: "..kind)
 check(voice.volumeAtPlay>0 and voice.totalAtPlay<=settings.TotalVolume+.000001,"Authored gain exceeded budget")
 mapped:Step(clock+.6,.6)
 check(not voice.playing and voice.destroys==0,"Prepared voice not recycled")
 clock+=2
end
for _,variant in {{"DoubleJump","jump",true},{"LandHard","landing",false},{"LandSoft","landing",true},{"BoardCruise","board",true},{"SoundCheck","gear",true},
 {"Hit","board",false},{"LevelUp","daily",true},{"EvadeConfirm","sprint",true},{"TrainingWarning","gear",false},{"Hurt","board_off",false}} do
 local kind,key,rising=table.unpack(variant)
 check(mapped:Play(kind,clock),"Variant rejected "..kind)
 local h=mapped.entries[1].handle
 check(h.cached and h.sound.SoundId==bank[key] and not h.accent,"Variant didn't reuse its bank voice "..kind)
 local attack=h.sound.PlaybackSpeed
 mapped:Step(clock+.10,.10)
 check((rising and h.sound.PlaybackSpeed>attack or not rising and h.sound.PlaybackSpeed<attack) and h.sound.Volume>0,"Missing pitch contour "..kind)
 mapped:Step(clock+.5,.4)
 clock+=1
end
mapped:SetContext(false,false,true)
check(mapped:Play("GearReceipt",clock),"Gear receipt not available without microphone")
check(mapped:Play("SoundCheck",clock) and mapped.entries[2].handle.sound.SoundId==settings.Fallbacks.SoundCheck.Asset,"Check stole busy gear sample")
check(not mapped:Play("SoundCheck",clock+.1),"Check repeated for consecutive server ticks")
mapped:Step(clock+.6,.6)
mapped:SetContext(false,true,true)
check(not mapped:Play("SoundCheck",clock+1),"Sound check leaked into mic calibration")
mapped:SetContext(false,false,false)
clock+=2
check(mapped:Play("Rise",clock) and mapped.entries[1].handle.sound.PlaybackSpeed==1,"Variant leaked onto normal jump")
check(mapped:Play("DoubleJump",clock+.08) and mapped.entries[2].handle.sound.SoundId==settings.Fallbacks.DoubleJump.Asset,"Busy rise voice stolen")
clock+=1
check(mapped:ObserveReceipt("questReceipt","Quest completed",clock,false),"Quest confirmation unavailable")
check(mapped.entries[1].handle.sound.SoundId==settings.Fallbacks.Receipt.Asset,"Gear cue played for a quest")
check(not mapped:ObserveReceipt("gearReceipt","Another item",clock+.1,false),"Shared receipt cooldown lost")
check(mapped:Play("BoardMount",clock+1),"Authored board failed on reuse")
local board=mapped.entries[1].handle.sound
check(board.plays==4 and board.PlaybackSpeed==1 and board.TimePosition==0,"Board did not reuse the same voice after cruise and hit cuts")
board.IsLoaded=false
check(mapped:Play("BoardMount",clock+2) and mapped.entries[1].handle.sound.SoundId==settings.Fallbacks.BoardMount.Asset,"Evicted sample had no immediate fallback")
mapped:Destroy()
check(board.destroys==1,"Authored sample leaked")
failAll=true
local denied=Audio.new()
local attemptsBefore=attempts
loadJobs()
check(attempts-attemptsBefore==24,"Unbounded bank retries")
check(denied:Play("DailyClaim",100) and denied.entries[1].handle.sound.SoundId==settings.Fallbacks.DailyClaim.Asset,"Denied daily sample blocked feedback")
denied:Destroy();failAll=false
local oldAsset=settings.Asset
settings.Cues.BoardMount.AssetId="1234"
settings.Asset=function(kind)if kind=="BoardMount" then return "rbxassetid://1234" end;return oldAsset(kind)end
local manual=Audio.new();loadJobs()
check(manual:Play("BoardMount",200) and manual.entries[1].handle.sound.SoundId=="rbxassetid://1234","Explicit ID lost precedence")
check(manual:Play("BoardCruise",201) and manual.entries[1].handle.sound.SoundId==settings.Fallbacks.BoardCruise.Asset,"Cruise retuned an owner recording")
manual:Destroy()
settings.Asset=oldAsset;settings.Cues.BoardMount.AssetId=""
local interruptedBank=Audio.new()
duringLoad=function()interruptedBank:Destroy()end
loadJobs()
check(not interruptedBank:Play("Rise",202),"Destroyed bank revived")
local spatialKeys=table.clone(settings.BankKeys)
spatialKeys.Dodge="dodge"
settings.BankKeys=spatialKeys
local spatial=Audio.new()
loadJobs()
check(spatial:Play("Dodge",210,42),"Cached spatial dodge unavailable")
local first=spatial.entries[1].handle
local pooled=first.sound
check(first.cached and pooled.SoundId==bank.dodge and pooled.Parent==first.anchor and pooled.plays==1,
 "Spatial dodge did not play the prepared sound")
local destroyAnchor=first.anchor.Destroy
function first.anchor:Destroy()
 check(pooled.Parent==soundService,"Cached sound still belonged to the anchor during destruction")
 destroyAnchor(self)
end
spatial:Step(211,1)
check(first.anchor.destroys==1 and pooled.Parent==soundService and pooled.destroys==0
 and pooled.Volume==0 and not pooled.playing,"Cached spatial dodge leaked its anchor or lost its sound")
check(spatial:Play("Dodge",212,43),"Recycled spatial dodge unavailable")
local second=spatial.entries[1].handle
check(second.cached and second.sound==pooled and second.anchor~=first.anchor and second.anchor.Position==43
 and pooled.Parent==second.anchor and pooled.plays==2,"Spatial dodge did not reuse its prepared sound")
spatial:Destroy()
check(first.anchor.destroys==1 and second.anchor.destroys==1 and pooled.destroys==1,
 "Teardown did not release the active anchor and pooled sound once")
for _,node in nodes do
 if node.class=="Sound" then check(not node.playing,"Playback escaped cleanup") end
end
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
assert ' '.join(hit.split()).startswith('if kind=="SustainedHit" then if hitFeedback:Accept(id,aura,os.clock()) then if academy.damageReadout then academy.damageReadout:Contact(id,aura,os.clock()) end playGameplayCue("Hit");beamScreenFeedback:Hit(os.clock(),screenFeedbackAllowed())')
assert hit.count('playGameplayCue("Hit")')==1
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
assert 'if modal.Visible then buttonFeedback.play() if selected=="Records" then academy.recordBack() elseif academy.deck and selected~="Home" and selected~="Rewards" then toggleTab("Home",true) else closeMenu() end' in ' '.join(keyboard.split())
assert 'KeyCode.ButtonB then buttonFeedback.play();academy.arcadeBack()' in keyboard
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
assert(table.concat(heard,",")=="Sprint,Takeoff,Touchdown,BoardMount,BoardStow","Incorrect movement cue dispatch")
table.clear(heard)
buttonFeedback.play("ClaimDailySignal")
change("StagedDailySignalDay",39)
buttonFeedback.play("ClaimDailySignal")
now+=6;change("StagedDailySignalDay",40)
buttonFeedback.play("ClaimDailySignal")
change("StagedDailySignalDay",40);change("StagedDailySignalDay",40)
assert(table.concat(heard,",")=="DailyClaim","Stale or duplicate daily confirmation")
print("PASS simulated action and claim transitions, no login or stale claim cues")
'''
with tempfile.TemporaryDirectory() as directory:
    path=Path(directory)/'actual_events.luau'
    path.write_text(events,encoding='utf-8')
    subprocess.run(['luau',str(path)],cwd=root,check=True)

# No hardware or Roblox audio. Simulated kinematics and native sound state.
assert 'gameplayAudio:ObserveMotion(' in client
assert 'root:SetAttribute("ExtraJumpAt",started)' in (root/'src/StarterPlayer/StarterPlayerScripts/DodgeDrive.client.luau').read_text()
observer=(root/'src/StarterPlayer/StarterPlayerScripts/CueAudioMix.luau').read_text()
movement=r'''
local Enum={Material={Air=0,Grass=1,Sand=2,Ground=3}}
local Mix=(function()
'''+observer+r'''
end)()
local heard,now,board,flight={},0,false,false
local m=Mix.new({},nil,nil,nil)
function m:Play(kind,time)assert(time==now);table.insert(heard,kind);return true end
local actor,h={},{}
local native={IsPlaying=false,IsA=function(_,kind)return kind=="AudioPlayer" end}
local root={GetAttribute=function(self,k)assert(k=="ExtraJumpAt");return self.bonus end,
 FindFirstChild=function(_,k)assert(k=="Landing");return native end}
local function step(dt,floor,vy,vx)
 now+=dt;h.FloorMaterial=floor;root.AssemblyLinearVelocity={X=vx or 0,Y=vy,Z=0}
 m:ObserveMotion(actor,h,root,board,flight,now)
end
local n=0
local function expect(value)
 local result=table.concat(heard,",")
 assert(result==value,"Expected "..value.." got "..result)
 table.clear(heard);n+=1
end
step(.02,0,-57);step(.18,4,0);step(.016,4,0)
expect("") -- joining while descending
local function jump(material,fall,extra)
 step(.02,0,48);step(.08,0,32)
 if extra then root.bonus=now;step(.04,0,45);step(.02,0,43) end
 step(.15,0,-3);step(.12,0,-fall);step(.05,material,0);step(.02,material,0)
end
jump(4,43,true);expect("Rise,DoubleJump,Land")
jump(1,37);expect("Rise,LandSoft")
jump(2,37);expect("Rise,LandSoft")
jump(4,75);expect("Rise,LandHard")
native.IsPlaying=true;jump(4,75);expect("Rise")
native.IsPlaying=false;jump(4,12);expect("Rise")
step(.02,0,-8);step(.06,4,0);step(.02,4,0);expect("")
step(.02,0,-44);step(.18,4,0);step(.2,4,0);expect("")
step(.02,0,38);actor={};step(.1,0,21);step(.1,4,0);expect("")
board=true;step(.02,4,0,42)
for i=1,60 do step(.02,4,0,64+(i%3)) end
expect("BoardCruise")
step(.1,4,0,22);step(.1,4,0,69);expect("BoardCruise")
board=false;flight=true;jump(4,76,true);expect("")
m:SetEnabled(false);flight=false;jump(4,76,true);expect("")
m:SetEnabled(true);step(.02,4,0);expect("")
m:SetContext(false,true);jump(4,76);expect("")
m:SetContext(false,false);step(.02,4,0)
step(.02,0,-13);step(.15,0,-56);step(.02,4,0);step(.02,4,0);expect("Land")
m:Destroy();jump(4,75);expect("")
print("PASS",n,"actual movement and board transitions with synthetic timing")
'''
with tempfile.TemporaryDirectory() as directory:
    path=Path(directory)/'movement_events.luau'
    path.write_text(movement,encoding='utf-8')
    subprocess.run(['luau',str(path)],cwd=root,check=True)

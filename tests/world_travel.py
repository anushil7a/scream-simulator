"""Actual Studio-only travel gate with engine and transport doubles."""
from pathlib import Path
from unittest.mock import patch
import hashlib
import json
import shutil
import subprocess
import tempfile
import sys

import build_sustained_review
import build_world_travel
from build_world_pair import prepare_world

ROOT = Path(__file__).resolve().parents[1]
GATE = (ROOT / 'prototypes/resonance-arena/travel/TravelGate.luau').read_text(encoding='utf-8-sig')
SETUP = r'''
local count=0
local function check(ok,reason) assert(ok,reason);count+=1 end
local function signal()
 local event,handlers={},{}
 function event:Connect(callback) table.insert(handlers,callback) end
 function event:Once(callback)
  local ran=false
  self:Connect(function(...) if not ran then ran=true;callback(...) end end)
 end
 function event.emit(...) for _,callback in ipairs(handlers) do callback(...) end end
 return event
end
local vec=vector.create
local function vector(x)
 return setmetatable({}, {__sub=function(_,other)return {Magnitude=math.abs(x-other.x)} end,__index={x=x}})
end
local workspace={}
local Vector3={zero=vector(0),new=vec}
local clock,afterWait=0,nil
local os={clock=function()return clock end}
local scheduled={}
local function advance(seconds)
 clock+=seconds
 for index=#scheduled,1,-1 do
  local job=scheduled[index]
  if clock>=job.at then table.remove(scheduled,index);job.callback() end
 end
end
local task={delay=function(seconds,callback)table.insert(scheduled,{at=clock+seconds,callback=callback})end,defer=function(callback,...)callback(...)end,wait=function(seconds)
 advance(seconds)
 if afterWait then local callback=afterWait;afterWait=nil;callback() end
end}
local players={PlayerRemoving=signal(),PlayerAdded=signal(),current={}}
function players:GetPlayers() return self.current end
local events=signal()
local attempts={}
local mode
local transport={TeleportInitFailed=events}
function transport:TeleportAsync(id,users,options)
 if mode=="throw" then error("offline") end
 table.insert(attempts,{id=id,player=users[1],options=options})
end
local studio=true
local settings={rehearsal=true,universe=0,source=0,destination=0}
local contacted=0
local game={GameId=0,PlaceId=0}
function game:GetService(name)
 if name=="RunService" then return {IsStudio=function()return studio end} end
 if name=="Players" then return players end
 assert(name=="TeleportService");contacted+=1;return transport
end
local script={Parent={TravelSettings={}}}
local function require()return settings end
local Enum={KeyCode={F="F"}}
local Instance={new=function(class)
 assert(class=="TeleportOptions");local data
 return {SetTeleportData=function(_,value)data=value end,GetTeleportData=function()return data end}
end}
local function gate()
'''
CHECKS = r'''
end
local function actor(x)
 local root={Position=vector(x)};local human={Health=100}
 local character={FindFirstChild=function()return root end,FindFirstChildOfClass=function()return human end}
 local p={Parent=players,Character=character,CharacterAdded=signal(),CharacterRemoving=signal(),join={}}
 root.Parent=character;human.Parent=character
 function character:IsDescendantOf(world) return world==workspace end
 function character:PivotTo(destination)root.Position=destination end
 function p:SetAttribute(key,value)self[key]=value end
 function p:GetAttribute(key)return self[key] end
 function p:GetJoinData()return self.join end
 return p,root,human
end
local function bind(module)
 local prompt={ActionText="Return to training",ObjectText="TRAINING CITY",Enabled=true,
  MaxActivationDistance=10,Parent={Position=vector(0)},Triggered=signal()}
 module.Bind(prompt);return prompt,prompt.Triggered.emit
end
local p,root,human=actor(8)
local prompt,activate=bind(gate());activate(p)
check(contacted==0 and #attempts==0 and p.TravelStatus:find("rehearsal"),"Zero-ID rehearsal attempted service access")
check(prompt.KeyboardKeyCode=="F" and root.Position.x==8,"Rehearsal did not leave avatar at source")
check(prompt.ActionText=="Preview portal" and prompt.ObjectText=="TRAINING CITY","Rehearsal advertised a real transfer")
local previewStatus=p.TravelStatus
activate(p)
check(p.TravelStatus~=previewStatus and p.TravelStatus:find("rehearsal"),"Repeated preview reused the same status attribute")
settings={universe=10,source=20,destination=30}
game.GameId=10;game.PlaceId=20
studio=false;check(not pcall(gate) and contacted==0,"Travel gate accepted live context")
studio=true;game.PlaceId=99;check(not pcall(gate) and contacted==0,"Travel gate accepted wrong source place")
game.PlaceId=20;game.GameId=99;check(not pcall(gate) and contacted==0,"Travel gate accepted wrong experience")
game.GameId=10;prompt,activate=bind(gate())
check(prompt.ActionText=="Return to training" and prompt.ObjectText=="TRAINING CITY","Configured travel prompt lost its action or destination")
root.Position=vector(11);activate(p);check(#attempts==0,"Out of range started travel")
root.Position=vector(8);human.Health=0;activate(p);check(#attempts==0,"Defeated character started travel")
human.Health=100;mode="throw";activate(p);check(p.TravelStatus:find("failed") and root.Position.x==8,"Thrown initialization left source in pending travel")
mode=nil;activate(p);activate(p)
check(#attempts==1 and attempts[1].id==30 and attempts[1].player==p,"Duplicate hold or wrong travel target")
local first=attempts[1].options
check(first:GetTeleportData().travelAttempt==1+1 and next(first:GetTeleportData(),"travelAttempt")==nil,"Travel carried unexpected gameplay data")
events.emit(p,nil,nil,99,first);activate(p);check(#attempts==1,"Unrelated destination reopened travel")
advance(5.9)
check(p.TravelStatus:match("^%d+|(.+)$")=="Opening the other world...","Delay guidance interrupted a normal transfer")
local openingStatus=p.TravelStatus
activate(p)
check(p.TravelStatus~=openingStatus and p.TravelStatus:find("Opening the other world",1,true) and #attempts==1,
 "Repeated hold during opening did not acknowledge the existing transfer")
advance(.2);activate(p)
check(p.TravelStatus:find("still connecting",1,true) and #attempts==1,
 "A slow portal gave no feedback or started a second transfer")
local slowStatus=p.TravelStatus
advance(13)
root.Position=vector(11);activate(p)
check(p.TravelStatus==slowStatus,"Distant player refreshed a pending notice")
root.Position=vector(8);human.Health=0;activate(p)
check(p.TravelStatus==slowStatus,"Defeated player refreshed a pending notice")
human.Health=100;activate(p)
check(p.TravelStatus~=slowStatus and p.TravelStatus:find("still connecting",1,true) and #attempts==1,
 "Repeated hold during a slow transfer had no acknowledgement or attempted another teleport")
advance(.8)
check(not p.TravelStatus:find("rejoin"),"Recovery notice cut into a slow transfer")
advance(.2)
local stalled=p.TravelStatus
check(stalled:match("^%d+|Travel stalled%. Leave and rejoin the game%.$"),"No actionable recovery on a stalled portal")
activate(p)
check(p.TravelStatus~=stalled and p.TravelStatus:find("rejoin") and #attempts==1,
 "Stalled portal failed to repeat recovery advice safely")
events.emit(p,nil,nil,30,first);check(p.TravelStatus:find("failed"),"Matching delayed failure did not restore retry")
activate(p);events.emit(p,nil,nil,30,first);activate(p)
check(#attempts==2,"Stale failure unlocked a newer pending attempt")
players.PlayerRemoving.emit(p);p.Parent=nil;activate(p)
check(#attempts==2 and root.Position.x==8,"Departed character reused the source prompt")
local departingStatus=p.TravelStatus
advance(21)
check(p.TravelStatus==departingStatus,"Delayed guidance wrote after departure")
local paused=actor(7)
activate(paused)
local completed=attempts[#attempts].options
advance(2)
events.emit(paused,nil,nil,30,completed)
check(paused.TravelStatus:find("failed"),"Failed portal did not report its result")
activate(paused)
advance(4.1)
check(paused.TravelStatus:match("^%d+|(.+)$")=="Opening the other world...","Stale timer changed the newer transfer")
events.emit(paused,nil,nil,30,attempts[#attempts].options)
advance(22)
check(paused.TravelStatus:find("failed"),"Delayed status overwrote the failed result")
mode="throw"
local repeatedFailure=actor(8)
activate(repeatedFailure);local firstFailure=repeatedFailure.TravelStatus
activate(repeatedFailure)
check(repeatedFailure.TravelStatus~=firstFailure and repeatedFailure.TravelStatus:find("failed"),"Repeated failures reused the same status attribute")
mode=nil
local landing=vector(54)
local fromPeer={SourceGameId=10,SourcePlaceId=30}
local direct,directRoot=actor(8)
local existing,existingRoot=actor(9);existing.join=fromPeer
players.current={direct,existing}
gate().BindArrival(landing,"Safe arrival")
check(existingRoot.Position.x==54 and existing.TravelArrivalStatus=="Safe arrival","Already-spawned peer did not reach arrival")
check(existingRoot.AssemblyLinearVelocity==Vector3.zero,"Arrival retained spawn velocity")
check(directRoot.Position.x==8,"Direct join moved to peer arrival")
for _,source in ipairs({{SourceGameId=10,SourcePlaceId=20},{SourceGameId=99,SourcePlaceId=30},
 {TeleportData={SourceGameId=10,SourcePlaceId=30}}}) do
 local other,otherRoot=actor(7);other.join=source;players.PlayerAdded.emit(other)
 check(otherRoot.Position.x==7,"Arrival trusted a different place or payload")
end
local traveler,firstRoot=actor(7);traveler.join=fromPeer
local firstCharacter=traveler.Character;traveler.Character=nil
players.PlayerAdded.emit(traveler);players.PlayerAdded.emit(traveler)
traveler.Character=firstCharacter;traveler.CharacterAdded.emit(firstCharacter)
check(firstRoot.Position.x==54,"Deferred peer arrival missed its first character")
traveler.CharacterRemoving.emit(firstCharacter)
check(traveler.TravelArrivalStatus==nil,"Arrival guidance survived character removal")
existing:SetAttribute("TravelStatus","Opening the other world...")
existing.CharacterRemoving.emit(existing.Character)
check(existing.TravelStatus=="Opening the other world...","Character removal cleared newer travel feedback")
check(existing.TravelArrivalStatus==nil,"Character removal retained passive guidance beside newer travel feedback")
local returning,returningRoot=actor(4);returning.join=fromPeer
players.PlayerAdded.emit(returning)
check(returning.TravelArrivalStatus=="Safe arrival","Returning player did not receive passive guidance")
returningRoot.Position=vector(8);mode="throw";activate(returning);mode=nil
check(returning.TravelArrivalStatus==nil and returning.TravelStatus:find("failed"),"Portal result retained superseded arrival guidance")
local respawn,respawnRoot=actor(4);traveler.Character=respawn.Character
traveler.CharacterAdded.emit(traveler.Character);players.PlayerAdded.emit(traveler)
check(respawnRoot.Position.x==4,"Respawn replayed inbound arrival")
local replaced,replacedRoot=actor(7);replaced.join=fromPeer
local oldCharacter=replaced.Character
function oldCharacter:FindFirstChild() return nil end
local nextCharacter,nextRoot=actor(4)
afterWait=function()replaced.Character=nextCharacter.Character end
players.PlayerAdded.emit(replaced)
check(replacedRoot.Position.x==7 and nextRoot.Position.x==54,"Arrival moved a replaced character or skipped the new one")
local interrupted,interruptedRoot,interruptedHumanoid=actor(5);interrupted.join=fromPeer
local replacement,replacementRoot=actor(6)
local interruptedCharacter=interrupted.Character
interrupted.Character=nil
players.PlayerAdded.emit(interrupted)
interrupted.Character=interruptedCharacter
interruptedHumanoid.Health=0
afterWait=function()
 interrupted.Character=replacement.Character
 interrupted.CharacterAdded.emit(replacement.Character)
end
interrupted.CharacterAdded.emit(interruptedCharacter)
check(interruptedRoot.Position.x==5 and replacementRoot.Position.x==54
 and interrupted.TravelArrivalStatus=="Safe arrival","Interrupted first spawn lost the portal landing")
local timed,timedRoot,timedHumanoid=actor(7);timed.join=fromPeer
timedHumanoid.Health=0
local started=clock
players.PlayerAdded.emit(timed)
timedHumanoid.Health=100;timed.CharacterAdded.emit(timed.Character)
check(clock-started>=10 and clock-started<=10.05 and timedRoot.Position.x==7 and timed.TravelArrivalStatus==nil,
 "Arrival waited past its bounded retry window or warped a late respawn")
local departed,departedRoot,departedHumanoid=actor(8);departed.join=fromPeer
departedHumanoid.Health=0
afterWait=function()players.PlayerRemoving.emit(departed);departedHumanoid.Health=100 end
players.PlayerAdded.emit(departed)
check(departedRoot.Position.x==8 and departed.TravelArrivalStatus==nil,"Departure did not cancel pending arrival")
local rehearsalPlayer,rehearsalRoot=actor(6)
players.current={rehearsalPlayer}
settings={rehearsal=true};game.GameId=0;game.PlaceId=0
gate().BindArrival(landing,"Safe arrival")
check(rehearsalRoot.Position.x==54 and rehearsalPlayer.TravelArrivalStatus=="Arrival rehearsal. Safe arrival","Zero-ID rehearsal did not stage the same landing")
local servicesBefore,requestsBefore=contacted,#attempts
settings={clientTest=true,universe=10,source=20,destination=30}
game.GameId=10;game.PlaceId=20
check(not pcall(gate) and contacted==servicesBefore,"Client test admitted Studio")
studio=false;game.GameId=99
check(not pcall(gate) and contacted==servicesBefore,"Client test admitted wrong experience")
game.GameId=10;game.PlaceId=30
check(not pcall(gate) and contacted==servicesBefore,"Client test admitted the other endpoint")
game.PlaceId=20
local clientTraveler=actor(8)
local _,departCity=bind(gate());departCity(clientTraveler)
check(#attempts==requestsBefore+1 and attempts[#attempts].id==30,"Configured Roblox client City could not reach Hall")
settings={clientTest=true,universe=10,source=30,destination=20};game.PlaceId=30
local _,departHall=bind(gate());departHall(clientTraveler)
check(#attempts==requestsBefore+2 and attempts[#attempts].id==20,"Configured Roblox client Hall could not return to City")

settings={clientTest=true,universe=10,source=30,destination=20,combat=true}
local player,activeRoot=actor(8)
local combatGate=gate()
local _,useCombatPortal=bind(combatGate)
local originalAttempts=#attempts
useCombatPortal(player)
check(#attempts==originalAttempts and not player.TravelStatus,"Playable portal skipped missing combat preparation")
local prepareCalls,modeBeforeTransfer=0
local mode="reject"
local combatReason
local character=player.Character
local human=character:FindFirstChildOfClass("Humanoid")
combatGate.SetPreparation(function(p,c)
 check(p==player and c==player.Character and #attempts==originalAttempts,"Combat cleanup did not precede transfer")
 if mode=="prepare" then task.wait(.05);return true end
 prepareCalls+=1
 if mode=="replace" then p.Character={};return true end
 if mode=="saveHit" then human.Health-=1;return true end
 if mode=="ready" then activeRoot.Position=vector(4);modeBeforeTransfer="stopped";return true end
 return false
end,function()return combatReason end)
activeRoot.Position=vector(11);useCombatPortal(player)
check(prepareCalls==0 and #attempts==originalAttempts,"Out-of-range link ran combat preparation")
activeRoot.Position=vector(8);useCombatPortal(player)
check(prepareCalls==1 and #attempts==originalAttempts,"Rejected combat preparation started travel")
local request={OnServerEvent=signal()}
combatGate.BindButton(request)
advance(1)
combatReason="Wait until combat ends."
local rejectedAt=clock
request.OnServerEvent.emit(player)
check(prepareCalls==1 and #attempts==originalAttempts and clock==rejectedAt and player.TravelStatus:find("combat"),"Button escaped the combat guard")
combatReason=nil
advance(1)
request.OnServerEvent.emit(player,99)
check(prepareCalls==1 and #attempts==originalAttempts,"Button accepted a caller-selected place")
mode="prepare"
afterWait=function() activeRoot.Position=vector(11) end
useCombatPortal(player)
check(prepareCalls==1 and #attempts==originalAttempts and player.TravelStatus:find("cancelled"),"Walking out of prompt range during preparation did not cancel")
activeRoot.Position=vector(8)
advance(1)
afterWait=function()combatReason="Wait until combat ends." end
useCombatPortal(player)
check(prepareCalls==1 and #attempts==originalAttempts and player.TravelStatus:find("combat"),"An attack during preparation did not interrupt the prompt")
combatReason=nil
advance(1)
afterWait=function()human.Health=0 end
request.OnServerEvent.emit(player)
check(prepareCalls==1 and #attempts==originalAttempts and player.TravelStatus:find("cancelled"),"Death did not cancel travel")
human.Health=100
advance(1)
afterWait=function()human.Health-=1 end
request.OnServerEvent.emit(player)
check(prepareCalls==1 and #attempts==originalAttempts and player.TravelStatus:find("cancelled"),"A nonlethal hit did not cancel travel")
advance(1)
mode="replace";useCombatPortal(player)
check(prepareCalls==2 and #attempts==originalAttempts,"Linked portal started travel for a replaced character")
player.Character=character
advance(1)
mode="saveHit";request.OnServerEvent.emit(player)
check(prepareCalls==3 and #attempts==originalAttempts and player.TravelStatus:find("cancelled"),"A hit during preparation escaped revalidation")
advance(1)
local ticks={}
local setAttribute=player.SetAttribute
function player:SetAttribute(key,value)
 setAttribute(self,key,value)
 if key=="TravelStatus" and value then
  local tick=value:match("|Teleport in (%d+)s")
  if tick and tick~=ticks[#ticks] then table.insert(ticks,tick) end
 end
end
local started=clock
mode="ready";request.OnServerEvent.emit(player);useCombatPortal(player)
check(modeBeforeTransfer=="stopped" and prepareCalls==4 and #attempts==originalAttempts+1,"Prepared portal did not start exactly one transfer")
check(#ticks==0 and clock==started,"Travel added a countdown or wait after combat ended")
check(player.TravelStatus:find("Opening the other world",1,true),"Missing dispatch message")
advance(1);useCombatPortal(player);request.OnServerEvent.emit(player)
check(#attempts==originalAttempts+1 and prepareCalls==4,"Pending transfer re-entered on a second request")
activeRoot.Position=vector(8)

studio=true;game.GameId=0;game.PlaceId=0
settings={rehearsal=true,combat=true}
local rehearsal=gate()
local _,preview=bind(rehearsal)
local rehearsed=false
rehearsal.SetPreparation(function()rehearsed=true;return true end,function()return nil end)
preview(player)
check(rehearsed and #attempts==originalAttempts+1 and activeRoot.Position.x==8 and player.TravelStatus:find("rehearsal"),
 "Playable rehearsal skipped cleanup or moved the avatar")
print("PASS "..count.." travel gate assertions; simulated Roblox transport and events")
'''


PREPARATION_CHECKS = CHECKS[:CHECKS.index('local p,root,human=actor(8)')] + r'''
studio=false;game.GameId=10;game.PlaceId=20
settings={clientTest=true,universe=10,source=20,destination=30,combat=true,persistent=true}
local travel=gate()
local player,root,human=actor(8)
player.UserId=12
local session={character=player.Character,voice={},canSave=true,data={}}
local sessions={[player]=session}
local closing=false
local function parts(p)return p.Character,root,human end
local script={Parent={FindFirstChild=function()return "TravelGate" end}}
local function require(name)assert(name=="TravelGate");return travel end
local button={OnServerEvent=signal()}
local World={}
local function remote(name)assert(name=="PortalTravelRequest");return button end
local Commerce={Busy=function()return false end}
local saveCalls,saveMode,savedProfile=0,"retry",nil
local saveNotices={}
local function state(p,message,_,urgent,key)
 local active=sessions[p]
 table.insert(saveNotices,{p=p,message=message,urgent=urgent,key=key,canSave=active.canSave,delayed=active.saveDelayed})
end
local Profiles={Save=function(id,data,release,deadline)
 savedProfile=data
 check(id==12 and release==false and deadline>clock,"Travel released the profile before confirming departure")
 saveCalls+=1
 if saveMode=="retry" then return false,"retry" end
 if saveMode=="ownership" or saveMode=="unavailable" then return false,saveMode end
 if saveMode=="replaced" then
  sessions[player]=table.clone(session)
  return false,"ownership"
 end
 if saveMode=="attack" then session.lastTravelCombatAt=clock end
 return true
end}
BOOTSTRAP_PREPARATION
local function request()button.OnServerEvent.emit(player) end
session.lastTravelCombatAt=clock
advance(9.99);request()
check(player.TravelStatus:find("Retry in 1s",1,true),"Final fraction still displayed a full combat lock")
advance(.1)
check(not player.TravelStatus:find("Request travel again",1,true),"Retry invited before request debounce expired")
advance(.41)
check(player.TravelStatus:find("Request travel again",1,true) and saveCalls==0 and #attempts==0,"Expiry started travel or failed to invite retry")
local function lock()
 session.lastTravelCombatAt=clock
 request()
 check(player.TravelStatus:find("Retry in 10s",1,true),"Missing combat retry countdown")
end
lock();advance(1.25)
check(player.TravelStatus:find("Retry in 9s",1,true),"Countdown failed to tick")
advance(6.3)
check(player.TravelStatus:find("Retry in 3s",1,true),"Late callback showed stale time")
player.TravelStatus="newer";advance(1.1)
check(player.TravelStatus=="newer","Stale retry replaced a newer notice")
lock();advance(.5);session.lastTravelCombatAt=clock;advance(1)
check(player.TravelStatus:find("combat") and not player.TravelStatus:find("Retry"),"Renewed combat continued old retry countdown")
lock();local character=player.Character;player.Character={};advance(1.1)
check(not player.TravelStatus,"Respawn kept old countdown")
player.Character=character
lock();local prior=player.TravelStatus;player.Parent=nil;advance(11)
check(player.TravelStatus==prior and saveCalls==0 and #attempts==0,"Departed player got a travel callback")
player.Parent=players
lock();prior=player.TravelStatus;players.PlayerRemoving.emit(player);advance(11)
check(player.TravelStatus==prior,"Removal signal left countdown running")
session.lastTravelCombatAt=clock;advance(9.99);request()
check(saveCalls==0 and player.TravelStatus:find("combat"),"Recent combat escaped the 10-second lockout")
advance(.51);session.sustained={protocol={active=true}};request()
check(saveCalls==0 and player.TravelStatus:find("combat"),"An active beam escaped the travel gate")
advance(.5);session.sustained.protocol.active=nil;request()
check(saveCalls==1 and #attempts==0 and not session.portalTransfer and session.canSave and player.TravelStatus:find("saved"),"Failed save did not leave the player ready to retry")
advance(.51);saveMode="attack";request()
check(saveCalls==2 and #attempts==0 and not session.portalTransfer and player.TravelStatus:find("combat"),"An attack during the save escaped combat revalidation")
advance(10);saveMode="ok";request()
check(savedProfile==session.data,"Normal travel saved the wrong profile")
check(saveCalls==3 and #attempts==1 and session.portalTransfer and attempts[1].id==30,"Successful checkpoint did not lock combat and start the configured transfer")
-- Both notice timers can wake in one frame after a hitch. The latest stage wins.
advance(25)
check(player.TravelStatus:find("rejoin") and session.portalTransfer,"Stalled dispatch lost guidance or released the profile")
events.emit(player,nil,nil,30,nil)
events.emit(player,nil,nil,30,Instance.new("TeleportOptions"))
request()
check(saveCalls==3 and #attempts==1 and session.portalTransfer and player.TravelStatus:find("rejoin"),
 "Unconfirmed dispatch allowed another checkpoint or transfer")
events.emit(player,nil,nil,99,attempts[1].options)
check(session.portalTransfer,"Unrelated teleport failure reopened combat")
events.emit(player,nil,nil,30,attempts[1].options)
check(not session.portalTransfer and player.TravelStatus:find("failed"),"Matching teleport failure left combat locked")
advance(.51);mode="throw";request()
check(saveCalls==4 and #attempts==1 and not session.portalTransfer and player.TravelStatus:find("failed"),"Thrown teleport failure left combat locked")
advance(.51);mode=nil;session.canSave=false;request()
check(saveCalls==4 and #attempts==1 and not session.portalTransfer and player.TravelStatus:find("Saving is unavailable"),"A production transfer bypassed its persistent profile requirement")
session.testBaseline={level=7};session.data={level=100}
advance(.51);request()
check(saveCalls==4 and #attempts==1 and not session.portalTransfer,"Test tools bypassed a read-only profile")
advance(.51);session.canSave=true;saveMode="retry";request()
check(saveCalls==5 and #attempts==1 and not session.portalTransfer,"Test travel did not attempt a protected checkpoint")
check(savedProfile==session.testBaseline,"Temporary levels reached the travel save")
advance(.51);saveMode="ok";request()
check(saveCalls==6 and savedProfile==session.testBaseline and #attempts==2 and session.portalTransfer and attempts[2].id==30,"Test travel did not use the legitimate profile")
events.emit(player,nil,nil,30,attempts[2].options)
check(not session.portalTransfer and session.testBaseline.level==7 and session.data.level==100,"Failed teleport lost the protected baseline")
advance(30)
check(player.TravelStatus:find("failed") and not session.portalTransfer,"Stale stall guidance replaced a recoverable error")
-- A portal checkpoint can be the first write to discover a lost lease.
session.testBaseline=nil;session.saveDelayed=true;saveMode="retry"
advance(.51);request()
check(session.canSave and session.saveDelayed and #saveNotices==0,"Temporary failure stopped future saves")
for i,reason in {"ownership","unavailable"} do
 session.canSave=true;session.saveDelayed=true;saveMode=reason
 advance(.51);request()
 check(not session.canSave and not session.saveDelayed,"Terminal checkpoint left an automatic retry active")
 local notice=saveNotices[i]
 check(notice and notice.p==player and notice.key=="save" and notice.urgent and notice.message:find("rejoin")
  and not notice.canSave and not notice.delayed,"Terminal checkpoint missed immediate save warning")
 check(player.TravelStatus:find("rejoin") and not session.portalTransfer and #attempts==2,"Terminal checkpoint invited a portal retry")
 local priorCalls=saveCalls
 advance(.51);request()
 check(saveCalls==priorCalls and #saveNotices==i,"Read-only checkpoint retried a terminal save")
end
session.canSave=true;session.saveDelayed=true;saveMode="replaced"
advance(.51);request()
check(session.canSave and sessions[player]~=session and sessions[player].canSave and #saveNotices==2 and #attempts==2,
 "Retired checkpoint published stale ownership loss")
print("PASS "..count.." actual combat and profile preparation assertions")
'''


WORLD = (ROOT / 'prototypes/resonance-arena/CombatWorld.luau').read_text(encoding='utf-8')
HALL_LAYOUT = (ROOT / 'prototypes/resonance-arena/Layout.luau').read_text(encoding='utf-8')
HALL_WORLD_SETUP = r'''
end
local function hallLayout()
''' + HALL_LAYOUT + r'''
end
local linked=false
local travelModule,layoutModule={},{}
local layoutReads=0
local getService=game.GetService
function game:GetService(name)
 if name=="ReplicatedStorage" then
  layoutReads+=1
  return {Shared={ResonanceLayout=layoutModule}}
 end
 return getService(self,name)
end
local function combatWorld()
 local script={Parent={FindFirstChild=function(_,name)
  assert(name=="TravelGate")
  return linked and travelModule or nil
 end}}
 local function require(module)
  if module==travelModule then return gate() end
  assert(module==layoutModule)
  return hallLayout()
 end
 local Vector3={new=vec}
 local CFrame={lookAt=function(position)return {position.X,position.Y,position.Z} end}
'''
HALL_WORLD_CHECKS = r'''
end
local function rejected(message)
 local before=layoutReads
 local ok=pcall(combatWorld)
 check(not ok and layoutReads==before,message)
end
check(pcall(combatWorld),"Zero-ID standalone Hall failed to load")
game.GameId=10;game.PlaceId=30
rejected("Standalone Hall accepted configured IDs without a travel gate")
linked=true;settings={rehearsal=false,universe=10,source=30,destination=20}
local ok,world=pcall(combatWorld)
check(ok and world.SafeSpawn[3]==hallLayout().HallEntry.z,"Configured Studio Hall rejected its own runtime")
settings.clientTest=true;studio=false
ok,world=pcall(combatWorld)
check(ok and world.SafeSpawn[3]==hallLayout().HallEntry.z,"Configured Roblox-client Hall rejected its own runtime")
studio=true
rejected("Hall adapter bypassed its configured runtime")
studio=false;game.PlaceId=20
rejected("Hall adapter accepted the City endpoint")
game.PlaceId=30;game.GameId=99
rejected("Hall adapter accepted the wrong universe")
game.GameId=0;game.PlaceId=0;studio=true;settings={rehearsal=true}
check(pcall(combatWorld),"Zero-ID Hall rehearsal failed to load")
local layout=hallLayout()
local front,edge=layout.Apron.startZ,layout.Apron.halfWidth
local function point(x,z,y)return vec(x,y or 4,z)end
local function move(s,from,to,locked)
 s.apronPrevious=from
 local root={CFrame=to,Position=to,AssemblyLinearVelocity=(to-from)*10+point(0,0,5)}
 local blocked=world.EnforceApron(s,root,locked)
 return blocked,root.CFrame,root.AssemblyLinearVelocity
end
local run={}
for _,y in {3,15,22} do
 for _,x in {-edge,0,edge} do
  local from,to=point(x,front-4,y),point(x,front+6,y)
  local blocked,pos,velocity=move(run,from,to,true)
  check(blocked and pos.Z<front and pos.Y==y,"Walk or jump crossed the combat line")
  check(velocity.Z==0 and velocity.Y==5,"Combat wall interrupted vertical momentum")
  check(not move(run,from,to,false),"Out-of-combat player could not approach the portal")
 end
end
for _,side in {-1,1} do
 for _,z in {front,layout.HallEntry.z,layout.Combat.maxZ} do
  local from,to=point((edge+3)*side,z),point((edge-7)*side,z)
  local blocked,pos,velocity=move(run,from,to,true)
  check(blocked and pos.X*side>edge and velocity.X==0,"Side entry escaped the combat line")
  check(not move(run,to,from,true),"Player could not leave the safe area")
 end
 local a,b=point(side*(edge+5),front+3),point(-side*(edge+6),front+4)
 local blocked,pos,velocity=move(run,a,b,true)
 check(blocked and pos.X*side>edge and velocity.Z==10,"Fast crossing tunneled through the cyan zone or lost tangential speed")
 check(not move(run,point(side*(edge+1),front-1),point(side*(edge+5),front+4),true),"Corner near miss repelled an attacker")
end
local spawn=point(layout.HallEntry.x,layout.HallEntry.z)
check(not world.EnforceApron({},{Position=spawn},true),"Fresh arrival was pushed into PvP")
check(not move(run,spawn,spawn,true),"Spawned character ejected under a previous tag")
check(not move({flight=true},point(0,front-1),spawn,true),"Owner flight lost control at the line")
-- Repeated pressure should park at the same point, not bounce off the line.
for _,hz in {15,30,60,144} do
 for _,speed in {16,35,70,100} do
  local pos=point(0,front-6)
  local motion={apronPrevious=pos}
  for frame=1,hz do
   local to=pos+point(0,speed/hz)
   local root={CFrame=to,Position=to,AssemblyLinearVelocity=point(0,speed)}
   layout.EnforceApron(motion,root,true,true)
   check(root.CFrame.Z>=pos.Z and root.CFrame.Z<=front-1.45,"Visible rebound or late owner correction")
   pos=root.CFrame
  end
  check(layout.AtApronEdge(pos),"Predicted boundary did not produce a warning")
 end
end
local rear,inside=point(0,layout.Combat.maxZ+4,17),point(0,layout.Combat.maxZ-1)
local caught,landing=move(run,rear,inside,true)
check(caught and not layout.IsSafeApron(landing) and landing.Z<layout.Combat.maxZ,"Jump over the rear wall entered the portal")
for _,side in {-1,1} do
 local a,b=point((edge+1)*side,front-5),point((edge-3)*side,front+2)
 local blocked,pos=move(run,a,b,true)
 check(blocked and pos.Z<front,"Diagonal crossing blocked by the wrong face")
 local c,d=point((edge+5)*side,front-1),point((edge-2)*side,front+5)
 blocked,pos=move(run,c,d,true)
 check(blocked and pos.X*side>edge,"Diagonal crossing chose the front instead of the side")
end
-- Drive the actual per-player heartbeat wiring and travel checks with the
-- same synthetic clock. Two entrants at the same point have different locks.
local World=world
local RunService={Heartbeat=signal()}
local closing=false
local Config={ResonanceLayout=layout}
local function avatar()
 local model={}
 local root={Position=point(0,front-3),AssemblyLinearVelocity=point(0,50,0)}
 local player={Character=model,root=root}
 function player:SetAttribute(key,value) self[key]=value end
 return player,{character=model,voice={}}
end
local fighter,s=avatar()
local passer,free=avatar()
local sessions={[fighter]=s,[passer]=free}
local function parts(p)return p.Character,p.root,{}end
local notices={}
local function state(p,msg) check(p==fighter,"Shared combat notice");table.insert(notices,msg)end
local travel={}
function travel.SetPreparation(_,blocked)travel.blocked=blocked end
function travel.BindButton()end
local function require()return travel end
local function remote()end
local Commerce={Busy=function()return false end}
local script={Parent={FindFirstChild=function()return travel end}}
BOOTSTRAP_PREPARATION
local function enter()
 for _,p in {fighter,passer} do
  p.root.Position=spawn;p.root.CFrame=spawn
 end
 RunService.Heartbeat.emit()
 check(passer.root.CFrame==spawn,"Safe traveler stuck behind another player's combat tag")
 return fighter.root.CFrame.Z<front
end
RunService.Heartbeat.emit()
s.lastTravelCombatAt=clock
check(enter() and #notices==1 and notices[1]:find("10s"),"Combat tag did not immediately block the cyan line")
check(fighter.HallCombatLock==true and passer.HallCombatLock==false,"Prediction flag leaked across players")
local beforeHit={Position=spawn,CFrame=spawn,AssemblyLinearVelocity=point(0,40)}
World.CheckApron(fighter,s.character,beforeHit)
check(not layout.IsSafeApron(beforeHit.CFrame),"Entering between two heartbeats granted immunity")
check(enter() and #notices==1,"Repeated contact flooded boundary notices")
advance(9.99)
check(enter() and travel.blocked(fighter,s.character) and #notices==2,"Travel unlocked before ten seconds")
s.lastTravelCombatAt=clock
advance(1)
check(enter(),"Fresh damage failed to renew boundary lock")
advance(9)
check(not enter() and not travel.blocked(fighter,s.character),"Travel and cyan line did not reopen together")
check(fighter.HallCombatLock==false,"Prediction could outlive the combat tag")
for _,kind in {"voice","sustained","testBeam"} do
 fighter.root.Position=point(0,front-2);RunService.Heartbeat.emit()
 s.voice.capture=kind=="voice" and {} or nil
 s.sustained=kind=="sustained" and {protocol={active={}}} or nil
 s.testBeam=kind=="testBeam" and {} or nil
 check(enter() and travel.blocked(fighter,s.character),"Active "..kind.." escaped combat lock")
end
fighter.Character={}
check(not enter(),"Stale lock moved a replacement avatar")
sessions[fighter]=nil
check(not enter(),"Departed player still subject to combat lock")
print("PASS "..count.." composed Hall adapter and travel guard assertions")
'''

PORTAL = (ROOT / 'prototypes/resonance-arena/travel/CityPortal.luau').read_text(encoding='utf-8')
PORTAL_SETUP = r'''
local vector={}
vector.__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
vector.__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},vector)end}
Vector3.zAxis=Vector3.new(0,0,1)
local Vector2={new=function(x,y)return {X=x,Y=y}end}
local CFrame={lookAt=function(position,target)return {Position=position,Target=target}end}
local Color3={fromRGB=function(...)return {...}end}
local UDim2={fromScale=function(...)return {...}end}
local enum=setmetatable({},{__index=function(_,key)return key end})
local Enum=setmetatable({},{__index=function()return enum end})
local RaycastParams={new=function()return {} end}
local world={}
local marquee={Position=Vector3.new(-291.05,39,-277),Size=Vector3.new(.8,14.4,.8)}
local trainingOnly
function marquee:GetAttribute(key)
 assert(key=="TrainingDirectoryOnly")
 return trainingOnly
end
function world:FindFirstChild(name,recursive)
 if name=="NorthAcademyMarqueePostL" then
  assert(recursive,"Academy wayfinding post is nested in the City map")
  return marquee
 end
 assert(name=="AcademySpine")
 return {Position=Vector3.new(-292,32.13,-260),Size=Vector3.new(350,.2,26)}
end
local workspace={}
function workspace:SetAttribute(key,value)self[key]=value end
function workspace:Raycast(origin,_,params)
 assert(origin.Z==-260 and params.RespectCanCollide
  and params.FilterDescendantsInstances[1]==world,"Gateway ground probe left the Academy portal location")
 return {Position=Vector3.new(origin.X,32,origin.Z)}
end
local nodes={}
local Instance={new=function(class)
 local node={class=class,attributes={},tags={}}
 function node:SetAttribute(key,value)self.attributes[key]=value end
 function node:AddTag(tag)self.tags[tag]=true end
 table.insert(nodes,node);return node
end}
local prompt,landing,arrivalMessage
local travel={Bind=function(p)prompt=p end,BindArrival=function(frame,message)
 landing=frame;arrivalMessage=message
end}
local script={Parent={TravelGate={}}}
local function require(_)return travel end
local bind=(function()
'''
PORTAL_CHECKS = r'''
end)()
local spawn=Vector3.new(-300,36,-260)
bind(world,spawn)
assert(arrivalMessage=="Academy arrival. Find the training courts to the north.",
 "Standalone City lost its Academy arrival direction")
local labels={};local direction
for _,node in ipairs(nodes) do
 if node.Name=="ArenaDirection" then direction=node end
 if node.class=="Part" then
  assert(node.Anchored and not node.CanCollide and not node.CanQuery and not node.CanTouch,
   "Gateway art changes collision or rays")
  if node.Name=="Threshold" or node.Name=="ThresholdLight" or node.Name=="RailFoot" then
   assert(node.Position.Y-node.Size.Y/2>32.23,"Gateway floor art is buried in Academy paving")
  end
 elseif node.class=="TextLabel" then labels[node.Text]=true end
end
assert(prompt.Parent.Position.X-spawn.X>prompt.MaxActivationDistance,
 "Fresh City spawn is already in portal activation range")
assert(prompt.Parent.Name=="HallPortalAnchor" and prompt.Parent.Position.X==-286
 and prompt.Parent.Position.Y==35 and prompt.Parent.Position.Z==-260
 and prompt.HoldDuration==.25 and prompt.MaxActivationDistance==10 and not prompt.RequiresLineOfSight,
 "Gateway changed the original prompt")
assert(workspace.PvPHallPortalPosition==prompt.Parent.Position,"Guide target does not match the bound portal")
assert(workspace.PvPHallPortalDistance==prompt.MaxActivationDistance,"Guide range does not match the bound portal")
assert(prompt.UIOffset and prompt.UIOffset.X==0 and prompt.UIOffset.Y==72,
 "City portal prompt lost its HUD clearance offset")
assert(prompt.attributes.LandscapeUIOffset==prompt.UIOffset and prompt.tags.CityTravelPortal,
 "City prompt lost its orientation metadata")
assert(landing.Position.X==-300 and math.abs(landing.Position.Y-35.8)<.001 and landing.Position.Z==-260
 and landing.Target.Z==-261,"Gateway changed the Academy landing")
assert(labels["RESONANCE HALL"] and labels["PVP ARENA"],"Gateway lacks its destination sign")
assert(direction and labels["PVP ARENA →"],"Academy approach lacks an arena direction")
assert(math.abs(direction.Position.X+direction.Size.X/2-marquee.Position.X)<.01
 and math.abs(direction.Position.Y-marquee.Position.Y)+direction.Size.Y/2<=marquee.Size.Y/2+.6
 and math.abs(direction.Position.Z-marquee.Position.Z-.45)<.01
 and direction.CFrame.Target.Z>direction.Position.Z,"Academy direction is detached or faces away")
table.clear(nodes)
marquee.Position=Vector3.new(-286.4,36.75,-284.16)
trainingOnly=true
bind(world,spawn)
local stacked,header
local stagedLabels={}
for _,node in ipairs(nodes) do
 if node.Name=="ArenaDirection" then stacked=node end
 if node.Name=="Destination" then header=node end
 if node.class=="TextLabel" then stagedLabels[node.Text]=true end
end
assert(not stacked and not header and next(stagedLabels)==nil,"Training directory gained a duplicate Hall or PvP board")
assert(prompt.Parent.Name=="HallPortalAnchor" and prompt.ObjectText=="Resonance Hall",
 "The portal itself must still identify its destination")
table.clear(nodes)
marquee=nil
bind(world,Vector3.new(-300,36,-260))
local fallback={}
for _,node in ipairs(nodes) do
 assert(node.Name~="ArenaDirection","Fallback City gained a floating sign")
 if node.class=="TextLabel" then fallback[node.Text]=true end
end
assert(fallback["RESONANCE HALL"] and fallback["PVP ARENA"],"Fallback City lost gateway labels")
print("PASS Gateway ground probe, nonphysical parts, prompt, landing and destination sign")
'''

NEXUS_ARRIVAL_CHECKS = r'''
end)()
local World={SafeSpawn={Position=Vector3.new(-300,36,-260)}}
workspace.ScreamSimulatorWorld=world
local function require(_)return bind end
STAGED_PORTAL_CALL
assert(arrivalMessage=="Nexus City arrival. Find the training courts to the north.",
 "Paired Overworld arrival does not name Nexus City: "..tostring(arrivalMessage))
print("PASS staged Overworld arrival copy passed to the mocked travel gate")
'''

client = (ROOT / 'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text(encoding='utf-8')
start = client.index('function academy.layoutCityTravelPrompt(')
layout = client[start:client.index('-- Reapply this player', start)]
assert 'academy.layoutCityTravelPrompt(prompt,gui.AbsoluteSize)' in client
assert 'if viewport~=lastViewport then academy.layoutTravelPrompts(viewport) end' in client
assert 'if Config.ResonanceLayout then academy.layoutTravelPrompts(gui.AbsoluteSize) end' in client
LAYOUT_SETUP = r'''
local academy,Config,tagged={},{},{}
local UIS={PreferredInput="Touch"}
local Enum={PreferredInput={Touch="Touch"}}
local Vector2={zero={X=0,Y=0,kind="Vector2"}}
local function typeof(value)return type(value)=="table" and value.kind or type(value)end
local game={GetService=function(_,name)
 assert(name=="CollectionService")
 return {GetTagged=function(_,tag) return assert(tagged[tag],"Wrong portal tag") end}
end}
'''
LAYOUT_CHECKS = r'''
local landscape={X=801,Y=355}
local portrait={X=391,Y=700}
local empty={X=0,Y=0}
local offset={X=0,Y=72,kind="Vector2"}
local function promptFor(attribute,value)
 return {attributes={[attribute]=value},UIOffset=value,
  GetAttribute=function(self,key)return self.attributes[key] end}
end
local prompt=promptFor("LandscapeUIOffset",offset)
local apply=academy.layoutCityTravelPrompt
apply(prompt,portrait);assert(prompt.UIOffset==Vector2.zero,"Portrait did not restore the default prompt offset")
apply(prompt,empty);assert(prompt.UIOffset==Vector2.zero,"Invalid viewport changed the prompt offset")
apply(prompt,landscape);assert(prompt.UIOffset==offset,"Landscape did not restore the HUD clearance offset")
apply(prompt,portrait);assert(prompt.UIOffset==Vector2.zero,"Rotating back to portrait kept the landscape offset")
prompt.attributes.LandscapeUIOffset=nil;prompt.UIOffset=offset
apply(prompt,portrait);assert(prompt.UIOffset==offset,"Unmarked prompt changed")
local hallOffset={X=32,Y=60,kind="Vector2"}
local hall=promptFor("TouchLandscapeUIOffset",hallOffset)
local phone={X=666,Y=374}
hall.UIOffset=Vector2.zero
apply(hall,phone);assert(hall.UIOffset==hallOffset,"Hall phone touch offset missing")
apply(hall,empty);assert(hall.UIOffset==hallOffset,"Invalid viewport changed the Hall prompt")
Config.ResonanceLayout={}
tagged.HallTravelPortal={hall}
local refresh=academy.layoutTravelPrompts
refresh({X=1024,Y=620});assert(hall.UIOffset==Vector2.zero,"Tall Hall viewport kept phone offset")
refresh({X=932,Y=430});assert(hall.UIOffset==hallOffset,"430px landscape Hall lost the compact HUD offset")
refresh({X=932,Y=540});assert(hall.UIOffset==Vector2.zero,"Tablet HUD breakpoint kept phone offset")
refresh(phone);assert(hall.UIOffset==hallOffset,"Resized Hall did not restore touch offset")
refresh(portrait);assert(hall.UIOffset==Vector2.zero,"Portrait Hall kept the landscape offset")
refresh(phone);assert(hall.UIOffset==hallOffset,"Landscape Hall did not restore the offset")
for _,preferred in {"Gamepad","KeyboardAndMouse"} do
 UIS.PreferredInput=preferred
 refresh(phone);assert(hall.UIOffset==Vector2.zero,"Hybrid preferred "..preferred.." kept Hall touch offset")
end
UIS.PreferredInput="Touch"
refresh(phone);assert(hall.UIOffset==hallOffset,"Hybrid touch did not recover Hall prompt offset")
Config.ResonanceLayout=nil
tagged.CityTravelPortal={promptFor("LandscapeUIOffset",offset)}
UIS.PreferredInput="Gamepad"
refresh(phone);assert(tagged.CityTravelPortal[1].UIOffset==offset,"City gamepad layout changed")
print("PASS City and Hall prompt orientation, tagged updates and hybrid input checks")
'''

guide_start = client.index('academy.residentStops={')
guide = client[guide_start:client.index('academy.refreshGuide=function()', guide_start)]
cards_start = client.index('  local routes={}',client.index('  title.Text="OVERWORLD"'))
cards = client[cards_start:client.index('  local height=300', cards_start)]
GUIDE_SETUP = r'''
local function typeof(v)return type(v)=="table" and v.kind or type(v)end
local data={}
local emblems={}
local academy={RouteEmblems={card=function(_,_,id)emblems[id]=true end},NavigationCatalog={Resolve=function(_,id)
 assert(id=="training","Unpublished Hall route leaked into the City catalog")
 return {label="Rookie Training"}
end}}
local actions,labels,buttonText,closes,clears,redraws={},{},{},0,0,0
local function render()redraws+=1 end
academy.selectGuide=function(kind,id)academy.guideSelection={kind=kind,id=id}end
academy.clearGuide=function()academy.guideSelection=nil;clears+=1 end
local function closeMenu()closes+=1 end
local function card()return {}end
local function label(_,text)table.insert(labels,text)end
local function button(_,id,text,_,_,activate)actions[id]=activate;buttonText[id]=text end
local UDim2={new=function()end,fromOffset=function()end}
'''
GUIDE_CHECKS = r'''
local function draw()
 actions,labels,buttonText={},{},{}
 emblems={}
 buildCards()
end
draw()
assert(emblems.training and not emblems.hall_portal,"Missing training or spurious portal emblem")
assert(actions.GuidePlace_training and not actions.GuidePlace_hall_portal,"Standard City advertised a missing gateway")
academy.hallPortalPosition="not a position";draw()
assert(not actions.GuidePlace_hall_portal,"Invalid portal position appeared in Map")
local published={kind="Vector3",X=-292,Y=35,Z=-260}
academy.hallPortalPosition=published;academy.hallPortalDistance=10;draw()
assert(emblems.training and emblems.hall_portal,"Portal card missing its paired route emblem")
assert(labels[1]=="Rookie Training" and labels[2]=="PvP Arena Portal","Portal lacked a distinct map destination")
local target=academy.resolveGuide("place","hall_portal")
assert(target.position==published,"Portal guided to a different position")
assert(target.arrivalDistance==10,"Map guide ignored the replicated portal range")
actions.GuidePlace_hall_portal()
assert(academy.guideSelection.kind=="place" and academy.guideSelection.id=="hall_portal" and closes==1,
 "Portal Guide used the wrong destination")
data.activeQuest="garden";draw()
assert(buttonText.GuidePlace_hall_portal=="CLEAR" and buttonText.GuidePlace_training=="GUIDE",
 "Map did not offer Clear for the selected portal")
actions.GuidePlace_hall_portal()
assert(not academy.guideSelection and clears==1 and redraws==1 and closes==1 and data.activeQuest=="garden",
 "Clearing the portal guide closed Map or changed active quest")
draw()
assert(buttonText.GuidePlace_hall_portal=="GUIDE","Cleared portal did not return to Guide")
academy.guideSelection={kind="boss",id="hall_portal"};draw()
assert(buttonText.GuidePlace_hall_portal=="GUIDE","Map treated a different guide kind as selected")
academy.guideSelection={kind="place",id="hall_portal"};draw()
local stale=actions.GuidePlace_hall_portal
academy.guideSelection={kind="place",id="training"};stale()
assert(academy.guideSelection and academy.guideSelection.id=="training" and clears==1,"Stale portal Clear removed a newer guide")
academy.hallPortalPosition=nil;draw()
assert(not actions.GuidePlace_hall_portal and not academy.resolveGuide("place","hall_portal"),"Stale portal route remained available")
print("PASS twelve portal map and guide assertions")
'''
guide_cards = guide + '\nlocal function buildCards()\n' + cards + '\nend'


def run(source, expected=None, setup=SETUP, checks=CHECKS):
    with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', suffix='.luau', delete=False) as f:
        f.write(setup + source + '\n' + checks)
        path = Path(f.name)
    try:
        result = subprocess.run(['luau', str(path)], capture_output=True, text=True, timeout=10)
    finally:
        path.unlink()
    if expected:
        assert result.returncode and expected in result.stderr, result.stdout + result.stderr
        print('PASS control:', expected)
    else:
        assert result.returncode == 0, result.stdout + result.stderr
        print(result.stdout.strip())


# Use the real client subscriptions; these doubles exercise event ordering, not stock input.
start = client.index('do\n local tags=game:GetService("CollectionService")\n local tag=')
prompt_guard = client[start:client.index('function academy.layoutCityTravelPrompt', start)]
hall_source = (ROOT / 'prototypes/resonance-arena/Arena.server.luau').read_text()
hall_prompt_start = hall_source.index(' if crossPlace and apron then')
hall_prompt = hall_source[hall_prompt_start:hall_source.index('\n prompt.Parent=anchor', hall_prompt_start)]
HALL_PROMPT_SETUP = r'''
local Vector2={new=function(x,y)return {X=x,Y=y}end}
local function promptFor(crossPlace,apron)
 local prompt={attrs={},tags={}}
 function prompt:SetAttribute(key,value) self.attrs[key]=value end
 function prompt:AddTag(tag) self.tags[tag]=true end
'''
HALL_PROMPT_CHECKS = r'''
 return prompt
end
for _,mode in {{true,true},{true,false},{false,true}} do
 local paired=mode[1] and mode[2]
 local prompt=promptFor(table.unpack(mode))
 local offset=prompt.attrs.TouchLandscapeUIOffset
 assert((prompt.tags.HallTravelPortal==true)==paired,"Standalone portal got paired Hall tag")
 assert((offset~=nil)==paired,"Standalone portal got Hall phone offset")
 if offset then assert(offset.X==32 and offset.Y==60,"Hall phone offset has wrong direction") end
end
'''
run(hall_prompt, setup=HALL_PROMPT_SETUP, checks=HALL_PROMPT_CHECKS)
PROMPT_SETUP = r'''
local function exercise(hall)
 local Config={ResonanceLayout=hall and {} or nil}
 local expected=hall and "HallTravelPortal" or "CityTravelPortal"
 local tagged={}
 local add,remove={emit=function()end},{emit=function()end}
 local tags={}
 function tags:GetTagged(tag) assert(tag==expected,"Wrong world portal");return tagged end
 function tags:GetInstanceAddedSignal(tag) assert(tag==expected,"Wrong world portal");return add end
 function tags:GetInstanceRemovedSignal(tag) assert(tag==expected,"Wrong world portal");return remove end
 local game={GetService=function(_,service) assert(service=="CollectionService");return tags end}
 local function panel() return {Visible=false,GetPropertyChangedSignal=function(self,name)
  assert(name=="Visible");return self
 end} end
 local function prompt(radius,enabled)
  return {Enabled=enabled,MaxActivationDistance=radius,holds=0,InputHoldEnd=function(self)self.holds+=1 end}
 end
 local function connectClient(signal,callback) signal.emit=callback end
 local cleanup
 local function ownClient(callback) cleanup=callback end
 local modal,conversationPanel,devPanel=panel(),panel(),panel()
 local first=prompt(10,true)
 tagged[1]=first
'''
PROMPT_CHECKS = r'''
 assert(first.MaxActivationDistance==10 and first.holds==0,"Closed menu changed portal")
 modal.Visible=true;modal.emit()
 assert(first.MaxActivationDistance==0 and first.holds==1,"Open menu left physical portal active")
 local streamed=prompt(8,false)
 table.insert(tagged,streamed);add.emit(streamed)
 assert(streamed.MaxActivationDistance==0 and not streamed.Enabled,"Streamed portal escaped open panel")
 conversationPanel.Visible=true;conversationPanel.emit()
 modal.Visible=false;modal.emit()
 assert(first.MaxActivationDistance==0 and first.holds==1,"Overlapping panels released the portal")
 first.Enabled=false
 remove.emit(streamed);table.remove(tagged)
 assert(streamed.MaxActivationDistance==8 and not streamed.Enabled,"Stream-out lost radius or external lock")
 conversationPanel.Visible=false;conversationPanel.emit()
 assert(first.MaxActivationDistance==10 and not first.Enabled,"Close overwrote independent prompt lock")
 devPanel.Visible=true;devPanel.emit()
 first.MaxActivationDistance=4
 devPanel.Visible=false;devPanel.emit()
 assert(first.MaxActivationDistance==4,"Close overwrote another radius")
 devPanel.Visible=true;devPanel.emit()
 cleanup()
 assert(first.MaxActivationDistance==4 and not first.Enabled,"HUD cleanup stranded the portal")
end
exercise(false);exercise(true)
print("PASS reciprocal portal panel input ownership, overlap, stream and cleanup")
'''
run(prompt_guard, setup=PROMPT_SETUP, checks=PROMPT_CHECKS)
if '--negative-controls' in sys.argv:
    for old,new,message in (
        ('prompt:InputHoldEnd()', '', 'Open menu left physical portal active'),
        (' or conversationPanel.Visible', '', 'Overlapping panels released the portal'),
        ('if prompt.MaxActivationDistance==0 then', 'if true then', 'Close overwrote another radius'),
        ('connectClient(tags:GetInstanceAddedSignal(tag),update)', '', 'Streamed portal escaped open panel'),
    ):
        assert old in prompt_guard
        run(prompt_guard.replace(old,new), message, setup=PROMPT_SETUP, checks=PROMPT_CHECKS)


server = (ROOT / 'src/ServerScriptService/Bootstrap.server.luau').read_text(encoding='utf-8')
join_start = server.index(' stepVoiceEligibility(p,s,os.clock());dispatchVoiceEligibility(os.clock())\n state(p,loadMessage or')
join_end = server.index('\nend\nlocal function joinTracked', join_start)
welcome = server[join_start:join_end]
WELCOME_SETUP = r'''
local Config={}
local p,s={},{}
local function stepVoiceEligibility()end
local function dispatchVoiceEligibility()end
local snapshot
local function state(player,message,conversation,urgent,key)
 assert(player==p and conversation==nil and urgent==false,'Join changed the State contract')
 snapshot={message=message,key=key}
end
local function join(localFixture,loadMessage)
'''
WELCOME_CHECKS = r'''
 return snapshot
end
local city=join(false,nil)
assert(city.key=="welcome" and city.message:find("explore the coast",1,true),"City welcome changed")
Config.ResonanceLayout={}
local function checkHallWelcome(welcome,destination)
 assert(welcome.key=="welcome" and not welcome.message:find("explore the coast",1,true),
  "Hall got the City welcome")
 assert(welcome.message:find("PvP past cyan line",1,true),"Hall welcome lost the PvP boundary")
 assert(welcome.message:find("once shield ends.\n",1,true),"Hall welcome lost the spawn shield timing")
 assert(welcome.message:find(destination.." portal behind spawn",1,true),"Hall welcome lost its rear destination")
 assert(utf8.len(welcome.message)<=68,"Hall welcome exceeded its compact copy budget")
end
checkHallWelcome(join(false,nil),"Training")
Config.ResonanceTravel=true
for _,linked in {false,true} do
 Config.ResonanceTravelLinked=linked
 checkHallWelcome(join(false,nil),"Overworld")
end
local recovery=join(false,"Progress may be missing")
assert(recovery.message=="Progress may be missing" and recovery.key==nil,"Hall welcome masked profile recovery")
local rehearsal=join(true,"Local sustained prototype · saving disabled")
assert(rehearsal.message:find("saving disabled",1,true) and rehearsal.key=="welcome","Local fixture lost the saving notice")
print("PASS 6 world-specific join welcome checks")
'''

run(welcome, setup=WELCOME_SETUP, checks=WELCOME_CHECKS)
arena = (ROOT / 'prototypes/resonance-arena/Arena.server.luau').read_text(encoding='utf-8')
peer_start = arena.index(' crossPlace.BindArrival(')
peer_arrival = arena[peer_start:arena.index('\n return', peer_start)]
PEER_SETUP = r'''
local point, Vector3 = 10, {zAxis=1}
local CFrame = {lookAt=function(at,toward) return {at,toward} end}
local peerMessage
local crossPlace = {BindArrival=function(destination,message) peerMessage=message end}
'''
PEER_CHECKS = r'''
assert(utf8.len("Arrival rehearsal. "..peerMessage)<=80,"Hall peer arrival exceeded its compact copy budget")
assert(peerMessage:find("PvP beyond the cyan line",1,true),"Hall peer arrival lost the PvP boundary")
assert(peerMessage:find("Overworld portal behind spawn",1,true),"Hall peer arrival lost its rear destination")
print("PASS compact Hall peer arrival and both actionable directions")
'''
run(peer_arrival, setup=PEER_SETUP, checks=PEER_CHECKS)
rally = arena[arena.index('local rallyBoard'):arena.index('local _,returnTitle=lettering(rallyBoard')]
RALLY_SETUP = r'''
local crossPlace=true
local list={}
local function signal() return {Connect=function(self,fn)self.fire=fn end} end
local players={GetPlayers=function()return list end,PlayerAdded=signal(),PlayerRemoving=signal()}
local game={GetService=function(_,key)assert(key=="Players");return players end}
local Enum={NormalId={Back=1}}
local subtitle={}
local function sign(_,_,_,_,_,_,_,_,body)subtitle.Text=body;return {},subtitle end
'''
RALLY_CHECKS = r'''
local a,b,c={},{},{}
local function solo()assert(subtitle.Text=="TRAINING IN OVERWORLD","Solo player lacks training route")end
local function group()assert(subtitle.Text=="DUELS & TRAVEL","Group lost duel menu cue")end
solo()
list={a};players.PlayerAdded.fire(a);solo()
list={a,b};players.PlayerAdded.fire(b);group()
list={a,b,c};players.PlayerRemoving.fire(c);group()
list={a,b};players.PlayerRemoving.fire(b);solo()
list={a,c};players.PlayerAdded.fire(c);group()
print("PASS Hall solo training and group rally transitions")
'''
run(rally,setup=RALLY_SETUP,checks=RALLY_CHECKS)
run(rally,setup=RALLY_SETUP.replace('crossPlace=true','crossPlace=false'),
    checks='assert(subtitle.Text=="" and not players.PlayerAdded.fire);print("PASS standalone rally")')
run(GATE)
start = server.index('do\n local travelModule=script.Parent:FindFirstChild("TravelGate")')
end = server.index('local function arrivedFromAnotherPlace', start)
prep = PREPARATION_CHECKS.replace('BOOTSTRAP_PREPARATION', server[start:end])
HALL_WORLD_CHECKS = HALL_WORLD_CHECKS.replace('BOOTSTRAP_PREPARATION', server[start:end])
run(GATE, checks=prep)
if '--negative-controls' in sys.argv:
    for original, mutation, reason in (
        ('requireSave and not s.canSave', 'requireSave and (not s.canSave or s.testBaseline)', 'Test travel did not attempt a protected checkpoint'),
        ('s.testBaseline or s.data', 's.data', 'Temporary levels reached the travel save'),
        ('requireSave and not s.canSave', 'requireSave and not s.canSave and not s.testBaseline', 'Test tools bypassed a read-only profile'),
        ('s.canSave=false;s.saveDelayed=false', 's.canSave=false', 'Terminal checkpoint left an automatic retry active'),
        ('nil,true,"save")', 'nil,false,"save")', 'Terminal checkpoint missed immediate save warning'),
        ('sessions[p]~=s or not p.Parent', 'not p.Parent', 'Retired checkpoint published stale ownership loss'),
    ):
        assert prep.count(original) == 1
        run(GATE, reason, checks=prep.replace(original, mutation))
for original, mutation, reason in (
    ('math.ceil(remaining)\n local revision', '10\n local revision', 'Final fraction still displayed a full combat lock'),
    ('or player:GetAttribute("TravelStatus")~=revision', '', 'Stale retry replaced a newer notice'),
    ('if seconds==1 then delay=', 'if false then delay=', 'Retry invited before request debounce expired'),
    ('if not nextRequest[player] or player.Parent', 'if player.Parent', 'Removal signal left countdown running'),
    ('left and latest==combatAt', 'left', 'Renewed combat continued old retry countdown'),
    ('if player.Character~=character then', 'if false then', 'Respawn kept old countdown'),
    ('player.Parent~=players or pending[player]', 'pending[player]', 'Departed player got a travel callback'),
):
    assert GATE.count(original) == 1, original
    run(GATE.replace(original, mutation), checks=prep, expected=reason)
for original, mutation, reason in (
    ('select("#",...)==0', 'true', 'Button accepted a caller-selected place'),
    ('local reason,remaining,combatAt=blocked(player,character)', 'local reason,remaining,combatAt=nil', 'Button escaped the combat guard'),
    ('   setTravelStatus(player,"Preparing travel...")', '   advance(5);setTravelStatus(player,"Preparing travel...")', 'Travel added a countdown or wait after combat ended'),
    ('pending[player]~=attempt or not ready()', 'pending[player]~=attempt', 'Walking out of prompt range during preparation did not cancel'),
    ('    return blocked(player,character)\n   end', '    return nil\n   end', 'An attack during preparation did not interrupt the prompt'),
    ('and player.Character==character\n    and root', '\n    and root', 'Linked portal started travel for a replaced character'),
):
    assert GATE.count(original) == 1, original
    run(GATE.replace(original, mutation), expected=reason)
run(GATE + HALL_WORLD_SETUP + WORLD, checks=HALL_WORLD_CHECKS)
run(PORTAL, setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
# Exercise the generated bootstrap call and portal adapter without starting the engine.
with tempfile.TemporaryDirectory(prefix='nexus-arrival-source-') as directory:
    work = Path(directory)
    shutil.copytree(ROOT / 'src', work / 'src')
    prepare_world(work, 'NexusArrivalRegression', 0, 0, 0, hall=False)
    staged_server = work / 'src/ServerScriptService'
    staged_entry = (staged_server / 'Bootstrap.server.luau').read_text(encoding='utf-8')
    staged_portal = (staged_server / 'CityPortal.luau').read_text(encoding='utf-8')
    staged_call, = [line for line in staged_entry.splitlines() if 'require(script.Parent.CityPortal)' in line]
    run(staged_portal, setup=PORTAL_SETUP, checks=NEXUS_ARRIVAL_CHECKS.replace('STAGED_PORTAL_CALL', staged_call))
    if '--negative-controls' in sys.argv:
        run(staged_portal, expected='Paired Overworld arrival does not name Nexus City: Academy arrival.',
            setup=PORTAL_SETUP, checks=NEXUS_ARRIVAL_CHECKS.replace('STAGED_PORTAL_CALL', 'bind(world,World.SafeSpawn.Position)'))
run(layout, setup=LAYOUT_SETUP, checks=LAYOUT_CHECKS)
run(guide_cards, setup=GUIDE_SETUP, checks=GUIDE_CHECKS)
private_ids = (
    (10776634121, 99000000002, 99000000003),
    (99000000001, 129633453937072, 99000000003),
    (99000000001, 99000000002, 129633453937072),
    (99000000001, 115277690549844, 99000000003),
    (99000000001, 99000000002, 115277690549844),
)
for flag in ("--travel-studio-ids", "--travel-client-ids"):
    for ids, extra, message in (
        ((0, 99000000002, 99000000003), (), "positive approved test universe ID"),
        ((99000000001, 99000000002, 99000000002), (), "distinct positive test place IDs"),
        ((10769005350, 99000000002, 99000000003), (), "known production IDs"),
        ((10767534975, 99000000002, 99000000003), (), "known production IDs"),
        ((99000000001, 90337242377543, 99000000003), (), "known production IDs"),
        ((99000000001, 99000000002, 122465114514497), (), "known production IDs"),
        ((99000000001, 99000000002, 99000000003), ("--travel-local-qa",), "separate fixture"),
    ):
        result = subprocess.run([sys.executable, str(ROOT / "tests/build_sustained_review.py"),
                                 flag, *map(str, ids), *extra],
                                capture_output=True, text=True, timeout=10)
        assert result.returncode == 2 and message in result.stderr, result.stdout + result.stderr
    for ids in private_ids:
        result = subprocess.run([sys.executable, str(ROOT / "tests/build_sustained_review.py"), flag, *map(str, ids)],
                                capture_output=True, text=True, timeout=10)
        assert result.returncode == 2 and "known production IDs" in result.stderr, result.stdout + result.stderr
print("PASS linked gameplay build input guards")

with tempfile.TemporaryDirectory(prefix='travel-id-guard-') as directory:
    output = Path(directory)
    for ids in ((10769005350, 99000000002, 99000000003),
                (10767534975, 99000000002, 99000000003),
                (99000000001, 90337242377543, 99000000003),
                (99000000001, 99000000002, 122465114514497), *private_ids):
        with patch.object(sys, 'argv', ['build_world_travel.py', '--test-ids', *map(str, ids)]), \
             patch.object(build_world_travel.subprocess, 'run', side_effect=AssertionError(
                 'Geometry-only builder reached the compiler for known production IDs')) as compiler, \
             patch.object(sys.stderr, 'write') as messages:
            try:
                build_world_travel.main(output)
            except SystemExit as error:
                assert error.code == 2 and any('known production IDs' in call.args[0] for call in messages.call_args_list)
            else:
                raise AssertionError('Geometry-only builder accepted known production IDs')
            compiler.assert_not_called()
            assert not list(output.iterdir()), 'Rejected test IDs left build artifacts'
print('PASS geometry-only production ID guards')

# Drive the actual builders against isolated output directories. A tool failure
# after writing half an artifact must preserve both previous published files.
def check_pair_build(builder, flags, names, metadata):
    with tempfile.TemporaryDirectory(prefix='travel-pair-regression-') as directory:
        output = Path(directory)
        expected = {name: ('verified ' + name).encode() for name in (*names, *metadata)}
        for name, raw in expected.items():
            (output / name).write_bytes(raw)

        def build(result, fail_hall=False, change_asset=False, fail_replace=False, invalid_hall_voice=False):
            altered = False
            read_bytes = Path.read_bytes
            replace = Path.replace
            referenced_asset = ROOT / 'assets/vfx/FireBeam.rbxm'

            def tool(command, **kwargs):
                nonlocal altered
                if command[1] == 'build':
                    target = Path(command[-1])
                    if len(metadata) == 2:
                        tree = json.loads(Path(command[2]).read_text())['tree']['ServerScriptService']
                        guard = Path(tree['TravelSettings']['$path']).read_text()
                        source = Path(tree['Bootstrap']['$path']).read_text()
                        assert 'combat=true' in guard
                        assert 'travel.SetPreparation(function' in source and 'PortalTravelRequest' in source
                    if target.suffix == '.rbxlx':
                        default_voice = 'false' if invalid_hall_voice and target.name.startswith('Hall') else 'true'
                        target.write_text('<roblox><Item class="VoiceChatService"><Properties>'
                                          '<token name="UseAudioApi">2</token>'
                                          f'<bool name="EnableDefaultVoice">{default_voice}</bool>'
                                          '</Properties></Item></roblox>')
                        return subprocess.CompletedProcess(command, 0)
                    target.write_bytes((result + ':' + target.name).encode())
                    if target.name.startswith('Hall'):
                        if fail_hall:
                            raise subprocess.CalledProcessError(1, command)
                        altered = change_asset
                return subprocess.CompletedProcess(command, 0)

            def staged_read(path):
                raw = read_bytes(path)
                return raw + b'asset changed' if altered and path == referenced_asset else raw

            def staged_replace(path, target):
                if fail_replace and path.name == names[1]:
                    raise PermissionError('Simulated open Hall artifact')
                return replace(path, target)

            with (patch.object(sys, 'argv', ['build'] + flags),
                  patch.object(builder.subprocess, 'run', side_effect=tool),
                  patch.object(Path, 'read_bytes', staged_read),
                  patch.object(Path, 'replace', staged_replace)):
                builder.main(output)

        try:
            build('partial', fail_hall=True)
        except subprocess.CalledProcessError:
            pass
        else:
            raise AssertionError('Injected Hall failure did not stop the build')
        assert {p.name: p.read_bytes() for p in output.iterdir()} == expected, (
            'Failed Hall build replaced the previous verified pair', builder.__name__)

        if len(metadata) == 2:
            try:
                build('disabled Hall voice', invalid_hall_voice=True)
            except ValueError as error:
                assert 'VoiceChatService' in str(error)
            else:
                raise AssertionError('A pair with disabled Hall voice passed the build audit')
            assert {p.name: p.read_bytes() for p in output.iterdir()} == expected
            try:
                build('changed asset', change_asset=True)
            except RuntimeError as error:
                assert 'sources changed' in str(error)
            else:
                raise AssertionError('A bundled asset changed without invalidating the staged pair')
            assert {p.name: p.read_bytes() for p in output.iterdir()} == expected

        build('complete')
        assert set(p.name for p in output.iterdir()) == set(expected)
        if len(metadata) == 2:
            manifests = [json.loads((output / name).read_text()) for name in metadata]
            hashes = [entry['artifactSha256'] for entry in manifests]
            assert manifests[0]['sourceSha256'] == manifests[1]['sourceSha256']
            assert [(entry['sourcePlaceId'], entry['destinationPlaceId']) for entry in manifests] == [
                (99000000002, 99000000003), (99000000003, 99000000002)]
        else:
            manifest = json.loads((output / metadata[0]).read_text())
            assert [entry['file'] for entry in manifest['artifacts']] == list(names)
            hashes = [entry['sha256'] for entry in manifest['artifacts']]
        assert hashes == [hashlib.sha256((output / file).read_bytes()).hexdigest() for file in names]

        try:
            build('interrupted replacement', fail_replace=True)
        except PermissionError as error:
            assert 'open Hall' in str(error)
        else:
            raise AssertionError('Injected Hall replacement failure did not stop the build')
        assert all(not (output / name).exists() for name in metadata), (
            'An interrupted replacement advertised an incomplete pair', builder.__name__)


for flag, suffix in (('--travel-studio-ids', 'StudioTest'), ('--travel-client-ids', 'ClientTest')):
    names = tuple(role + 'PlayableTravel' + suffix for role in ('City', 'Hall'))
    check_pair_build(build_sustained_review, [flag, '99000000001', '99000000002', '99000000003'],
                     tuple(name + '.rbxl' for name in names), tuple(name + '.provenance.json' for name in names))
check_pair_build(build_world_travel, [], ('CityTravelRehearsal.rbxl', 'HallTravelRehearsal.rbxl'), ('rehearsal.json',))
check_pair_build(build_world_travel, ['--test-ids', '99000000001', '99000000002', '99000000003'],
                 ('CityTravelStudioTest.rbxl', 'HallTravelStudioTest.rbxl'), ('studio-test.json',))
print('PASS paired-build success, failed compile, disabled Hall voice, changed asset, and interrupted replacement checks')


if '--negative-controls' in sys.argv:
    run(GATE.replace('statusSerial.."|"..message','message'),
        'Repeated preview reused the same status attribute')
    run(GATE.replace('if not prepare then return end', 'if not prepare then setTravelStatus(player,"unexpected");return end'),
        'Playable portal skipped missing combat preparation')
    run(GATE.replace('or human.Health<health then', 'then'),
        'A nonlethal hit did not cancel travel')
    hall = GATE + HALL_WORLD_SETUP + WORLD
    for old,new,reason in (
        ('math.abs(a.X)>=side','false','Side entry escaped the combat line'),
        ('a.Z<=front and b.Z>=front','false','Walk or jump crossed the combat line'),
        ('if Layout.IsSafeApron(a) then','if not Layout.IsSafeApron(b) then','Fast crossing tunneled through the cyan zone'),
        ('if not locked or not a','if not a','Out-of-combat player could not approach the portal'),
    ):
        assert hall.count(old)==1
        run(hall.replace(old,new),reason,checks=HALL_WORLD_CHECKS)
    run(hall.replace('if travelGate then', 'if false then'),
        'Configured Studio Hall rejected its own runtime', checks=HALL_WORLD_CHECKS)
    run(hall.replace(' require(travelGate)', ''),
        'Hall adapter bypassed its configured runtime', checks=HALL_WORLD_CHECKS)
    run(PORTAL.replace('workspace:SetAttribute("PvPHallPortalPosition",portal.Position)', ''),
        'Guide target does not match the bound portal', setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
    run(PORTAL.replace('workspace:SetAttribute("PvPHallPortalDistance",prompt.MaxActivationDistance)', ''),
        'Guide range does not match the bound portal', setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
    run(guide_cards.replace('arrivalDistance=academy.hallPortalDistance', 'arrivalDistance=nil'),
        'Map guide ignored the replicated portal range', setup=GUIDE_SETUP, checks=GUIDE_CHECKS)
    run(guide_cards.replace('"PvP Arena Portal"', '"Arena"'),
        'Portal lacked a distinct map destination', setup=GUIDE_SETUP, checks=GUIDE_CHECKS)
    run(guide_cards.replace('isGuiding and "CLEAR" or "GUIDE"', '"GUIDE"'),
        'Map did not offer Clear for the selected portal', setup=GUIDE_SETUP, checks=GUIDE_CHECKS)
    run(guide_cards.replace('if current and current.kind=="place" and current.id==id then academy.clearGuide() end',
                            'academy.clearGuide()'),
        'Stale portal Clear removed a newer guide', setup=GUIDE_SETUP, checks=GUIDE_CHECKS)
    run(welcome.replace('Config.ResonanceLayout','false'),
        'Hall got the City welcome', setup=WELCOME_SETUP, checks=WELCOME_CHECKS)
    run(welcome.replace('(Config.ResonanceTravel and "Overworld" or "Training")', '"Training"'),
        'Hall welcome lost its rear destination', setup=WELCOME_SETUP, checks=WELCOME_CHECKS)
    run(welcome.replace('loadMessage or (','('),
        'Hall welcome masked profile recovery', setup=WELCOME_SETUP, checks=WELCOME_CHECKS)
    run(welcome.replace('PvP past cyan line', 'PvP nearby'),
        'Hall welcome lost the PvP boundary', setup=WELCOME_SETUP, checks=WELCOME_CHECKS)
    run(welcome.replace('once shield ends', 'at any time'),
        'Hall welcome lost the spawn shield timing', setup=WELCOME_SETUP, checks=WELCOME_CHECKS)
    run(welcome.replace('portal behind spawn.', 'portal behind spawn. Hold to travel.'),
        'Hall welcome exceeded its compact copy budget', setup=WELCOME_SETUP, checks=WELCOME_CHECKS)
    run(rally.replace('player~=leaving','true'),'Solo player lacks training route',setup=RALLY_SETUP,checks=RALLY_CHECKS)
    run(rally.replace('count<2','count<3'),'Group lost duel menu cue',setup=RALLY_SETUP,checks=RALLY_CHECKS)
    run(peer_arrival.replace('PvP beyond the cyan line', 'PvP nearby'),
        'Hall peer arrival lost the PvP boundary', setup=PEER_SETUP, checks=PEER_CHECKS)
    run(peer_arrival.replace('Overworld portal behind spawn', 'Overworld portal nearby'),
        'Hall peer arrival lost its rear destination', setup=PEER_SETUP, checks=PEER_CHECKS)
    run(peer_arrival.replace('Overworld portal behind spawn.',
                             'Overworld portal behind spawn. Hold to travel when ready.'),
        'Hall peer arrival exceeded its compact copy budget', setup=PEER_SETUP, checks=PEER_CHECKS)
    run(GATE.replace('if rehearsal then prompt.ActionText="Preview portal" end', ''),
        'Rehearsal advertised a real transfer')
    run(GATE.replace('if rehearsal then prompt.ActionText="Preview portal" end', 'prompt.ActionText="Preview portal"'),
        'Configured travel prompt lost its action or destination')
    run(GATE.replace('  if pending[player] then\n', '  if false then\n'), 'Duplicate hold or wrong travel target')
    run(GATE.replace('if message then setTravelStatus(player,message) end', ''),
        'Repeated hold during opening did not acknowledge the existing transfer')
    run(GATE.replace('  if not ready() then return end\n', '').replace('  serial+=1', '  if not ready() then return end\n  serial+=1'),
        'Distant player refreshed a pending notice')
    run(GATE.replace('if type(data)=="table" and data.travelAttempt==attempt.id then', 'if type(data)=="table" then'), 'Stale failure unlocked a newer pending attempt')
    run(GATE.replace('setTravelStatus(player,"Portal is still connecting. Please wait.")', ''),
        'A slow portal gave no feedback or started a second transfer')
    run(GATE.replace('setTravelStatus(player,"Travel stalled. Leave and rejoin the game.")', ''),
        'No actionable recovery on a stalled portal')
    run(GATE.replace('attempt.stalled=true', 'attempt.stalled=true;clearPending(player,attempt)'),
        'Stalled portal failed to repeat recovery advice safely')
    run(GATE.replace('pending[player]==attempt and player.Parent==players','pending[player] and player.Parent==players'),
        'Stale timer changed the newer transfer')
    run(GATE.replace('assert(studio~=clientTest and (','assert(('), 'Travel gate accepted live context')
    run(GATE.replace('studio~=clientTest and (','(studio or clientTest) and ('), 'Client test admitted Studio')
    run(GATE.replace('game.PlaceId==settings.source','(clientTest or game.PlaceId==settings.source)'),
        'Client test admitted the other endpoint')
    run(GATE.replace(' or from.SourcePlaceId~=settings.destination',''), 'Arrival trusted a different place or payload')
    run(GATE.replace('player.CharacterAdded:Once(land)','player.CharacterAdded:Connect(land)'), 'Respawn replayed inbound arrival')
    run(GATE.replace('    task.wait(.05)','    do return end'), 'Arrival moved a replaced character or skipped the new one')
    run(GATE.replace(' or not seen[player]', ''), 'Departure did not cancel pending arrival')
    run(GATE.replace('local deadline=os.clock()+10', 'local deadline=os.clock()+20'),
        'Arrival waited past its bounded retry window or warped a late respawn')
    run(GATE.replace('player:SetAttribute("TravelArrivalStatus",nil)\n      end', '\n   end'), 'Arrival guidance survived character removal')
    run(GATE.replace('player:SetAttribute("TravelArrivalStatus",nil)\n      end',
                     'player:SetAttribute("TravelArrivalStatus",nil);player:SetAttribute("TravelStatus",nil)\n      end'),
        'Character removal cleared newer travel feedback')
    run(GATE.replace('player:SetAttribute("TravelArrivalStatus",nil)\n return revision', 'return revision'),
        'Portal result retained superseded arrival guidance')
    run(PORTAL.replace('part.CanQuery=false', 'part.CanQuery=true'), 'Gateway art changes collision or rays',
        setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
    run(PORTAL.replace('prompt.MaxActivationDistance=10', 'prompt.MaxActivationDistance=13'),
        'Gateway changed the original prompt', setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
    run(PORTAL.replace('spawnPosition+Vector3.new(14,0,0)', 'spawnPosition+Vector3.new(8,0,0)'),
        'Fresh City spawn is already in portal activation range', setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
    run(hall_prompt.replace('Vector2.new(32,60)', 'Vector2.new(-32,60)'),
        'Hall phone offset has wrong direction', setup=HALL_PROMPT_SETUP, checks=HALL_PROMPT_CHECKS)
    run(layout.replace('UIS.PreferredInput==Enum.PreferredInput.Touch', 'true'),
        'Hybrid preferred Gamepad kept Hall touch offset', setup=LAYOUT_SETUP, checks=LAYOUT_CHECKS)
    run(PORTAL.replace('prompt.UIOffset=Vector2.new(0,72)', 'prompt.UIOffset=Vector2.new(0,0)'),
        'City portal prompt lost its HUD clearance offset', setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
    run(PORTAL.replace('prompt:AddTag("CityTravelPortal")', ''),
        'City prompt lost its orientation metadata', setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
    run(layout.replace('elseif viewport.Y>viewport.X then', 'elseif false then'),
        'Portrait did not restore the default prompt offset', setup=LAYOUT_SETUP, checks=LAYOUT_CHECKS)
    run(PORTAL.replace('label(face(direction,"ArenaWayfinding"),"PVP ARENA →"', 'label(face(direction,"ArenaWayfinding"),"PVP ARENA"'),
        'Academy approach lacks an arena direction', setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
    run(PORTAL.replace('Vector3.new(-4.45,5.6,.45)', 'Vector3.new(-6,5.6,.45)'),
        'Academy direction is detached or faces away', setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
    run(PORTAL.replace('if not trainingOnly then', 'if true then'),
        'Training directory gained a duplicate Hall or PvP board', setup=PORTAL_SETUP, checks=PORTAL_CHECKS)
    run(PORTAL.replace('floorY+.028', '.028'), 'Gateway floor art is buried in Academy paving',
        setup=PORTAL_SETUP, checks=PORTAL_CHECKS)

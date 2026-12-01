local Gate=require("../src/ReplicatedStorage/Shared/VoiceActivation")
local Controls=require("../src/StarterPlayer/StarterPlayerScripts/SustainedControls")
local Attack=require("../src/ReplicatedStorage/Shared/SustainedAttack")
-- Real client and server protocols with independent, deterministic 250 ms delivery.
local function runDelayedLink()
 local now,delay=0,.25
 local outgoing,incoming={},{}
 local active,sequence=false,nil
 local server=Attack.New()
 local control=Controls.new(Gate.new(),function(verb,arg)
  table.insert(outgoing,{at=now+delay,verb=verb,arg=arg})
 end,function()return 1 end)
 control:SetArmed(true)
 local firstAck,beganAt,firstPulse,stop
 local damaged=0
 for frame=1,175 do
  now=frame*.02
  while outgoing[1] and outgoing[1].at<=now do
   local message=table.remove(outgoing,1)
   local arg=message.arg
   if message.verb=="SustainedBegin" then
    assert(Attack.Begin(server,now,arg.sequence,25,arg.power,true))
    beganAt=now
    table.insert(incoming,{at=now+delay,active=true,sequence=arg.sequence})
   elseif message.verb=="SustainedPulse" then
    if Attack.Pulse(server,now,arg.sequence,arg.power,true) then firstPulse=firstPulse or now end
   else stop=Attack.Stop(server,now,arg) end
  end
  local hits,expired=Attack.Step(server,now,true,{1})
  for _,hit in ipairs(hits) do damaged+=hit.damage end
  if expired then table.insert(incoming,{at=now+delay,active=false,sequence=expired.sequence}) end
  while incoming[1] and incoming[1].at<=now do
   local message=table.remove(incoming,1)
   active,sequence=message.active,message.sequence
  end
  local power=now>.4 and now<2 and .5 or 0
  control:Step(.02,now,power,true,true,active,sequence)
  if control.attack and control.attack.acknowledged then firstAck=firstAck or now end
 end
 assert(firstAck and firstPulse and firstPulse<beganAt+Attack.InputTimeout,
  "A half-second round trip prevented a viable acknowledged beam")
 assert(stop and stop.reason=="stop" and damaged>20 and not server.active,
  "Quiet did not explicitly stop the delayed cast before server expiry")
end
runDelayedLink()
local sent={}
local aim=10
local c=Controls.new(Gate.new(),function(verb,arg) table.insert(sent,{verb,arg}) end,function() return aim end)
local now=0
local checks=0
local function check(v,message) assert(v,message);checks+=1 end
local function run(n,power,allowed,ready,active,seq)
 for _=1,n do
  now+=.05;c:Step(.05,now,power,allowed,ready,active,seq)
 end
end
local function count(verb)
 local n=0;for _,m in ipairs(sent) do if m[1]==verb then n+=1 end end;return n
end
run(20,1,true,true,false)
check(#sent==0,"Started while paused")
c:SetArmed(true)
run(10,1,true,true,false)
check(#sent==0,"No quiet before onset")
run(4,0,true,true,false);run(5,1,true,true,false)
check(#sent==1 and sent[1][1]=="SustainedBegin" and sent[1][2].sequence==1 and sent[1][2].aim==10,"Missing onset")
run(3,1,true,true,true,999)
check(#sent==1,"Wrong server sequence sent pulses")
aim=20
run(4,1,true,true,true,1)
check(count("SustainedPulse")==2 and sent[#sent][2].aim==20 and sent[#sent][2].sample==2,"Pulse pacing or refreshed aim failed")
run(4,0,true,true,true,1)
check(count("SustainedStop")==1 and sent[#sent][2]==1,"Quiet did not stop")
run(20,1,true,false,false)
check(count("SustainedBegin")==1,"Started during cooldown")
run(20,1,true,true,false)
check(count("SustainedBegin")==1,"Cooldown carried stale speech")
run(4,0,true,true,false);run(5,1,true,true,false)
run(20,1,true,true,false)
check(count("SustainedBegin")==2 and count("SustainedStop")==2 and not c.attack,"Unacknowledged attack hung or restarted")
check(c.unconfirmedUntil>now and c.gate.needsQuiet,"Missing acknowledgement omitted recovery notice or quiet gate")
run(4,0,true,true,false);run(5,1,true,true,false)
check(c.unconfirmedUntil==0,"Fresh attack retained old confirmation notice")
run(1,1,false,true,true,3)
check(count("SustainedStop")==3 and not c.attack,"Blocked UI did not stop")
run(4,0,true,true,false);run(5,1,true,true,false)
run(1,1,true,true,true,4);run(1,1,true,true,false,4)
check(not c.attack and count("SustainedStop")==3,"Server end did not clear local attack")
run(4,0,true,true,false);aim=nil;run(5,1,true,true,false)
check(count("SustainedBegin")==4 and not c.attack,"Missing camera sent attack")
aim=30;run(4,0,true,true,false);run(5,1,true,true,false)
c:SetArmed(false);c:SetArmed(false)
check(count("SustainedStop")==4 and not c.attack and not c.armed,"Pause failed or duplicated stop")
local fresh=Controls.new(Gate.new(),function() end,function() return 1 end)
fresh:ObserveAvailability(false)
check(not fresh.armed,"Unavailable mic auto-armed")
fresh:ObserveAvailability(true)
check(fresh.armed and fresh.gate.needsQuiet,"First calibration must arm behind quiet gate")
fresh:SetArmed(false);fresh:ObserveAvailability(true)
check(not fresh.armed,"Explicit pause was silently reversed")
fresh:SetArmed(true);fresh:ObserveAvailability(false);fresh:ObserveAvailability(true)
check(not fresh.armed,"Mic reconnect/death silently re-armed")
local background=Controls.new(Gate.new(),function() end,function() return 1 end)
background:ObserveAvailability(true,false)
check(background.initialized and not background.armed,"Background calibration armed microphone")
background:ObserveAvailability(true,true)
check(not background.armed,"Returning from background silently armed microphone")
background:SetArmed(true)
check(background.armed and background.gate.needsQuiet,"Explicit resume did not require quiet after background calibration")
local teardownMessages={}
local teardown=Controls.new(Gate.new(),function(verb,arg)table.insert(teardownMessages,{verb,arg}) end,function()return 1 end)
teardown:SetArmed(true)
for i=1,4 do teardown:Step(.05,i*.05,0,true,true,false) end
for i=5,9 do teardown:Step(.05,i*.05,1,true,true,false) end
check(teardown.attack~=nil and #teardownMessages==1,"Teardown fixture failed to start")
teardown:Destroy()
check(not teardown.armed and not teardown.attack and #teardownMessages==2 and teardownMessages[2][1]=="SustainedStop" and teardownMessages[2][2]==1,"Teardown did not stop pending attack")
teardown:Destroy();teardown:Cancel();teardown:SetArmed(true);teardown:ObserveAvailability(true)
for i=1,30 do teardown:Step(.05,1+i*.05,i<10 and 0 or 1,true,true,false) end
check(not teardown.armed and not teardown.attack and #teardownMessages==2,"Late callbacks revived controller or sent duplicate stop")
local idle=Controls.new(Gate.new(),function()error("Idle teardown sent packet")end,function()return 1 end)
idle:Destroy();idle:ObserveAvailability(true);idle:SetArmed(true)
check(not idle.armed,"Never-initialized destroyed controller auto-armed")
local packets={};local availableAim=true
local recovery=Controls.new(Gate.new(),function(verb,arg)table.insert(packets,{verb,arg})end,function()return availableAim and 1 or nil end)
recovery:SetArmed(true)
for i=1,4 do recovery:Step(.05,i*.05,0,true,true,false) end
for i=5,9 do recovery:Step(.05,i*.05,1,true,true,false) end
recovery:Step(.05,.5,1,true,true,true,1)
local before=#packets
recovery:Step(2,2.5,1,true,true,true,1)
check(#packets==before+1 and packets[#packets][1]=="SustainedPulse","Frame hitch burst multiple catch-up pulses")
availableAim=false;recovery:Step(.2,2.7,1,true,true,true,1)
check(not recovery.attack and packets[#packets][1]=="SustainedStop" and packets[#packets][2]==1,"Lost camera during active attack did not stop")
before=#packets;availableAim=true
for i=1,20 do recovery:Step(.05,2.7+i*.05,1,true,true,false) end
check(#packets==before and recovery.gate.needsQuiet,"Restored camera retriggered held voice without quiet")
for i=1,4 do recovery:Step(.05,3.7+i*.05,0,true,true,false) end
for i=1,5 do recovery:Step(.05,3.9+i*.05,1,true,true,false) end
check(recovery.attack and recovery.attack.sequence==2,"Fresh onset after camera recovery failed")
recovery:Step(.05,4.2,1,true,true,true,2)
recovery:Step(.05,4.25,0/0,true,true,true,2)
check(not recovery.attack and packets[#packets][1]=="SustainedStop","Invalid live power retained an active attack")
before=#packets
for i=1,20 do recovery:Step(.05,4.25+i*.05,i<6 and 0 or 1,true,true,true,2) end
check(#packets==before,"Server-active state without local ownership started another attack")
local delayedPackets={}
local delayed=Controls.new(Gate.new(),function(verb,arg)table.insert(delayedPackets,{verb,arg})end,function()return 1 end)
local delayedNow=0
local function delayedRun(n,power,active,sequence)
 for _=1,n do
  delayedNow+=.05;delayed:Step(.05,delayedNow,power,true,true,active,sequence)
 end
end
delayed:SetArmed(true)
delayedRun(4,0,false);delayedRun(5,1,false)
check(delayed.attack and delayed.attack.sequence==1,"Delayed acknowledgement fixture did not start")
delayedRun(19,1,false)
local pendingCount=#delayedPackets
check(not delayed.attack and pendingCount>=3 and pendingCount<=9
 and delayedPackets[1][1]=="SustainedBegin" and delayedPackets[pendingCount][1]=="SustainedStop","Timeout did not send exactly one stop")
for i=2,pendingCount-1 do
 local packet=delayedPackets[i]
 check(packet[1]=="SustainedPulse" and packet[2].sequence==1 and packet[2].sample==i-1,"Pending pulse was out of sequence")
end
delayedRun(10,0,true,1);delayedRun(10,1,true,1)
check(#delayedPackets==pendingCount and delayed.gate.needsQuiet,"Late server acknowledgement revived timed-out attack or accumulated quiet")
delayedRun(10,1,false,1)
check(#delayedPackets==pendingCount,"Server end restarted held voice after late acknowledgement")
delayedRun(4,0,false,1);delayedRun(5,1,false,1)
check(delayed.attack and delayed.attack.sequence==2 and #delayedPackets==pendingCount+1,"Fresh onset did not recover with a new sequence")
delayedRun(3,1,true,1)
check(#delayedPackets==pendingCount+1 and not delayed.attack.acknowledged,"Old sequence acknowledged a newer attempt")
delayedRun(1,1,true,2)
check(delayed.attack.acknowledged and #delayedPackets==pendingCount+2
 and delayedPackets[#delayedPackets][1]=="SustainedPulse"
 and delayedPackets[#delayedPackets][2].sequence==2,"Current acknowledgement did not resume correctly sequenced pulses")
local cooldownMessages={}
local cooling=Controls.new(Gate.new(),function(verb,arg)table.insert(cooldownMessages,{verb,arg})end,function()return 1 end)
cooling:SetArmed(true)
local cooldownNow=0
local function cooldownFrames(n,power,allowed,ready,coolingDown)
 for _=1,n do
  cooldownNow+=.05
  cooling:Step(.05,cooldownNow,power,allowed,ready,false,nil,coolingDown)
 end
end
cooldownFrames(100,0,true,true,true)
check(#cooldownMessages==0 and not cooling.gate.needsQuiet,"Five quiet seconds during cooldown did not satisfy rearm")
cooldownFrames(4,1,true,true,false)
check(#cooldownMessages==0,"First onset was shortened at cooldown expiry")
cooldownFrames(1,1,true,true,false)
check(#cooldownMessages==1 and cooldownMessages[1][1]=="SustainedBegin","Fresh onset after cooldown required a second quiet period")
cooling:Cancel();table.clear(cooldownMessages)
cooldownFrames(30,0,true,true,true)
cooldownFrames(10,1,true,true,true)
cooldownFrames(14,1,true,true,false)
check(#cooldownMessages==0 and cooling.gate.needsQuiet,"Held voice from cooldown started at expiry")
cooldownFrames(4,0,true,true,true)
cooldownFrames(1,0,false,true,true)
cooldownFrames(14,1,true,true,false)
check(#cooldownMessages==0 and cooling.gate.needsQuiet,"UI interruption left cooldown quiet banked")
cooldownFrames(4,0,true,true,true)
cooldownFrames(1,0,true,false,true)
cooldownFrames(14,1,true,true,false)
check(#cooldownMessages==0 and cooling.gate.needsQuiet,"Lost mic readiness left cooldown quiet banked")
cooldownFrames(4,0,true,true,true)
cooldownNow+=.05
cooling:Step(.05,cooldownNow,0,true,true,true,1,true)
cooldownFrames(14,1,true,true,false)
check(#cooldownMessages==0 and cooling.gate.needsQuiet,"Late server activity retained cooldown quiet or sent input")
do
 local messages={}
 local control=Controls.new(Gate.new(),function(verb,arg)table.insert(messages,{verb,arg})end,function()return 1 end)
 local time=0
 local function frames(count,power,canStart,active)
  for _=1,count do
   time+=.05
   control:Step(.05,time,power,true,true,active,active and 1 or nil,false,canStart)
  end
 end
 control:SetArmed(true)
 frames(4,0,false);frames(10,1,false)
 check(#messages==0 and control.armed and control.sequence==0 and control.gate.needsQuiet,
  "Apron speech started a beam or disarmed the controls")
 frames(10,1,true)
 check(#messages==0,"Held apron speech started a beam on entry")
 frames(3,0,true);frames(10,1,true)
 check(#messages==0,"Incomplete quiet period rearmed the first floor beam")
 frames(4,0,true);frames(4,1,true)
 check(#messages==0,"Floor beam fired before full fresh onset")
 frames(1,1,true)
 check(#messages==1 and messages[1][1]=="SustainedBegin","Fresh floor onset did not begin the first cast")
 frames(4,1,false,true)
 check(control.attack and control.attack.acknowledged and #messages>1 and messages[#messages][1]=="SustainedPulse",
  "Crossing onto the apron canceled a confirmed cast")
 frames(4,0,false,true)
 check(not control.attack and messages[#messages][1]=="SustainedStop","Quiet did not stop a cast on the apron")
 table.clear(messages)
 frames(4,0,false);frames(4,1,true)
 check(#messages==0,"Quiet apron shortened floor onset")
 frames(1,1,true)
 check(#messages==1 and messages[1][1]=="SustainedBegin" and messages[1][2].sequence==2,
  "Quiet on apron did not ready the next fresh floor onset")
end
print("PASS "..checks.." synthetic sustained control checks")

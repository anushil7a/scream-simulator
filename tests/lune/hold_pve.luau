-- Actual client controls, Action dispatch, aim, protocol and damage functions.
-- Synthetic clock, rooms, players and raycasts. No native device claims.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local V=rb.Vector3.new
local server="src/ServerScriptService/"
local shared="src/ReplicatedStorage/Shared/"
local client="src/StarterPlayer/StarterPlayerScripts/"
local env=table.clone(rb)
local function load(path)
 return luau.load(fs.readFile(path),{environment=env})()
end
local Attack=load(shared.."SustainedAttack.luau")
local Records=load(server.."PlayerRecords.luau")
local Combat=load(shared.."VoiceCombat.luau")
local Controls=load(client.."SustainedControls.luau")
local Gate=load(shared.."VoiceActivation.luau")
local adapter=load(server.."SustainedAttackAdapter.luau").new(Attack,Combat,load(server.."SustainedAim.luau"))
local function nop() end
local t,arena,cover,dead,dispatch,awards
local attrs={}
local p={UserId=33,Character={FindFirstChild=nop},SetAttribute=function(_,k,v)attrs[k]=v end,
 GetAttribute=function(_,k)return attrs[k]end}
local root={Position=V(0,0,0)}
local h={Health=100}
local s={sustained=adapter.New(),voice={},micReady=false,data={level=1,sound="Default"},
 protectedUntil=0,dodgingUntil=0}
-- Keep career and visit totals distinct. Only the production Action and
-- stepSustained hooks may change these counters, including on a final tick.
s.data.records={casts=8,connects=3,damage=45,best=21}
s.records=Records.new(s)
local function totals(casts,hits,damage,best)
 local snapshot=s.records:Snapshot()
 local visit,career=snapshot.visit,snapshot.career
 assert((visit.casts or 0)==casts and (visit.connects or 0)==hits,"Wrong accepted cast or connection count")
 assert((visit.damage or 0)==damage and (visit.best or 0)==best,"Wrong cumulative or best cast damage")
 assert(career.casts==8+casts and career.connects==3+hits,"Career accuracy lost prior history")
 assert(career.damage==45+damage and career.best==math.max(21,best),"Career damage leaked or reset")
end
local config={Gear={Multiplier=function()return 1 end},HealQuietSeconds=12,
 GetSound=function()return {level=1}end,InArena=function()return arena end}
local rules=load(shared.."TrainingRules.luau")
local aim=V(0,1,15)
local function bot(id,tier)
 return {model={},root={Parent=true,Position=aim},id=id,alive=true,health=80,maxHealth=80,training=tier,credit={},start=aim}
end
local rookie,other=bot(1,rules.Tiers[1]),bot(2)
local body={Position=aim,Parent=true}
s.soundCheck=load(server.."SoundCheck.luau").Bind(body,Combat)
local world={Bots={},ReactToScream=nop,UpdateBot=nop}
local boss={model={},root={Position=aim},health=100,spec={id="solo"}}
local rooms={List=function()return {} end,CanHit=function()return true end,
 Hit=function(_,b,player,amount)assert(player==p);b.health-=amount;return amount end}
local function mockCast()
 if cover then return {Distance=3,Instance={}} end
end
local function bad()error("Wrong mode")end
local session={[p]=s}
local owns,opponent=false,nil
local victim={Health=1000,MaxHealth=1000}
config.VoiceMasteryLevel=50
local stubs={
 Vector3=rb.Vector3,Enum=rb.Enum,RaycastParams={new=function()return {}end},
 sessions=session,parts=function(who)
  if opponent and who==opponent then return opponent.Character,{Position=aim},victim end
  if not dead then return p.Character,root,h end
 end,
 Entitlements={HasVoiceMastery=function(who)assert(who==p);return owns end},
 Config=config,World=world,TrainingRules=rules,VoiceCombat=Combat,Rules={InBeam=Combat.InBeam,
  CanTarget=function(a,b,untilTime,now,range)return arena and now>=untilTime and (a-b).Magnitude<=range end},
 bosses=rooms,bossRules={BodyHit=function()return 15,aim end},sustained=adapter,
 VoiceEligibility={Allowed=function()return s.voiceEligibility==true end},
 Players={GetPlayers=function()return {p,opponent}end},workspace={Raycast=mockCast,GetServerTimeNow=function()return t end},
 action={OnServerEvent={Connect=function(_,f)dispatch=f end}},effect={FireClient=nop,FireAllClients=nop},
 require=function(m)assert(m==Attack);return Attack end,ReplicatedStorage={Shared={SustainedAttack=Attack}},
 os={clock=function()return t end},beamColor=nop,beamVictory=nop,publishDamageNumber=nop,
 recordDamage=nop,recordCredit=nop,awardCombatKO=function()awards+=1 end,knockOutBot=function(b)b.alive=false end,
 Soccer={Hit=bad},BeachVolley={Hit=bad},toolAuthorized=bad,
}
local src=fs.readFile(server.."Bootstrap.server.luau"):gsub("\r","")
local function section(a,b)
 local i=assert(src:find(a,1,true),a)
 return src:sub(i,assert(src:find(b,i+1,true))-1)
end
local run=luau.load(section("local function sustainedEnd(","local function testBeamEnd(")
 ..section("local function sameCombatMode(","local function recordCredit(")
 ..section("local function hasVoiceMastery(","-- Publish the input unlock")
 ..section("local function audible(","local function resolveTestBeam(")
 ..section("local function sustainedContext(","local function clearTrainingStrike(")
 ..section("local function defenderBearing(","local function cast(")
 ..section("action.OnServerEvent:Connect(","\nend)\n").."\nend)\nreturn stepSustained",{environment=stubs})()
local controls=Controls.new(Gate.new(),function(verb,arg)
 if verb~="SustainedStop" then assert(arg.power==nil and arg.sequence and arg.aim)end
 dispatch(p,verb,arg)
end,function()return aim end)
local function step(now)
 t=now
 controls:Step(.025,t,0,true,false,attrs.SustainedActive,attrs.SustainedSequence,t<(attrs.SustainedReadyAt or 0),true)
 if s.sustained.protocol.active then run(p,s,t) end
end
local function begin(now)
 t=now
 assert(controls:PressHold("E",now,true))
 assert(attrs.HoldPvEActive and attrs.SustainedActive and not s.testBaseline and not s.micReady)
end
t,arena,awards=0,false,0
controls:SelectHold(true)
assert(not controls:PressHold("E",0,false))
totals(0,0,0,0)
begin(0)
local localSource=fs.readFile(client.."Client.client.luau"):gsub("\r","")
-- Exercise the client callbacks with the real input sequencer. Authority,
-- pointer lifetimes and server grants are deliberately modeled separately.
do
 local function section(first,last)
  local i=assert(localSource:find(first,1,true),first)
  local j=assert(localSource:find(last,i+1,true),last)
  return localSource:sub(i,j-1)
 end
 local source=section("local function blocked()","function academy.canRetryNick()")
  ..section("local function beamBlocked()","local function screenFeedbackAllowed()")
  ..section(" do\n  -- The server owns this flag.","\nend\nlocal function voiceEligibilityHint")
  .."\n"..section("local function toggleVoice(input)"," -- Pausing is always allowed").."end\n"
  ..section("castButton.InputBegan:Connect(function(input)","academy.VoiceReactor=load")
  .."local function release(input)\n"..section("connectClient(UIS.InputEnded,function(input)"," if input.KeyCode==Enum.KeyCode.ButtonR2 then academy.noticeTriggerDown"):gsub("connectClient%(UIS.InputEnded,function%(input%)","").."end\n"
  .."local function update()\n"..section("  if academy.selectHold then\n   -- A failed check","  sustainedControl:ObserveAvailability(alive").."end\n"
  .."return toggleVoice,release,update,beamBlocked"
 local history,player,api={},{},{}
 local root={Position=V(0,3,0)}
 local avatar={FindFirstChild=function()return root end,FindFirstChildOfClass=function()return {Health=100} end}
 player.Character=avatar;player.VoiceMasteryReady=false
 function player:GetAttribute(key)return self[key]end
 function player:SetAttribute(key,value)assert(key=="HoldPvESelected");self[key]=value end
 function player:GetAttributeChangedSignal(key)assert(key=="VoiceMasteryReady");return {}end
 local changed,press,notices,clean
 local actuator=Controls.new(Gate.new(),function(verb,arg)
  if verb=="HoldBegin" or verb=="HoldPulse" then
   assert(arg.power==nil and arg.level==nil and arg.voiceMastery==nil)
  end
  table.insert(history,verb)
 end,function()return V(11,3,0)end)
 local profile={level=100,voiceStatus="denied"}
 local modal={Visible=false}
 local arena=false
 local gameRules={InArena=function()return arena end,ResonanceLayout={OuterGroove=54}}
 local env=table.clone(rb)
 notices=0
 env.p=player;env.academy=api;env.sustainedControl=actuator;env.data=profile;env.Config=gameRules
 env.notifications={Remove=nop};env.notify=function()notices+=1 end
 env.windowFocused=true;env.mic={};env.modal=modal;env.UIS={GetFocusedTextBox=nop};env.GuiService={}
 env.workspace={GetServerTimeNow=function()return 73 end}
 env.castButton={InputBegan={Connect=function(_,callback)press=callback end}}
 env.connectClient=function(_,callback)changed=callback end;env.ownClient=function(callback) clean=callback end
 local key,release,update,blocked=luau.load(source,{environment=env})()
 update()
 assert(not api.holdAvailable() and not actuator.holdSelected,"Profile level alone granted mastery")
 api.selectHold(true);assert(not actuator.holdSelected)
 gameRules.ResonanceLayout=nil;update()
 assert(actuator.holdSelected and not blocked())
 player.PartySize=2;assert(api.holdRestriction()=="Solo only")
 player.PartySize=1;arena=true;assert(api.holdRestriction()=="Exit PvP")
 player.PartySize=2;arena=false;profile.level=3
 player.VoiceMasteryReady=true;changed();update()
 assert(player.HoldPvESelected and not blocked() and notices==1)
 local E={KeyCode=rb.Enum.KeyCode.E}
 local pad={KeyCode=rb.Enum.KeyCode.ButtonR1,UserInputType=rb.Enum.UserInputType.Gamepad1}
 local finger={UserInputType=rb.Enum.UserInputType.Touch}
 modal.Visible=true;key();assert(not actuator.attack);modal.Visible=false
 key();assert(actuator.attack.holdSource=="keyboard")
 release(finger);assert(actuator.attack);release(E);assert(not actuator.attack)
 player.PartySize=1;arena=true;press(finger);assert(actuator.attack.holdSource==finger)
 release(finger);assert(not actuator.attack)
 gameRules.ResonanceLayout={OuterGroove=54}
 arena=false;assert(blocked());key(pad);assert(not actuator.attack)
 arena=true;key(pad);assert(actuator.attack.holdSource==pad.UserInputType);release(pad)
 player.DuelRing=7;player.DuelCentre=V(0,3,0);profile.hallCard={phase="countdown",active=true,level=30}
 key();assert(blocked() and not actuator.attack)
 profile.hallCard.phase="live";key();assert(actuator.attack)
 root.Position=V(55,3,0);assert(blocked())
 actuator:Step(.1,os.clock(),0,not blocked(),false,false,0,false,true)
 assert(not actuator.attack and history[#history]=="SustainedStop")
 root.Position=V(0,3,0);player.Character=nil;assert(blocked())
 player.Character=avatar;player.EchoBoardRiding=true;assert(blocked());player.EchoBoardRiding=nil
 player.Character=avatar;player.TestFlight=true;assert(blocked())
 player.TestFlight=nil;profile.testBeamActive=true;assert(blocked())
 profile.testBeamActive=false;player.SustainedReadyAt=75;key();assert(not actuator.attack)
 player.SustainedReadyAt=nil;key();assert(actuator.attack)
 player.VoiceMasteryReady=false;changed();assert(not actuator.attack and not player.HoldPvESelected)
 api.chosenInput=true;api.preferredHold=false;player.VoiceMasteryReady=true;changed();update()
 assert(not actuator.holdSelected and notices==1,"Grant overrode Mic selection or repeatedly notified")
 clean();assert(player.HoldPvESelected==nil)
 print("PASS actual client Hold input, replicated grant and loss, controller, touch, duel guards and explicit Mic preference")
end
local micStart=assert(localSource:find(" local micInterruption=",1,true))
local micEnd=assert(localSource:find(" if reportedReady~=",micStart,true))
luau.load(localSource:sub(micStart,micEnd-1),{environment={
 mic={interruptionEpoch=2},observedMicInterruption=1,sustainedControl=controls,cancelCapture=bad,
}})()
s.micReady=true
dispatch(p,"MicReady",false)
assert(not s.micReady and attrs.HoldPvEActive and controls.attack and not controls.armed)
controls:ReleaseHold("other touch")
assert(attrs.HoldPvEActive)
for i=1,40 do step(i/40) end
assert(attrs.SoundCheckTicks==5 and not s.testBaseline and awards==0)
controls:ReleaseHold("E")
assert(not attrs.SustainedActive and not attrs.HoldPvEActive and attrs.SustainedReadyAt==6)
totals(1,0,0,0) -- Sound-check contact is not a damaging hit.
world.Bots={rookie,other}
begin(6)
totals(2,0,0,0)
for i=1,160 do step(6+i/40) end
local first=80-rookie.health
assert(first>=46 and first<=49 and other.health==80 and awards==0 and s.holdTrainerUntil>10)
totals(2,1,first,first)
step(10.025)
assert(not attrs.SustainedActive and not controls.attack and attrs.SustainedReadyAt==15)
begin(15)
for i=1,160 do step(15+i/40) end
step(19.025)
assert(awards==1 and not rookie.alive and other.health==80)
totals(3,2,80,first) -- Final overkill cannot exceed the trainer's actual HP.
world.Bots={}
rooms.List=function()return {boss}end
cover=true
begin(24)
for i=1,12 do step(24+i/40) end
assert(boss.health==100)
totals(4,2,80,first)
cover=false
for i=13,20 do step(24+i/40) end
assert(boss.health<100)
local before=boss.health
local credited=80+(100-before)
totals(4,3,credited,first)
arena=true
step(24.525)
assert(not attrs.SustainedActive and not attrs.HoldPvEActive and boss.health==before)
totals(4,3,credited,first)
step(24.55)
arena=false
t=31
assert(not controls.attack)
-- Attack cancellation, active mode fencing and cooldown share the voice sequence.
begin(31)
controls:SelectHold(false)
assert(not attrs.SustainedActive and not controls.armed)
totals(5,3,credited,first) -- Cancel after an accepted start, before any contact.
local seq=controls.sequence
local function request(verb)
 seq+=1
 dispatch(p,verb,{sequence=seq,power=1,aim=aim,level=100})
end
s.micReady=true;s.voiceEligibility=true
request("SustainedBegin")
assert(not attrs.SustainedActive)
totals(5,3,credited,first) -- Cross-mode cooldown rejection.
t=37
request("HoldBegin")
assert(attrs.HoldPvEActive and s.sustained.protocol.active.power==Attack.HoldPower(0))
t+=.125
dispatch(p,"SustainedPulse",{sequence=seq,sample=1,aim=aim,power=1})
assert(not attrs.SustainedActive)
t+=6
request("SustainedBegin")
assert(attrs.SustainedActive and not attrs.HoldPvEActive)
t+=.125
dispatch(p,"HoldPulse",{sequence=seq,sample=1,aim=aim})
assert(not attrs.SustainedActive)
totals(7,3,credited,first) -- Two accepted starts, both interrupted by wrong-mode pulses.
local revision=s.records:Snapshot().revision
s.micReady=false;s.voiceEligibility=false
t+=6
request("SustainedBegin")
assert(not attrs.SustainedActive)
for _,key in {"grouped","flight","testBeam","portalTransfer","protectedUntil","dodgingUntil","knockedUntil"} do
 local old=s[key]
 s[key]=100
 request("HoldBegin")
 assert(not attrs.SustainedActive,key)
 s[key]=old
end
h.PlatformStand=true;request("HoldBegin");assert(not attrs.SustainedActive);h.PlatformStand=false
dead=true;request("HoldBegin");assert(not attrs.SustainedActive);dead=false
config.ResonanceLayout={};request("HoldBegin");assert(not attrs.SustainedActive);config.ResonanceLayout=nil
arena=true;request("HoldBegin");assert(not attrs.SustainedActive);arena=false
for _,point in {V(0/0,1,1),V(0,1,0),V(0,1,2100),"bad"} do
 seq+=1
 dispatch(p,"HoldBegin",{sequence=seq,aim=point})
 assert(not attrs.SustainedActive)
end
dispatch(p,"HoldBegin",{sequence=seq,aim=aim})
assert(not attrs.SustainedActive)
totals(7,3,credited,first)
assert(s.records:Snapshot().revision==revision,"Malformed, replayed or ineligible input changed records")
request("HoldBegin")
assert(attrs.HoldPvEActive)
t+=.51
run(p,s,t)
assert(not attrs.SustainedActive and attrs.SustainedInterruptedSequence==seq)
totals(8,3,credited,first)
print("PASS hold PvE: confirmed practice, level 1 vs Rookie first cast",first,"second cast KO, solo boss, cover, boundary, sequence, cooldown, replay, timeout and mode isolation (synthetic)")

-- Drive the actual server dispatcher with two synthetic characters.
rooms.List=function()return {}end
stubs.Soccer.Hit=nop;stubs.BeachVolley.Hit=nop
opponent={UserId=34,Character={}}
stubs.Players.GetPlayerFromCharacter=function(_,c)return if c==p.Character then p elseif c==opponent.Character then opponent else nil end
local ts={data={level=1},protectedUntil=0,dodgingUntil=0}
ts.records=Records.new(ts)
session[opponent]=ts
local function burst(expected)
 t+=6
 local old=victim.Health
 local prior=s.records:Snapshot()
 request("HoldBegin")
 assert(attrs.HoldPvEActive and s.sustained.protocol.active.power==1)
 for i=1,4 do
  t+=.125
  dispatch(p,"HoldPulse",{sequence=seq,sample=i,aim=aim,power=0})
  run(p,s,t)
 end
 assert((victim.Health<old)==expected,"damage boundary at "..tostring(t))
 local dealt=old-victim.Health
 if s.hallDuel or s.testBaseline then
  assert(s.records:Snapshot().revision==prior.revision,"Practice cast or damage leaked")
 else
  local v=prior.visit
  totals(v.casts+1,v.connects+(expected and 1 or 0),v.damage+dealt,math.max(v.best,dealt))
 end
 return old-victim.Health
end
local function stop()
 dispatch(p,"SustainedStop",seq)
 assert(not attrs.SustainedActive)
end
for _,hall in {false,true} do
 config.ResonanceLayout=if hall then {} else nil
 arena=true;s.data.level=49;attrs.VoiceMasteryReady=true
 t+=6;request("HoldBegin");assert(not attrs.SustainedActive)
 s.data.level=50
 burst(true);stop()
 s.data.level=1;owns=true
 burst(true)
 owns=false;t+=.12;run(p,s,t)
 assert(not attrs.SustainedActive and attrs.SustainedReadyAt>t)
 owns=true
 s.pveOnly=true;s.grouped=true;burst(false);stop();s.pveOnly=nil;s.grouped=nil
 ts.pveOnly=true;burst(false);stop();ts.pveOnly=nil
 ts.testBaseline={};burst(false);stop();ts.testBaseline=nil
 ts.protectedUntil=t+10;burst(false);stop()
 if hall then
  local preDuel=s.records:Snapshot().revision
  local match={phase="live",level=30,Inside=function()return true end,deadline=t+30}
  s.hallDuel=match;ts.hallDuel=match
  local early=burst(true);stop()
  owns=false;s.data.level=100
  assert(burst(true)==early)
  match.deadline=t;t+=.1;run(p,s,t);assert(not attrs.SustainedActive)
  assert(s.records:Snapshot().revision==preDuel,"Duel inflated general combat statistics")
  s.hallDuel=nil;ts.hallDuel=nil
  arena=false;t+=6;request("HoldBegin");assert(not attrs.SustainedActive)
 end
 owns=false
end
print("PASS Voice Mastery PvP dispatch, ownership loss, parties, protection, tester isolation and normalized duels (synthetic)")

-- Accepted attacks in isolated Test Tools sessions can still damage an
-- isolated opponent. They must never pollute the original or sandbox record.
arena=true
local original,beforeTest=s.data,s.records:Snapshot()
s.testBaseline=original;s.data={level=50,sound="Default"}
ts.testBaseline=ts.data
burst(true);stop()
assert(not s.data.records and s.records:Snapshot().revision==beforeTest.revision)
s.data=original;s.testBaseline=nil;ts.testBaseline=nil
assert(s.data.records.damage==beforeTest.career.damage and not ts.data.records,"Attacker statistics leaked to the victim")

-- A complete miss, then a 4-second synthetic voice hit with a closing
-- sample. Neither path assigns records directly or fabricates a hit list.
arena=false;config.ResonanceLayout=nil;s.data.level=1;s.soundCheck=nil
local function full(hold)
 t+=6
 request(hold and "HoldBegin" or "SustainedBegin")
 assert(attrs.SustainedActive)
 for i=1,32 do
  t+=.125
  if i<32 then
   dispatch(p,hold and "HoldPulse" or "SustainedPulse",{sequence=seq,sample=i,aim=aim,power=1})
  end
  run(p,s,t)
 end
 assert(not attrs.SustainedActive)
end
local prior=s.records:Snapshot().visit
full(true)
totals(prior.casts+1,prior.connects,prior.damage,prior.best)
s.micReady=true;s.voiceEligibility=true
rooms.List=function()return {boss}end
boss.health=100
full(false)
local voiceDamage=100-boss.health
assert(voiceDamage==Combat.Stats(1,1).maxDps*Attack.MaxDuration,"Voice cast lost its closing tick")
totals(prior.casts+2,prior.connects+1,prior.damage+voiceDamage,math.max(prior.best,voiceDamage))
print("PASS real PlayerRecords through Bootstrap accepted Hold and voice, full miss, closing tick, overkill, rejection, cancellation, duel and Test isolation (synthetic)")

-- A full-power, non-microphone training cast must also arm retaliation.
-- Cover both the earned and the paid grants outside the test sandbox.
rooms.List=function()return {}end
for _,level in {1,50} do
 owns=level==1
 s.data.level=level;s.micReady=false;s.voiceEligibility=false;s.holdTrainerUntil=nil
 local trainer=bot(3,rules.Tiers[3])
 trainer.health=420;trainer.maxHealth=420
 world.Bots={trainer}
 t+=6
 request("HoldBegin")
 assert(s.sustained.intent.voiceMastery and not s.testBaseline)
 for i=1,4 do
  t+=.125
  dispatch(p,"HoldPulse",{sequence=seq,sample=i,aim=aim,power=0})
  run(p,s,t)
 end
 assert(trainer.health<420 and trainer.trainingTarget==p and s.holdTrainerUntil>t and not s.micReady)
 stop()
end
print("PASS paid and earned Voice Mastery arm trainer retaliation without mic or Test Tools (synthetic)")

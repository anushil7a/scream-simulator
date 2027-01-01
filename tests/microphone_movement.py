"""Actual server movement assignments/helpers/Action dispatcher; mock avatar/clock.
Dodge stops after authoritative admission/cooldown setup, not native movement physics.
"""
from pathlib import Path
import argparse,subprocess,tempfile,re
R=Path(__file__).resolve().parents[1];p=argparse.ArgumentParser();p.add_argument('--baseline',action='store_true');p.add_argument('--negative-controls',action='store_true');a=p.parse_args()
path='src/ServerScriptService/Bootstrap.server.luau';s=(R/path).read_text()
setup=r'''
local n=0;local function check(v,m)assert(v,m);n+=1 end
local now=10;local os={clock=function()return now end}
local Config={WalkSpeed=16,SprintSpeed=35,EchoBoardSpeed=84,SprintDuration=10,SprintRecovery=5,SprintRegenDelay=1,DodgeDuration=.4,DodgeCooldown=3,HealthForLevel=function()return 100 end}
local Enum={Material={Air='Air'},HumanoidStateType={Swimming='Swimming',Climbing='Climbing'}};local Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
local workspace={Gravity=196.2,GetServerTimeNow=function()return now end}
local duringWait
local RunService={Heartbeat={Wait=function()
 now+=.01
 if duringWait then duringWait() end
end}}
local premium=true;local arena=false;local twice,board=false,false
local Entitlements={CanUseMovement=function()return premium end,HasDoubleSpeed=function()return twice end,HasEchoBoard=function()return board end}
local function state()end
local s,r,h,c;local attrs,writes={},{};local p={SetAttribute=function(_,k,v)attrs[k]=v;writes[k]=(writes[k] or 0)+1 end}
p.UserId=23
-- Simulate delivery to this character. The owner listener and fresh roof
-- clamp are tested separately in sideways_dodge.py.
local effect={FireClient=function(_,who,kind,origin,id,impulse,ceiling,time,character,requestedAt)
 check(requestedAt<=time and time-requestedAt<.22,'Jump was queued too long')
 check(who==p and id==p.UserId and kind=="ExtraJump" and character==p.Character and origin==r.Position and time==now,'Jump grant targeted wrong owner')
 check(s.jumpOriginY==nil and ceiling>origin.Y and impulse>0 and impulse<=45,'Jump grant exceeded budget')
 r.AssemblyLinearVelocity.Y=impulse
end}
Config.InArena=function()return arena end
Config.ZoneMax={Y=16};Config.CityLayout={GardenPvpMaxY=30}
Config.InGardenPvp=function()return true end
Config.InMeridianBowl=function()return Config.bowl end
local sessions={};local cancel=0;local VoiceCombat={Cancel=function(v)v.capture=nil;cancel+=1 end};local function cancelSustained()cancel+=1 end
local handler;local action={OnServerEvent={Connect=function(_,fn)handler=fn end}}
local function reset()
 h={Health=100,MaxHealth=100,FloorMaterial='Ground',Jump=true};r={Position={Y=5},AssemblyLinearVelocity={X=25,Y=0,Z=0}}
 c={FindFirstChild=function()return r end,FindFirstChildOfClass=function()return h end};p.Character=c
 s={micReady=false,voice={},data={level=1},nextAction=0,nextDodge=0,dodgingUntil=0,knockedUntil=0,jumpOriginY=0,jumpPower=47,jumpHeight=6.5,sprintCharge=10,sprintLockedUntil=0,sprintRegenAt=0,sprintRequested=false,sprintRunning=false};sessions[p]=s;premium=true;arena=false;attrs={};writes={};now=10
 twice=false;board=false;Config.ResonanceLayout=nil
end
'''
def assemble(src):
 parts=src[src.index('local function parts(p)'):src.index('local function sustainedEnd(')]
 sprint=src[src.index('local function stepSprint('):src.index('task.spawn(function()\n local tick=0')]
 dodge_start=src.index('local function dodge(p')
 dodge_end=re.search(r'^ local direction(?:[,=])',src[dodge_start:],re.M)
 assert dodge_end,'Missing dodge direction boundary'
 dodge=src[dodge_start:dodge_start+dodge_end.start()]+'end\n'
 dispatch_start=src.index('local function boardAllowed(') if 'local function boardAllowed(' in src else src.index('action.OnServerEvent:Connect(')
 handler=src[dispatch_start:src.index('\nend)\n',dispatch_start)+len('\nend)\n')]
 begin=src.index('    h.WalkSpeed=',src.index('local function stepSprint('));end=src.index('    local healed,',begin)
 apply='local function applyMovement(running)\n'+src[begin:end]+'end\n'
 begin=src.index('   if s.echoBoard then',src.index('task.spawn(function()\n local tick=0')) if not a.baseline else 0
 end=src.index('   if s.sustained and s.sustained.protocol.active then stepSustained(',begin) if not a.baseline else 0
 arena_dodge='local function updateBoard(dt)\n'+src[begin:end]+'end\n'
 spawn=next(line for line in src.splitlines()if 'h.MaxHealth=Config.HealthForLevel(s.data.level);h.Health=h.MaxHealth;h.WalkSpeed=' in line)
 landing=next((line for line in src.splitlines()if 'then s.jumpOriginY=r.Position.Y end' in line),'')
 return setup+parts+sprint+dodge+handler+apply+arena_dodge+'local function land()\n'+landing+'\nend\nlocal function spawnSpeed()\n'+spawn+'\nend\n'
checks=r'''
reset();spawnSpeed();check(h.WalkSpeed==16,'Unready spawn immobilized')
applyMovement(false);check(h.WalkSpeed==16 and h.JumpPower==47 and h.JumpHeight==6.5 and h.Jump,'Unready walking/jumping immobilized')
for _,ready in ipairs({false,true})do
 reset();s.micReady=ready;handler(p,'Sprint',true);check(stepSprint(s,r,h,now,0),'Unready sprint rejected');applyMovement(true);check(h.WalkSpeed==35,'Sprint speed wrong')
 handler(p,'Sprint',false);now+=.1;check(not stepSprint(s,r,h,now,.1) and math.abs(s.sprintCharge-9.9)<1e-6,'Released interval not billed')
 reset();s.micReady=ready;handler(p,'Dodge');check(s.nextDodge==10.4 and s.dodgingUntil==10.4,'Unready dodge rejected');applyMovement(false);check(h.WalkSpeed==0,'Rolling allowed walk speed')
 reset();s.micReady=ready;arena=true;handler(p,'Dodge');check(s.nextDodge==10.4 and s.baseDodgeReady==13,'Arena dodge entitlement lost')
 reset();s.micReady=ready;h.FloorMaterial='Air';handler(p,'ExtraJump');check(r.AssemblyLinearVelocity.Y==45 and s.nextExtraJump==10.25,'Unready extra jump rejected')
 now=10.1;r.AssemblyLinearVelocity.Y=0;handler(p,'ExtraJump');check(r.AssemblyLinearVelocity.Y==0,'Extra jump cooldown bypass')
 now=10.45;handler(p,'ExtraJump');check(r.AssemblyLinearVelocity.Y==0,'Second midair jump granted')
 h.FloorMaterial='Ground';land();h.FloorMaterial='Air';handler(p,'ExtraJump')
 check(r.AssemblyLinearVelocity.Y==45,'Landing failed to refill exactly one jump')
end
for _,mode in ipairs({'dead','missing','anchored','seated','seat','ragdoll','knock','cooldown','air'})do
 reset();h.Health=mode=='dead' and 0 or 100;if mode=='missing'then p.Character=nil end
 r.Anchored=mode=='anchored';h.Sit=mode=='seated';h.SeatPart=mode=='seat' and {} or nil;h.PlatformStand=mode=='ragdoll';s.knockedUntil=mode=='knock' and 11 or 0;s.nextDodge=mode=='cooldown' and 11 or 0;h.FloorMaterial=mode=='air' and 'Air' or 'Ground'
 handler(p,'Dodge');check(s.dodgingUntil==0,'Dodge safeguard lost: '..mode)
end
reset();arena=true;premium=false;handler(p,'Dodge')
check(attrs.DodgeReady==13 and writes.DodgeReady==1,'Dodge did not publish initial deadline')
now=12.9;handler(p,'Dodge');check(writes.DodgeReady==1,'Nonowner evaded twice')
premium=true;handler(p,'Dodge')
check(writes.DodgeReady==2 and s.dodgingUntil==13.3 and s.nextDodge==13.3,'Newly enabled second dodge unavailable')
now=13;handler(p,'Dodge');check(writes.DodgeReady==2,'Refill overlapped prior dodge')
reset();handler(p,'Dodge');arena=true;now=10.1;handler(p,'Dodge')
check(writes.DodgeReady==1 and s.dodgingUntil==10.4,'Overlapping dodges stacked')
now=10.5;premium=false;handler(p,'Dodge');check(writes.DodgeReady==1,'Revoked pass allowed a dodge')
premium=true;handler(p,'Dodge')
check(writes.DodgeReady==2 and s.dodgingUntil==10.9 and s.nextDodge==13 and s.extraDodgeReady==13.5,'Extra dodge did not spend one charge')
now=11;local before=cancel;handler(p,'Dodge');check(writes.DodgeReady==2 and cancel==before,'Third dodge or illegal interruption')
now=13;handler(p,'Dodge');check(s.baseDodgeReady==16 and s.nextDodge==13.5,'Normal evasion did not recover')
now=13.4;handler(p,'Dodge');check(writes.DodgeReady==3,'Extra dodge refilled early')
now=13.5;handler(p,'Dodge');check(writes.DodgeReady==4 and s.nextDodge==16,'Separate dodge recharge failed')
h.FloorMaterial='Air';now=14;handler(p,'ExtraJump');check(r.AssemblyLinearVelocity.Y==45,'Arena jump denied')
reset();h.FloorMaterial='Air';handler(p,'ExtraJump',{height=1000})
check(s.jumpOriginY==0 and r.AssemblyLinearVelocity.Y==0,'Client supplied jump settings accepted')
for _,delay in {.04,.09,.12,.17,.26} do
 reset()
 local first=true
 duringWait=function()
  if first then
   first=false;handler(p,'ExtraJump')
   check(s.jumpPending==true,'Repeated request replaced pending grant')
  end
  if now>=10+delay then h.FloorMaterial='Air' end
 end
 handler(p,'ExtraJump');duringWait=nil
 check(not s.jumpPending and r.AssemblyLinearVelocity.Y==(delay<.22 and 45 or 0),'Initial airborne input buffer failed')
end
for _,cancelled in {'avatar','seat','flight','test','transfer','pass','session','dodge','knockdown','reset'} do
 reset()
 duringWait=function()
  if cancelled=='avatar' then p.Character=nil
  elseif cancelled=='seat' then h.Sit=true
  elseif cancelled=='flight' then s.flight={}
  elseif cancelled=='test' then s.testBeam={}
  elseif cancelled=='transfer' then s.portalTransfer=true
  elseif cancelled=='pass' then premium=false
  elseif cancelled=='session' then sessions[p]={}
  elseif cancelled=='dodge' then s.dodgingUntil=12
  elseif cancelled=='knockdown' then s.knockedUntil=12
  else s.jumpOriginY=nil end
  h.FloorMaterial='Air'
 end
 handler(p,'ExtraJump');duringWait=nil
 check(not s.jumpPending and r.AssemblyLinearVelocity.Y==0,'Buffered jump survived '..cancelled)
end
for _,mode in ipairs({'dead','missing','anchored','seated','seat','ragdoll','knock','cooldown','ground','height','noPremium','rolling'})do
 reset();h.FloorMaterial='Air';h.Health=mode=='dead' and 0 or 100;if mode=='missing'then p.Character=nil end
 r.Anchored=mode=='anchored';h.Sit=mode=='seated';h.SeatPart=mode=='seat' and {} or nil;h.PlatformStand=mode=='ragdoll';s.knockedUntil=mode=='knock' and 11 or 0;s.nextExtraJump=mode=='cooldown' and 11 or 0
 if mode=='ground'then h.FloorMaterial='Ground'end;if mode=='height'then r.Position.Y=24 end;premium=mode~='noPremium';arena=mode=='arena';s.dodgingUntil=mode=='rolling' and 11 or 0
 local previous=s.nextExtraJump;handler(p,'ExtraJump');check(r.AssemblyLinearVelocity.Y==0 and s.nextExtraJump==previous,'ExtraJump safeguard lost: '..mode)
end
for _,mode in ipairs({'dead','missing','anchored','seated','seat','ragdoll','knock','rolling','exhausted','lock','still'})do
 reset();s.sprintRequested=true;h.Health=mode=='dead' and 0 or 100;if mode=='missing'then p.Character=nil end
 r.Anchored=mode=='anchored';h.Sit=mode=='seated';h.SeatPart=mode=='seat' and {} or nil;h.PlatformStand=mode=='ragdoll';s.knockedUntil=mode=='knock' and 11 or 0;s.dodgingUntil=mode=='rolling' and 11 or 0;s.sprintCharge=mode=='exhausted' and 0 or 10;s.sprintLockedUntil=mode=='lock' and 11 or 0;if mode=='still'then r.AssemblyLinearVelocity.X=0 end
 local _,root,hum=parts(p);check(not stepSprint(s,root,hum,now,0),'Sprint safeguard lost: '..mode)
end
for _,area in {'Hall','Garden','Bowl','Outdoor'}do
 reset();arena=area~='Outdoor';Config.CompactCity=area~='Hall';Config.bowl=area=='Bowl'
 Config.ZoneMax.Y=area=='Hall' and 16 or 96
 h.FloorMaterial='Air';s.jumpOriginY=area=='Hall' and 3 or 19
 r.Position.Y=area=='Hall' and 14 or 28
 handler(p,'ExtraJump')
 local expected=(area=='Hall' or area=='Garden') and math.sqrt(2*workspace.Gravity) or 45
 check(math.abs(r.AssemblyLinearVelocity.Y-expected)<.001,'Extra jump apex '..area)
 if area=='Hall' or area=='Garden' then
  r.Position.Y+=1;r.AssemblyLinearVelocity.Y=-15;now+=.3
  handler(p,'ExtraJump');check(r.AssemblyLinearVelocity.Y==-15,'Apex reset falling speed')
 end
end
reset();s.knockedUntil=11;applyMovement(false);check(h.WalkSpeed==0,'Knockdown speed restored early')
reset();s.dodgingUntil=10.4;s.dodgeStride=true;s.sprintRequested=true;s.sprintRunning=true
check(stepSprint(s,r,h,now,.1) and math.abs(s.sprintCharge-9.9)<.001,'Unbilled sprint carry')
applyMovement(true);check(h.WalkSpeed==35,'Sprint carry stopped walking')
handler(p,'Sprint',false);check(not stepSprint(s,r,h,now+.1,.1),'Release ignored while dodging')
reset();s.sprintRequested=true;stepSprint(s,r,h,10,0);now=20;check(not stepSprint(s,r,h,now,10) and s.sprintCharge==0 and s.sprintLockedUntil==25,'Unready sprint exhaustion bypass')
handler(p,'Sprint',false);now=25;stepSprint(s,r,h,now,5);check(s.sprintCharge==10 and not s.sprintRunning,'Recovery auto-started or failed')
reset();for _,bad in ipairs({{},1,'true'})do handler(p,'Sprint',bad);check(not s.sprintRequested,'Malformed sprint accepted')end
local stranger={};handler(stranger,'Sprint',true);check(sessions[stranger]==nil,'Unknown session created')
for _,hall in {false,true} do
 reset();Config.ResonanceLayout=hall
 handler(p,'DoubleSpeed');check(attrs.DoubleSpeedOff==nil,'Visitor toggled premium speed')
 twice=true;applyMovement(false);check(h.WalkSpeed==32,'Walk multiplier wrong')
 applyMovement(true);check(h.WalkSpeed==70,'Sprint multiplier wrong')
 now+=.2;handler(p,'DoubleSpeed');applyMovement(true);check(attrs.DoubleSpeedOff and h.WalkSpeed==35,'Precision toggle failed')
 now+=.2;handler(p,'DoubleSpeed');applyMovement(false);check(not attrs.DoubleSpeedOff and h.WalkSpeed==32,'Speed did not reactivate')
 twice=false;applyMovement(false);check(h.WalkSpeed==16,'Revoked speed persisted')
end
for _,mode in {'visitor','air','held','seated','knock','cooldown','beam','test','voice','portal','flight','hall','malformed','missing'} do
 reset();h.Jump=mode=='held';board=mode~='visitor';h.Sit=mode=='seated';Config.ResonanceLayout=mode=='hall'
 if mode=='knock' then s.knockedUntil=11 elseif mode=='cooldown' then s.lastTravelCombatAt=9 elseif mode=='air' then h.FloorMaterial='Air'
 elseif mode=='beam' then s.sustained={protocol={active={}}} elseif mode=='test' then s.testBeam={}
 elseif mode=='voice' then s.voice.capture={} elseif mode=='portal' then s.portalTransfer=true elseif mode=='flight' then s.flight={}
 elseif mode=='missing' then p.Character=nil end
 handler(p,'EchoBoard',mode=='malformed' and 84 or nil)
 check(not s.echoBoard and not attrs.EchoBoardRiding,'Invalid ride: '..mode)
end
for _,mode in {'sprint','expired','Swimming','Climbing','combat','rolling','manual'} do
 reset();h.Jump=false;board=true;twice=true;arena=true
 handler(p,'EchoBoard');check(s.echoBoard and attrs.EchoBoardRiding,'Ride unavailable')
 updateBoard(.1);applyMovement(false);check(h.WalkSpeed>42 and h.WalkSpeed<84,'No acceleration')
 local ride=s.echoBoard;local speed=h.WalkSpeed
 function h:GetState()return self.motion end
 h.Jump=true;updateBoard(.1)
 h.FloorMaterial='Air';h.Jump=false
 for _,motion in {'Jumping','Freefall','Landed'} do
  h.motion=motion;updateBoard(.4);applyMovement(false)
  check(s.echoBoard==ride and attrs.EchoBoardRiding and h.WalkSpeed==speed,'Ride lost or accelerated in air')
 end
 h.FloorMaterial='Ground';updateBoard(2);applyMovement(false);check(h.WalkSpeed==84,'Board stacked with pass or uncapped')
 h.FloorMaterial='Air';h.motion=mode
 now+=.2
 if mode=='sprint' then handler(p,'Sprint',true) elseif mode=='expired' then board=false
 elseif mode=='combat' then s.lastTravelCombatAt=now elseif mode=='rolling' then s.dodgingUntil=now+1 elseif mode=='manual' then handler(p,'EchoBoard') end
 updateBoard(.1);check(not s.echoBoard and not attrs.EchoBoardRiding,'Stale ride: '..mode)
end
reset();twice=true;premium=true;arena=true;s.hallDuel={}
applyMovement(true);check(h.WalkSpeed==35,'Duel sprint stacked with pass')
applyMovement(false);check(h.WalkSpeed==16,'Duel walk stacked with pass')
handler(p,'DoubleSpeed');check(not s.doubleSpeedOff,'Duel changed paid speed preference')
handler(p,'Dodge');check(s.baseDodgeReady==13,'Duel blocked base dodge')
now=10.6;handler(p,'Dodge');check(not s.extraDodgeReady,'Duel granted bonus dodge')
h.FloorMaterial='Air';handler(p,'ExtraJump');check(s.jumpOriginY==0,'Duel granted bonus jump')
s.hallDuel=nil
applyMovement(false);check(h.WalkSpeed==32,'Duel did not restore pass speed')
handler(p,'ExtraJump');check(s.jumpOriginY==nil,'Duel did not restore bonus jump')
print('PASS',n,'actual server movement source assertions; mocked avatar/dispatcher, no physics/network')
'''
def run(src,error=None):
 payload=assemble(src)+checks
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',prefix='.mic_movement_',dir=R/'tests',encoding='utf-8',delete=False)as t:t.write(payload);q=Path(t.name)
 try:r=subprocess.run(['luau',str(q)],capture_output=True,text=True,timeout=15)
 finally:q.unlink()
 out=r.stdout+r.stderr
 if error:assert r.returncode and error in out,out;print('PASS expected failure:',error)
 else:print(out,end='');assert r.returncode==0
if a.baseline:
 old=subprocess.check_output(['git','show','b60dada:'+path],cwd=R,text=True,encoding='utf-8');run(old,'Unready spawn immobilized')
else:
 config=(R/'src/ReplicatedStorage/Shared/Config.luau').read_text(encoding='utf-8')
 for name,expected in [('WalkSpeed',16),('SprintSpeed',35),('EchoBoardSpeed',84)]:
  assert re.search(rf'^Config\.{name}\s*=\s*{expected}\s*$',config,re.M),name+' differs from approved movement speed'
 run(s)
 capture=s[s.index('local function canCapture('):s.index('local function attackOrigin(')]
 training=s[s.index('local function stepTraining('):s.index('local function stepSprint(')]
 assert 's.micReady and VoiceEligibility.Allowed' in capture, 'Beam readiness/eligibility gate changed'
 assert 'not strike and ((not practice and not s.micReady and now>=(s.holdTrainerUntil or 0)) or not audible(' in training, 'New training strike lost its microphone or legal held-beam readiness gate'
 print('PASS two source contracts: beam eligibility/readiness and trainer gate retained')
 if a.negative_controls:
  mutations=[
   ('h.WalkSpeed=16','h.WalkSpeed=s.micReady and 16 or 0','Unready spawn immobilized'),
   ('h.WalkSpeed=now<','h.WalkSpeed=not s.micReady and 0 or now<','Unready walking/jumping immobilized'),
   ('h.JumpPower=s.jumpPower or 50;h.JumpHeight=s.jumpHeight or 7.2','h.JumpPower=s.micReady and (s.jumpPower or 50) or 0;h.JumpHeight=s.micReady and (s.jumpHeight or 7.2) or 0','Unready walking/jumping immobilized'),
   ('not humanoid.PlatformStand and s.sprintRequested','not humanoid.PlatformStand and s.micReady and s.sprintRequested','Unready sprint rejected'),
   ('or h.PlatformStand or now<s.nextDodge','or h.PlatformStand or not s.micReady or now<s.nextDodge','Unready dodge rejected'),
   ('not h.PlatformStand and Entitlements.CanUseMovement','not h.PlatformStand and s.micReady and Entitlements.CanUseMovement','Unready extra jump rejected'),
   ('not s or not r or r.Anchored or h.Sit','not s or not r or h.Sit','Dodge safeguard lost: anchored'),
   ('not Entitlements.HasEchoBoard(p) then return false end','false then return false end','Stale ride: expired'),
   ('s.echoBoard and s.echoBoard.speed','s.echoBoard and 84','No acceleration'),
   ('Entitlements.HasDoubleSpeed(p) and 2 or 1','Entitlements.HasDoubleSpeed(p) and 1 or 1','Walk multiplier wrong'),
   ('and Entitlements.CanUseMovement(p,root.Position)','and true','Buffered jump survived pass'),
   ('s.jumpOriginY+24','s.jumpOriginY+25','ExtraJump safeguard lost: height'),
   ('ceiling=math.min(ceiling,roof-1)','ceiling=math.min(ceiling,roof)','Extra jump apex Hall'),
   ('and not (Config.InMeridianBowl and Config.InMeridianBowl(root.Position))','and true','Extra jump apex Bowl'),
   ('s.sprintCharge-dt','s.sprintCharge','Released interval not billed'),
   ('s.jumpOriginY=nil -- consumed','s.jumpOriginY=0 -- consumed','Jump grant exceeded budget'),
   ('effect:FireClient(p,"ExtraJump",root.Position,p.UserId','effect:FireClient(p,"ExtraJump",root.Position,1','Jump grant targeted wrong owner'),
   ('local deadline=now+.22','local deadline=now+.02','Initial airborne input buffer failed'),
   ('or not s.jumpOriginY or s.flight or s.portalTransfer','or not s.jumpOriginY or s.flight','Buffered jump survived transfer'),
   ('s.extraDodgeReady=now+Config.DodgeCooldown','s.extraDodgeReady=now','Extra dodge did not spend one charge'),
   ('not premium or now<(s.extraDodgeReady or 0)','false','Nonowner evaded twice')]
  for old,new,error in mutations:
   count={'s.jumpOriginY+24':2,'Entitlements.HasDoubleSpeed(p) and 2 or 1':3}
   assert s.count(old)==count.get(old,1),old;run(s.replace(old,new),error)

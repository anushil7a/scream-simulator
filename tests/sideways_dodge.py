"""Execute actual facing-based dodge math with synthetic ray/block hits, not native physics."""
from pathlib import Path
import sys,tempfile,subprocess
r=Path(__file__).resolve().parents[1]
code=r'''
local n=0;local function check(v,m)assert(v,m);n+=1 end
local V={};V.__index=function(t,k)if k=='Magnitude' then return math.sqrt(t.X^2+t.Y^2+t.Z^2) elseif k=='Unit' then local m=math.sqrt(t.X^2+t.Y^2+t.Z^2);return setmetatable({X=t.X/m,Y=t.Y/m,Z=t.Z/m},V) end return V[k] end
local Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},V)end}
V.__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
V.__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
V.__mul=function(a,b)return Vector3.new(a.X*b,a.Y*b,a.Z*b)end
function V:Dot(b)return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
local CFrame={new=function(p)return setmetatable({Position=p},{__mul=function(a)return a end})end}
local Vector2={new=function(x,y)return Vector3.new(x,y,0)end}
Vector3.xAxis=Vector3.new(1,0,0);Vector3.zAxis=Vector3.new(0,0,1)
local Enum={ActuatorRelativeTo={World=1},VelocityConstraintMode={Plane=2}}
local drive,anchor
local Instance={new=function(kind)
 if kind=='Attachment' then anchor={Destroy=function(self) self.dead=true;self.Parent=nil end};return anchor end
 assert(kind=='LinearVelocity');drive={};return drive
end}
local M=(function()
'''+(r/'src/ReplicatedStorage/Shared/DodgeMotion.luau').read_text()+r'''
end)()
local frame={RightVector=Vector3.new(1,0,0),LookVector=Vector3.new(0,0,-1),Position=Vector3.new(0,3,0),Rotation={}}
for _,move in ipairs({Vector3.new(0,0,0),Vector3.new(1,0,0),Vector3.new(-1,0,-1),Vector3.new(0,0,1)})do
 for _,payload in ipairs({'Left','Right','Forward','Back',-1,1,{},true,false,math.huge,0/0,Vector3.new(100,0,100)})do
  local d,side,front=M.Direction(frame,move,payload)
  check(d.Z==-1 and d.X==0 and d.Y==0 and side==0 and front==1,'Movement or legacy intent displaced facing')
 end
end
for i=0,15 do
 local theta=i*math.pi/8
 local forward=Vector3.new(math.sin(theta),0,-math.cos(theta))
 local rotated={LookVector=forward*.8+Vector3.new(0,.6,0),RightVector=Vector3.new(-forward.Z,0,forward.X)}
 local d=M.Direction(rotated)
 check((d-forward).Magnitude<.000001 and d.Y==0,'Dodge lost horizontal avatar facing')
end
local vertical={LookVector=Vector3.new(0,1,0),RightVector=Vector3.new(0,0,1)}
local d=M.Direction(vertical);check(d.X==1 and d.Z==0,'Vertical facing lost stable yaw')
local h={MaxSlopeAngle=60};local mode='flat';local rays,blocks=0,0
local travel=Vector3.new(1,0,0)
local world={}
function world:Raycast(origin)
 rays+=1
 local along=origin:Dot(travel)
 if mode=='edge' and along>1 then return nil end
 return {Position=Vector3.new(origin.X,mode=='ramp' and along*.2 or mode=='incline' and along*.65 or mode=='step' and along>0 and 2 or 0,origin.Z),Normal=Vector3.new(0,mode=='steep' and .2 or 1,0)}
end
function world:Blockcast(_,_,delta)blocks+=1;check(delta.Magnitude<.6,'substep bounded');return mode=='wall' and {} or nil end
for _,axis in ipairs({Vector3.new(1,0,0),Vector3.new(-1,0,0),Vector3.new(0,0,-1),Vector3.new(0,0,1)})do
 travel=axis
for _,m in ipairs({'flat','ramp','edge','steep','step','wall'}) do
 mode=m;rays=0;blocks=0
 local result=M.Step(world,frame,axis,3,{},h)
 if m=='flat' then check(result and result:Dot(axis)==3 and result.Y==3,'flat travel')
 elseif m=='ramp' then check(result and math.abs(result.Y-3.6)<.001,'ramp height')
 else check(result==nil,'reject '..m) end
end
end
check(M.Step(world,frame,Vector3.new(1,0,0),0,{},h)==frame.Position,'zero step safe')
-- Integrate the requested plane speeds in a deterministic ideal solver.
-- An actual humanoid must also be checked for friction and handoff in Studio.
local function exercise(rate,initial,terrain,cutoff)
 local origin=Vector3.new(0,3,0)
 local r={Position=origin,CFrame=CFrame.new(origin),AssemblyMass=6,AssemblyLinearVelocity=Vector3.new(initial,8,0)}
 drive=nil;anchor=nil;travel=Vector3.xAxis;mode=terrain
 local t,frames=0,0
 local dt=1/rate
 local signal={Wait=function()
  if drive.Enabled then
   if frames==0 and initial>=35 then check(drive.PlaneVelocity.X>=33,'Sprint stalled at dodge entry') end
   check(drive.PlaneVelocity.Y==0 and drive.PlaneVelocity.X>=0 and drive.PlaneVelocity.X<38,'Drive reversed or spiked')
   r.Position+=Vector3.xAxis*(drive.PlaneVelocity.X*dt)
   r.CFrame=CFrame.new(r.Position);t+=dt;frames+=1
  end
  return dt
 end}
 M.Drive({PreSimulation=signal},world,r,h,travel,14,.6,{},function() return t<cutoff end)
 check(anchor.dead and drive.Attachment0==anchor and drive.Parent==anchor,'Dodge actuator leaked')
 check(drive.ForceLimitsEnabled and drive.MaxForce>0 and drive.VelocityConstraintMode==2,'Missing force limit or free vertical axis')
 check(r.AssemblyLinearVelocity.Y==8,'Dodge overwrote vertical velocity')
 if terrain=='flat' and cutoff>=.6 then
  check(math.abs(r.Position.X-14)<.0001,'Travel differs across physics rates')
  if initial>=35 then check(drive.PlaneVelocity.X>=33,'Sprint stalled at dodge exit') end
 elseif terrain=='flat' then check(r.Position.X<8,'Cancelled dodge kept advancing')
 elseif terrain=='edge' then check(r.Position.X<=1,'Crossed ledge')
 else check(r.Position.X==0,'Passed blocked surface') end
end
for _,rate in {30,60,120,240} do
 for _,initial in {-16,0,16,35,70} do exercise(rate,initial,'flat',1) end
 exercise(rate,16,'flat',.18)
 for _,blocked in {'edge','wall','steep','step'} do exercise(rate,35,blocked,1) end
end
check(M.Advance(14,.6,70,.55,.01,0)<.38,'Catch-up spike after delayed frame')
mode='flat'
local origin=frame.Position
check(M.Safe(world,origin,frame,origin+travel*10,14,{},h),'Legal path rejected')
check(not M.Safe(world,origin,frame,origin+travel*17,14,{},h),'Distance overrun accepted')
check(not M.Safe(world,origin,frame,origin+Vector3.new(0,6,0),14,{},h),'Vertical overrun accepted')
mode='incline'
check(M.Safe(world,origin,frame,origin+Vector3.new(14,9.1,0),14,{},h),'Legal incline consumed horizontal travel')
for _,case in {{35,4.94},{70,9.79},{70,11.48},{70,18.65},{70,15.66,32.47}} do
 local speed,drift=case[1],case[2]
 local requested,limit=M.Budget(travel,travel*(case[3] or speed),speed,14,.6)
 check(requested==speed*.6 and limit-requested<=speed*.25+.001,'Ordinary movement stacked dodge distance')
 local displacement,duration=M.Remaining(limit,requested,travel*drift,travel,.6,.042)
 check(math.abs(displacement/duration-speed)<.001,'Replication lead throttled sprint')
 local clipped=M.Remaining(12,requested,travel*drift,travel,.6,.042)
 check(clipped<=math.max(0,12-drift)+.001,'Sprint ignored obstacle')
 check(M.Remaining(limit,requested,travel*drift,travel,.6,.58)==0,'Replayed delayed dodge')
end
check(M.Budget(travel,travel*500,35,14,.6)==21,'Untrusted velocity exceeded authorized speed')
check(M.Budget(travel,travel*(-35),35,14,.6)==14,'Reverse sprint inflated dodge')
check(M.Budget(travel,Vector3.new(0,12,70),70,14,.6)==14,'Perpendicular sprint inflated dodge')
for _,terrain in {'edge','wall','steep','step'} do
 mode=terrain
 check(not M.Safe(world,origin,frame,origin+travel*3,14,{},h),'Server allowed '..terrain)
end
-- Run the production owner listener with delayed, duplicated and retired grants.
do
 local listen,cleanup
 local h={Parent=true,Health=100,MoveDirection=travel,FloorMaterial="ground"}
 local root={Parent=true,Position=origin}
 function root:SetAttribute(k,value)self[k]=value end
 local c={FindFirstChild=function()return root end,FindFirstChildOfClass=function()return h end}
 function root:FindFirstChild()return nil end
 local p={UserId=7,Character=c,GetAttribute=function(self,key)return self[key]end}
 local sample,clock=nil,10
 local services={Players={LocalPlayer=p},RunService={PreSimulation={Connect=function(_,fn)
  sample=fn;return {Disconnect=function()sample=nil end}
 end}}}
 local workspace={Gravity=196.2,GetServerTimeNow=function()return clock end}
 local RaycastParams={new=function()return {}end}
 Enum.RaycastFilterType={Exclude=true}
 Enum.Material={Air="air"}
 local fixture={Config={DodgeDuration=.6,DodgeDistance=14},DodgeMotion={Remaining=M.Remaining}}
 fixture.Config.InArena=function()return fixture.arena end
 fixture.Config.ZoneMax={Y=16}
 fixture.Effect={OnClientEvent={Connect=function(_,f)listen=f;return {Disconnect=function()listen=nil end}end}}
 function fixture:WaitForChild(name)return self[name] or self end
 services.ReplicatedStorage=fixture
 local game={GetService=function(_,key)return services[key]end}
 local script={Destroying={Connect=function(_,f)cleanup=f end}}
 local function require(v)return v end
 local grants,active=0
 function fixture.DodgeMotion.Drive(run,world,r,h,axis,distance,duration,params,guard)
  if guard() then grants+=1;active=guard end
 end
'''+(r/'src/StarterPlayer/StarterPlayerScripts/DodgeDrive.client.luau').read_text()+r'''
 local function event(id,t,avatar)listen('Dodge',origin,id,travel,14,t,avatar,14)end
 h.FloorMaterial="air";root.AssemblyLinearVelocity=Vector3.new(5,-7,2)
 listen("ExtraJump",origin,7,45,27,8.5,c,8.5)
 check(root.AssemblyLinearVelocity.Y==-7,'Late airborne grant accepted')
 h.FloorMaterial="ground"
 event(7,8,c);event(8,9.6,c);event(7,9.61,{})
 check(grants==0,'Delayed or foreign dodge accepted')
 p.DodgeStarted=9.9;p.DodgeEnds=10.5;event(7,9.8,c)
 check(grants==0,'Superseded grant accepted')
 event(7,9.9,c);event(7,9.9,c)
 check(grants==1 and active(),'Valid grant not accepted exactly once')
 p.DodgeStarted=0 -- Reset can replicate before the end timestamp
 check(not active(),'Server cancellation retained dodge')
 p.DodgeEnds=0
 local function jump(at,who,ceiling)
  listen("ExtraJump",origin,7,45,ceiling,at,who,at)
 end
 root.Position=Vector3.new(0,14,0);root.AssemblyLinearVelocity=Vector3.new(8,-9,12)
 jump(9.91,c,30);h.FloorMaterial="air";jump(9.92,{},30)
 check(root.AssemblyLinearVelocity.Y==-9,'Landed or replacement actor accepted impulse')
 fixture.arena=true
 jump(9.93,c,30)
 local v=root.AssemblyLinearVelocity
 check(v.X==8 and v.Z==12 and math.abs(v.Y-math.sqrt(392.4))<.001,'Owner missed current Hall roof or changed horizontal speed')
 root.AssemblyLinearVelocity=Vector3.new(8,-4,12)
 jump(9.93,c,30);jump(9.94,c,13)
 check(root.AssemblyLinearVelocity.Y==-4,'Duplicate or exceeded ceiling triggered second jump')
 p.KnockdownEnds=12;jump(9.95,c,30);p.KnockdownEnds=nil
 check(root.AssemblyLinearVelocity.Y==-4,'Knockdown accepted jump grant')
 fixture.arena=false;jump(9.96,c,30)
 check(root.AssemblyLinearVelocity.Y==45,'Valid owner jump missed target velocity')
 sample();h.FloorMaterial="ground";sample();h.FloorMaterial="air";sample()
 root.AssemblyLinearVelocity=Vector3.new(8,-2,12);clock=10.2
 listen("ExtraJump",origin,7,45,30,10.15,c,9.99)
 check(root.AssemblyLinearVelocity.Y==-2,'Stale grant survived landing and relaunch')
 listen("ExtraJump",origin,7,45,30,10.19,c,10.09)
 check(root.AssemblyLinearVelocity.Y==45,'A fresh jump was blocked by prior landing')
 cleanup();check(not listen and not sample,'Listener survived teardown')
end
print('PASS '..n..' actual dodge math and owner checks with mocked geometry and input')
'''
client=(r/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
jump=client[client.index('connectClient(UIS.JumpRequest,function()'):].split('\nend)',1)[0]+'\nend)\n'
start=client.index('local function dodge()')
fragment=client[start:client.index('local controls=',start)]
start=client.index(' local cd=math.max(0,(p:GetAttribute("DodgeReady")')
label=client[start:client.index(' if aimVisible and (layoutChanged or academy.actionAimDirty)',start)]
code += r'''
local keys={};local blockedNow=false;local calls={};local move=Vector3.new(0,0,0)
local root={CFrame={RightVector=Vector3.new(1,0,0),LookVector=Vector3.new(0,0,-1)}}
local h={MoveDirection=move};local c={FindFirstChild=function()return root end,FindFirstChildOfClass=function()return h end}
local p={Character=c};local UIS={IsKeyDown=function(_,key)return keys[key]end}
local Enum={KeyCode={A='A',D='D',W='W',S='S'}}
local action={FireServer=function(_,...)table.insert(calls,table.pack(...))end}
local sustainedControl={}
local cancels=0;local function cancelCapture()cancels+=1 end
local function blocked()return blockedNow end
''' + fragment + r'''
for _,case in ipairs({
 {{},0,0},{{A=true},0,0},{{D=true},0,0},
 {{W=true},0,0},{{S=true},0,0},
 {{W=true,A=true},0,0},{{S=true,D=true},0,0},
 {{W=true,S=true,A=true},0,0},{{A=true,D=true,W=true,S=true},0,0},
 {{},-1,0},{{},1,0},{{},0,-1},{{},0,1},
 {{},.5,-.5},{{},-.8,.2},{{},.02,.03}
})do
 local before=#calls
 keys=case[1];h.MoveDirection=Vector3.new(case[2],0,case[3]);dodge()
 check(#calls==before+1 and calls[#calls][1]=='Dodge' and calls[#calls].n==1,'Dodge sent client direction')
end
local count=#calls;blockedNow=true;dodge();check(#calls==count,'blocked input escaped')
check(cancels==0,'Automatic Dodge input cancelled capture before server acceptance')
sustainedControl=nil;blockedNow=false;dodge()
check(cancels==1 and #calls==count+1,'Legacy Dodge lost immediate capture cancel')
print('PASS desktop/joystick/default input sends only Dodge using actual client function')
local function countedButton()
 local inside,writes={},0
 return setmetatable({},{__index=function(_,key)return key=='writes' and writes or inside[key] end,
  __newindex=function(_,key,value)if key=='Text' then writes+=1 end;inside[key]=value end})
end
local dodgeButton,sprintButton=countedButton(),countedButton()
local academy={}
academy.staminaFill={}
local UDim2={fromScale=function(x,y)return {x,y} end}
local Config={SprintDuration=10}
local now=10
local protected,rolling,knocked,alive,touch=0,false,false,true,false
local deadline,rest,charge=0,0,10
local riding,evasion=false,0
local data={}
function p:GetAttribute(name)
 if name=='EchoBoardRiding' then return riding end
 if name=='ExtraDodgeReady' then return evasion end
 if name=='DodgeReady' then return deadline end
 if name=='SprintCooldown' then return rest end
 assert(name=='SprintCharge');return charge
end
Enum.Material={Air='air'}
local humanoid={FloorMaterial='ground'}
do
 local sent=0
 local academy={}
 local os={clock=function()return now end}
 local UIS={JumpRequest={}}
 local action={FireServer=function(_,verb)assert(verb=="ExtraJump");sent+=1 end}
 local data={movementPass=true}
 local callback
 local function connectClient(event,fn)assert(event==UIS.JumpRequest);callback=fn end
 local p={Character={FindFirstChildOfClass=function()return humanoid end}}
 local function blocked()return blockedNow end
''' + jump + r'''
 for _,rate in {20,30,60,120} do
  sent=0;now+=1;humanoid.FloorMaterial='ground';callback()
  humanoid.FloorMaterial='air'
  for i=1,rate do now+=1/rate;callback() end
  check(sent==0,'Held jump auto-spent second jump')
  now+=.15;callback();now+=.01;callback()
  check(sent==1,'Fresh jump did not issue one extra jump')
  blockedNow=true;now+=.2;callback();blockedNow=false
  data.movementPass=false;now+=.2;callback();data.movementPass=true
  check(sent==1,'Blocked jump reached server')
 end
 now=10;humanoid.FloorMaterial='ground'
end
local function updateDodgeLabel()
''' + label + r'''
 return dodgeButton.Text
end
check(updateDodgeLabel()=='DODGE [Q]','Grounded desktop dodge lost its key hint')
for _=1,59 do updateDodgeLabel() end
check(dodgeButton.writes==1 and sprintButton.writes==1,'Idle Dodge and Sprint caption writes: '..dodgeButton.writes..'/'..sprintButton.writes)
evasion=12;riding=true;data.movementPass=true
check(updateDodgeLabel()=='DODGE ×1 [Q]' and sprintButton.Text=='DISMOUNT [G]','Premium actions failed to communicate dodge and board state')
deadline=12;evasion=0
check(updateDodgeLabel()=='DODGE ×1 [Q]','New entitlement failed to reveal unused extra dodge')
data.movementPass=false
check(updateDodgeLabel()=='DODGE 2.0s','Revoked extra dodge still marked available')
data.movementPass=true;deadline=0
evasion=0;riding=false
check(updateDodgeLabel()=='DODGE ×2 [Q]','Two fully charged dodges were not shown')
data.movementPass=false
rest=2.5;updateDodgeLabel();check(sprintButton.Text=='REST 2.5s','Sprint recovery did not refresh')
rest,charge=0,8;updateDodgeLabel();check(sprintButton.Text=='SPRINT 8.0s [SHIFT]','Sprint charge did not refresh')
academy.gamepad=true;check(updateDodgeLabel()=='DODGE [LB/L1]','Grounded controller dodge lost its key hint');academy.gamepad=false
touch=true;check(updateDodgeLabel()=='DODGE','Grounded touch dodge lost its ready label')
protected=4
check(updateDodgeLabel()=='DODGE\nSHIELDED','Shielded dodge looked ready')
academy.narrowTouchActions=true
check(updateDodgeLabel()=='DODGE\nSHIELD','Minimum-width touch dodge clips its shield label')
protected=0;academy.gamepad=true
check(updateDodgeLabel()=='DODGE','Minimum-width touch dodge kept its wide controller label')
academy.narrowTouchActions=false;academy.gamepad=false
protected=0;humanoid.FloorMaterial='air'
check(updateDodgeLabel()=='DODGE\nLAND FIRST','Airborne dodge looked ready')
deadline=12.5
check(updateDodgeLabel()=='DODGE 2.5s','Airborne reminder hid the active cooldown')
deadline=0;humanoid.FloorMaterial='ground';humanoid.SeatPart={}
check(updateDodgeLabel()=='DODGE\nWAIT','Seated dodge looked ready')
humanoid.SeatPart=nil;check(updateDodgeLabel()=='DODGE','Landed dodge did not become ready')
print('PASS Dodge and Sprint HUD checks with mocked attributes')
'''
def run(payload):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=r/'tests',delete=False) as f:
  f.write(payload);p=Path(f.name)
 try:
  return subprocess.run(['luau',str(p)],cwd=r,capture_output=True,text=True)
 finally:
  p.unlink()

result=run(code)
assert result.returncode==0,result.stderr
print(result.stdout.strip())
if '--negative-controls' in sys.argv:
 for old,new,error in [
  ('return forward.Unit,0,1','return frame.RightVector,1,0','Movement or legacy intent displaced facing'),
  ('action:FireServer("Dodge")','action:FireServer("Dodge","Back")','Dodge sent client direction'),
  ('travel+carry*.25','travel','Replication lead throttled sprint'),
  ('granted*math.clamp(along/flat.Magnitude,0,1)','math.min(granted,along)','Ordinary movement stacked dodge distance'),
  ('if current and current>started+.001','if false','Superseded grant accepted'),
  ('elseif observed then return false','elseif false then return false','Server cancellation retained dodge'),
  ('if repeated then return end','if false then return end','Held jump auto-spent second jump'),
  ('travel<=lastLanding','false','Stale grant survived landing and relaunch'),
  ('ceiling=math.min(ceiling,roof-1)','ceiling=math.min(ceiling,roof)','Owner missed current Hall roof'),
  ('if remaining<=0 then return end','if false then return end','Duplicate or exceeded ceiling triggered second jump'),
  ('if protected>0 then dodgeStatus=narrowActions and "SHIELD" or "SHIELDED"','if false then dodgeStatus=narrowActions and "SHIELD" or "SHIELDED"','Shielded dodge looked ready'),
  ('elseif humanoid.FloorMaterial==Enum.Material.Air then dodgeStatus="LAND FIRST"','elseif false then dodgeStatus="LAND FIRST"','Airborne dodge looked ready'),
  ('if dodgeCaption~=academy.dodgeCaption then','if true then','Idle Dodge and Sprint caption writes: 60/1'),
  ('if sprintCaption~=academy.sprintCaption then','if true then','Idle Dodge and Sprint caption writes: 1/60'),
 ]:
  assert code.count(old)==1,old
  result=run(code.replace(old,new))
  assert result.returncode!=0 and error in result.stderr,result.stderr
  print('PASS control: '+error)
s=(r/'src/ServerScriptService/Bootstrap.server.luau').read_text()
assert 'DodgeMotion.Safe(workspace,origin,previous' in s
dodge=s[s.index('local function dodge(p)'):s.index('local function closeConversation(p)')]
assert 'SetNetworkOwner' not in dodge and dodge.index('DodgeMotion.Safe(')<dodge.index('r.CFrame=previous')
assert 'then dodge(p);return' in s
assert 'DodgeMotion.Direction(r.CFrame)' in dodge and 'h.MoveDirection' not in dodge
s=(r/'src/StarterPlayer/StarterPlayerScripts/RunAnimation.client.luau').read_text()
assert '-math.pi*2*t' not in s and 'DodgeSide' in s
print('PASS facing-based dodge integration contracts')

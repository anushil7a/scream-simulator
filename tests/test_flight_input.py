"""Actual flight input/UI block with mocked controls, not native device evidence."""
from pathlib import Path
import tempfile,subprocess
r=Path(__file__).resolve().parents[1]
s=(r/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
a=s.index('local flightUp=false;');b=s.index('local miniMapButton=',a)
assert 'academy.passesToggle.Visible and not academy.touchFlight' in s
setup=r'''
local n=0;local function check(v,m)assert(v,m);n+=1 end
local capability=true;local localFlightTools=false;local clientDestroyed=false
local data={devAccess=true,testBeamAvailable=true}
local remotes={GetAttribute=function()return capability end};local academy={}
local now=1;local os={clock=function()return now end};local active=false;local keys={};local textFocus=false
local signals={};local cleanup;local buttons={};local sent={}
local p={GetAttribute=function()return active end};local gui={};local gold={}
local controls,castButton,dodgeButton,sprintButton,modal={},{},{},{},{Visible=false}
local UDim2={fromOffset=function(x,y)return {x=x,y=y}end,new=function(xs,x,ys,y)return {xs=xs,x=x,ys=ys,y=y}end}
local function label()return {}end
local function button(parent,name,_,size,pos,fn)local b={Parent=parent,Size=size,Position=pos,call=fn};buttons[name]=b;return b end
local function connectClient(signal,fn)signals[signal]=fn end
local function ownClient(fn)cleanup=fn end
local UIS={WindowFocusReleased='blur',WindowFocused='focus',TouchEnabled=false,
 GetFocusedTextBox=function()return textFocus end,IsKeyDown=function(_,key)return keys[key]==true end}
local Run={Heartbeat='tick'};local GuiService={MenuIsOpen=false}
local Enum={KeyCode={W='W',A='A',S='S',D='D',Space='Space',LeftControl='Ctrl',ButtonA='padUp',ButtonX='padDown'}}
function UIS:GetLastInputType()return {Name='Gamepad1'}end
function UIS:IsGamepadButtonDown(pad,key)return pad.Name=='Gamepad1' and keys[key]==true end
local action={FireServer=function(_,verb,arg)table.insert(sent,{verb,arg})end}
local Vector3={};local mt={}
function Vector3.new(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
mt.__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__mul=function(a,b)return Vector3.new(a.X*b,a.Y*b,a.Z*b)end
mt.__index=function(v,k)
 if k=='Magnitude' then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
 if k=='Unit' then return v*(1/v.Magnitude) end
 if k=='Dot' then return function(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end end
end
local move=Vector3.new(0,0,0)
local root={CFrame={RightVector=Vector3.new(1,0,0),LookVector=Vector3.new(0,0,-1)}}
local workspace={CurrentCamera={CFrame={RightVector=root.CFrame.RightVector}}}
p.Character={FindFirstChildOfClass=function()return {MoveDirection=move}end,FindFirstChild=function()return root end}
'''
capability=s[s.index('function academy.testToolsAllowed()'):s.index('\ndevPanel=frame',s.index('function academy.testToolsAllowed()'))]
setup+=capability+'\n'
checks=r'''
local function tick()now+=.11;signals.tick()end
signals.tick();check(#sent==0 and not buttons.FlightUp.Visible,'Inactive input sent')
active=true;keys={W=true,Space=true};tick();local arg=sent[#sent][2];check(arg.z==1 and arg.y==1 and arg.x==0,'Keyboard forward/up')
local before=#sent;signals.tick();check(#sent==before,'Duplicate frame input')
workspace.CurrentCamera.CFrame.RightVector=Vector3.new(0,0,1)
now+=.051;signals.tick();arg=sent[#sent][2];check(arg.x==1 and arg.z==0,'Keyboard ignored camera turn or cadence')
workspace.CurrentCamera.CFrame.RightVector=root.CFrame.RightVector
keys={A=true,S=true,Ctrl=true};tick();arg=sent[#sent][2];check(math.abs(arg.x+math.sqrt(.5))<.0001 and arg.z==arg.x and arg.y==-1,'Keyboard back/left/down')
textFocus=true;tick();arg=sent[#sent][2];check(arg.x==0 and arg.z==0 and arg.y==0,'Text focus kept movement');textFocus=false
keys={};UIS.TouchEnabled=true;tick()
local rise,descend=buttons.FlightUp,buttons.FlightDown
check(rise.Parent==controls and descend.Parent==controls and rise.Size.xs==1 and descend.Size.xs==1,'Flight missed mobile action dock')
check(rise.Size.y>=44 and descend.Size.y>=44 and rise.Position.y+rise.Size.y+6<=descend.Position.y and descend.Position.y+descend.Size.y<=96,'Flight hitboxes overlap or exceed mobile dock')
check(academy.touchFlight and not castButton.Visible and not dodgeButton.Visible and not sprintButton.Visible,'Combat actions overlap flight')
move.X=.42;buttons.FlightUp.call();tick();arg=sent[#sent][2];check(arg.x==.42 and arg.y==1 and buttons.FlightUp.Visible,'Analog joystick/touch up')
modal.Visible=true;tick();check(not rise.Visible and sent[#sent][2].y==0 and sent[#sent][2].x==0,'Modal kept touch flight moving')
modal.Visible=false;tick();check(rise.Visible and sent[#sent][2].y==0,'Ascent stuck after menu closed')
academy.partyOpen=true;tick();check(not descend.Visible and sent[#sent][2].x==0,'Party overlay did not pause flight')
academy.partyOpen=false;tick()
buttons.FlightDown.call();tick();check(sent[#sent][2].y==-1,'Touch down switch');buttons.FlightDown.call();tick();check(sent[#sent][2].y==0,'Touch toggle stop')
buttons.FlightUp.call();signals.blur();tick();arg=sent[#sent][2];check(arg.x==0 and arg.y==0,'Focus-loss hover failed');signals.focus();move.X=0;tick();check(sent[#sent][2].y==0,'Latched ascent resumed')
academy.gamepad=true;keys={padUp=true};tick();check(sent[#sent][2].y==1,'Gamepad up')
keys={padDown=true};tick();check(sent[#sent][2].y==-1,'Gamepad down')
GuiService.SelectedObject={};tick();check(sent[#sent][2].y==0,'Gamepad moved while selecting UI')
GuiService.SelectedObject=nil;academy.gamepad=false
GuiService.MenuIsOpen=true;keys={W=true};tick();check(sent[#sent][2].z==0,'Menu hover failed')
cleanup();check(sent[#sent][1]=='FlightStop','Client cleanup did not stop')
active=false;before=#sent;tick();cleanup();check(#sent==before and not buttons.FlightDown.Visible,'Inactive cleanup/input leaked')
check(castButton.Visible and dodgeButton.Visible and sprintButton.Visible and not academy.touchFlight,'Landing failed to restore combat controls')
GuiService.MenuIsOpen=false;active=true;capability=false;tick();check(sent[#sent][1]=='FlightStop' and not buttons.FlightUp.Visible,'Online revoke did not stop/hide flight')
before=#sent;tick();check(#sent==before,'Revoked flight stop spammed')
capability=true;tick();check(sent[#sent][1]=='FlightInput','Authorized online flight input blocked')
data.devAccess=false;tick();check(sent[#sent][1]=='FlightStop' and not buttons.FlightDown.Visible,'Per-user revoke kept flying input')
data.devAccess=true;capability=nil;localFlightTools=true;tick();check(sent[#sent][1]=='FlightInput','Guarded local startup flight path lost')
print('PASS '..n..' actual flight input/UI checks with mocked controls')
'''
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=r/'tests',delete=False) as f:f.write(setup+s[a:b]+checks);p=Path(f.name)
try:subprocess.run(['luau',str(p)],check=True,cwd=r)
finally:p.unlink()

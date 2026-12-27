"""Execute exact readout lifecycle placement against deterministic GuiObject doubles."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / 'src/StarterPlayer/StarterPlayerScripts/DamageReadout.luau').read_text()
client = (root / 'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
aim_start = client.index('function academy.shortAimInset(')
aim_layout = client[aim_start:client.index('function academy.updateAimedBossPlate(', aim_start)]
fixture = r'''
local function V(x,y)
 return setmetatable({X=x,Y=y},{__sub=function(a,b)return V(a.X-b.X,a.Y-b.Y)end})
end
UDim2={fromOffset=V,new=function(a,b,c,d)return V(b or 0,d or 0)end}
Enum={Font={GothamBold="bold"}}
Instance={new=function()return {}end}
local View=(function()
'''
test = r'''
end)()
local function box(x,y,w,h,on)
 return {AbsolutePosition=V(x,y),AbsoluteSize=V(w,h),Visible=on~=false}
end
local gui=box(0,0,390,844)
local hud=box(14,64,242,94)
local tracked=box(16,160,290,50)
local guide=box(0,0,0,0,false)
local widget=View.new(gui,function() return {} end,function()return {}end,function()end)
local n=0
local function check(v,message)assert(v,message or debug.traceback());n+=1 end
local function step(now,available,...)
 widget:Step(now,.25,available,gui,hud,tracked,guide,nil,...)
end
check(widget.enabled and not widget.root.Visible,"Stats must start enabled without a blank card")
widget:Receive("active",20,60,0);step(.1,true)
check(widget.root.Visible and widget.value.Text=="20 DPS  /  60 TOTAL","First hit should display by default")
widget:SetEnabled(false)
widget:Receive("active",20,60,.2);step(.3,true);check(not widget.root.Visible and not widget.phase)
widget:SetEnabled(true)
widget:Receive("active",0/0,7,1);widget:Receive("active",1,math.huge,1);check(widget.phase==nil)
widget:Receive("active",73/3,73,1);step(1.1,true)
check(widget.root.Visible and widget.root.Position.Y==218)
check(widget.value.Text=="24.3 DPS  /  73 TOTAL" and widget.header.Text=="BEAM DAMAGE")
step(1.2,false);check(not widget.root.Visible)
local notice=box(0,210,390,90)
step(1.3,true,notice);check(not widget.root.Visible)
local pane=box(0,95,390,190)
step(1.4,true,pane);check(not widget.root.Visible)
gui=box(0,0,844,390)
step(2,true,box(742,22,90,96),box(570,133,260,96))
check(widget.root.Visible and widget.root.Position.X==266 and widget.root.Position.Y==74)
-- Rotated phone safe area can be smaller and inset by camera/hardware zones.
gui=box(0,0,749,330);hud=box(14,64,242,94);tracked=box(16,160,290,50)
local launch,actions=box(623,66,112,44),box(475,135,260,96)
step(2.1,true,launch,actions,box(249.5,40,250,28))
check(widget.root.Visible and widget.root.Position.X==266 and widget.root.Position.Y==74)
guide=box(16,120,290,62)
step(2.11,true,launch,actions,box(314.5,81,120,44))
check(widget.root.Visible and widget.root.Position.X==442 and widget.root.Position.Y==74)
guide=box(0,0,0,0,false)
gui=box(0,0,1300,770);hud=box(14,662,242,94);tracked=box(16,64,290,50)
step(2.2,true);check(widget.root.Visible and widget.root.Position.X==14 and widget.root.Position.Y==610)
widget:Receive("recap",0,73,3)
check(widget.value.Text=="73 TOTAL DAMAGE" and widget.header.Text=="FIGHT RECAP")
for i=1,22 do step(3+i/4,i>10) end
check(widget.root.Visible and widget.phase=="recap")
for i=23,31 do step(3+i/4,true) end
check(not widget.root.Visible and widget.phase==nil)
widget:Receive("recap",0,19,11);step(24,false);check(widget.phase==nil)
widget:Receive("active",1,3,25);step(25,true);check(widget.root.Visible)
widget:Receive("clear",0,0,25);check(not widget.root.Visible)
widget:Receive("active",1,3,26);widget:SetEnabled(false);check(not widget.root.Visible and widget.phase==nil)
check(not widget.root.Active and not widget.root.Interactable and not widget.root.Selectable)
do
 local aimInfo={Visible=true}
 local academy={}
 local aimGui={}
 local controls
 local Config={}
 local UDim2={
  new=function(xs,x,ys,y)return {X={Scale=xs,Offset=x},Y={Scale=ys,Offset=y}} end,
  fromOffset=function(x,y)return {X={Scale=0,Offset=x},Y={Scale=0,Offset=y}} end,
 }
 AIM_LAYOUT
 -- Studio phone emulation. The aiming GUI spans the whole device, while
 -- TargetReadout lives inside the safe GUI. Their centers differ by 43 px.
 for _,size in ipairs({{317,510,214,315},{317,510,226,315},{398,775,160,580},{390,844,160,649}}) do
  local w,h,questY,buttons=table.unpack(size)
  gui=box(0,0,w,h);tracked=box(16,questY,290,50);controls=box(w-274,buttons,260,96)
  aimGui=box(0,-120,w,h+154)
  for _,boss in ipairs({true,false}) do
   academy.layoutAimCard(gui.AbsoluteSize,true,false,boss,false,not boss)
   local y=aimInfo.Position.Y.Scale*h+aimInfo.Position.Y.Offset
   local mid=aimGui.AbsolutePosition.Y+aimGui.AbsoluteSize.Y*.5
   local height=aimInfo.Size.Y.Offset
   check(y>=mid+20 or y+height<=mid-20,"Phone target card covers crosshair")
   check(y>=questY+54 and y+height+4<=buttons,"Phone target card covers quest or controls")
   check(height==40 or (height==30 and aimInfo.TextSize==12),"Phone target lost a full line")
  end
 end
 widget:SetEnabled(true)
 for _,size in ipairs({{1000,640},{1280,720}})do
  local w,h=table.unpack(size)
  gui=box(0,0,w,h);hud=box(14,h-108,242,94);tracked=box(16,64,290,50);guide=box(16,120,290,62)
  hud.Position=UDim2.new(0,14,1,-108)
  local map=box(w-174,14,160,172)
  local notice=box(14,252,640,math.floor(h*.35))
  local talk=box(w/2-60,h-108,120,34)
  for _,phase in ipairs({"active","recap"}) do
   widget:Receive(phase,20,73,30)
   academy.layoutAimCard(gui.AbsoluteSize,false,false,true)
   local anchor=aimInfo.Position
   aimInfo.AbsolutePosition=V(anchor.X.Scale*w+anchor.X.Offset,anchor.Y.Scale*h+anchor.Y.Offset)
   aimInfo.AbsoluteSize=V(aimInfo.Size.X.Offset,aimInfo.Size.Y.Offset)
   widget:Step(30,.25,true,gui,hud,tracked,guide,aimInfo,map,notice,talk)
   check(widget.root.Visible and widget.root.Position.X==332 and widget.root.Position.Y==h-158,
    "Boss target hid or overlapped the optional fight stats")
   check(widget.left==5-(phase=="recap" and .25 or 0),"Placement changed the visible recap dwell")
   academy.layoutAimCard(gui.AbsoluteSize,false,false,false)
   widget:Step(30,0,true,gui,hud,tracked,guide,nil,map,talk)
   check(widget.root.Visible and widget.root.Position.X==14 and widget.root.Position.Y==h-160,
    "Leaving boss aim did not restore the usual fight stats placement")
  end
 end
end
print("Damage readout: "..n.." layout/lifecycle checks")
'''
with tempfile.NamedTemporaryFile('w', suffix='.luau', dir=root/'tests', delete=False) as handle:
    handle.write(fixture + source + test.replace('AIM_LAYOUT', aim_layout))
    path = Path(handle.name)
try:
    subprocess.run(['luau', str(path)], check=True, cwd=root)
finally:
    path.unlink()

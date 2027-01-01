"""Execute exact readout lifecycle placement against deterministic GuiObject doubles."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / 'src/StarterPlayer/StarterPlayerScripts/DamageReadout.luau').read_text()
client = (root / 'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
aim_start = client.index('function academy.shortAimInset(')
aim_layout = client[aim_start:client.index('function academy.updateAimedBossPlate(', aim_start)]
focus_start = client.index('function academy.focusCounter(')
focus = client[focus_start:client.index('function academy.openDaily(',focus_start)]
focus_gate = next(line for line in client.splitlines() if line.startswith(' academy.combatFocus=gameplayVisible'))
fixture = r'''
local function V(x,y)
 return setmetatable({X=x,Y=y},{__sub=function(a,b)return V(a.X-b.X,a.Y-b.Y)end})
end
UDim2={fromOffset=V,fromScale=function()return V(0,0)end,new=function(a,b,c,d)return V(b or 0,d or 0)end}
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
check(widget.root.Visible and widget.value.Text=="20 DPS","Live stats duplicated the projected damage number")
widget:SetEnabled(false)
widget:Receive("active",20,60,.2);step(.3,true);check(not widget.root.Visible and not widget.phase)
widget:SetEnabled(true)
widget:Receive("active",0/0,7,1);widget:Receive("active",1,math.huge,1);check(widget.phase==nil)
widget:Receive("active",73/3,73,1);step(1.1,true)
check(widget.root.Visible and widget.root.Position.Y==218)
check(widget.value.Text=="24.3 DPS" and widget.header.Text=="LAST 3 SECONDS")
step(1.2,false);check(not widget.root.Visible)
hud=box(14,76,242,94);tracked.Visible=false
step(1.25,true)
check(widget.root.Visible and widget.root.Position.X==14 and widget.root.Position.Y==178,
 "Hidden quest displaced fight stats from below the portrait HUD")
hud=box(14,64,242,94);tracked.Visible=true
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
widget:Contact(2,73,1);widget:Release(1)
step(2.6,true);check(widget.value.Text=="24.3 DPS","Stale end replaced live stats")
widget:Release(2);step(2.61,true)
check(widget.header.Text=="LAST BEAM" and widget.value.Text=="73 DMG","Single-cast recap duplicated damage")
widget:Release(3);widget:Contact(3,12,3)
widget:Receive("active",10,85,3)
step(4.54,true);check(widget.value.Text=="10 DPS","Recap obscured live target")
step(4.56,true);check(widget.value.Text=="12 DMG  /  85 FIGHT","End before final hit lost the full recap")
widget:Clear()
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
 -- Stats disabled must never suppress a validated windup. Exercise the real
 -- Client binding with right-hand launchers and an inset phone screen.
 Color3={fromRGB=function(...)return {...}end}
 Enum.Font.GothamBlack=2
 UDim={new=function(...)return {...}end}
 Vector2={new=V}
 local p={GetAttribute=function() return nil end}
 local boss={Name="metronome",BossAttackAt=12,BossAttackStartAt=10,BossStateAt=10,BossWindupUntil=12,
  BossHealth=230,BossMaxHealth=265,BossAttackStyle="PendulumSweep"}
 function boss:GetAttribute(key)return self[key] end
 local academy={zoneBoss=boss,zoneBossCue="Step left or right",BossCatalog={Entries={{id="metronome",shortName="Metronome"}}},
  damageReadout=widget,shortBossInstruction=function()return "LEFT OR RIGHT" end}
 local shop,map,testButton=box(12,4,50,44),nil,nil
 local miniMapButton
 FOCUS_BINDING
 local function focus(gameplayVisible,now,arena)
  local alive,windowFocused,devPanel=true,true,{Visible=false}
  FOCUS_GATE
  academy.focusCounter(academy.combatFocus,now,arena)
 end
 for _,size in ipairs({{317,510},{374,666},{666,374},{819,1179},{1179,819},{2374,1124}}) do
  local w,h=size[1],size[2]
  gui=box(17,56,w,h);shop=box(31,60,w<600 and 56 or 80,44)
  miniMapButton=box(17+w-106,62,92,42)
  focus(true,10,false)
  local card=widget.threat
  check(academy.combatFocus and academy.focusBanner and card.root.Visible,"Warning unavailable")
  check(card.x>=shop.AbsolutePosition.X-17+shop.AbsoluteSize.X+6 and card.x+card.width<=w-112,"Launcher overlap")
  check(card.kind=="leftRight" and card.mark.Rotation==0 and card.title.Text==(card.width<154 and "METRONOME 230" or "METRONOME   230/265"))
  check(card.call.Text==(card.width<166 and "LEFT / RIGHT" or card.width<205 and "LEFT OR RIGHT" or "STEP LEFT OR RIGHT"))
  check(card.track.Visible==(card.width>=246) and (not card.bar or card.ratio==230/265),"Wrong HP fraction")
  local start=card.length
  academy.zoneBossCue="Step forward or back"
  focus(true,11,false)
  check(card.mark.Rotation==90 and math.abs(card.length-start/2)<=1 and card.clock.Visible)
  academy.zoneBossCue="Stay in the clear";focus(true,11.95,false)
  check(card.kind=="clear" and card.length<start/10,"Safe position retained danger direction")
  focus(true,12,true)
  check(not card.clock.Visible and card.title.Text==(card.width<154 and "PvP ON 230" or "PvP ON   230/265"),"Grace lengthened the tell or hid PvP")
  academy.zoneBossCue=nil;focus(true,12.1,false)
  check(not card.root.Visible and not academy.combatFocus and not academy.focusBanner,"Stale counter instruction")
  academy.zoneBossCue="Step left or right";focus(false,10,false)
  check(not card.root.Visible and not academy.combatFocus,"Menu/death retained warning")
 end
 -- Actual compact row: 14px inset, 45px menu, 52px passes slot, two
 -- 6px gaps. The objective expands after the Notice shortcut disappears.
 for _,w in {640,666,749} do
  gui=box(17,56,w,316);shop=box(31,58,45,46)
  miniMapButton=box(17+w-106,62,92,42)
  for _,current in {52,104} do
   academy.compactObjective=box(17+123,58,current,46)
   focus(true,10,false)
   local card=widget.threat
   check(academy.focusBanner and card.x>=235 and card.x+card.width<=w-112,"Timed objective covered by counter cue")
   academy.compactObjective.Visible=false
   focus(true,10,false)
   check(card.x==math.floor((w-268)*.5),"Hidden objective left a stale reservation")
  end
 end
 academy.compactObjective.Visible=true
 miniMapButton=box(17+350,60,85,44)
 focus(true,10,false)
 check(academy.combatFocus and not academy.focusBanner and not widget.threat.root.Visible,"Timed quest lost fallback")
 academy.compactObjective.Visible=false
 miniMapButton=box(137,60,85,44)
 focus(true,10,false)
 check(academy.combatFocus and not academy.focusBanner and not widget.threat.root.Visible,"Tiny area lost fallback")
 for _,case in ipairs({{"Move left","arrow",180},{"Move back-right","arrow",45},{"Gap ahead","arrow",-90},
   {"Move forward-right","arrow",-45},{"Gap back-left","arrow",135},{"Gap behind","arrow",90},
   {"Step forward or back","leftRight",90},{"Step left or right","leftRight",0},{"Stay in the clear","clear",0}}) do
  local kind,angle=View.WarningShape(case[1],"Riptide")
  check(kind==case[2] and angle==case[3],"Direction mismatch")
 end
 for style,kind in {Riptide="cross",GoldenFan="fan",FaultLine="cross",TremorSlam="ring",OrganFlames="lanes",
   Syncopation="gap",BellCascade="ring",TridentThrust="lane",EclipseChord="spokes",QuarryBreak="slabs",
   TwinSirens="gap",AnthemLanes="lanes"} do
  check(View.WarningShape("generic",style)==kind,"Invented a movement direction")
 end
 widget:SetEnabled(true)
end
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
    handle.write(fixture + source + test.replace('AIM_LAYOUT', aim_layout).replace('FOCUS_BINDING',focus).replace('FOCUS_GATE',focus_gate))
    path = Path(handle.name)
try:
    subprocess.run(['luau', str(path)], check=True, cwd=root)
finally:
    path.unlink()

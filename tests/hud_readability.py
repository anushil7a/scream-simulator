"""Actual HUD constructors/update slices versus published source; no native glyph-fit claim."""
from pathlib import Path
import argparse
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
PATH = 'src/StarterPlayer/StarterPlayerScripts/Client.client.luau'
BASE = '5622daa54424e639e7d3f671b2e453ff377b2cb6'
SETUP = r'''
local checks=0;local function check(v,m)assert(v,m);checks+=1 end
local function equal(a,b)
 if type(a)~='table' or type(b)~='table'then return a==b end
 for k,v in pairs(a)do if not equal(v,b[k])then return false end end
 for k in pairs(b)do if a[k]==nil then return false end end;return true
end
local function fixture()
 local f={nodes={}};local data={level=1,coins=0,xp=0,xpNext=103,health=100,maxHealth=100};local p={}
 local UDim={new=function(s,o)return {Scale=s,Offset=o}end}
 local UDim2={new=function(sx,ox,sy,oy)return {X={Scale=sx or 0,Offset=ox or 0},Y={Scale=sy or 0,Offset=oy or 0}}end}
 function UDim2.fromOffset(x,y)return UDim2.new(0,x,0,y)end;function UDim2.fromScale(x,y)return UDim2.new(x,0,y,0)end
 local Color3={new=function(r,g,b)return {R=r,G=g,B=b}end,fromRGB=function(r,g,b)return {R=r/255,G=g/255,B=b/255}end}
 local ColorSequence={new=function(a,b)return {a,b}end}
 local Enum={Font={GothamMedium=1,GothamBold=2},TextXAlignment={Left=1,Center=2,Right=3},ApplyStrokeMode={Border=1},ScreenInsets={TopbarSafeInsets=1}}
 local Instance={new=function(class)
  local fields={ClassName=class,Active=false,Selectable=false,Interactable=true};local node={writes={}}
  setmetatable(node,{__index=fields,__newindex=function(n,k,v)fields[k]=v;n.writes[k]=(n.writes[k] or 0)+1 end})
  table.insert(f.nodes,node);return node
 end}
 local Config={MaxLevel=100};local gui={AbsoluteSize={X=1000,Y=700},AbsolutePosition={X=0,Y=0}}
 local controlValues,positionWrites={},0
 local controls=setmetatable({},{__index=controlValues,__newindex=function(_,key,value)
  controlValues[key]=value;if key=="Position" then positionWrites+=1 end
 end})
 local function ownClient()end
 local function refreshQuestObjects()end
'''
TAIL = r'''
 function f.apply(nextData,width)
  data=nextData;gui.AbsoluteSize.X=width or 1000
STATE_UPDATE
 end
 function f.frame(width)
  local viewport={X=width or 1000}
FRAME_UPDATE
 end
 function f.place(width,touch,dev,height,visible,viewportHeight)
  local viewport={X=width,Y=viewportHeight or 700};local miniLayout={height=height};local gameplayVisible=visible;data.devAccess=dev
POSITION
STATUS_LAYOUT
VISIBILITY
 end
 function f.humanoid(h,present)if present==false then p.Character=nil else p.Character={FindFirstChildOfClass=function()return h end}end end
 function f.refresh()refreshHealth()end
 f.hud=hud;f.health=health;f.hf=hf;f.xp=xpText;f.xf=xf;f.stats=stats;f.coins=coins;f.incoming=academy.incomingHit
ACTIONS_LAYOUT
 return f
end
'''
CHECKS = r'''
local function compare(old,current)
 local level,coins=string.match(old.stats.Text,'^LEVEL (.-)    •    (.-) coins$')
 local wallet=coins=='1000000000' and '1,000,000,000' or coins
 check(level and current.stats.Text=='LEVEL '..level and current.coins.Text==wallet..' coins','Exact level/coin values changed')
 check(old.health.Text==current.health.Text and equal(old.hf.Size,current.hf.Size),'Health authority/fraction/rounding changed')
 check(old.xp.Text==current.xp.Text and equal(old.xf.Size,current.xf.Size),'XP arithmetic/warning precedence changed')
end
local old=baseline();local current=fixture()
do
 local example=fixture()
 example.apply({level=41,coins=6100,xp=12450,xpNext=18200,health=100,maxHealth=100},1000)
 check(example.coins.Text=='6,100 coins' and example.xp.Text=='12,450 / 18,200 XP','Large coin or XP digits were not grouped')
 check(example.xf.Size.X.Scale==12450/18200,'Formatted XP leaked into fill arithmetic')
end
for _,width in ipairs({320,819,820,1920})do
 for _,level in ipairs({1,9,10,79,80,99,100})do
  for _,coins in ipairs({0,7,1000000000})do
   for _,xp in ipairs({0,30,103})do
    local data={level=level,coins=coins,xp=xp,xpNext=level==100 and 0 or 103,health=100,maxHealth=100}
    old.apply(data,width);current.apply(data,width);compare(old,current)
   end
  end
 end
end
local data={level=99,coins=1000000000,xp=30,xpNext=103,health=100,maxHealth=100}
for _,flags in ipairs({{}, {savingDelayed=true}, {savingAvailable=false}, {testSession=true}, {recoveryWarning=true}, {recoveryWarning=true,savingDelayed=true}, {recoveryWarning=true,savingAvailable=false}, {recoveryWarning=true,testSession=true}})do
 for _,level in ipairs({99,100})do
  data={level=level,coins=1000000000,xp=30,xpNext=103,health=100,maxHealth=100};for k,v in pairs(flags)do data[k]=v end
  for _,width in ipairs({320,819,820,1920})do old.apply(data,width);current.apply(data,width);compare(old,current)end
 end
end
-- Initial fallback, live Humanoid precedence, health clamps and missing-character gaps.
for _,sample in ipairs({{12.2,135.1},{0,100},{200,100},{-5,100},{0,0}})do
 local a=baseline();local b=fixture();local d={level=1,coins=0,xp=0,xpNext=103,health=sample[1],maxHealth=sample[2]}
 a.apply(d,1000);b.apply(d,1000);compare(a,b)
end
data={level=100,coins=7,xp=0,xpNext=0,health=100,maxHealth=100}
local h={Health=12.2,MaxHealth=135.1};old.humanoid(h);current.humanoid(h)
for _,sample in ipairs({{12.2,135.1},{0,135.1},{200,135.1},{-5,135.1},{0,0},{135,135},{.01,240},{240,240}})do
 h.Health=sample[1];h.MaxHealth=sample[2];old.apply(data,1000);current.apply(data,1000);compare(old,current)
 local textWrites,sizeWrites=current.health.writes.Text,current.hf.writes.Size
 old.refresh();current.refresh();check(current.health.writes.Text==textWrites and current.hf.writes.Size==sizeWrites,'Unchanged health rewrote UI')
end
h.Health=0;old.refresh();current.refresh();old.humanoid(nil,false);current.humanoid(nil,false)
old.apply(data,320);current.apply(data,320);compare(old,current);check(current.health.Text=='0/240' and current.hf.Size.X.Scale==0,'Character gap resurrected dead health')
old.humanoid(nil,true);current.humanoid(nil,true);old.refresh();current.refresh();compare(old,current)
h={Health=90.5,MaxHealth=180};old.humanoid(h);current.humanoid(h);old.refresh();current.refresh();compare(old,current)
for _,width in ipairs({320,355,356,819,820,1920})do
 for _,touch in ipairs({false,true})do for _,dev in ipairs({false,true})do for _,visible in ipairs({false,true})do
  old.place(width,touch,dev,218,visible);current.place(width,touch,dev,218,visible)
  if touch and width>=310 and width<388 then
   local pos,size=current.hud.Position,current.hud.Size
   check(pos.X.Offset==14 and pos.Y.Offset==64 and size.Y.Offset==78 and size.X.Offset==math.min(242,width-100)
    and pos.X.Offset+size.X.Offset+8<=width-78 and current.hud.Visible==visible,'Phone rail collides with Daily or the objective')
  else
   check(equal(old.hud.Position,current.hud.Position) and old.hud.Visible==current.hud.Visible,'HUD placement/visibility changed')
  end
 end end end
 old.frame(width);current.frame(width);compare(old,current)
 local before=current.xp.writes.Text;current.frame(width);check(current.xp.writes.Text==before,'Unchanged frame XP rewrote UI')
end
local function rect(node)
 if node==current.hud then return {x=0,y=0,w=node.Size.X.Offset,h=node.Size.Y.Offset}end
 local parent=rect(node.Parent);local size,pos=node.Size,node.Position
 return {x=parent.x+pos.X.Scale*parent.w+pos.X.Offset,y=parent.y+pos.Y.Scale*parent.h+pos.Y.Offset,w=size.X.Scale*parent.w+size.X.Offset,h=size.Y.Scale*parent.h+size.Y.Offset}
end
check(equal(old.hud.Size,current.hud.Size) and current.hud.Size.X.Offset==242 and current.hud.Size.Y.Offset==94 and old.hud.BackgroundTransparency==current.hud.BackgroundTransparency,'HUD outer allocation changed')
check(#current.nodes<=#old.nodes+14,'HUD decoration allocation grew unexpectedly')
local marks,lossIndex,fillIndex=0
for i,node in ipairs(current.nodes)do
 if node.Parent==current.hf.Parent then
  if node.Name=='RecentLoss' then lossIndex=i end
  if node==current.hf then fillIndex=i end
  if node.Name=='Quarter' then
   marks+=1
   check(fillIndex and node.Position.X.Scale==marks/4 and node.Position.X.Offset==-node.Size.X.Offset/2 and node.Size.Y.Scale==1,'Quarter marks missing or misplaced')
  end
 end
end
check(marks==3,'Quarter marks missing or misplaced')
check(lossIndex and fillIndex and lossIndex<fillIndex,'Recent loss could mask current health')
for _,node in ipairs(current.nodes)do
 check(node.ClassName=='Frame' or node.ClassName=='TextLabel' or node.ClassName=='UICorner' or node.ClassName=='UIStroke' or node.ClassName=='UIGradient' or node.ClassName=='UITextSizeConstraint','HUD added input/asset/independent object')
 if node.ClassName=='Frame' or node.ClassName=='TextLabel'then
  check(not node.Active and not node.Selectable,'Passive HUD captures input')
  local r=rect(node);check(r.x>=0 and r.y>=0 and r.x+r.w<=242.001 and r.y+r.h<=94.001,'HUD descendant exceeds card bounds')
  if node.ClassName=='TextLabel'then check(node.TextSize>=12,'HUD label below12px')end
 end
end
local badge=current.stats.Parent;local level=rect(badge);local coin=rect(current.coins);local hp=rect(current.health);local track=rect(current.hf.Parent);local xp=rect(current.xp);local xpTrack=rect(current.xf.Parent)
check(badge.Name=='LevelBadge' and badge.Interactable==false and current.coins.Interactable==false,'New header is not passive')
check(level.w==82 and level.h==24 and coin.w==128 and coin.h==24 and coin.x-(level.x+level.w)>=8,'Level/currency header lane changed')
check(current.stats.TextXAlignment==2 and current.stats.TextColor3.R~=current.coins.TextColor3.R and current.coins.TextXAlignment==3 and not current.coins.TextWrapped,'Level/currency hierarchy changed')
check(hp.w>=80 and hp.x+hp.w+4<=rect(current.incoming).x and hp.h==18 and current.health.TextSize==14 and track.w==218 and track.h==8 and track.y>=hp.y+hp.h+1,'Health value/track lanes overlap or shrank')
check(xp.w==204 and xp.h==19 and current.xp.TextSize==12 and xp.y>=track.y+track.h+2 and xpTrack.y>=xp.y+xp.h+2,'XP warning lane shrank or overlaps health')
check(current.xp.TextScaled==true,'XP warning label does not scale to fit')
local xpConstraint
for _,node in ipairs(current.nodes)do
 if node.ClassName=='UITextSizeConstraint' and node.Parent==current.xp then xpConstraint=node end
end
check(xpConstraint and xpConstraint.MaxTextSize==12 and xpConstraint.MinTextSize==9,'XP warning text size constraint missing or misbounded')
check(equal(old.hf.BackgroundColor3,current.hf.BackgroundColor3) and equal(old.xf.BackgroundColor3,current.xf.BackgroundColor3),'Health/XP semantic colors changed')
current.place(567,true,false,0,true,242)
check(current.hud.Size.X.Offset==218 and current.hud.Size.Y.Offset==78,'Short touch card retained full footprint')
compare(old,current)
for _,node in ipairs(current.nodes) do
 if node.ClassName=='Frame' or node.ClassName=='TextLabel' then
  local r=rect(node)
  check(r.x>=0 and r.y>=0 and r.x+r.w<=218.001 and r.y+r.h<=78.001,'Compact descendant outside status card')
 end
end
level,coin,hp,track,xp,xpTrack=rect(badge),rect(current.coins),rect(current.health),rect(current.hf.Parent),rect(current.xp),rect(current.xf.Parent)
local incoming=rect(current.incoming)
check(current.incoming.TextSize==11,'Compact status card used the oversized dodge label')
check(coin.x>=level.x+level.w+6 and incoming.x>=hp.x+hp.w+4,'Compact header or HP overlaps another label')
check(track.y>hp.y+hp.h and xp.y>track.y+track.h and xpTrack.y>xp.y+xp.h,'Compact rows overlap')
for _,sample in ipairs({{567,true,300},{390,true,700},{567,false,242}}) do
 current.place(sample[1],sample[2],false,0,true,sample[3])
 check(current.hud.Size.X.Offset==242 and current.hud.Size.Y.Offset==94 and rect(current.coins).w==128 and current.incoming.TextSize==13,'Standard status card did not restore')
end
local function relative(node,parent)
 local pos,size=node.Position,node.Size
 return {x=parent.x+pos.X.Scale*parent.w+pos.X.Offset,y=parent.y+pos.Y.Scale*parent.h+pos.Y.Offset,w=size.X.Offset,h=size.Y.Offset}
end
local function overlaps(a,b)
 return a.x<b.x+b.w and b.x<a.x+a.w and a.y<b.y+b.h and b.y<a.y+a.h
end
do
 local tablet=fixture()
 local safe={x=0,y=58,w=959,h=541}
 local full={x=0,y=0,w=959,h=599}
 local inset={Min={X=100,Y=4},Max={X=859,Y=54},Width=759,Height=50}
 local host=tablet.pvpAimInset(inset,{X=full.x,Y=full.y},{X=full.w,Y=full.h})
 local before=relative(tablet.aimActions(safe.w,safe.h,true,false),safe)
 local projectedHead={x=467,y=286,w=25,h=21}
 check(overlaps(before,projectedHead),'Baseline tablet target must cover the sampled opponent-head region')
 local card=tablet.aimActions(safe.w,safe.h,true,true)
 local after=relative(card,full)
 check(card.Parent==host and not overlaps(after,projectedHead),'Tablet PvP targeting still covers the opponent')
 check(after.x>=inset.Min.X+4 and after.x+after.w<=inset.Max.X-4
  and after.y>=inset.Min.Y+4 and after.y+after.h<=inset.Max.Y-4,
  'Tablet PvP readout escaped the measured rail')
 check(after.w==310 and after.h==40 and card.TextSize==14 and not card.TextScaled,
  'Tablet PvP readout lost its two-line dimensions')
 local damage={x=full.w*.5-90,y=full.h*.5-82,w=180,h=26}
 check(not overlaps(after,damage),'Tablet PvP readout blocks confirmed damage')
 card=tablet.aimActions(safe.w,safe.h,true,false)
 local restored=relative(card,safe)
 check(card.Parent~=host and restored.x==before.x and restored.y==before.y,
  'Non-PvP target chip stayed in the tablet rail')
 tablet.pvpAimInset({Min={X=325,Y=4},Max={X=634,Y=54},Width=309,Height=50},{X=full.x,Y=full.y},{X=full.w,Y=full.h})
 card=tablet.aimActions(safe.w,safe.h,true,true)
 check(card.Parent~=host and card.Size.Y.Offset==40,'Undersized topbar stole the tablet target card')
 tablet.pvpAimInset(inset,{X=0,Y=10},{X=full.w,Y=full.h-10})
 card=tablet.aimActions(safe.w,safe.h,true,true)
 check(card.Parent~=host,'Out-of-screen topbar stole the tablet target card')
 tablet.pvpAimInset(inset,{X=full.x,Y=full.y},{X=full.w,Y=full.h})
 card=tablet.aimActions(safe.w,safe.h,true,true,true)
 check(card.Parent~=host,'Tablet PvP card displaced the top damage lane')
end
do
 local tablet=fixture()
 local canvas={x=0,y=0,w=1179,h=761}
 local controls,cast,dodge,sprint=tablet.actions(canvas.w,canvas.h,true)
 local function actionsAt(rect,expectedX,expectedY,clear,stock)
  local cluster=relative(controls,rect)
  check(cluster.x==expectedX and cluster.y==expectedY,'Tablet actions lost their authored row or safe Jump gap')
  for _,button in ipairs({cast,dodge,sprint}) do
   local item=relative(button,cluster)
   check(item.w>=44 and item.h==44 and (not clear or not overlaps(item,stock)),
    'Stock Jump overlaps a tablet action')
  end
 end
 local stock={x=1009,y=551,w=120,h=120}
 actionsAt(canvas,905,566,false,stock)
 local screen,frame,jump=tablet.addJump(stock)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,741,566,true,stock)
 local writes,finds=tablet.actionCounters()
 for _=1,120 do tablet.paintActions(canvas.w,canvas.h,true,true,false) end
 local afterWrites,afterFinds=tablet.actionCounters()
 check(afterWrites==writes and afterFinds==finds,'Unchanged control frames rewrote actions or searched for Jump')
 tablet.change(frame,'Visible',false)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,905,566,false,stock)
 tablet.change(frame,'Visible',true)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,741,566,true,stock)
 tablet.change(screen,'Enabled',false)
 tablet.paintActions(canvas.w,canvas.h,true,false,false)
 actionsAt(canvas,741,566,true,stock)
 tablet.change(screen,'Enabled',true)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,741,566,true,stock)
 tablet.setTouchControls(false)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,905,566,false,stock)
 tablet.setTouchControls(true)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,741,566,true,stock)
 local sibling=tablet.siblingFrame(screen)
 tablet.reparent(jump,sibling)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,905,566,false,stock)
 tablet.reparent(jump,frame)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,741,566,true,stock)
 tablet.reparent(frame,sibling)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,905,566,false,stock)
 tablet.reparent(frame,screen)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,741,566,true,stock)
 local playerGui=screen.Parent
 tablet.reparent(screen,nil)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,905,566,false,stock)
 tablet.reparent(screen,playerGui)
 tablet.paintActions(canvas.w,canvas.h,true,true,false)
 actionsAt(canvas,741,566,true,stock)
 local inset={x=25,y=44,w=1179,h=761}
 tablet.changeInset(inset.x,inset.y)
 tablet.paintActions(inset.w,inset.h,true,true,false)
 actionsAt(inset,741,610,true,stock)
 tablet.change(jump,'AbsolutePosition',{X=998,Y=595})
 local moved={x=998,y=595,w=120,h=120}
 tablet.paintActions(inset.w,inset.h,true,true,false)
 actionsAt(inset,730,610,true,moved)
 tablet.change(jump,'AbsoluteSize',{X=120,Y=0})
 tablet.paintActions(inset.w,inset.h,true,true,false)
 actionsAt(inset,930,610,false,moved)
 tablet.change(jump,'AbsoluteSize',{X=120,Y=120})
 tablet.paintActions(inset.w,inset.h,true,true,false)
 actionsAt(inset,730,610,true,moved)
 tablet.removeJump(jump)
 tablet.paintActions(inset.w,inset.h,true,true,false)
 actionsAt(inset,930,610,false,moved)
 tablet.addJump(moved)
 tablet.paintActions(inset.w,inset.h,true,true,false)
 actionsAt(inset,730,610,true,moved)
 tablet.actions(inset.w,inset.h,false)
 check(relative(controls,inset).x==930 and relative(controls,inset).y==703,'Desktop layout retained a touch Jump reservation')
 tablet.actions(inset.w,inset.h,true)
 actionsAt(inset,730,610,true,moved)
end
-- Native iPad (819 by 1179, 58 px top inset), neighboring widths, and
-- movement bounds that change while a device is rotating or respawning.
do
 local phone=fixture()
 local shortcut=phone.shortcut()
 local canvas={x=0,y=0,w=374,h=608}
 local group,cast,dodge,sprint=phone.actions(374,608,true)
 local jump={x=279,y=518,w=70,h=70}
 local _,frame=phone.addJump(jump)
 phone.addStick(frame,"DynamicThumbstickFrame",{x=-100,y=365,w=474,h=343})
 for _,preset in {"Auto","Beside","Above"} do
  phone.placement(preset)
  phone.paintActions(374,608,true,true,false)
  local dock=relative(group,canvas)
  check(dock.x>=136 and dock.w>=212 and shortcut.Visible,"Portrait phone lost input shortcut")
  check(dock.y+dock.h+8<=jump.y or dock.x+dock.w+8<=jump.x,"Phone preset hid Jump")
  check(cast.Size.X.Offset>=160 and dodge.Size.X.Offset>=84 and sprint.Size.X.Offset>=120,"Phone action labels lost space")
 end
 phone.flight(true)
 check(not shortcut.Visible,"Shortcut visible over flight controls")
 phone.actions(374,608,true)
 check(not shortcut.Visible,"Rotation reactivated mid-flight shortcut")
 phone.flight(false)
 check(shortcut.Visible,"No shortcut after landing")
end
for _,w in {818,819,820,821} do
 local tablet=fixture()
 local shortcut=tablet.shortcut()
 local canvas={x=0,y=58,w=w,h=1121}
 tablet.changeInset(0,58)
 local group,cast,dodge,sprint=tablet.actions(w,canvas.h,true)
 local stock={x=w-170,y=969,w=120,h=120}
 local _,frame,jump=tablet.addJump(stock)
 local function clearOf(native)
  local dock=relative(group,canvas)
  if shortcut.Visible then
   local gear=relative(shortcut,dock)
   local trigger=relative(cast,dock)
   check(gear.x+gear.w+8<=trigger.x and trigger.x+trigger.w==dock.x+dock.w,"Input shortcut covers Cast")
  end
  for _,button in {cast,dodge,sprint} do
   local r=relative(button,dock)
   check(r.x+r.w+8<=native.x or r.x>=native.x+native.w+8 or r.y+r.h+8<=native.y or r.y>=native.y+native.h+8,
    "Portrait controls intersect a native touch region")
   check(r.w>=44 and r.h>=44 and r.x>=0 and r.x+r.w<=w and r.y>=canvas.y and r.y+r.h<=1179,"Touch action clipped")
  end
  return dock
 end
 tablet.paintActions(w,canvas.h,true,true,false)
 local dock=clearOf(stock)
 check(dock.x+dock.w==stock.x-8,"Portrait lost beside placement")
 -- Roblox's dynamic listener extends 100 px beyond the left screen edge
 -- and all the way under Jump in portrait. It is not a solid thumb pad.
 local listener={x=-100,y=58+672.600037,w=w+100,h=548.400024}
 local full=tablet.addStick(frame,"DynamicThumbstickFrame",listener)
 tablet.paintActions(w,canvas.h,true,true,false)
 dock=clearOf(stock)
 check(dock.x>=math.ceil(w/2)+8 and dock.x+dock.w==stock.x-8,"Full-width dynamic listener displaced the Jump gap")
 tablet.removeJump(full)
 local pad={x=0,y=860,w=412,h=319}
 local stick=tablet.addStick(frame,"DynamicThumbstickFrame",pad)
 tablet.paintActions(w,canvas.h,true,true,false)
 clearOf(stock);clearOf(pad)
 tablet.placement("Above")
 tablet.paintActions(w,canvas.h,true,true,false)
 dock=clearOf(stock)
 check(dock.y+dock.h==stock.y-8,"Above Jump did not apply")
 tablet.placement("Beside")
 tablet.paintActions(w,canvas.h,true,true,false)
 dock=clearOf(stock);clearOf(pad)
 check(dock.x+dock.w==stock.x-8,"Beside Jump did not apply")
 tablet.change(stick,"AbsoluteSize",{X=560,Y=319})
 tablet.paintActions(w,canvas.h,true,true,false)
 dock=clearOf(stock);clearOf({x=0,y=860,w=560,h=319})
 check(dock.y+dock.h<=stock.y-8,"No-room fallback did not clear Jump")
 tablet.removeJump(stick)
 tablet.removeJump(jump)
 tablet.placement("Auto")
 tablet.actions(1179,761,true)
 tablet.addJump({x=1009,y=609,w=120,h=120})
 tablet.paintActions(1179,761,true,true,false)
 check(relative(group,{x=0,y=58,w=1179,h=761}).x==741,"Rotated landscape did not recover")
end
for _,sample in ipairs({{959,541,789,331,120,685,346,521},{1339,740,1169,530,120,1065,545,901},
 {750,381,655,291,70,476,186,435}}) do
 local w,h,jx,jy,jumpSize,baseX,baseY,shiftedX=table.unpack(sample)
 local canvas={x=0,y=0,w=w,h=h};local stock={x=jx,y=jy,w=jumpSize,h=jumpSize}
 local mobile=fixture()
 local group=mobile.actions(w,h,true)
 local before=relative(group,canvas)
 check(before.x==baseX and before.y==baseY,'Measured device baseline changed')
 mobile.addJump(stock)
 mobile.paintActions(w,h,true,true,false)
 local after=relative(group,canvas)
 check(after.x==shiftedX and after.y==(w==750 and h-108 or baseY) and not overlaps(after,stock),
  'Measured Android tablet or narrow phone Jump placement regressed')
end
for _,size in ipairs({{667,317},{749,330},{844,390},{899,449}}) do
 local w,h=table.unpack(size)
 local phone=fixture()
 local rect={x=0,y=0,w=w,h=h}
 local stock={x=w-95,y=h-90,w=70,h=70}
 local group,cast,dodge,sprint=phone.actions(w,h,true)
 local _,_,jump=phone.addJump(stock)
 phone.paintActions(w,h,true,true,false)
 local cluster=relative(group,rect)
 check(cluster.x>=w/2+12 and cluster.y==h-108 and cluster.x+cluster.w==stock.x-8,
  'Phone actions cover the arrival view or miss the Jump lane')
 for _,button in ipairs({cast,dodge,sprint}) do
  local item=relative(button,cluster)
  check(item.w>=44 and item.h==44 and item.x+item.w<=stock.x-8 and item.y+item.h<=h-12,
   'Phone target clipped or crossed Jump')
 end
 phone.preferred(true)
 phone.paintActions(w,h,true,true,false)
 check(relative(group,rect).y==h-195 and relative(group,rect).w==260,'Gamepad retained phone controls')
 phone.preferred(false)
 phone.paintActions(w,h,true,true,false)
 check(relative(group,rect).y==h-108,'Touch did not restore dock')
 phone.change(jump,'AbsolutePosition',{X=stock.x,Y=h+2})
 phone.paintActions(w,h,true,true,false)
 check(relative(group,rect).y==h-195,'Offscreen Jump retained phone actions')
 phone.change(jump,'AbsolutePosition',{X=stock.x,Y=h-50})
 phone.paintActions(w,h,true,true,false)
 check(relative(group,rect).y==h-195,'Partly offscreen Jump retained phone actions')
 phone.change(jump,'AbsolutePosition',{X=stock.x,Y=stock.y})
 phone.paintActions(w,h,true,true,false)
 phone.change(jump,'Visible',false)
 phone.paintActions(w,h,true,true,false)
 local back=relative(group,rect)
 check(back.w==260 and back.y==h-195,'Hidden Jump retained phone layout')
 phone.change(jump,'Visible',true)
 phone.change(jump,'AbsolutePosition',{X=math.floor(w/2),Y=stock.y})
 phone.paintActions(w,h,true,true,false)
 check(relative(group,rect).y==h-195,'Unexpected Jump location moved actions into movement')
end
do
 local phone=fixture()
 local rect={x=0,y=0,w=390,h=640}
 local group=phone.actions(rect.w,rect.h,true)
 local _,frame,jump=phone.addJump({x=280,y=464,w=90,h=90})
 local stick=phone.addStick(frame,"ThumbstickFrame",{x=12,y=346,w=159,h=230})
 phone.paintActions(rect.w,rect.h,true,true,false)
 local placed=relative(group,rect)
 check(placed.x>=179 and placed.y+placed.h<=456,"Small screen failed to stack over Jump")
 phone.change(jump,"Visible",false)
 phone.paintActions(rect.w,rect.h,true,true,false)
 check(relative(group,rect).x>=179,"Missing Jump disabled movement reservation")
 phone.change(stick,"Visible",false)
 phone.paintActions(rect.w,rect.h,true,true,false)
 check(relative(group,rect).w==260,"Invisible movement pad consumed action space")
end
for _,size in {{280,452},{317,510},{320,510},{344,690},{374,608},{390,780},{480,240},{560,290},
 {635,276},{666,316},{685,280},{748,360},{800,372},{819,1121},{1024,760},{1179,761},{1366,966}} do
 local w,h=table.unpack(size)
 local root={x=0,y=0,w=w,h=h}
 local stock=math.min(w,h)>500 and {x=w-170,y=h-210,w=120,h=120} or {x=w-95,y=h-90,w=70,h=70}
 local mobile=fixture()
 local shortcut=mobile.shortcut()
 local group,cast,dodge,sprint=mobile.actions(w,h,true)
 local _,frame=mobile.addJump(stock)
 local pad={x=0,y=h*.55,w=w*.5,h=h*.45}
 mobile.addStick(frame,"DynamicThumbstickFrame",pad)
 for _,preset in {"Auto","Beside","Above"} do
  mobile.placement(preset)
  mobile.paintActions(w,h,true,true,false)
  local dock=relative(group,root)
  check((shortcut.Visible or cast.Position.X.Offset==0) and cast.Size.X.Offset+cast.Position.X.Offset==dock.w,
   "Hidden shortcut left a stale gap")
  for _,obj in {cast,dodge,sprint} do
   local r=relative(obj,dock)
   check(r.x>=0 and r.y>=0 and r.x+r.w<=w and r.y+r.h<=h and r.w>=44 and r.h>=44,"Touch action out of bounds")
   for _,zone in {stock,pad} do
    check(r.x+r.w+8<=zone.x or r.x>=zone.x+zone.w+8 or r.y+r.h+8<=zone.y or r.y>=zone.y+zone.h+8,
     "Touch action competes with movement on "..w.."x"..h.." "..preset)
   end
  end
 end
end
do
 local phone=fixture()
 local rect={x=0,y=0,w=685,h=280}
 phone.addJump({x=590,y=190,w=70,h=70})
 for _,state in ipairs({true,false,true}) do
  phone.shortGuide(state)
  local group=phone.actions(685,280,true)
  local cluster=relative(group,rect)
  check(cluster.y==(state and 172 or 85),'Short phone actions cover tracker or portal')
 end
end
for _,sample in ipairs({{330,120,87,40,14},{300,90,71,30,12}}) do
 local h,jumpY,expectedTop,expectedHeight,textSize=table.unpack(sample)
 local canvas={x=0,y=0,w=959,h=h}
 local tablet=fixture()
 local group,cast=tablet.actions(canvas.w,h,true)
 local before=relative(tablet.aimActions(canvas.w,h,true),canvas)
 check(before.x==324.5 and before.y==h*.5-56,'Aim card moved without a measured action shift')
 local stock={x=789,y=jumpY,w=120,h=120}
 local _,_,jump=tablet.addJump(stock)
 tablet.paintActions(canvas.w,h,true,true,false)
 local cluster=relative(group,canvas)
 local castRect=relative(cast,cluster)
 local card=tablet.aimActions(canvas.w,h,true)
 local aim=relative(card,canvas)
 check(castRect.x==521 and castRect.y==h-195 and not overlaps(castRect,stock),'Short tablet Cast still overlaps Jump')
 check(aim.x==324.5 and aim.y==expectedTop and aim.h==expectedHeight and card.TextSize==textSize
  and not overlaps(aim,castRect) and aim.y>=69,'Shifted touch controls overlap the target readout')
 tablet.removeJump(jump)
 tablet.paintActions(canvas.w,h,true,true,false)
 local restored=relative(tablet.aimActions(canvas.w,h,true),canvas)
 check(restored.y==before.y and restored.h==40,'Target readout did not restore its normal geometry')
end
for _,size in ipairs({{320,305},{340,305},{354,353},{390,300},{390,305},{454,300},{454,305},{539,352},{540,352}}) do
 local width,height=table.unpack(size)
 local root={x=0,y=0,w=width,h=height}
 for _,tools in ipairs({false,true}) do
  current.place(width,true,tools,height>=315 and 44 or 0,true,height)
  local group,cast,dodge,sprint=current.actions(width,height,true)
  local cluster=relative(group,root)
  local card=relative(current.hud,root)
  local facing=cluster.y<card.y+card.h and cluster.y+cluster.h>card.y
  check(not facing or card.x+card.w+8<=cluster.x,'Compact landscape controls cover health and progression at '..width..'x'..height)
  for _,button in ipairs({cast,dodge,sprint}) do
   local item=relative(button,cluster)
   check(item.w>=44 and item.h==44 and item.x+item.w<=width,'Packed touch action lost its target')
  end
 end
end
for _,size in ipairs({{448,150},{455,204},{455,205},{455,218},{479,238},{448,239},{455,260},{480,150},{491,162},{492,150},{509,162},{509,204},{509,205},{509,220},{566,238},{566,239},{566,244},{620,259},{620,298},{666,374},{390,700}}) do
 local width,height=table.unpack(size)
 local root={x=0,y=0,w=width,h=height}
 local controls,cast,dodge,sprint,test,stacked,glyph,talk=current.actions(width,height,true)
 local cluster=relative(controls,root)
 local wrapped=cast.TextWrapped
 cast,dodge,sprint,test=relative(cast,cluster),relative(dodge,cluster),relative(sprint,cluster),relative(test,root)
 check(stacked==(height<239) and glyph.Visible==not stacked,'Short touch action mode or glyph did not restore')
 local typicalJump={x=width-95,y=height-90,w=70,h=70}
 local guideStart=160
 local guide={x=16,y=guideStart,w=290,h=50}
 if stacked then
  talk=relative(talk,root)
  check(talk.x>=0 and talk.y>=0 and talk.x+talk.w<=width and talk.y+talk.h<=height and talk.w>=44 and talk.h>=44 and not overlaps(talk,typicalJump) and not overlaps(talk,test),'Compact TALK has no safe target')
 end
 for _,item in ipairs({cast,dodge,sprint}) do
  check(item.x>=0 and item.y>=0 and item.x+item.w<=width and item.y+item.h<=height and item.h==44 and item.w>=44,'Touch action clipped or undersized')
  check(not overlaps(item,typicalJump),'Touch actions overlap the sampled Jump rectangle')
  check(not overlaps(item,test),'Test Tools overlaps a combat control')
  if width<480 and height<300 then
   check(not overlaps(item,{x=14,y=49,w=190,h=14}),'Narrow touch controls cover the PvP badge')
   check(not overlaps(item,{x=14,y=64,w=218,h=78}),'Narrow touch controls cover the status card')
   if not stacked then
    check(not overlaps(item,{x=164,y=2,w=78,h=46}),'Narrow Beams overlaps the notice or reward launcher')
   end
  end
  if stacked and height>=205 then
   check(not overlaps(item,guide),'Stack overlaps the training guide')
  end
  if stacked then check(not overlaps(item,talk),'Stack overlaps the compact TALK button') end
 end
 check(not overlaps(cast,dodge) and not overlaps(cast,sprint) and not overlaps(dodge,sprint),'Touch combat buttons overlap')
 check((wrapped==true)==(stacked and cluster.w<140),'Narrow Beams button lost text wrapping')
 check(cluster.w==(stacked and math.min(140,width-346) or height<300 and math.min(196,width-264) or 260),'Compact touch controls occupy the ordinary combat width')
end
for _,size in ipairs({{447,162},{510,149}}) do
 local controls,_,_,_,_,stacked=current.actions(size[1],size[2],true)
 check(not stacked and controls.Size.X.Offset==260,'Compact layout was forced below its supported dimensions')
end
for _,size in ipairs({{356,315,true},{384,315,true},{385,315,true},{386,315,false},{384,384,false},{384,314,false}}) do
 local width,height,compact=table.unpack(size)
 local _,_,_,_,test=current.actions(width,height,true)
 check(test.Text==(compact and 'TEST' or 'TEST TOOLS') and test.Size.X.Offset==(compact and 56 or 86),
  'Compact touch Test launcher disagrees with the Talk layout')
end
for _,size in ipairs({{667,375},{749,388},{844,390}}) do
 local _,_,_,_,test=current.actions(size[1],size[2],true,true)
 check(test.Text=='TEST' and test.Size.X.Offset==48 and test.Size.Y.Offset==44,'Hall launcher covers Rally Point')
end
for _,height in ipairs({150,156,161,167,168,180,211,219,220}) do
 local root={x=0,y=0,w=491,h=height}
 local group,beam,_,_,test=current.actions(491,height,false)
 local beamRect=relative(beam,relative(group,root))
 local testRect=relative(test,root)
 check(not overlaps(beamRect,testRect),'Compact desktop Test Tools overlaps Beams')
 if height>=168 and height<220 then
  check(test.Text=='TEST' and testRect.w==44 and testRect.x+testRect.w<=491-104-8 and testRect.y==14,
   'Compact desktop Test Tools lost its mini-map rail')
 elseif height==220 then
  check(test.Text=='TEST TOOLS' and testRect.y==66,'Desktop Test Tools did not restore under MAP')
 end
end
for _,size in ipairs({{480,150},{491,150},{529,180},{491,259},{530,150},{819,157}}) do
 local width,height=table.unpack(size)
 local root={x=0,y=0,w=width,h=height}
 current.place(width,false,false,0,true,height)
 local group,beam=current.actions(width,height,false)
 local card=relative(current.hud,root)
 local beamRect=relative(beam,relative(group,root))
 local wallet=rect(current.coins);wallet.x+=card.x;wallet.y+=card.y
 check(not overlaps(wallet,beamRect),'Compact desktop wallet overlaps Beams')
 check(card.y+card.h<=height,'Compact desktop status card falls below the safe area')
 check(card.x+card.w+8<=beamRect.x,'Compact desktop status card overlaps combat')
 local health,hit=rect(current.health),rect(current.incoming)
 check(health.x+health.w+4<=hit.x and hit.x+hit.w<=card.w and hit.w>=80,
  'Compact desktop defender cue is clipped or overlaps health')
 check(wallet.x+wallet.w<=card.x+card.w and current.coins.TextScaled==(card.w<218),
  'Compact desktop wallet lost its exact currency lane')
 for _,node in ipairs(current.nodes) do
  if node.ClassName=='Frame' or node.ClassName=='TextLabel' then
   local bounds=rect(node)
   check(bounds.x>=0 and bounds.y>=0 and bounds.x+bounds.w<=card.w and bounds.y+bounds.h<=card.h,
    'Compact desktop status descendant exceeds card bounds')
  end
 end
end
for _,width in ipairs({310,318,320,335,341,342})do
 for _,touch in ipairs({true,false})do
  current.place(width,touch,true,0,true,568)
  local card=relative(current.hud,{x=0,y=0,w=width,h=568})
  check(card.x+card.w+8<=width-78,'Daily button overlaps the status card')
 end
end
for _,size in ipairs({{530,158},{491,260},{820,150}}) do
 current.place(size[1],false,false,0,true,size[2])
 check(current.hud.Size.X.Offset==242 and current.hud.Size.Y.Offset==94 and not current.coins.TextScaled,
  'Normal desktop status card did not restore')
end
local coinConstraint
for _,node in ipairs(current.nodes) do
 if node.ClassName=='UITextSizeConstraint' and node.Parent==current.coins then coinConstraint=node end
end
check(coinConstraint and coinConstraint.MinTextSize==9 and coinConstraint.MaxTextSize==13,'Wallet glyph scaling is unbounded')
local desktop,_,dodge,sprint,_,stacked=current.actions(567,242,false)
check(not stacked and desktop.Position.X.Offset==-274 and desktop.Position.Y.Offset==-102 and dodge.Size.Y.Offset==32 and sprint.Size.X.Offset==144,'Desktop action geometry changed')
print('PASS',checks,'actual HUD/baseline/data/geometry/passive assertions; mocked replication/allocations, native fit separate')
'''


def pieces(source):
    hud = source[source.index('local hud=frame('):source.index('local zone=label(', source.index('local hud=frame('))]
    number = 'local function hudNumber(' if 'local function hudNumber(' in source else 'local function progressLabel('
    progress = source[source.index(number):source.index('local trackedQuestText=', source.index(number))]
    start = source.index(' refreshQuestObjects();stats.Text=')
    xp_update = source.index(' xpText.Text=progressLabel(', start)
    update = source[start:source.index('\n', xp_update)]
    position = next(line for line in source.splitlines() if line.strip().startswith('hud.Position='))
    visible = next(line for line in source.splitlines() if line.strip().startswith('hud.Visible='))
    start = source.index(' local progress=progressLabel(viewport.X<820)')
    frame = source[start:source.index(' -- Consume every observed input interruption', start)]
    return hud, progress, update, position, visible, frame


def fixture(source, name):
    hud, progress, update, position, visible, frame = pieces(source)
    helpers = source[source.index('local function frame(parent,'):source.index('local function button(parent,')]
    art = source[source.index('local academy={}'):source.index('-- Original, static menu glyphs.')]
    colors = next(line for line in source.splitlines() if line.startswith('local dark='))
    status_layout = ''
    layout_call = next((line for line in source.splitlines() if line.strip().startswith('academy.layoutStatusCard(')), None)
    if layout_call:
        short = next(line for line in source.splitlines() if 'local shortLandscape=' in line)
        compact_start = source.find(' local compactDesktop=not touch')
        sizing = source[compact_start:source.index(layout_call, compact_start)] if compact_start!=-1 else ''
        portrait = source[source.index("function academy.portraitRail("):source.index("function academy.trackerLayout(")]
        sizing = portrait + sizing
        status_layout = " if f.actions then f.actions(width,viewport.Y,touch) end\n" + short + '\n' + sizing + layout_call
    actions = ''
    if 'function academy.layoutActions(' in source:
        input_start = source.index(' academy.gamepad=UIS.PreferredInput',source.index('connectClient(UIS:GetPropertyChangedSignal("PreferredInput")'))
        input_change = source[input_start:source.index(' if Config.ResonanceLayout then academy.layoutTravelPrompts',input_start)]
        start = source.index('function academy.layoutActions(')
        layout = source[start:source.index('\nlocal nextResidentUi', start)]
        begin = source.index('  function academy.resizeCast(')
        guard = source[source.index('  function academy.holdAvailable('):source.index('  function academy.holdRestriction(')]
        shortcut = guard + source[begin:source.index('  academy.inputShortcut=shortcut', begin)]
        begin = source.index('  academy.touchFlight=touchFlight')
        flight = source[begin:source.index('  flightUp=false;flightDown=false', begin)]
        aim_start=source.index('function academy.shortAimInset(')
        aim_layout=source[aim_start:source.index('function academy.updateAimedBossPlate(',aim_start)]
        launcher = portrait + source[source.index(' local splitTalkLane='):source.index('\n hud.Position=', source.index(' local splitTalkLane='))]
        talk_size = next(line for line in source.splitlines() if line.startswith(' talkButton.Size='))
        talk_start = source.index(' if academy.stackedTouchActions then')
        talk_layout = source[talk_start:source.index('\n for _,passive',talk_start)]
        actions = '''
 local mark={}
 local castButton={Position=UDim2.fromOffset(0,0),FindFirstChild=function()return mark end}
 local dodgeButton,sprintButton,testButton,sustainedControl={},{},{},{}
 local miniMapButton,miniMapHolder,miniMapAvailable={},{},false
 local talkButton,noticeView,noticeLayout={}, {visible=false}, {}
 academy.presentTalk=function()end
 local NoticeLayout=require('../src/StarterPlayer/StarterPlayerScripts/NoticeLayout')
 local function signal()
  local handlers={}
  return {Connect=function(_,callback)
   local entry={callback=callback,live=true}
   table.insert(handlers,entry)
   return {Disconnect=function()entry.live=false end}
  end,Fire=function(_,...)
   for _,entry in ipairs(table.clone(handlers)) do if entry.live then entry.callback(...) end end
  end}
 end
 local finds=0
 local function mockNode(name,class,fields)
  local node=fields or {}
  node.Name=name;node.Children={};node.Signals={}
  node.ChildAdded=signal();node.ChildRemoved=signal()
  function node:IsA(kind)return class==kind or kind=='GuiObject' and (class=='Frame' or class=='GuiButton') end
  function node:FindFirstChild(child)finds+=1;return self.Children[child]end
  function node:GetPropertyChangedSignal(property)
   self.Signals[property]=self.Signals[property] or signal()
   return self.Signals[property]
  end
  return node
 end
 local playerGui=mockNode('PlayerGui','PlayerGui',{DescendantAdded=signal(),DescendantRemoving=signal()})
 local insetArea
 local GuiService=mockNode('GuiService','GuiService',{TouchControlsEnabled=true,GetInsetArea=function()return insetArea end})
 local aimInfo={Parent=gui}
 local aimGui={AbsolutePosition={X=0,Y=0}}
 gui=mockNode('ScreamUI','ScreenGui',gui)
 local function connectClient(event,callback)return event:Connect(callback)end
 local function ownClient(callback)f.cleanupJump=callback end
 function f.change(node,property,value)
  node[property]=value;node:GetPropertyChangedSignal(property):Fire()
 end
 function f.changeInset(x,y)f.change(gui,'AbsolutePosition',{X=x,Y=y})end
 function f.setTouchControls(available)f.change(GuiService,'TouchControlsEnabled',available)end
 function f.reparent(node,parent)
  local previous=node.Parent
  if previous then previous.Children[node.Name]=nil end
  node.Parent=parent
  if parent then parent.Children[node.Name]=node end
  if previous then previous.ChildRemoved:Fire(node) end
  if parent then parent.ChildAdded:Fire(node) end
 end
 function f.siblingFrame(screen)
  local sibling=mockNode('OtherTouchFrame','Frame',{Visible=true})
  f.reparent(sibling,screen)
  return sibling
 end
 function f.addJump(r)
  local function add(parent,node)
   f.reparent(node,parent);playerGui.DescendantAdded:Fire(node);return node
  end
  local screen=playerGui.Children.TouchGui or add(playerGui,mockNode('TouchGui','ScreenGui',{Enabled=true}))
  local frame=screen.Children.TouchControlFrame or add(screen,mockNode('TouchControlFrame','Frame',{Visible=true}))
  local jump=add(frame,mockNode('JumpButton','GuiButton',{Visible=true,AbsolutePosition={X=r.x,Y=r.y},AbsoluteSize={X=r.w,Y=r.h}}))
  return screen,frame,jump
 end
 function f.removeJump(node)
  playerGui.DescendantRemoving:Fire(node);f.reparent(node,nil)
 end
 function f.placement(mode)academy.touchPlacement=mode end
 function f.flight(touchFlight)
''' + flight + '''
 end
 function f.shortcut()
  local shortcut={Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(44,44)}
''' + shortcut + '''
  return shortcut
 end
 function f.addStick(frame,name,r)
  local pad=mockNode(name,'Frame',{Visible=true,AbsolutePosition={X=r.x,Y=r.y},AbsoluteSize={X=r.w,Y=r.h}})
  f.reparent(pad,frame)
  return pad
 end
 function f.preferred(gamepad)
  local UIS={PreferredInput=gamepad}
  local Enum={PreferredInput={Gamepad=true}}
''' + input_change + '''
 end
 function f.shortGuide(active)academy.shortObjective=active end
 function f.actionCounters()return positionWrites,finds end
''' + layout + '\n' + aim_layout + '''
 function f.aimActions(width,height,touch,pvpCard,topDamageLane)
  academy.layoutAimCard({X=width,Y=height},touch,topDamageLane or false,false,false,pvpCard)
  return aimInfo
 end
 function f.pvpAimInset(area,origin,size)
  insetArea=area
  aimGui.AbsolutePosition=origin
  aimGui.AbsoluteSize=size
  return aimGui
 end
 function f.paintActions(width,height,touch,visible,changed)
  if academy.placeActions then academy.placeActions({X=width,Y=height},touch,visible,changed) end
 end
 function f.actions(width,height,touch,hall)
  academy.hideMap=hall;academy.noMiniMapLayout={available=false,width=0,height=0}
  local viewport={X=width,Y=height}
  local stackedActions=academy.layoutActions(viewport,touch,height<300 and width>height)
  f.paintActions(width,height,touch,true,true)
  local CityMap={MiniLayout=function()return {available=height>=(touch and 315 or 168),width=90,height=44}end}
''' + '\n do\n' + launcher + '\n' + talk_size + '\n end\n' + talk_layout + '''
  return controls,castButton,dodgeButton,sprintButton,testButton,stackedActions,mark,talkButton
 end
'''
    return SETUP.replace('local function fixture()', 'local function ' + name + '()') + colors + '\n' + helpers + art + hud + progress + TAIL.replace('STATE_UPDATE', update).replace('FRAME_UPDATE', frame).replace('POSITION', position).replace('STATUS_LAYOUT',status_layout).replace('VISIBILITY', visible).replace('ACTIONS_LAYOUT', actions)


def run(source, baseline, expected=None):
    first = fixture(baseline, 'baseline')
    first = first.replace('f.coins=coins', 'f.coins=nil')
    second = fixture(source, 'fixture')
    second = second[second.index('local function fixture()'):]
    with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', suffix='.luau', prefix='tmp_hud_read_', dir=ROOT / 'tests', delete=False) as f:
        path = Path(f.name)
        f.write(first + second + CHECKS)
    try:
        result = subprocess.run(['luau', str(path)], cwd=ROOT, capture_output=True, text=True, encoding='utf-8', timeout=30)
    finally:
        path.unlink()
    output = result.stdout + result.stderr
    if expected:
        assert result.returncode and expected in output, output
        print('PASS control:', expected)
    else:
        assert result.returncode == 0, output
        print(output.strip())


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--negative-controls', action='store_true')
    args = parser.parse_args()
    source = (ROOT / PATH).read_text(encoding='utf-8-sig')
    baseline = subprocess.check_output(['git', 'show', BASE + ':' + PATH], cwd=ROOT, text=True, encoding='utf-8')
    run(source, baseline)
    if args.negative_controls:
        cases = [
            ('humanoid and humanoid.Health or data.health or maximum', 'data.health or maximum', 'Health authority/fraction/rounding changed'),
            ('if not humanoid and displayedHealth~=nil then healthSource=nil;academy.lowHealth=false;return end', 'if false then return end', 'Health authority/fraction/rounding changed'),
            ('math.ceil(current),math.ceil(maximum)', 'math.floor(current),math.floor(maximum)', 'Health authority/fraction/rounding changed'),
            ('current==displayedHealth and maximum==displayedMaximum', 'false', 'Unchanged health rewrote UI'),
            ('tick.Position=UDim2.new(i/4,-1,0,0)', 'tick.Position=UDim2.new(i/5,-1,0,0)', 'Quarter marks missing or misplaced'),
            ('frame(track,"RecentLoss"', 'frame(hud,"RecentLoss"', 'Recent loss could mask current health'),
            ('if viewport.X>=310 and viewport.X<342 then','if false then','Daily button overlaps the status card'),
            ('health.Size=UDim2.fromOffset(warningX-30,18)', 'health.Size=UDim2.fromOffset(204,18)', 'Health value/track lanes overlap or shrank'),
            ('coins.Text=hudNumber(data.coins).." coins"', 'coins.Text=data.coins.." coins"', 'Large coin or XP digits were not grouped'),
            ('hudNumber(data.xpNext)', 'tostring(data.xpNext)', 'Large coin or XP digits were not grouped'),
            ('data.level>=Config.MaxLevel and 1 or data.xp/data.xpNext', 'data.xp/data.xpNext', 'XP arithmetic/warning precedence changed'),
            ('if data.recoveryWarning and not data.testSession then', 'if false then', 'XP arithmetic/warning precedence changed'),
            ('levelBadge.Interactable=false', 'levelBadge.Interactable=true', 'New header is not passive'),
            ('compact and 46 or 51', 'compact and 46 or 45', 'Health value/track lanes overlap or shrank'),
            ('compact and 15 or 19', 'compact and 15 or 14', 'XP warning lane shrank or overlaps health'),
            ('compact and width-98 or 128', 'compact and width-98 or 150', 'HUD descendant exceeds card bounds'),
            ('xpText.TextScaled=true', 'xpText.TextScaled=false', 'XP warning label does not scale to fit'),
            ('xpScale.MaxTextSize=12;xpScale.MinTextSize=9', 'xpScale.MaxTextSize=10;xpScale.MinTextSize=9', 'XP warning text size constraint missing or misbounded'),
            ('xpScale.Parent=xpText', 'xpScale.Parent=hud', 'XP warning text size constraint missing or misbounded'),
            ('academy.layoutStatusCard(touch and shortLandscape,touchStatusWidth', 'academy.layoutStatusCard(false,touchStatusWidth', 'Short touch card retained full footprint'),
            ('academy.incomingHit.TextSize=compact and 11 or 13', 'academy.incomingHit.TextSize=narrow and 11 or 13', 'Compact status card used the oversized dodge label'),
            ('stacked and UDim2.new(1,-width-106,0,6)', 'stacked and UDim2.new(1,-width-106,1,-195)', 'Touch action clipped or undersized'),
            (' and viewport.X>=448 and viewport.Y>=150', '', 'Compact layout was forced below its supported dimensions'),
            ('math.min(140,viewport.X-346)', '140', 'Narrow touch controls cover the PvP badge'),
            ('math.min(196,viewport.X-264)', '196', 'Narrow Beams overlaps the notice or reward launcher'),
            ('castButton.TextWrapped=narrow or stacked and width<140', 'castButton.TextWrapped=false', 'Narrow Beams button lost text wrapping'),
            ('stacked and UDim2.new(1,-width-106,0,6)', 'stacked and UDim2.new(1,-width-106,0,math.max(0,viewport.Y-156))', 'Stack overlaps the training guide'),
            ('or UDim2.new(1,-98,0,50)', 'or UDim2.new(1,-246,0,50)', 'Stack overlaps the compact TALK button'),
            ('UDim2.new(1,-102,0,0)', 'UDim2.new(1,-102,0,60)', 'Compact TALK has no safe target'),
            ('talkButton.Position=viewport.Y<205 and', 'talkButton.Position=splitTalkLane and', 'Compact TALK has no safe target'),
            ('academy.stackedTouchActions and (viewport.Y<205 and 44 or 84) or noticeLayout.baseTalkWidth or 120', 'academy.stackedTouchActions and (viewport.Y<205 and 40 or 84) or noticeLayout.baseTalkWidth or 120', 'Compact TALK has no safe target'),
            ('then compactTestWidth=48 end', 'then compactTestWidth=112 end', 'Hall launcher covers Rally Point'),
            ('touch and NoticeLayout.CompactTouchTestWidth(viewport.X,viewport.Y,miniLayout)', 'false', 'Compact touch Test launcher disagrees with the Talk layout'),
            ('academy.packedTouchActions and math.min(218,academy.touchActionRail-14)', 'false', 'Compact landscape controls cover health and progression'),
            ('compactDesktop and math.min(218,viewport.X-296) or nil', 'nil', 'Compact desktop wallet overlaps Beams'),
            ('coins.TextScaled=narrow', 'coins.TextScaled=false', 'Compact desktop wallet lost its exact currency lane'),
            ('compact and math.min(112,width-92) or 114', 'compact and 112 or 114', 'Compact desktop defender cue is clipped or overlaps health'),
            ('else testTop=math.clamp(viewport.Y-148,0,14) end', 'else testTop=14 end', 'Compact desktop Test Tools overlaps Beams'),
            ('local toolsBesideMap=not touch and NoticeLayout.DesktopTestBesideMap(viewport.X,viewport.Y,miniLayout)', 'local toolsBesideMap=false', 'Compact desktop Test Tools overlaps Beams'),
            ('stackedActions and 84 or viewport.X<432', 'stackedActions and 112 or viewport.X<432', 'Test Tools overlaps a combat control'),
            ('and top+jump.h<=viewport.Y+1', '', 'Partly offscreen Jump retained phone actions'),
            ('and bottomFree and viewport.Y<450', 'and viewport.Y<450', 'Short phone actions cover tracker or portal'),
            (' academy.stockJumpDirty=true\n if Config.ResonanceLayout', ' if Config.ResonanceLayout', 'Gamepad retained phone controls'),
            ('and dockX>=viewport.X*.5+12 then', 'and true then', 'Unexpected Jump location moved actions into movement'),
            ('local dockX=math.floor(left-phoneWidth-8)', 'local dockX=math.floor(left-phoneWidth)', 'Measured Android tablet or narrow phone Jump placement regressed'),
            ('and y+height>top-8 and y<top+jump.h+8', 'and false', 'Tablet actions lost their authored row or safe Jump gap'),
            ('local clash=x+width>left-8', 'local clash=viewport.X>=820 and x+width>left-8', 'Portrait controls intersect a native touch region'),
            ('if dynamic then table.insert(regions,dynamic) end', 'if dynamic and viewport.X<800 then table.insert(regions,dynamic) end', 'Full-width dynamic listener displaced the Jump gap'),
            ('dynamic.w=math.min(right,viewport.X*.5,math.max(128,viewport.X-phoneWidth-14-8))', 'dynamic.w=viewport.X*.5', 'Portrait phone lost input shortcut'),
            ('shortcut.Visible=inset>0 and not academy.touchFlight','shortcut.Visible=inset>0','Shortcut visible over flight controls'),
            ('or academy.usedPlacement~=academy.touchPlacement', '', 'Above Jump did not apply'),
            ('castButton.Position=UDim2.fromOffset(inset,0)', 'castButton.Position=UDim2.fromOffset(0,0)', 'Input shortcut covers Cast'),
            ('parent.ChildRemoved:Connect(changed)', 'parent.ChildAdded:Connect(changed)', 'Tablet actions lost their authored row or safe Jump gap'),
            ('local tabletPvp=pvpCard and viewport.X>=900','local tabletPvp=false','Tablet PvP targeting still covers the opponent'),
            ('(viewport.X<900 or tabletPvp)','(viewport.X<900 or viewport.X>=900)','Baseline tablet target must cover'),
            ('local actions=touch and academy.shiftedActions', 'local actions=nil', 'Shifted touch controls overlap the target readout'),
        ]
        for old, new, expected in cases:
            assert source.count(old) == 1, old
            run(source.replace(old, new), baseline, expected)


if __name__ == '__main__':
    main()

"""Real QuickSlots and GearCatalog with simulated UI and server boundary."""
from pathlib import Path
import subprocess
import tempfile

root=Path(__file__).resolve().parents[1]
scripts=root/'src/StarterPlayer/StarterPlayerScripts'
code=(scripts/'QuickSlots.luau').read_text()
setup=r'''
local Gear=require("../src/ReplicatedStorage/Shared/GearCatalog")
local Enum={KeyCode={One=1,Two=2,Three=3,DPadLeft=4},Font={GothamBold=1},TextXAlignment={Center=1}}
local Color3={fromRGB=function(r,g,b)return vector.create(r,g,b)end}
local UDim2={new=function(...)return {...}end,fromOffset=function(x,y)return {x=x,y=y}end}
local Slots=(function()
'''
checks=r'''
end)()
local checks=0
local function check(ok,what)assert(ok,what);checks+=1 end
local function v(x,y)return vector.create(x,y,0)end
local sent={}
local action={FireServer=function(self,key,data)table.insert(sent,{key,data})end}
local user={riding=false,GetAttribute=function(self,k)if k=="EchoBoardRiding" then return self.riding end end}
local widgets={}
local gui={AbsoluteSize=v(1280,720),AbsolutePosition=v(0,0),GetChildren=function()return {}end}
local aim={AbsoluteSize=v(1280,778),AbsolutePosition=v(0,-58)}
local function button(p,name,text,size,pos,cb,color)
 local b={Position=pos,Size=size,Text=text,BackgroundColor3=color,click=cb}
 function b:Destroy()self.destroyed=true end
 widgets[name]=b;return b
end
local function label(p,text)return {Text=text}end
local pad={}
local allowed=true
local function view(hall)
 return Slots.new(gui,aim,user,Gear,hall,pad,action,function()return allowed end,button,label,function()end,"gold")
end
local bar=view(false)
local data={level=1,coins=12000}
bar:Sync(data);bar:Step(true,false,false,1)
check(not bar:Input(1) and #sent==0 and not widgets.QuickSlot1.Visible,"Empty inventory showed a button")
data.echoBoardPass=true;bar:Sync(data);bar:Step(true,false,false,2)
check(widgets.QuickSlot1.Visible and bar.ids[1]=="EchoBoard" and bar.buttons[1].caption.Text=="RIDE","Missing board after ownership refresh")
widgets.QuickSlot1.click()
check(#sent==1 and sent[1][1]=="EchoBoard" and not sent[1][2] and not user.riding,"Board shortcut skipped server")
user.riding=true;bar:Step(true,false,true,3)
check(bar.buttons[1].caption.Text=="STOW","Board mount is not authoritative")
check(bar:Input(Enum.KeyCode.DPadLeft) and pad.SelectedObject==widgets.QuickSlot1,"Missing pad entry")
widgets.QuickSlot1.click()
check(not pad.SelectedObject and #sent==2,"Slot kept controller focus")
bar:Input(Enum.KeyCode.DPadLeft)
bar:Step(false,false,true,4)
check(not pad.SelectedObject and not widgets.QuickSlot1.Visible,"Panel retained focus")
allowed=false;check(not bar:Input(1) and #sent==2,"Blocked input still dispatched");allowed=true
user.riding=false;data.echoBoardPass=false;bar:Sync(data)
widgets.QuickSlot1.click();check(#sent==2,"Revoked board still callable")
data.gearOwned={MosaicMic=true};bar:Sync(data)
check(not bar:Use(1,false) and #sent==2,"Locked item accessible")
data.level=15;data.amplifierOwned=true;data.megaphoneOwned=true;data.gearEquipped="MicroSpeaker"
data.echoBoardPass=true
bar:Sync(data);bar:Step(true,false,false,5)
check(bar.ids[1]=="EchoBoard" and bar.ids[2]=="MicroSpeaker" and bar.ids[3]=="MosaicMic","Missing default gear")
check(bar:Input(2) and sent[3][1]=="Gear" and sent[3][2].intent=="unequip","Equipped gear not removable")
check(bar:Input(3) and sent[4][2].id=="MosaicMic" and sent[4][2].intent=="equip","Gear action did not equip")
bar:Draw(function(height)check(height>=208,"Assignment card clipped")return {}end,button,label)
widgets.PickSlot1.click()
check(bar.ids[1]=="Megaphone" and #sent==4,"Reassigning requested action")
widgets.PickSlot1.click()
check(bar.ids[1]=="MicroSpeaker" and bar.ids[2]=="Megaphone","Swap collided")
widgets.UseSlot2.click()
check(#sent==5 and sent[5][2].id=="Megaphone" and sent[5][2].intent=="equip","Assigned item wrong")
for _,entry in sent do
 if entry[1]=="Gear" then
  check(entry[2].intent~="buy" and Gear.Owned(data,entry[2].id),"Inventory attempted purchase")
  local before=data.coins
  check(Gear.Act(data,entry[2].id,entry[2].intent) and data.coins==before,"Shortcut spent coins")
 end
end
data.amplifierOwned=false
check(not bar:Use(1,false) and #sent==5,"Ownership not rechecked at click")
bar:Sync(data)
check(bar.ids[1]~="MicroSpeaker","Retained revoked gear")
for i=1,60 do
 bar:Cycle((i%3)+1)
 for a=1,3 do
  for b=a+1,3 do check(not bar.ids[a] or bar.ids[a]~=bar.ids[b],"Duplicate slot") end
 end
end
bar:Destroy()
check(widgets.QuickSlot1.destroyed and widgets.QuickSlot2.destroyed and widgets.QuickSlot3.destroyed,"Leaked controls")
local hall=view(true);hall:Sync(data)
check(not table.find(hall.choices,"EchoBoard") and #hall.choices==2,"Board in Hall or missing gear")
hall:Destroy()
local function test(w,h,boxes,count,required)
 local x,y,cell,n=Slots.Layout(w,h,true,boxes,count)
 if required then check(x~=nil,"No usable slot at "..w.."x"..h) end
 if not x then return end
 local width=(cell+6)*n-6
 check(x>=0 and y>=0 and x+width<=w and y+48<=h and cell>=44 and n<=count,"Out of bounds")
 for _,r in boxes do
  check(x>=r.x+r.w+4 or x+width+4<=r.x or y>=r.y+r.h+4 or y+52<=r.y,"Overlapped blocker")
 end
end
-- Captured 317x510 safe area (317x568 camera), e7fd2c096a4d.
local phone={{x=14,y=2,w=250,h=40},{x=14,y=49,w=177,h=14},{x=14,y=118,w=217,h=78},{x=16,y=226,w=290,h=50},
 {x=43,y=315,w=260,h=96},{x=213,y=14,w=90,h=44},{x=217,y=66,w=86,h=44},{x=239,y=120,w=64,h=52}}
local children={}
for _,r in phone do
 table.insert(children,{Visible=true,IsA=function(_,kind)return kind=="GuiObject" end,
  AbsolutePosition=v(r.x,r.y),AbsoluteSize=v(r.w,r.h)})
end
gui.AbsoluteSize=v(317,510);gui.GetChildren=function()return children end
aim.AbsolutePosition=v(0,-120);aim.AbsoluteSize=v(317,664)
local tiny=view(false)
tiny:Sync({level=1,echoBoardPass=true})
tiny:Step(true,true,false,10)
local ride=widgets.QuickSlot1
check(ride.Visible and ride.Position.x==133 and ride.Position.y==448 and ride.Size.x==50 and ride.Size.y==48,
 "Phone board inaccessible between stock controls")
check(tiny.buttons[1].title.Text=="BOARD" and tiny.buttons[1].caption.Text=="RIDE","Narrow button lost name or action")
ride.click();check(sent[#sent][1]=="EchoBoard","Phone ride button did not dispatch")
tiny:Sync(data);tiny:Step(true,true,false,11)
check(ride.Visible and tiny.ids[1]=="EchoBoard","Owned gear displaced phone board")
-- A new native reservation must invalidate the layout even inside the
-- normal throttle interval, before an item can compete with Jump.
local x,y=ride.Position.x,ride.Position.y
tiny:Step(true,true,false,11.01,{{x=x,y=y,w=ride.Size.x,h=48}})
check(not ride.Visible or ride.Position.x~=x or ride.Position.y~=y,"Stale slot over native Jump")
tiny:Step(true,true,false,11.02,{})
check(ride.Visible and ride.Position.x==x and ride.Position.y==y,"Shortcuts did not recover after rotation")
tiny:Destroy()
table.insert(phone,{x=0,y=330,w=126.8,h=180})
table.insert(phone,{x=189,y=336,w=128,h=174})
table.insert(phone,{x=124.5,y=184,w=68,h=56})
for count=1,3 do
 test(317,510,phone,count,true)
 test(398,775,phone,count,true)
 test(1280,720,{{x=490,y=610,w=300,h=96}},count,true)
 test(1194,834,{{x=748,y=616,w=267,h=96}},count,true)
 test(705,338,{{x=0,y=190,w=282,h=148},{x=413,y=230,w=179,h=100},{x=590,y=230,w=115,h=108}},count,true)
 check(not Slots.Layout(320,256,true,{{x=0,y=0,w=320,h=256}},count),"Control escaped full panel")
end
for w=300,1200,20 do for h=220,780,20 do
 test(w,h,{{x=0,y=h-180,w=w*.4,h=180},{x=w-128,y=h-174,w=128,h=174},
 {x=w*.5-34,y=h*.5-28,w=68,h=56},{x=14,y=2,w=242,h=94}},3,false)
end end
print("PASS",checks,"slot layout, assignment and server boundary checks (simulated input)")
'''

def run(module,expected=None):
    with tempfile.NamedTemporaryFile('w',encoding='utf-8',dir=root/'tests',suffix='.luau',delete=False) as tmp:
        tmp.write(setup+module+checks)
    try:
        p=subprocess.run(['luau',tmp.name],capture_output=True,text=True)
        if expected is None:
            assert p.returncode==0,p.stderr
            print(p.stdout.strip())
        else:
            assert p.returncode!=0 and expected in p.stderr,p.stderr
            print("PASS negative control",expected)
    finally:
        Path(tmp.name).unlink()
run(code)
for original,changed,reason in [
    ('local phoneWidths={88,66,50}','local phoneWidths={88,66}','Phone board inaccessible'),
    ('not self.hall and self.data.echoBoardPass','self.data.echoBoardPass','Board in Hall'),
    ('if not id or not available(self,id) or not self.allowed','if not id or not self.allowed','Ownership not rechecked'),
    ('self.equipped==id and "unequip" or "equip"','self.equipped==id and "unequip" or "buy"','Gear action did not equip'),
    ('self.ids[i]=id end','self.ids[i]=nextId end','Swap collided'),
    ('if not show or #self.choices==0','if #self.choices==0','Panel retained focus'),
    (' and self.nativeRegions==nativeRegions','', 'Stale slot over native Jump'),
    ('and y+52>r.y','and h<=510 and y+52>r.y','Overlapped blocker')]:
    assert original in code,original
    run(code.replace(original,changed),reason)

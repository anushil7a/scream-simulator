"""Exercise the separate Daily HUD and streak panel with deterministic GUI doubles."""
import subprocess
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
client = root / "src/StarterPlayer/StarterPlayerScripts"
source = (client / "Client.client.luau").read_text(encoding="utf-8")
tabs = source.split("academy.menuTabs={",1)[1].split("}",1)[0]
assert '"Rewards"' not in tabs and 'toggleTab("Rewards",true)' in source
assert 'Enum.KeyCode.DPadUp' in source and 'academy.DailyRewards.Position(' in source
# Execute the actual layout gate with a capped width unchanged at 720 across
# the switch. Desktop and landscape phones can have identical panel widths.
layout_gate = source.split(' if width~=lastLayoutWidth',1)[1].split(' then\n',1)[0]
assert 'if academy.dailyRenderedSize~=gui.AbsoluteSize then scroll=Vector2.zero end' in source
fixture = """
local rules=(function()
""" + (root/"src/ReplicatedStorage/Shared/DailySignalAmount.luau").read_text() + """
end)()
local Color3={fromRGB=function(r,g,b)return {r,g,b}end}
local Enum={TextXAlignment={Center=0},Font={GothamBold=1}}
local function xy(x,y)return {X=x,Y=y}end
local Vector2={new=xy}
local UDim2={new=function(a,b,c,d)return xy({Scale=a,Offset=b},{Scale=c,Offset=d})end}
function UDim2.fromOffset(x,y)return UDim2.new(0,x,0,y)end
local UDim={new=xy}
local Instance={new=function(class)return {}end}
local view=(function()
""" + (client/"DailyRewards.luau").read_text(encoding="utf-8") + """
end)()
local width,lastLayoutWidth,selected=720,720,"Rewards"
local content={Size=UDim2.new(1,-28,1,-55)}
local previousContentOffset=-28
local sidebarChanged=false
assert(width~=lastLayoutWidth""" + layout_gate + ""","Height-only resize kept desktop rewards")
local player={GetAttribute=function(self,key)return self[key]end}
local mode="local"
local remotes={GetAttribute=function()return mode end}
local requests=0
local action={FireServer=function(_,verb,...)
 assert(verb=="ClaimDailySignal" and select("#",...)==0,"Client supplied reward")
 requests+=1
end}
local function frame(parent,name,size,pos)
 local child={Size=size,Position=pos};parent[name]=child;return child
end
local function label(parent,text,size)
 table.insert(parent,text)
 if parent.DailyBoard then parent.footerHeight=size.Y.Offset end
 local node={Text=text};parent.lastLabel=node;return node
end
local function button(parent,name,text,size,pos,onClick)
 local b=frame(parent,name,size,pos);b.Text=text;b.click=onClick;return b
end
local function rect(x,y,w,h)
 return {Visible=true,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h)}
end
local gift={Caption={}}
for _,provider in {"absent","unknown","QA","local","Public"} do
 mode=if provider=="absent" then nil else provider
 view.Position(gift,xy(705,280),nil,nil,true,false,remotes)
 assert(gift.Visible==(provider=="QA" or provider=="local" or provider=="Public"),"Daily launcher must match the server provider")
end
local map=rect(-126,14,112,126)
local test=rect(-126,148,112,44)
view.Position(gift,xy(390,740),map,test,true,false,remotes)
assert(gift.Visible and gift.Position.Y.Offset>=202,"Gift overlaps expanded map or tester control")
view.Position(gift,xy(390,740),map,nil,true,false,remotes)
assert(gift.Visible and gift.Position.Y.Offset>=150,"Gift covers portrait map")
view.Position(gift,xy(705,280),nil,rect(-62,14,48,44),true,true,remotes)
assert(gift.Visible and gift.Position.X.Offset+64<705-62 and gift.Caption.Text=="UP DAILY")
view.Position(gift,xy(705,280),nil,nil,false,false,remotes)
assert(not gift.Visible)
-- In the Hall the Rally sign fills the gap beside Test, even without a map.
for _,size in {{666,316},{749,330},{705,280}} do
 for _,tester in {false,true} do
  local tools=tester and rect(-62,14,48,44) or nil
  view.Position(gift,xy(size[1],size[2]),nil,tools,true,false,remotes,UDim2.fromOffset(390,size[2]-108))
  assert(gift.Visible and gift.Position.X.Offset==size[1]-78 and gift.Position.Y.Offset>=66
   and gift.Position.Y.Offset+52<=size[2]-145,"Gift covers the Hall signs, test button or Jump lane")
 end
end
-- No stock Jump dock (controller takeover or a narrower phone). Cast moves up.
for _,size in {{600,280},{705,280},{666,316},{655,268}} do
 local cast=UDim2.new(1,-210,1,-195)
 view.Position(gift,xy(size[1],size[2]),nil,rect(-62,14,48,44),true,false,remotes,cast)
 assert(gift.Visible and gift.Position.Y.Offset+52<=size[2]-195,"Daily overlaps undocked Cast")
end
local data={level=1,coins=0,savingAvailable=true}
local function draw(w,h)
 local root={}
 view.Draw(root,frame,label,button,rules,111,player,remotes,action,data,100,xy(w or 1280,h or 720))
 assert(root.DailyBoard.Day7 and root.DailyBoard.Day1)
 return root.ClaimDailySignal,root.DailyBoard,root[1],root.footerHeight
end
for _,viewport in {{1440,810},{750,381},{750,325},{666,316},{705,280},{530,280},{645,410},{390,740},{317,510},{318,567},{310,550},{375,647},{390,648},{360,490},{450,250},{529,221}} do
 local w,h=table.unpack(viewport)
 local layout=view.Metrics(xy(w,h))
 local b,board,_,footer=draw(w,h)
 local canvas=board.Size.Y.Offset+b.Size.Y.Offset+20+footer
 local window=layout.height-layout.header-10
 assert(layout.top>=8 and layout.top+layout.height<=h-8 and layout.header>=46)
 local bottom=board.Day7.Position.Y.Offset+board.Day7.Size.Y.Offset
 assert(bottom<=board.Size.Y.Offset and layout.board==board.Size.Y.Offset)
 if w>=530 or h>=510 then
  assert(canvas<=window,"Dropped daily footer at "..w.."x"..h)
  assert(not board.Day7.Selectable,"Non-scrolling board added gamepad stops")
  if h<500 then assert(board.Day1.Position.Y.Offset==board.Day7.Position.Y.Offset) end
 else
  assert(canvas>window and b.LayoutOrder==-1 and b.Size.Y.Offset<=window,"Short portrait claim not first")
  assert(board.Size.Y.Offset-board.Day7.Position.Y.Offset+10+footer<=window,"Chest and schedule cannot be viewed together")
  local last=b
  for _,i in {1,3,5,7} do
   local cell=board["Day"..i]
   assert(cell.Selectable and cell.NextSelectionUp==last and last.NextSelectionDown==cell,"Unreachable reward row")
   last=cell
  end
  assert(last.NextSelectionDown.Name=="DailySchedule" and last.NextSelectionDown.Selectable,"Missing gamepad footer")
 end
end
for _,width in {310,317,389,529,530,600,1280} do
 for height=221,670 do
  local layout=view.Metrics(xy(width,height))
  local window=layout.height-layout.header-10
  assert(window>=46 and layout.header>=54,"Claim action clipped or too close to Close")
  assert(layout.board+layout.note+66<=window or height<(width>=530 and 280 or 510),"Unneeded scrolling")
  assert(layout.row+10+layout.note<=window,"Chest and schedule exceed scroll window")
 end
end
for _,size in {{705,280},{390,740},{1440,810}} do
 local b,board=draw(size[1],size[2])
 assert(b.Text=="CLAIM  30 COINS" and b.Size.Y.Offset>=44 and board.Day7.Size.X.Scale==board.Day1.Size.X.Scale*2)
 assert(board.Day1[1]=="TODAY" and board.Day7[1]=="DAY 7 CHEST")
 if size[1]<530 or size[2]<500 then assert(b.LayoutOrder==-1,"Small screen claim button below the fold") end
end
player.StagedDailySignalDay=110;player.DailySignalStreak=6
local chest=draw();assert(chest.Text=="CLAIM  120 COINS + 280 XP")
chest.click();assert(requests==1)
player.StagedDailySignalDay=111;assert(not draw())
local _,taken,summary=draw()
assert(taken.Day6[1]=="DONE" and summary:find("120 coins + 280 XP",1,true),"Missing next chest preview")
player.DailySignalStreak=7
assert(select(3,draw()):find("36 coins",1,true),"Chest preview missed next tier")
player.StagedDailySignalDay=110;player.DailySignalStreak=7;assert(draw().Text=="CLAIM  36 COINS")
player.StagedDailySignalDay=109;assert(draw().Text=="CLAIM  36 COINS")
player.StagedDailySignalDay=110;player.DailySignalStreak=1;data.coins=1000000000
assert(draw().Text=="CLAIM  60 XP")
data.level=99;data.xpNext=1000;data.xp=995;data.coins=0
assert(draw().Text=="CLAIM  13 COINS + 5 XP","Incorrect level-cap split preview")
local _,split=draw()
assert(split.Day2[2]=="+13 coins" and split.Day2[3]=="+5 XP","Split card shows face value")
player.StagedDailySignalDay=111
local _,after,preview=draw(680,310)
assert(after.Day2[2]=="+13 C" and preview:find("13 coins + 5 XP",1,true),"Next preview overstated available XP")
player.StagedDailySignalDay=110
data.coins=999999996
assert(draw().Text=="CLAIM  4 COINS + 5 XP","Incorrect limited wallet preview")
data.coins=1000000000
data.level=100
local blocked,wallet=draw()
assert(not blocked and wallet.Day2[2]=="FULL","Full wallet promises a positive coin grant")
data.coins=0;assert(draw().Text=="CLAIM  15 COINS")
mode=nil;assert(not draw())
mode="QA";data.savingDelayed=true;assert(not draw())
mode="Public";assert(not draw())
data.savingDelayed=false;data.savingAvailable=false;assert(not draw())
data.savingAvailable=true;assert(draw().Text=="CLAIM  15 COINS")
mode="QA"
data.savingDelayed=false;data.testSession=true;assert(not draw())
assert(requests==1)
print("PASS separate Daily view, seven rewards, chest, rollover, missed day, max level, wallet and QA gates")
"""
with tempfile.TemporaryDirectory() as temp:
    path = Path(temp)/"rewards.luau"
    path.write_text(fixture, encoding="utf-8")
    subprocess.run(["luau", str(path)], check=True)

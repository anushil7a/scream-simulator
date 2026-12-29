"""Exercise real Invite HUD logic with Roblox service doubles and controlled yields."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

root = Path(__file__).resolve().parents[1]
scripts = root / "src/StarterPlayer/StarterPlayerScripts"
client = (scripts / "Client.client.luau").read_text(encoding="utf8")
module = (scripts / "DailyRewards.luau").read_text(encoding="utf8")
assert "Enum.KeyCode.DPadDown and academy.invite and academy.invite.Visible and not GuiService.SelectedObject" in client
assert 'game:GetService("SocialService"),academy.inviteReady,notify' in client
assert "academy.gift,academy.invite=academy.DailyRewards.Launcher" in client
assert "academy.invite,gui.AbsolutePosition,controls" in client
tracker = client[client.index(' local trackerY='):client.index(' local trackerX,trackerTop,trackerWidth,trackerHeight')]
open_invite = client[client.index('function academy.inviteReady()'):client.index('academy.gift,academy.invite=academy.DailyRewards.Launcher')]
fixture = r'''
local Color3={fromRGB=function(...)return {...}end}
local UDim={new=function()return {}end}
local function point(x,y)return {X=x,Y=y}end
local Vector2={new=point}
local UDim2={new=function(xs,x,ys,y)return point({Scale=xs,Offset=x},{Scale=ys,Offset=y})end}
function UDim2.fromOffset(x,y)return UDim2.new(0,x,0,y)end
local Enum={TextXAlignment={Center=1},Font={GothamBold=1}}
local Instance={new=function()return {}end}
local view=(function()
''' + module + r'''
end)()
local n=0
local function check(b,why)assert(b,why);n+=1 end
local function button(parent,name,text,size,pos,fn)
 local b={Name=name,Size=size,Position=pos,click=fn}
 parent[name]=b
 return b
end
local function label(b,t)b.Caption={Text=t};return b.Caption end
local player,social,state,gui={},{},{},{}
local ready,allowed=true,true
local checks,prompts,notices=0,0,0
local function send()
 view.Invite(state,player,social,function()return ready end,function(_,urgent,key)
  check(not urgent and key=="friendInvite","Wrong message")
  notices+=1
 end)
end
function social:CanSendGameInviteAsync(p)
 checks+=1
 check(p==player,"Wrong sender")
 if allowed=="error" then error("No API") end
 if allowed=="yield" then coroutine.yield() end
 return allowed~=false
end
function social:PromptGameInvite(p,...)
 check(p==player and select("#",...)==0,"Only open the Roblox friend picker")
 if allowed=="prompt-failure" then error("No UI") end
 prompts+=1
end
local gift,invite=view.Launcher(gui,button,nil,label,function()error("Unexpected Daily")end,send)
check(not gift.Visible and not invite.Visible and invite==gui.InviteFriend,"Launcher visible before layout")
check(invite.Size.X.Offset>=44 and invite.Size.Y.Offset>=44,"Small tap target")
local origin=point(17,51)
local function item(x,y,w,h,edge)
 return {Visible=true,AbsolutePosition=point(x+origin.X,y+origin.Y),AbsoluteSize=point(w,h),
  Size=UDim2.fromOffset(w,h),Position=UDim2.fromOffset(x-(edge or 0),y)}
end
local mode="QA"
local remotes={GetAttribute=function()return mode end}
local function stacked(w,h)
 check(gift.Visible and invite.Visible,"Missing shortcuts "..w.."x"..h)
 check(invite.Position.X.Offset==gift.Position.X.Offset and invite.Position.Y.Offset==gift.Position.Y.Offset+60,"Expected Invite below Daily "..w.."x"..h)
end
for _,s in {{1280,720},{1024,680},{749,330},{666,316},{390,740},{318,567},{320,568},{356,640}} do
 local w,h=table.unpack(s)
 local viewport=point(w,h)
 local touch=w<1000
 local academy={hideMap=false}
 local mapW,mapH=if w>=1000 then 160 else 48,if w>=1000 then 220 else 44
 local miniLayout={height=mapH}
 local map=item(w-14-mapW,14,mapW,mapH,w)
 for _,owner in {false,true} do
  local data={devAccess=owner}
''' + tracker + r'''
  local test=owner and item(w-62,mapH+22,48,44,w) or nil
  local tracker=item(16,trackerY,290,50)
  local controls=item(w-274,h-(touch and 195 or 102),260,96)
  view.Position(gift,viewport,map,test,true,not touch,remotes,nil,invite,origin,controls,tracker)
  stacked(w,h)
  if w<388 then check(invite.Position.Y.Offset+52<=trackerY,"Invite overlaps objective") end
  if w>h then
   local actions=item(w-324,h-108,212,96)
   local hallTest=owner and item(w-62,14,48,44,w) or nil
   view.Position(gift,viewport,nil,hallTest,true,false,remotes,actions.Position,invite,origin,actions)
   stacked(w,h)
  end
 end
end
local tiny=item(213,46,96,96)
view.Position(gift,point(323,241),nil,item(245,2,64,44,323),true,false,remotes,nil,invite,origin,tiny)
check(not gift.Visible and not invite.Visible,"A social or reward shortcut blocked Dodge on tiny landscape")
local cast=item(430,85,260,96)
view.Position(gift,point(705,280),nil,nil,true,false,remotes,cast.Position,invite,origin,cast)
check(invite.Visible and invite.Position.Y.Offset+48<85 and invite.Position.X.Offset+64<gift.Position.X.Offset,"Emergency row overlaps Cast")
mode=nil
view.Position(gift,point(1280,720),nil,nil,true,true,remotes,nil,invite,origin)
check(not gift.Visible and invite.Visible,"Invitations must not depend on daily claims")
invite.ReviewBadge={Visible=true}
view.Position(gift,point(1280,720),nil,nil,true,false,remotes,nil,invite,origin)
check(invite.Caption.Text=="REVIEW","Waiting invitations missing Review action")
invite.ReviewBadge.Visible=false
view.Position(gift,point(1280,720),nil,nil,true,false,remotes,nil,invite,origin)
check(invite.Caption.Text=="INVITE","Review action still present after expiry")
view.Position(gift,point(1280,720),nil,nil,false,false,remotes,nil,invite,origin)
check(not invite.Visible and checks==0 and prompts==0,"Unexpected prompt")
ready=false;send();check(checks==0,"Blocked UI still prompted")
ready=true;allowed="yield"
local request=coroutine.create(invite.click)
assert(coroutine.resume(request));send()
check(checks==1 and prompts==0,"Double request")
ready=false;assert(coroutine.resume(request))
check(prompts==0 and notices==0,"Prompt arrived after leaving HUD")
ready=true
for _,permission in {false,"error","prompt-failure",true} do
 state.retry=0;allowed=permission;send();send()
end
check(checks==5 and prompts==1 and notices==3,"Permission or debounce failed")
local p={Parent=true}
local academy={invite={Visible=true},DailyRewards=view,partyWorld=true,invitation={}}
local opened=0
function academy.openParty(medals)
 check(not medals,"Invite opened mastery")
 opened+=1
end
local GuiService,UIS,modal,devPanel,conversationPanel={},{GetFocusedTextBox=function()return nil end},{},{},{}
local windowFocused=true
local game={GetService=function(_,name)assert(name=="SocialService");return social end}
function social:CanSendGameInviteAsync(sender)check(sender==p,"Wrong player")return true end
function social:PromptGameInvite(sender)check(sender==p,"Wrong player");prompts+=1 end
''' + open_invite + r'''
academy.openInvite()
check(opened==1 and prompts==1,"Overworld bypassed social review")
academy.partyOpen=true;academy.openInvite()
check(opened==1 and prompts==1,"Panel opened twice")
academy.partyOpen=nil;academy.partyWorld=false;academy.openInvite()
check(opened==1 and prompts==2,"Hall opened a party instead of the Roblox picker")
print("PASS",n,"invite layout, lifecycle and permission checks with simulated services")
'''
with TemporaryDirectory(dir=root / "tests") as folder:
    path = Path(folder) / "invite.luau"
    path.write_text(fixture, encoding="utf8")
    subprocess.run(["luau", str(path)], check=True, cwd=root)

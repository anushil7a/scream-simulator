-- Real PartyPanel callbacks + PartyRoster. Mock GUI objects, CoreScripts, clock and remote.
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local fs=require("@lune/fs")
local party=luau.load(fs.readFile("src/ServerScriptService/PartyRoster.luau"))().new()
local function signal()
 local s={}
 function s:Connect(fn) self.cb=fn;return {Disconnect=function() self.cb=nil end} end
 function s:Fire(...) if self.cb then self.cb(...) end end
 return s
end
local function service(t)
 function t:WaitForChild(key) return assert(self[key],key) end
 return t
end
local function player(id)
 local p=service({UserId=id,Name="Player"..id,DisplayName="Display"..id,CharacterRemoving=signal()})
 function p:GetAttribute(name) return self[name] end
 assert(party:Add(p))
 return p
end
local me,p2,p3,p4=player(1),player(2),player(3),player(4)
local players={LocalPlayer=me,GetPlayers=function() return {me,p2,p3,p4} end,PlayerAdded=signal(),PlayerRemoving=signal()}
local nodes={}
local function node(class)
 local n={ClassName=class,Activated=signal(),Event=signal(),resize=signal(),AbsoluteSize=rb.Vector2.new(800,350)}
 n.SelectionGained=signal();n.SelectionLost=signal()
 function n:IsDescendantOf(parent)
  local curr=self.Parent
  while curr do if curr==parent then return true end;curr=curr.Parent end
  return false
 end
 function n:GetChildren() local out={};for _,v in ipairs(nodes) do if v.Parent==self then table.insert(out,v) end end;return out end
 function n:FindFirstChild(name,recursive)
  for _,v in ipairs(nodes)do if v.Name==name and (v.Parent==self or recursive and v:IsDescendantOf(self)) then return v end end
 end
 function n:Destroy() self.Parent=nil end
 function n:GetAttribute(name) return self[name] end
 function n:SetAttribute(name,val) self[name]=val end
 function n:GetPropertyChangedSignal() return self.resize end
 table.insert(nodes,n)
 return n
end
me.PlayerGui=node("PlayerGui")
local gui=me.PlayerGui
local clock=500
local remote={OnClientEvent=signal()}
local calls={}
function remote:FireServer(verb,arg) table.insert(calls,{verb,arg}) end
local input=node("Input");input.InputBegan=signal();input.PreferredInput=rb.Enum.PreferredInput.Gamepad
input.WindowFocusReleased=signal();input.WindowFocused=signal()
function input:GetFocusedTextBox() return nil end
local selection={MenuClosed=signal()}
local blocked
local core={PlayerBlockedEvent=node("BindableEvent"),PlayerUnblockedEvent=node("BindableEvent")}
function core:GetCore(name)
 if name=="GetBlockedUserIds" then return assert(blocked,"CoreScripts warming up") end
 return assert(self[name])
end
local services={Players=players,GuiService=selection,UserInputService=input,StarterGui=core,
 ReplicatedStorage=service({Shared=service({Config={CompactCity=true}}),ScreamRemotes=service({Party=remote})})}
local env=table.clone(rb)
local tick,privacyRetry
env.Instance={new=node};env.task={spawn=function(fn) fn() end,defer=function(fn) fn() end,delay=function(dt,fn)
 if dt==1 then tick=fn elseif dt==3 then privacyRetry=fn end
end}
env.workspace={GetServerTimeNow=function()return clock end}
env.os={clock=function()return clock end}
env.game={GetService=function(_,key)return assert(services[key])end}
env.script={Destroying=signal(),IsDescendantOf=function()return true end}
local native=0
services.SocialService={CanSendGameInviteAsync=function(_,p)assert(p==me);return true end,
 PromptGameInvite=function(_,p)assert(p==me);native+=1 end}
local portrait=luau.load(fs.readFile("src/StarterPlayer/StarterPlayerScripts/MasteryPortrait.luau"),{environment=env})()
env.script.Parent=service({MasteryPortrait=portrait,DailyRewards=luau.load(fs.readFile("src/StarterPlayer/StarterPlayerScripts/DailyRewards.luau"),
 {environment=env})()})
env.require=function(v)return v end
local source=fs.readFile("src/StarterPlayer/StarterPlayerScripts/PartyPanel.client.luau")
local function run() luau.load(source,{environment=env})() end
local config=services.ReplicatedStorage.Shared.Config
config.ResonanceLayout={};run();assert(not gui:FindFirstChild("BossParty") and #calls==0)
config.ResonanceLayout=nil;run()
local open=gui:FindFirstChild("OpenParty").Event
local screen=gui:FindFirstChild("BossParty")
local function get(key)return screen:FindFirstChild(key,true) end
local function act(p,v,arg)
 local ok,message=party:Act(p,v,arg,clock,function()return true end)
 assert(ok,message)
end
local function sync(message)remote.OnClientEvent:Fire(party:View(me,clock),message)end
local function tap(name)assert(get(name),name).Activated:Fire()end
local function expect(verb,arg)
 local cmd=assert(table.remove(calls))
 assert(cmd[1]==verb and cmd[2]==arg and #calls==0,verb)
end
expect("Sync")
act(p3,"invite",1);sync("Hidden")
assert(gui.PartyInviteCount==0 and not screen.Enabled)
act(p2,"invite",1);sync()
assert(gui.PartyInviteCount==0 and not screen.Enabled,"privacy pending")
local beforePrivacy=party:View(me,clock)
beforePrivacy.members[2]={userId=3,displayName=p3.DisplayName,name=p3.Name}
remote.OnClientEvent:Fire(beforePrivacy)
open:Fire();expect("Sync")
assert(get("Status").Text=="Checking party privacy…" and not get("Player3") and not get("kick3"),"Roster leaked before privacy loaded")
tap("Close");sync()
blocked={3};privacyRetry()
assert(gui.PartyInviteCount==1 and not screen.Enabled)
open:Fire();expect("Sync")
assert(gui.PartyOpen and screen.Enabled and selection.SelectedObject==get("Close"))
assert(get("accept2") and not get("accept1") and not get("invite3") and not get("invite2"))
assert(get("Terms").Text:find("damage") and get("Terms").Text:find("PvP"))
-- A hidden third-party invitation must not swallow the visible Join result.
tap("accept2");expect("accept",2)
local why="Everyone must land outside PvP before joining."
sync(why)
local shown=get("Status").Text
sync()
local retainedWhy=get("Status").Text
assert(shown==why and retainedWhy==why,"Lost Join reason alongside blocked invitation: "..shown.." / "..retainedWhy)
clock+=5;tick()
assert(get("Status").Text~=why,"Stale action result")
for _,size in ipairs({{800,350},{320,540},{390,771},{600,300},{1024,760},{1920,1080}}) do
 screen.AbsoluteSize=rb.Vector2.new(size[1],size[2]);screen.resize:Fire()
 local w=get("Panel").Size.X.Offset;local h=get("Panel").Size.Y.Offset
 assert(w<=size[1]-16 and h<=size[2]-16 and h-116>=100)
 local accept,decline=get("accept2"),get("decline2")
 for _,b in ipairs({accept,decline,get("Close"),get("ToggleInvites"),get("invite4")}) do
  assert(b.Size.Y.Offset>=44 and b.Size.X.Offset>=44)
 end
 assert(decline.Position.X.Offset+decline.Size.X.Offset+8<=accept.Position.X.Offset)
 assert(w-26+decline.Position.X.Offset>=8)
 assert(accept.Position.Y.Offset+44<=accept.Parent.Size.Y.Offset)
end
core.PlayerBlockedEvent.Event:Fire(2)
assert(not get("accept2") and gui.PartyInviteCount==0)
blocked={3};core.PlayerUnblockedEvent.Event:Fire(2)
assert(get("accept2") and gui.PartyInviteCount==1)
tap("decline2");expect("decline",2)
local stale=get("accept2")
sync();stale.Activated:Fire();assert(#calls==0)
tap("accept2");expect("accept",2);act(me,"accept",2);sync()
assert(get("Terms") and not get("invite4") and not get("kick2"))
do
 local v=party:View(me,clock)
 v.destinations={{id="typhon",name="Typhon",level=40}}
 v.rally={id=21,boss="typhon",expiresAt=clock+15}
 v.members[1].reply="Ready";v.members[2].reply="Waiting"
 v.members[1].hp=75;v.members[2].hp=100
 remote.OnClientEvent:Fire(v)
 local line=get("Player2"):FindFirstChild("HP")
 assert(line.Text=="75% HP")
 remote.OnClientEvent:Fire(nil,nil,{["2"]=26});tick()
 assert(line.Text=="26% HP" and line==get("Player2"):FindFirstChild("HP"),"Vitals redrew party controls")
 assert(gui.RallyRequest=="Typhon" and gui.PartyGuide==nil)
 for _,x in ipairs({320,390,600,1920}) do
  screen.AbsoluteSize=rb.Vector2.new(x,320);screen.resize:Fire()
  local guide,yes,no=get("RallyGuide"),get("RallyReady"),get("RallyPass")
  assert(guide.Size.X.Offset>=44 and yes.Position.X.Offset>=guide.Position.X.Offset+guide.Size.X.Offset+8)
  assert(no.Position.X.Offset+no.Size.X.Offset<=get("Panel").Size.X.Offset-26)
 end
 tap("RallyReady");expect("ready",21);assert(not gui.PartyGuide)
 tap("RallyPass");expect("pass",21);assert(not gui.PartyGuide)
 tap("RallyGuide");assert(gui.PartyGuide=="typhon" and not screen.Enabled and #calls==0)
 clock+=16;tick();assert(not gui.PartyGuide and not gui.RallyRequest)
 open:Fire();expect("Sync");sync()
end
core.PlayerBlockedEvent.Event:Fire(2)
assert(get("Status").Text:find("blocked") and get("leave1"),"Missing local block notice")
assert(not get("Player2") and not get("kick2") and #calls==0,"Block disclosed or mutated party")
sync("Wait until combat ends.")
assert(get("Status").Text=="Wait until combat ends." and not get("Player2"))
local disengage="Finish the fight or stop attacking for 20s, then leave."
sync(disengage);sync();screen.resize:Fire()
assert(get("Status").Text==disengage and not get("Player2") and #calls==0,"Leave retry guidance lost during roster refresh")
clock+=5;tick()
assert(get("Status").Text:find("blocked") and get("leave1"),"Block notice missing after Leave feedback")
blocked={3};core.PlayerUnblockedEvent.Event:Fire(2)
assert(get("Player2") and not get("Status").Text:find("blocked") and #calls==0)
tap("leave1");assert(#calls==0 and get("leave1").Text=="Confirm")
clock+=5;tick();assert(get("leave1").Text=="Leave")
tap("leave1");tap("leave1");expect("leave");act(me,"leave");sync()
sync("Left the party.");sync()
assert(get("Status").Text=="Left the party.","Dirty broadcast erased the Leave result")
me.PartyExitLock=true;tick()
assert(get("Status").Text:find("land outside PvP",1,true),"Missing protected exit directions")
clock+=6;tick()
assert(get("Status").Text:find("land outside PvP",1,true),"Exit lock directions expired early")
me.PartyExitLock=false;tick()
assert(not get("Status").Text:find("land outside PvP",1,true),"Stale exit lock")
-- Don't let already grouped players crowd the first usable Invite below
-- the fold. Preserve mute actions even when a person can't be invited.
p2.PartySize=2
screen.AbsoluteSize=rb.Vector2.new(750,323)
sync()
assert(not get("invite2") and get("block2") and get("invite4"),"Invite offered to grouped peer")
assert(get("Player4").LayoutOrder<get("Player2").LayoutOrder,"Available peer sorted below ineligible peer")
local first=get("Player4")
local depth=first.Size.Y.Offset
for _,row in ipairs(get("Roster"):GetChildren()) do
 if row.ClassName=="Frame" and row.LayoutOrder<first.LayoutOrder then depth+=row.Size.Y.Offset+8 end
end
assert(depth<=get("Panel").Size.Y.Offset-116,"First eligible Invite is below the phone fold")
local previous=get("invite4")
p4.PartySize=2
previous.Activated:Fire()
assert(#calls==0,"Stale button invited a newly grouped player")
tick()
assert(not get("invite4") and get("Status").Text:find("Invite"),"Solo found no helper for a full server")
p4.PartySize=1;p2.PartySize=1;tick()
assert(get("invite4") and get("invite2"),"Replicated departure did not restore invitations")
do
 local function avatar(x)
  return {FindFirstChild=function()return {Position=rb.Vector3.new(x,0,0)}end}
 end
 me.Character=avatar(0);p4.Character=avatar(15);p2.Character=avatar(400)
 sync()
 assert(get("Player4").LayoutOrder<get("Player2").LayoutOrder,"Nearest invite not shown first")
 assert(get("Player4"):FindFirstChild("Account").Text:find("Nearby"),"Nearby status missing")
 p4.Character=nil;p2.Character=nil;me.Character=nil
 sync()
end
tap("ToggleInvites");expect("invites",false);act(me,"invites",false);sync()
tap("ToggleInvites");expect("invites",true);act(me,"invites",true);sync()
tap("block4");expect("block",4);act(me,"block",4);sync();assert(not get("invite4"))
tap("unblock4");expect("unblock",4);act(me,"unblock",4);sync()
tap("invite4");expect("invite",4);act(me,"invite",4);sync()
tap("cancel3");expect("cancel",3);act(me,"cancel",3);sync()
clock+=31;act(me,"invite",2);act(p2,"accept",4);sync()
assert(get("Terms") and get("kick2"))
core.PlayerBlockedEvent.Event:Fire(2)
assert(not get("Player2") and not get("kick2") and get("leave1") and #calls==0)
blocked={3};core.PlayerUnblockedEvent.Event:Fire(2)
tap("kick2");tap("kick2");expect("kick",2);act(me,"kick",2);sync()
act(p4,"invite",1);sync()
assert(get("accept5"));clock+=31;tap("accept5");assert(#calls==0);tick()
assert(gui.PartyInviteCount==0 and not get("accept5"))
-- An allowed leader invites me, then someone I blocked joins that leader.
-- The changed membership must suppress the offer and not leak my block list.
act(p2,"invite",1);sync()
local retained=get("accept6")
assert(retained and gui.PartyInviteCount==1)
clock+=3;act(p2,"invite",3);act(p3,"accept",7)
local changed=party:View(me,clock)
local incoming=changed.incoming[1]
assert(incoming.id~=6 and incoming.memberIds[1]==2 and incoming.memberIds[2]==3)
remote.OnClientEvent:Fire(changed,"Hidden invitation")
assert(not get("accept"..incoming.id) and not get("invite2") and gui.PartyInviteCount==0)
assert(get("Status").Text~="Hidden invitation")
retained.Activated:Fire();assert(#calls==0)
blocked={};core.PlayerUnblockedEvent.Event:Fire(3)
local offer=get("accept"..incoming.id)
assert(get("Preview").Text:find("Player2") and get("Preview").Text:find("Player3"))
assert(get("Terms").Text:find("5%%") and get("Terms").Text:find("exit the zone"))
assert(offer and gui.PartyInviteCount==1)
assert(not get("invite3"),"already grouped candidate")
local inviteTarget=assert(get("invite4"))
core.PlayerBlockedEvent.Event:Fire(4)
assert(not get("invite4") and gui.PartyInviteCount==1)
core.PlayerBlockedEvent.Event:Fire(3)
assert(not get("accept"..incoming.id) and not get("invite3") and gui.PartyInviteCount==0)
offer.Activated:Fire();inviteTarget.Activated:Fire();assert(#calls==0)
incoming.memberIds=nil
remote.OnClientEvent:Fire(changed)
assert(gui.PartyInviteCount==0 and not get("accept"..incoming.id),"unknown inviting party")
act(p3,"leave");sync()
assert(gui.PartyInviteCount==1,"eligible party remained hidden after blocked member left")
-- A short landscape roster must not put the empty-state message below the fold.
local peers=players.GetPlayers
players.GetPlayers=function() return {me} end
local solo=party:View(me,clock)
solo.incoming={};solo.outgoing={}
screen.AbsoluteSize=rb.Vector2.new(750,323)
remote.OnClientEvent:Fire(solo)
assert(get("Status").Text:find("Invite to game",1,true) and get("InviteToGame"),"Empty footer lacks the friend invitation route")
assert(native==0,"Opened native picker without explicit activation")
input.WindowFocusReleased:Fire();tap("InviteToGame");assert(native==0)
input.WindowFocused:Fire();tap("InviteToGame");tap("InviteToGame")
assert(native==1 and #calls==0,"Native invite opened twice or sent a party action")
local height=-8
for _,child in ipairs(get("Roster"):GetChildren()) do
 if child.ClassName=="Frame" then height+=child.Size.Y.Offset+8 end
end
assert(height<=get("Panel").Size.Y.Offset-116,"Solo text outside landscape viewport")
remote.OnClientEvent:Fire(solo,"Invite expired.")
assert(get("Status").Text=="Invite expired.","Keep server feedback visible")
players.GetPlayers=peers
-- Two groups can invite one player. Keep focus on the same request across
-- roster refreshes and fall back to Close when that request is withdrawn.
blocked={};core.PlayerUnblockedEvent.Event:Fire(4)
local p5=player(5)
players.GetPlayers=function() return {me,p2,p3,p4,p5} end
solo.incoming={
 {id=71,userId=2,name=p2.Name,displayName=p2.DisplayName,memberIds={2,3},expiresAt=clock+20},
 {id=72,userId=4,name=p4.Name,displayName=p4.DisplayName,memberIds={4,5},expiresAt=clock+20},
}
remote.OnClientEvent:Fire(solo)
local function secondPreview()
 for _,child in ipairs(get("Roster"):GetChildren()) do
  local preview=child:FindFirstChild("Preview")
  if preview and preview.Text:find("Player5") then return child end
 end
 error("Missing second invitation")
end
selection.SelectedObject=secondPreview()
screen.resize:Fire()
assert(selection.SelectedObject==secondPreview(),"Focus jumped to another group")
table.remove(solo.incoming,2)
remote.OnClientEvent:Fire(solo)
assert(selection.SelectedObject==get("Close"),"Retired preview must lose focus")
players.GetPlayers=peers
input.InputBegan:Fire({KeyCode=rb.Enum.KeyCode.ButtonB},false)
assert(not gui.PartyOpen and not screen.Enabled and not selection.SelectedObject)
open:Fire();expect("Sync");tap("Close");assert(not screen.Enabled)
open:Fire();expect("Sync");selection.MenuIsOpen=true
input.InputBegan:Fire({KeyCode=rb.Enum.KeyCode.Escape},true)
assert(not gui.PartyOpen and not screen.Enabled)
selection.MenuIsOpen=false
do
 local view=party:View(me,clock)
 view.mastery={earned=1,completed=1,crowns=0,endsAt=clock+400,
  slots={typhon={title="Thunder Reply",hint="Dodge",earned=true,weekly=true,done=true}}}
 view.destinations={{id="typhon",name="Typhon",level=40,eligible=true}}
 remote.OnClientEvent:Fire(view)
 open:Fire(true);expect("Sync")
 assert(get("WeeklyTrio") and get("Medaltyphon") and not get("ToggleInvites").Visible)
 assert(get("Portrait_typhon") and get("Plume") and get("Seal"),"Missing earned Typhon illustration")
 for _,size in ipairs({{666,316},{374,316},{374,650}}) do
  screen.AbsoluteSize=rb.Vector2.new(size[1],size[2]);screen.resize:Fire()
  local medal=get("Medaltyphon")
  local depth=medal.Size.Y.Offset
  for _,row in ipairs(get("Roster"):GetChildren()) do
   if row.ClassName=="Frame" and row.LayoutOrder<medal.LayoutOrder then depth+=row.Size.Y.Offset+8 end
  end
  assert(depth<=get("Panel").Size.Y.Offset-116,"First mastery counter clipped by footer")
  local portrait=get("Portrait_typhon")
  local title=medal:FindFirstChild("Title")
  assert(portrait.Position.X.Offset+portrait.Size.X.Offset+4<=title.Position.X.Offset)
  assert(title.Size.X.Offset+title.Position.X.Offset<=get("Guide").Position.X.Offset)
 end
 assert(gui.MasteryWeekly==1 and get("Progress").Text=="Earned this week")
 local previousGuide=get("GuideMedaltyphon")
 previousGuide.SelectionGained:Fire()
 assert(get("Guide").Text=="› GUIDE ‹")
 previousGuide.SelectionLost:Fire();assert(get("Guide").Text=="GUIDE  ›")
 selection.SelectedObject=previousGuide;input.PreferredInput=rb.Enum.PreferredInput.Touch
 input.resize:Fire();assert(not selection.SelectedObject,"Controller outline remained on touch")
 input.PreferredInput=rb.Enum.PreferredInput.Gamepad;input.resize:Fire()
 remote.OnClientEvent:Fire(party:View(me,clock))
 assert(previousGuide==get("GuideMedaltyphon"),"Unrelated invitation rebuilt the medal book")
 local slot=view.mastery.slots.typhon;slot.earned=false;slot.done=false
 view.destinations[1].eligible=false;remote.OnClientEvent:Fire(view)
 assert(get("Progress").Text=="Locked until level 40")
 assert(get("Portrait_typhon") and not get("Seal"),"Locked portrait marked earned")
 previousGuide.Activated:Fire();assert(not gui.MasteryGuide,"Retired medal set a guide")
 view.destinations[1].eligible=true;view.destinations[1].lock=clock+30
 remote.OnClientEvent:Fire(view)
 assert(get("Progress").Text:find("Attempt") and get("Progress").Text:find("30s"))
 tap("GuideMedaltyphon")
 assert(gui.MasteryGuide=="typhon" and gui.MasteryHint=="Dodge" and not gui.PartyOpen and #calls==0)
 open:Fire(true);expect("Sync")
 assert(get("Status").Text:find("Cosmetic only"))
 view.mastery.temporary=true;remote.OnClientEvent:Fire(view)
 assert(get("Status").Text:find("Medals won't save") and get("Status").Text:find("New trio"))
 view.mastery.practice=true;remote.OnClientEvent:Fire(view)
 assert(get("Status").Text:find("do not earn medals"))
 tap("BackToParty")
 assert(not get("WeeklyTrio") and get("ToggleInvites").Visible)
 tap("ShowMedals")
 assert(get("BackToParty").Visible and get("GuideMedaltyphon").Size.Y.Scale==1)
 tap("Close")
end
do
 -- Check every illustration at actual receipt size and exercise the notice
 -- viewport with a server award, a higher-priority warning and reduced motion.
 local emblems={metronome="WindingKey",aurelia="Quill",golem="Tower",typhon="Drum",
  ignis="Organ",leviathan="Tricorn",conductor="Bells"}
 for id,emblem in emblems do
  local art=portrait.Draw(gui,id,true,false,40)
  assert(art:FindFirstChild(emblem) and art:FindFirstChild("Seal"),id)
  assert(#art:GetChildren()<=38,"Portrait budget exceeded: "..id)
  art:Destroy()
 end
 local old=env.Instance.new
 env.Instance.new=function(class)
  local object=old(class)
  if class=="ScrollingFrame" then object.MouseEnter=signal();object.MouseLeave=signal();object.InputBegan=signal() end
  return object
 end
 services.TextService={GetTextSize=function()return rb.Vector2.new(96,18)end}
 env.script.Parent.NoticeLayout={}
 local Notice=luau.load(fs.readFile("src/StarterPlayer/StarterPlayerScripts/NoticeView.luau"),{environment=env})()
 local receipt=Notice.new(gui,node("TextLabel"))
 local layout={x=0,y=0,available=true,width=264,height=64}
 local accepted={key="bossMastery"}
 local function show(item,time)
  receipt:Update("Medal",layout,true,time,14,item,false)
 end
 receipt.medalStill=function()return false end
 show(accepted,0)
 assert(not receipt.medal,"A message key invented an award")
 receipt.medalId="leviathan"
 show(accepted,1);show(accepted,1.15)
 assert(receipt.medal:FindFirstChild("Tricorn") and receipt.medal:FindFirstChild("Glint").Visible)
 assert(receipt.text.Position.X.Offset==50 and receipt.text.Size.X.Offset==204,"Medal overlaps receipt text")
 show({key="save"},1.25)
 assert(not receipt.medal.Visible and receipt.text.Position.X.Offset==6,"Medal covered a warning")
 show(accepted,2)
 assert(receipt.medal.Visible and not receipt.medal:FindFirstChild("Glint") and not receipt.glint)
 receipt.medalStill=function()return true end
 receipt.medalId="conductor"
 show({key="bossMastery"},3)
 assert(receipt.medal:FindFirstChild("Bells") and not receipt.medal:FindFirstChild("Glint"),"Reduced motion")
 receipt:Destroy()
 env.Instance.new=old
end
open:Fire();expect("Sync");env.script.Destroying:Fire()
assert(not gui.PartyOpen and not screen.Parent and not remote.OnClientEvent.cb and not open.cb)
print("PASS PartyPanel + PartyRoster callbacks, privacy, expiry, confirmations, controller focus and 6 modeled sizes. No native UI test.")

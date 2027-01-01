-- Real HUD construction, status layout and fold behavior. Lune supplies Roblox
-- geometry, but this does not measure native text rasterization or physical input.
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local fs=require("@lune/fs")
local shared="src/ReplicatedStorage/Shared/"
local path="src/StarterPlayer/StarterPlayerScripts/"
local function source(file)
 return (fs.readFile(file):gsub("\r",""))
end
local function between(text,start,stop)
 local i=assert(text:find(start,1,true),start)
 return text:sub(i,assert(text:find(stop,i+1,true),stop)-1)
end
local client=source(path.."Client.client.luau")
local code=source(path.."HudFold.luau")
local config={CompactCity=true}
local catalog=source(shared.."Config.luau")
local definitions=between(catalog,"Config.Quests={","function Config.SoundForLevel(")
local getQuest=between(catalog,"function Config.GetQuest(","if Config.HasGardenPvp() then")
luau.load(definitions..getQuest,{environment={Config=config}})()
local guide=luau.load(source(shared.."QuestGuide.luau"))()
local stops=luau.load(source(shared.."CompactLayout.luau"),{environment={
 Color3=rb.Color3,Vector3=rb.Vector3,
}})().DeliveryStops
local function signal()
 local listeners={}
 return {
  Connect=function(_,fn)table.insert(listeners,fn)end,
  Fire=function(_,...)for _,fn in ipairs(listeners)do fn(...) end end,
 }
end
local nodes={}
local function new(class)
 local button=class=="TextButton"
 local n={Name=class,ClassName=class,Visible=true,Active=button,Selectable=button,Interactable=true,
  AnchorPoint=rb.Vector2.zero,Size=rb.UDim2.new(),Position=rb.UDim2.new(),ZIndex=1,writes=0}
 if button then
  for _,event in ipairs({"Activated","SelectionGained","SelectionLost","MouseEnter","MouseLeave"})do n[event]=signal() end
 end
 function n:FindFirstChild(name)
  for _,other in ipairs(nodes)do
   if rawget(other,"Parent")==self and other.Name==name then return other end
  end
 end
 function n:GetChildren()
  local children={}
  for _,other in ipairs(nodes)do
   if rawget(other,"Parent")==self then table.insert(children,other) end
  end
  return children
 end
 table.insert(nodes,n)
 return setmetatable(n,{
  __index=function(self,k)
   if k=="Text" then return rawget(self,"caption") or "" end
   return self:FindFirstChild(k)
  end,
  __newindex=function(self,k,v)
   if k=="Text" then self.writes+=1;rawset(self,"caption",v)
   else rawset(self,k,v) end
  end,
 })
end
local env=table.clone(rb)
env.Instance={new=new}
local hudSource=[[
local academy,gui={},Instance.new("ScreenGui")
local FestivalButtons={Style=function()end} -- decoration is outside this layout test
local buttonFeedback={show=function()end,play=function()end}
]]..between(client,"local function frame(parent,name,size,pos,color)","local buttonFeedback=")
 ..between(client,"local function button(parent,name,text,size,pos,callback,color)","\nend").."\nend\n"
 ..between(client,"function academy.surface(","academy.tabIcons=")
 ..between(client,'local hud=frame(gui,"CompactHUD"',"local displayedHealth")
 ..between(client,"local xpText=label(hud,","function academy.layoutStatusCard(")
 ..between(client,"function academy.layoutStatusCard(","\nend").."\nend\n"
 .."return hud,button,academy.layoutStatusCard"
local function rect(node,w,h)
 local width=node.Size.X.Scale*w+node.Size.X.Offset
 local height=node.Size.Y.Scale*h+node.Size.Y.Offset
 local x=node.Position.X.Scale*w+node.Position.X.Offset-node.AnchorPoint.X*width
 local y=node.Position.Y.Scale*h+node.Position.Y.Offset-node.AnchorPoint.Y*height
 return {x=x,y=y,w=width,h=height,r=x+width,b=y+height}
end
local function inside(box,w,h)
 return box.x>=0 and box.y>=0 and box.r<=w and box.b<=h and box.w>0 and box.h>0
end
local function separate(a,b)
 return a.r<=b.x or b.r<=a.x or a.b<=b.y or b.b<=a.y
end

local widths={242,218,210,184,223,242}
local function checkWarning(hud,fold,normal)
 local text="Gates 2/4   90s"
 local before=hud.Position
 local width=hud.Size.X.Offset
 local warning
 for _,message in ipairs({"TEMPORARY PROGRESS • not saved","SAVE DELAYED • retrying","RECOVERED · progress may be missing"})do
  fold:Step(text,message)
  local height=hud.Size.Y.Offset
  assert(height==60 and height<normal and hud.Size.X.Offset==width,"Warning broke folded bounds")
  assert(fold.summary.Text==text and fold.summary.Visible,"Warning displaced active timer")
  assert(hud.Position==before,"Warning moved top-anchored phone card")
  local line
  for _,child in ipairs(hud:GetChildren())do
   if child.ClassName=="TextLabel" and child.Visible and child.Text==message then line=child;break end
  end
  assert(line and not line.Active and not line.Selectable,"Missing passive save alert")
  assert(not warning or warning==line,"Changing warning recreated label")
  warning=line
  local box=rect(line,width,height)
  assert(box.y==43 and inside(box,width,height) and separate(box,rect(fold.summary,width,height)),"Warning and timer overlap")
  assert(separate(box,rect(fold.plate,width,height)),"Warning overlaps toggle")
  local writes=line.writes
  fold:Step(text,message)
  assert(line.writes==writes,"Unchanged warning was rewritten")
 end
 fold:Step(nil,"SAVE DELAYED")
 assert(warning.Visible and warning.Text=="SAVE DELAYED","Empty objective hid the only save warning")
 fold:Step(text,nil)
 assert(not warning.Visible and hud.Size.Y.Offset==48 and hud.Position==before,"Clearing warning lost compact bounds")
 assert(fold.summary.Text==text and hud.HealthValue.Text=="22/111","Save recovery overwrote gameplay state")
end
local function layout(Fold)
 table.clear(nodes)
 local hud,button,base=luau.load(hudSource,{environment=env})()
 local calls=0
 local fold=Fold.new(hud,button,function()calls+=1 end)
 local toggle,summary=fold.button,fold.summary
 assert(toggle.Parent==hud and toggle.Name=="HudSize" and toggle.Selectable,"Missing accessible HUD toggle")
 assert(summary.Parent==hud and not summary.Selectable and not summary.Active,"Summary captures input")
 local function position(width)
  hud.Position=width==242 and rb.UDim2.new(0,14,1,-108) or rb.UDim2.fromOffset(14,64)
  if width==242 then base(false) else base(true,width) end
 end
 local startCount=#nodes
 assert(toggle.BackgroundTransparency==1 and not toggle.AutoButtonColor,"HUD control obscures status")
 for _,width in ipairs(widths)do
  position(width)
  local pos,size=hud.Position,hud.Size
  local health=assert(hud.HealthValue,"Missing player health value")
  local bar=assert(hud.HealthTrack,"Missing player health bar")
  health.Text="18/111"
  bar.Fill.Size=rb.UDim2.fromScale(.16,1)
  local children={"CoinValue","LevelBadge","XPTrack","Experience","AcademyIcon_progress"}
  for _,folded in ipairs({false,true,true,false})do
   position(width)
   fold:Layout(folded)
   local w,h=hud.Size.X.Offset,hud.Size.Y.Offset
   local hit=rect(toggle,w,h)
   assert(toggle.Visible and toggle.Active and toggle.Interactable,"Toggle unavailable")
   assert(inside(hit,w,h) and hit.w>=44 and hit.h>=44,"Toggle too small or outside card")
   assert(health.Visible and bar.Visible and health.Text=="18/111","Health disappeared or changed")
   assert(math.abs(bar.Fill.Size.X.Scale-.16)<1e-5,"Fold changed live health fill")
   assert(summary.Visible==folded,"Objective visibility did not follow card")
   for _,name in ipairs(children)do
    local child=assert(hud:FindFirstChild(name),"Missing HUD field "..name)
    assert(child.Visible~=folded,"Wrong visibility: "..name)
   end
   local handle=rect(fold.plate,w,h)
   assert(inside(handle,w,h),"Fold handle outside card")
   if folded then
    assert(w<=218 and w<=width and h==48,"Folded card outside reserved space")
    local text=rect(summary,w,h)
    assert(inside(text,w,h) and separate(text,handle),"Objective and toggle share space")
    assert(not summary.TextWrapped and not summary.Interactable,"Long summary can obscure controls")
    assert(hud.Position.X==pos.X and hud.Position.Y.Scale==pos.Y.Scale,"Fold moved the HUD to the opposite edge")
    if pos.Y.Scale==1 then
     assert(hud.Position.Y.Offset+h==pos.Y.Offset+size.Y.Offset,"Desktop bottom inset changed")
    else assert(hud.Position==pos,"Phone top inset changed") end
    local hp,incoming,track=rect(health,w,h),rect(hud.IncomingBeamHit,w,h),rect(bar,w,h)
    assert(inside(incoming,w,h) and inside(hp,w,h) and inside(track,w,h),"Combat data outside small card")
    assert(separate(hp,incoming) and separate(incoming,handle) and separate(track,handle) and separate(text,track),"Combat readout overlap")
    assert(health.TextSize>=12 and hp.w>=56 and incoming.w>=81,"Health or hit warning lost its label space")
    assert(hud.AcademyIcon_health.Visible==(w>=210),"Wrong compact cross visibility")
    fold:Step("Garden 1/3")
    local written=summary.writes
    for _=1,60 do fold:Step("Garden 1/3") end
    assert(summary.Text=="Garden 1/3" and summary.writes==written,"Unchanged summary was rewritten")
    fold:Step("Garden 2/3")
    assert(summary.Text=="Garden 2/3","Changed objective froze")
    fold:Step(nil)
    assert(summary.Text=="","Hidden objective stayed visible")
    health.Text="22/111";bar.Fill.Size=rb.UDim2.fromScale(.2,1)
    fold:Step("Dash 0/1 17s")
    assert(health.Text=="22/111" and math.abs(bar.Fill.Size.X.Scale-.2)<1e-5,"Timer update overwrote live health")
    -- Only top-anchored screens below 820px use the in-card warning.
    if pos.Y.Scale==0 then checkWarning(hud,fold,size.Y.Offset) end
    health.Text="18/111";bar.Fill.Size=rb.UDim2.fromScale(.16,1)
   else
    assert(hud.AcademyIcon_health.Visible,"Expansion did not restore health cross")
    assert(separate(rect(hud.CoinValue,w,h),handle),"Coin value behind fold handle")
    assert(hud.Position==pos and hud.Size==size,"Expanded HUD did not restore its normal bounds")
   end
  end
 end
 for _,width in {310,323,380,447} do
  position(184)
  fold:Layout(true,{X=width,Y=241},true)
  for _,alert in {false,true,false} do
   hud.IncomingBeamHit.Visible=alert
   fold:Step("Gates 1/4   90s","SAVE DELAYED • retrying")
   local w,h=hud.Size.X.Offset,hud.Size.Y.Offset
   assert(hud.Position.X.Offset+w<=width/2-18 and h<78,"Compact view obstructed centre aim")
   local line=rect(summary,w,h)
   assert(inside(line,w,h) and separate(line,rect(fold.warning,w,h)) and fold.warning.Text=="SAVE DELAYED","Folded objective obscures the save warning")
   assert(not alert or separate(line,rect(hud.IncomingBeamHit,w,h)),"Folded objective covers incoming damage")
  end
 end
 assert(#nodes==startCount,"Repeated layout leaked HUD objects")
 toggle.Activated:Fire()
 assert(calls==1,"Repeated layout changed toggle dispatch")
end

-- Exercise all three visit-local controls against one shared state. Extract
-- only the H handler here; the outer processed-input gate has its own suite.
local function controls(Fold)
 local hud,button=luau.load(hudSource,{environment=env})()
 local e=table.clone(env)
 e.hud=hud;e.button=button;e.HudFold=Fold;e.academy={}
 e.clientCheckpoint=function()return true end
 e.GuiService={};e.modal={};e.devPanel={};e.conversationPanel={}
 local read,toggle
 e.setting=function(key,_,_,get,change)
  assert(key=="CompactHUDMode","Unexpected HUD setting")
  read,toggle=get,change
 end
 local install=between(client," academy.folded=false"," local Slots=loadClientDependency")
 local setting=between(client,"  if academy.fold then\n   setting(", "  if not academy.hideMap then")
 local shortcut=between(client," if k==Enum.KeyCode.H and windowFocused"," if academy.quickSlots and academy.quickSlots:Input(")
 local press=luau.load(install..setting.."return function(k,inputType,windowFocused)\n"..shortcut.."end",{environment=e})()
 local tap=e.academy.fold.button.Activated
 local key=rb.Enum.KeyCode.H
 local input=rb.Enum.UserInputType.Keyboard
 assert(read()=="OFF","New visit inherited a compact setting")
 tap:Fire()
 assert(read()=="ON","Health button did not update Settings")
 toggle()
 assert(read()=="OFF","Settings did not restore the full card")
 local function blocked(name)assert(read()=="OFF","Blocked toggle: "..name)end
 e.modal.Visible=true;tap:Fire();blocked("modal tap");press(key,input,true);blocked("modal H");e.modal.Visible=false
 e.GuiService.MenuIsOpen=true;tap:Fire();blocked("system menu");e.GuiService.MenuIsOpen=false
 hud.Visible=false;tap:Fire();blocked("hidden card");hud.Visible=true
 e.devPanel.Visible=true;press(key,input,true);blocked("tools");e.devPanel.Visible=false
 e.conversationPanel.Visible=true;press(key,input,true);blocked("dialogue");e.conversationPanel.Visible=false
 press(key,input,false);blocked("unfocused H")
 press(key,rb.Enum.UserInputType.Gamepad1,true);blocked("non-keyboard H")
 press(key,input,true)
 assert(read()=="ON","Keyboard shortcut and Settings disagree")
end
local function objectives(Fold)
 local state={training="Rookie",combatChallenges={fighters=2},quests={}}
 local academy={}
 local function label(text)
  local value=Fold.Objective(state,config,academy,text)
  if value then
   assert(not value:find("[\r\n]") and value~="","Summary is not a single line")
  end
  return value
 end
 assert(not label(nil) and not label(""),"Empty tracker exposed a placeholder")
 assert(label("Train: Rookie\nFighters 2/3"):find("2/3",1,true),"Idle fighter count missing")
 academy.idleOffer="mar";assert(label("Mic optional\nFind Mar")=="Find Mar","Lost solo offer")
 academy.idleOffer="retry";assert(label("Time's up\n0/4 gates"):find("Nick"),"Lost retry action")
 academy.idleOffer=nil;academy.walkupCue="AIM & SPEAK"
 assert(label("Train")=="AIM & SPEAK","Walk-up hint replaced by idle training")
 academy.walkupCue=nil
 state.inWarZone=true;assert(not label("Train"),"Idle goal stole combat space");state.inWarZone=false
 local mode,distance,step="Follow the markers",17.8,"Ahead left"
 academy.guideSelection={kind="place",id="training"}
 academy.guideTarget={label="Rookie Training"}
 academy.guide={GetStatus=function(_,compact)assert(compact,"Expected a compact guide cue");return mode,distance,"SE",step end}
 local route=label("Train")
 assert(route==step,"Guide should show only the turn")
 step=nil
 assert(label("Train")=="Guide · SE","Missing fallback bearing")
 mode="Jump the chain";assert(label("Train"):find("Water",1,true),"Lost water warning")
 mode="Route unavailable";step=nil
 assert(label("Train"):find("unavailable",1,true),"Failed route advertised as active")
 mode="Arrived";assert(label("Train")=="Guide · Arrived","Arrival retained stale directions")
 academy.hideQuestHUD=true;academy.guideSelection.kind="quest"
 assert(not label("Train"),"Hidden quest route exposed")
 academy.hideQuestHUD=false
 academy.idleOffer="mar"
 local tested=0
 for _,q in ipairs(config.Quests)do
  if q.retired then continue end
  state.activeQuest=q.id
  local done=q.goal-1
  state.quests[q.id]={progress=done}
  state.questStep=guide.Step(q,done,false,false,"Find balls 0/3")
  state.questTime=0
  local summary=label(q.name.."\n"..state.questStep)
  local progress=q.id=="nick" and "0/3" or done.."/"..q.goal
  assert(summary:find(progress,1,true),"Progress hidden by route: "..q.id)
  tested+=1
 end
 for _,case in ipairs({{"delivery",90},{"sprint",25},{"nick",120}})do
  state.activeQuest=case[1]
  local q=config.GetQuest(case[1])
  state.questStep=guide.Step(q,0,true,true,"Dribble gates 2/4")
  for _,time in ipairs({case[2],14,1,.2,0})do
   state.questTime=time
   local summary=label(q.name)
   if case[1]~="delivery" then assert(summary:find("/",1,true),"Timer displaced progress") end
   if time>0 then
    assert(summary:find(math.ceil(time).."s",1,true),"Timer missing or rounded down")
   else assert(not summary:match("%d+s$"),"Expired countdown remained") end
  end
 end
 state.activeQuest="delivery"
 state.questTime=74
 local recipients={StageDelivery="music",LookoutDelivery="lookout",PierDelivery="pier"}
 for _,stop in ipairs(stops)do
  state.questStep=guide.Step(config.GetQuest("delivery"),0,true,false,nil,stop.name)
  local summary=label("Coffee")
  assert(summary:lower():find(recipients[stop.id],1,true) and summary:find("74s",1,true),"Missing recipient or countdown: "..stop.id)
 end
 mode="Jump the chain"
 local crossing=label("Coffee")
 assert(crossing:find("Water kills",1,true) and crossing:find("74s",1,true),"Chain warning or timer lost")
 mode="Arrived"
 state.activeQuest="nick"
 for _,stage in ipairs({{"Find balls 2/3","Balls 2/3",120},{"Dribble gates 3/4","Gates 3/4",90},{"Moving targets 4/5","Targets 4/5",120}})do
  state.questStep=guide.Step(config.GetQuest("nick"),0,false,false,stage[1])
  state.questTime=stage[3]
  local summary=label("Nick")
  assert(summary:find(stage[2],1,true) and summary:find(stage[3].."s",1,true),"Missing soccer stage or timer")
 end
 academy.guideSelection=nil;academy.guideTarget=nil;academy.hideQuestHUD=true
 assert(not label("Quest"),"Hidden active quest leaked")
 academy.hideQuestHUD=false;config.ResonanceLayout={}
 assert(not label("Quest"),"Hall inherited city objective")
 config.ResonanceLayout=nil
 return tested
end
-- Capture the shipping width gate and risk precedence, including the
-- transition to the separate saveNotice card on wider screens.
local function warningGate(Fold)
 local snippet=between(client,"local function hudNumber(","local trackedQuestText=")
  .."return function(nextData,width)\n data=nextData\n local viewport={X=width}\n"
  ..between(client," local progress=progressLabel(viewport.X<820)"," if xpText.Text~=progress")
  ..between(client,"  local risk=data.testSession","\n end").."\nend"
 local observed
 local academy={fold={Step=function(_,_,warning)observed=warning end}}
 local e={academy=academy,HudFold=Fold,Config={MaxLevel=100,ResonanceLayout=true},tracked={Text=""}}
 -- progressLabel captures the client data binding, just as it does in Play.
 local check=luau.load("local data\n"..snippet,{environment=e})()
 for _,case in ipairs({
  {{savingAvailable=false},"TEMPORARY"},
  {{testSession=true},"TEMPORARY"},
  {{savingDelayed=true},"DELAYED"},
  {{recoveryWarning=true},"RECOVERED"},
  {{savingAvailable=false,recoveryWarning=true},"UNSAVED"},
  {{savingDelayed=true,recoveryWarning=true},"DELAYED"},
 })do
  local data=case[1]
  data.level=1;data.xp=2;data.xpNext=71
  check(data,819)
  assert(observed and observed:find(case[2],1,true),"Fold lost narrow save status "..case[2])
  check(data,820)
  assert(not observed,"Duplicated wide save notice")
 end
 check({savingAvailable=true,level=1,xp=2,xpNext=71},320)
 assert(not observed,"Normal XP occupied the warning row")
end
local function loadFold(text)return luau.load(text,{environment=env})() end
local fold=loadFold(code)
layout(fold)
controls(fold)
warningGate(fold)
local count=objectives(fold)
local function control(old,replacement,run,reason)
 local a,b=code:find(old,1,true);assert(a,old)
 local ok,msg=pcall(run,loadFold(code:sub(1,a-1)..replacement..code:sub(b+1)))
 assert(not ok and tostring(msg):find(reason,1,true),"Missing fault detection: "..tostring(msg))
end
control("math.ceil(time)","math.floor(time)",objectives,"Timer missing or rounded down")
control("if value~=self.summary.Text then","if true then",layout,"Unchanged summary was rewritten")
control("h.Size=UDim2.fromOffset(width,48)","h.HealthValue.Visible=false;h.Size=UDim2.fromOffset(width,48)",layout,"Health disappeared")
control("show and 60 or 48","48",layout,"Warning broke folded bounds")
control("timer>0 and string.format","false and string.format",objectives,"Chain warning or timer lost")
print("PASS HudFold:",count,"city quests, three countdowns, delivery stops, chain, save warnings, health, width changes, callbacks and five fault injections (synthetic GUI)")

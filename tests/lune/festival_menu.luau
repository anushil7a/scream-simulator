-- Run from the checkout: lune run tests/lune/festival_menu.luau
-- Exercise the real deck, buttons and home routing with synthetic GUI events.
-- Native font fit, focus traversal, scrolling and safe areas still need Studio.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local path="src/StarterPlayer/StarterPlayerScripts/"
local function read(file)
 return (fs.readFile(file):gsub("\r",""))
end
local client=read(path.."Client.client.luau")
local source=read(path.."FestivalMenu.luau")
local config=read("src/ReplicatedStorage/Shared/Config.luau")
local function slice(text,a,b)
 local first=assert(text:find(a,1,true),a)
 return text:sub(first,assert(text:find(b,first+1,true),b)-1)
end
local function signal()
 local listeners={}
 return {
  Connect=function(_,callback)table.insert(listeners,callback)end,
  Fire=function(_,...)for _,callback in ipairs(listeners)do callback(...) end end,
 }
end
local function instance(class)
 local button=class=="TextButton"
 local n={ClassName=class,Visible=true,Active=button,Selectable=button,Interactable=true}
 if button then
  for _,event in ipairs({"Activated","SelectionGained","SelectionLost","MouseEnter","MouseLeave"})do
   n[event]=signal()
  end
 end
 return n
end
local env=table.clone(rb)
env.Instance={new=instance}
local catalog={MaxLevel=100,CompactCity=true}
luau.load(slice(config,"Config.Sounds = {","Config.Auras=")
 ..slice(config,"function Config.SoundForLevel(","function Config.GetQuest("),{environment={Config=catalog}})()

-- Leave non-home renderers out. Entry, gear shortcut, actual tab dispatch,
-- hidden-root guards and the Home back button come from the running client.
local wiring=[[
local modal,content,title,subtitle={Visible=false},{},{},{}
local GuiService={MenuIsOpen=false}
local function label()return {} end
local data={level=1,xp=2,xpNext=10,sound="TinyAah",coins=13}
local academy={gamepad=true,hideMap=Config.ResonanceLayout~=nil,gearUpgrade=function()end}
local tabs={Style={},Screams={},Quests={},Shop={},Settings={}}
if not academy.hideMap then tabs.Map={} end
local selected="Style"
local renderedTab,renderedMenuKey,render
local clientDestroyed=false
local function closeMenu()modal.Visible=false end
local buttonFeedback={show=function()end,play=function()end}
local FestivalButtons={Style=function()end}
local action={FireServer=function(_,kind)assert(kind=="ShopRefresh");academy.shopOpened=true end}
]]..slice(client,"local function button(parent,name,text,size,pos,callback,color)","\nend").."\nend\n"
 ..slice(client,"local function toggleTab(","local shop=button(")..[[
render=function()
 local sameTab=renderedTab==selected
 renderedTab=selected
]]..slice(client," if academy.deck then","\n if selected==\"Shop\" then")..[[

end
]]..slice(client," academy.deck=FestivalMenu.new(","\nend")..[[

return {academy=academy,modal=modal,content=content,gui=GuiService,tabs=tabs,data=data,
 toggle=toggle,render=render,tab=toggleTab,selected=function()return selected end,
 destroy=function()clientDestroyed=true end}
]]
local function mount(hall,code)
 local e=table.clone(env)
 e.Config=table.clone(catalog)
 if hall then e.Config.ResonanceLayout={} end
 e.FestivalMenu=luau.load(code,{environment=e})()
 return luau.load(wiring,{environment=e})()
end
local function routes(hall,code)
 local app=mount(hall,code)
 local deck=app.academy.deck
 local home=app.academy.homeButton
 local ids=hall and {"Screams","Quests","Style","Settings","Shop"} or {"Screams","Quests","Style","Map","Settings","Shop"}
 assert(#deck.cards==#ids and deck.first==deck.cards[1].button,"Missing destinations or first selection")
 assert(not deck.root.Visible and not home.Visible)
 app.toggle()
 assert(app.selected()=="Home" and deck.root.Visible and not app.content.Visible and not home.Visible)
 assert(app.gui.SelectedObject==deck.first,"Controller did not land on a visible card")
 for i,id in ipairs(ids)do
  local row=deck.cards[i]
  local b=row.button
  assert(b.Name=="Open"..id and b.Parent==deck.root and b.Visible and b.Active and b.Selectable and b.Interactable)
  assert(not row.art.Selectable and not row.name.Interactable and not row.detail.Active)
  if id=="Quests" then assert(row.name.Text==(hall and "DUELS & TRAVEL" or "QUESTS")) end
  local rest=row.stripe.Size.X.Scale
  for _,events in ipairs({{"SelectionGained","SelectionLost"},{"MouseEnter","MouseLeave"}}) do
   b[events[1]]:Fire()
   assert(row.stripe.Size.X.Scale>rest,"Missing focus highlight")
   b[events[2]]:Fire()
   assert(row.stripe.Size.X.Scale==rest,"Stale highlight")
  end
  b.SelectionGained:Fire();b.MouseEnter:Fire();b.MouseLeave:Fire()
  assert(row.stripe.Size.X.Scale>rest,"Mouse leave cleared controller focus")
  b.MouseEnter:Fire();b.SelectionLost:Fire()
  assert(row.stripe.Size.X.Scale>rest,"Selection loss cleared hover")
  b.MouseLeave:Fire()
  assert(row.stripe.Size.X.Scale==rest,"Highlight survived both inputs")
  for _,tab in pairs(app.tabs)do assert(not tab.Visible,"Home showed covered tabs") end
  local saved=rb.Vector2.new(0,24*i)
  deck.root.CanvasPosition=saved
  b.Activated:Fire()
  assert(app.selected()==id and not deck.root.Visible and app.content.Visible and home.Visible,"Wrong page "..id)
  deck.first.Activated:Fire()
  assert(app.selected()==id and app.modal.Visible,"Hidden card accepted input")
  assert(home.Size.X.Offset>=44 and home.Size.Y.Offset>=44)
  deck.root.CanvasPosition=rb.Vector2.new(0,48)
  home.Activated:Fire()
  assert(app.selected()=="Home" and deck.root.CanvasPosition==saved and app.gui.SelectedObject==b,"Back lost the activating tile or scroll position")
 end
 assert(app.academy.shopOpened,"Store did not request its normal refresh")
 app.tab("Rewards",true)
 assert(not deck.root.Visible and not home.Visible)
 app.toggle()
 app.academy.starterGearReady=true
 app.toggle()
 assert(app.selected()=="Style","Gear-ready shortcut was lost")
 app.toggle()
 app.academy.starterGearReady=false
 app.toggle()
 app.toggle()
 deck.first.Activated:Fire()
 assert(not app.modal.Visible,"Closed menu reopened itself")
 app.toggle()
 app.destroy()
 deck.first.Activated:Fire()
 assert(app.selected()=="Home","Disposed menu dispatched an action")
end
local sizes={{296,239},{296,620},{320,315},{424,128},{456,134},{500,240},{501,325},{502,325},
 {502,326},{540,299},{540,300},{540,469},{540,470},{620,390},{720,620},{296,239}}
local function geometry(deck,w,h)
 deck:Layout(w,h)
 local root=deck.root
 local width,height=root.Size.X.Offset,root.Size.Y.Offset
 local canvas=root.CanvasSize.Y.Offset
 assert(width>0 and height>0 and root.Position.X.Offset+width<=w and root.Position.Y.Offset+height<=h)
 if deck.hero.Visible then
  local hh=deck.hero.Size.Y.Offset
  local function start(label)return label.Position.Y.Scale*hh+label.Position.Y.Offset end
  local function finish(label)return start(label)+label.Size.Y.Scale*hh+label.Size.Y.Offset end
  assert(finish(deck.level)<=start(deck.song)+.01,"Level overlaps equipped style")
  assert(finish(deck.song)<=start(deck.next)+.01,"Equipped style overlaps next unlock")
  assert(finish(deck.next)<=hh*.89+.01,"Next unlock overlaps XP bar")
 end
 if w==502 and h==325 then
  assert(deck.hero.Visible and deck.hero.Size.Y.Offset==76,"Missing short progress panel")
 end
 if w==840 and h==760 then
  assert(deck.songFit.MaxTextSize==30 and deck.levelFit.MaxTextSize>=17,"Wide hero text undersized")
  assert(deck.cards[1].nameFit.MaxTextSize==25 and deck.cards[1].detailFit.MaxTextSize==18,"Spare tile space ignored")
 end
 local boxes={}
 for _,row in ipairs(deck.cards)do
  local b=row.button
  local x,y=b.Position.X.Offset,b.Position.Y.Offset
  local tw,th=b.Size.X.Offset,b.Size.Y.Offset
  assert(tw>=44 and th>=44,"Small touch target")
  assert(row.detail.Visible and row.detail.Size.X.Offset>=100,"Short tile lost action hint")
  assert(row.detail.Position.Y.Offset>=row.name.Position.Y.Offset+row.name.Size.Y.Offset,"Hint overlaps title")
  assert(x>=0 and y>=0 and x+tw<=width and y+th<=canvas,"Unreachable tile")
  assert(not deck.hero.Visible or y>=deck.hero.Size.Y.Offset+8,"Tile covered progress")
  for _,r in ipairs(boxes)do
   assert(x>=r.x2+8 or x+tw+8<=r.x or y>=r.y2+8 or y+th+8<=r.y,"Tile gap or overlap")
  end
  table.insert(boxes,{x=x,y=y,x2=x+tw,y2=y+th})
 end
 assert(boxes[#boxes].y2==canvas,"Trailing row lost on scroll")
 if h<150 then assert(canvas>height,"Short screen must scroll") end
 return table.concat({width,height,canvas,boxes[1].x2,boxes[1].y2},":")
end
local function progress(deck)
 local data={level=2,coins=70,pveStance="Focus",quests={first={progress=1}}}
 local cfg=table.clone(catalog)
 cfg.Quests={{id="first",goal=1}}
 deck:Progress(data,cfg,true)
 assert(deck.cards[1].detail.Text=="Next · Echo Pop","Expected next beam on short tile")
 if not deck.hall then
  assert(deck.cards[2].detail.Text=="Claim reward" and deck.cards[3].detail.Text=="Focus equipped")
  data.quests.first.claimed=true;data.activeQuest="other"
  deck:Progress(data,cfg,false)
  assert(deck.cards[2].detail.Text=="Continue task" and deck.cards[4].detail.Text=="Find objective")
 else
  assert(deck.cards[2].detail.Text=="Duel or return" and deck.cards[3].detail.Text~="Focus equipped")
 end
 for level=1,100 do
  local equipped=catalog.SoundForLevel(level)
  deck:Progress({level=level,xp=48,xpNext=120,coins=135,sound=equipped.id},catalog)
  assert(deck.level.Text:find("LEVEL "..level.." ",1,true) and deck.level.Text:find("135",1,true))
  assert(deck.song.Text==equipped.name)
  local nextLevel=(math.floor(level/10)+1)*10
  if level==100 then
   assert(deck.next.Text:find("unlocked",1,true) and deck.fill.Size.X.Scale==1)
  else
   assert(deck.next.Text:find(tostring(nextLevel),1,true) and deck.next.Text:find(catalog.SoundForLevel(nextLevel).name,1,true))
   assert(math.abs(deck.fill.Size.X.Scale-.4)<1e-5,"Incorrect XP fraction")
  end
 end
 deck:Progress({level=29,sound="TinyAah",xp=-3,xpNext=0},catalog)
 assert(deck.song.Text=="Tiny Aah" and deck.fill.Size.X.Scale==0,"Equipped beam or XP floor lost")
 deck:Progress({level=70,sound="unknown",xp=8,xpNext=0},catalog)
 assert(deck.song.Text==catalog.Sounds[1].name and deck.fill.Size.X.Scale==1)
 deck:Progress({},catalog)
 assert(deck.fill.Size.X.Scale==0 and deck.level.Text:find("LEVEL 1 ",1,true))
end
local function motion(deck)
 local function sample(t,still)
  deck:Step(t,still)
  return deck.bars[1].Size.Y.Scale
 end
 deck:Layout(720,620)
 deck.root.Visible=true
 local live=sample(1,false)
 assert(sample(1.01,false)==live,"Animation ignored throttle")
 local still=sample(1.02,true)
 assert(sample(3,true)==still and sample(4,true)==still,"Reduced motion drift")
 local resumed=sample(5,false)
 assert(resumed~=still,"Motion did not resume")
 deck.root.Visible=false
 assert(sample(6,false)==resumed,"Closed menu kept animating")
 deck.root.Visible=true
 deck:Layout(296,620)
 assert(sample(7,false)==resumed,"Hidden bars kept animating")
 deck:Layout(720,128)
 assert(sample(8,false)==resumed,"Hidden progress kept animating")
end
for _,hall in ipairs({false,true})do
 routes(hall,source)
 local deck=mount(hall,source).academy.deck
 local first=geometry(deck,296,239)
 geometry(deck,840,760)
 for _,size in ipairs(sizes)do geometry(deck,size[1],size[2]) end
 assert(geometry(deck,296,239)==first,"Resize failed to restore layout")
 progress(deck)
 motion(deck)
end
local function control(old,new,reason,run)
 local a,b=source:find(old,1,true)
 assert(a,old)
 local ok,err=pcall(run,source:sub(1,a-1)..new..source:sub(b+1))
 assert(not ok and tostring(err):find(reason,1,true),tostring(err))
end
control("modal.Visible and root.Visible","modal.Visible","Hidden card accepted input",function(code)routes(false,code)end)
control("hovered=false;light(focused)","hovered=false;light(false)","Mouse leave cleared controller focus",function(code)routes(true,code)end)
control("focused=false;light(hovered)","focused=false;light(false)","Selection loss cleared hover",function(code)routes(false,code)end)
control("hero<105 or w<420","w<420","Equipped style overlaps next unlock",function(code)geometry(mount(false,code).academy.deck,502,325)end)
control("math.max(48,","math.max(20,","Small touch target",function(code)geometry(mount(false,code).academy.deck,424,128)end)
control("still and 0 or t*3.2","t*3.2","Reduced motion drift",function(code)
 motion(mount(false,code:gsub("still and self.static or ","")).academy.deck)
end)
print("PASS FestivalMenu: both worlds,",#sizes,"layout cases each, all 100 levels, controller/mouse callbacks, lifecycle, reduced motion and six negative controls (mock GUI)")

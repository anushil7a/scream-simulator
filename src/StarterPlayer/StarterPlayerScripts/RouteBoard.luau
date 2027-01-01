-- Location browser. A selected pin is a preview. Only Guide commits a route.
local Board={}
local rgb,px=Color3.fromRGB,UDim2.fromOffset
local ink,tile,mint,gold,white=rgb(12,25,48),rgb(31,54,92),rgb(100,232,217),rgb(255,205,106),rgb(239,246,255)
local filters={"Training","Bosses","Activities","Travel"}
local expeditionFilters={"Training","Bosses","Activities","Travel","Survey"}

local function matches(route,item)
 return route and route.kind==item.kind and route.id==item.id
end

local function surveyState(player,info)
 if info.landmark then return "Landmark" end
 local key="SurveyedRegion"..info.index
 if player:GetAttribute(key)==true then
  if info.site.boss and player:GetAttribute("ClearedSurvey"..info.index)==true then return "Cleared" end
  return "Attuned"
 end
 return player:GetAttribute("Seen"..key)==true and "Discovered" or "Find crystal"
end

local function updateSurveys(items,player)
 local changed,attuned,total=false,0,0
 for _,item in ipairs(items) do
  local info=item.survey
  local status=surveyState(player,info)
  if not info.landmark then total+=1 end
  local bound=status=="Cleared" or status=="Attuned"
  if bound then attuned+=1 end
  if item.status==status then continue end
  changed=true;item.status=status;item.bound=bound
  if info.landmark then
   item.note="Pier path";item.tip="Follow the pier to the spur. Continue along the timber deck to Tideglass Grotto."
  elseif bound then
   item.note="Dial open\nat Nexus"
   item.tip="Use the "..info.site.dial.." dial at Nexus to return this visit."
   if status=="Attuned" and info.site.boss then item.tip..=" Hold the crystal again for the boss guide." end
  else
   local crossing=info.site.boss=="conductor"
   item.note=crossing and "Jump chains\nAvoid water" or "Hold crystal\nto attune"
   item.tip=(crossing and "Jump the gold-edged chains. Water is fatal. " or "")
    .."Hold the crystal to unlock its Nexus return dial for this visit."
  end
 end
 return changed,attuned,total
end

function Board.Groups(api,data,now)
 local groups={Training={},Bosses={},Activities={},Travel={},Survey={}}
 local best,active,quest
 local function add(group,kind,id,name,level)
  local target=api.resolveGuide(kind,id)
  if not target or not target.position then return end
  local item={kind=kind,id=id,name=name or target.label,position=target.position,group=group,level=level}
  table.insert(groups[group],item)
  if matches(api.guideSelection,item) then active=item end
  return item
 end
 local training=add("Training","place","training")
 add("Training","speaker","sound-check","Sound check")
 for _,boss in ipairs(api.BossCatalog.Entries) do
  local item=add("Bosses","boss",boss.id,boss.shortName or boss.name,boss.level)
  local deadline=(data.bossRewardDeadlines or {})[boss.id]
  if item and boss.level<=data.level and (not deadline or deadline<=now) then best=item end
  if item then item.nameLong=boss.name;item.deadline=deadline;item.attack=boss.attack end
 end
 if data.activeQuest then quest=add("Activities","quest",data.activeQuest,"Current quest") end
 for _,id in ipairs({"volley","dash","pitch","gardens","market","coast","arena"}) do
  add("Activities","place",id,id=="arena" and "Stadium" or nil)
 end
 add("Travel","place","hall_portal","Hall portal")
 add("Travel","place","spawn","Spawn")
 add("Travel","place","amphitheatre","Amphitheatre")
 -- Use the generated, compacted approach positions. No cloned world
 -- coordinates and no discovery checks here can grant a return route.
 for _,place in ipairs(api.NavigationCatalog.Places) do
  local info=place.survey
  if not info then continue end
  local item=add("Survey","place",place.id,info.site and info.site.dial or "Timber spur")
  if item then
   item.survey=info;item.nameLong=info.site and info.site.name or place.label
  end
 end
 local guide=api.guideSelection
 if guide and not active then add("Activities",guide.kind,guide.id,api.guideTarget and api.guideTarget.label) end
 local nextGoal=active or quest or best or training
 local saved=api.routeBrowse
 if saved and saved.guide==guide and saved.quest==data.activeQuest then
  for _,entry in ipairs(groups[saved.group] or {}) do
   if matches(saved,entry) then return groups,entry,nextGoal end
  end
 end
 return groups,nextGoal,nextGoal
end

-- Leave 44px square hit areas completely separate, even for two venues
-- sharing an entrance. Leader lines keep displaced pins geographically exact.
function Board.Place(width,height,used,x,y)
 local best,choice,dx,dy=math.huge,nil,nil,nil
 local cols,rows=math.floor(width/45),math.floor(height/45)
 for col=1,cols do
  for row=1,rows do
   local key=(col-1)*rows+row
   if not used[key] then
    local cx,cy=(col-.5)*width/cols,(row-.5)*height/rows
    local score=(x-cx)^2+(y-cy)^2
    if score<best then
     best,choice,dx,dy=score,key,cx,cy
    end
   end
  end
 end
 assert(dx,"Map too small for filtered pins")
 used[choice]=true
 return dx,dy
end

function Board.Layout(width:number,height:number,ratio:number)
 local wide=width>=462
 local w,h=width-12,height-12
 local listReserve=if wide then 296 else 106
 local availableHeight=if wide then h else h-152
 local mapHeight=if wide then h else math.min(availableHeight,245)
 local mw=math.floor(math.min(w-listReserve,math.max(135,mapHeight*ratio),350))
 local mh=math.min(math.floor(mw/ratio),availableHeight)
 if mw<135 or mh<135 or h<146 then return nil end
 local x=mw+14
 local side=w-mw-8
 local top=wide and 6 or 56
 local bottom=wide and height-50 or top+mh-44
 return {wide=wide,mw=mw,mh=mh,projection=math.min(mw,mh*ratio),mx=6,my=wide and math.floor((height-mh)/2) or top,
  fx=wide and x or 6,fw=wide and side or w,side=side,x=x,top=top,bottom=bottom,
  lx=wide and x or 6,ly=wide and 56 or top+mh+6,lw=wide and side or w,
  lh=wide and h-100 or h-mh-56}
end

local tips={
 training="Follow the glove to your training pad. Dodge the warning, then hold your beam on the fighter.",
 ["sound-check"]="Aim at the gold speaker by the fountain. Hold your beam on its ring for one second.",
 hall_portal="Follow the twin arches to the portal for Resonance Hall. Travel opens ten seconds after combat.",
 spawn="Return to the fountain in Nexus City for training, the practice speaker and the portal.",
 volley="Serve with your beam. Find the landing ring and trade three returns with a partner in Duo.",
 pitch="Meet Nick on the soccer pitch. Try the practice goal before taking on his challenges.",
 dash="Find the starting post on the west end. After claiming the race, return to beat your best time.",
 gardens="Visit Mar for gardening and beach tasks. Watch for the marked PvP boundary.",
 market="Find Pau at the café and pick up a delivery. Check the objective for your stop.",
 coast="Walk the promenade to the beach and discover the coastal activities.",
 arena="Enter the stadium and look for Aurelia. Boss rewards unlock at level 20.",
 amphitheatre="Take the entrance past the speaker towers to Typhon’s arena.",
}
local function proximity(ui,item)
 local character=ui.player and ui.player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if not root then return "" end
 local d=item.position-root.Position
 return d.X*d.X+d.Z*d.Z<=100*100 and "  ·  Nearby" or ""
end

-- Keep a stable inspector alongside the geographic panel. Compact views use
-- the same preview and Guide button, without the extra descriptive block.
local function details(api,ui,c,L,available)
 if available<112 then return end
 local height=available-8
 local panel=ui.frame(c,"Destination",px(L.lw-4,height),px(L.lx,L.ly+L.lh-height),ink)
 local roomy=height>=228
 local tall=height>=280
 local inset=roomy and 18 or 12
 local function words(name,y,h,size,color)
  local l=ui.label(panel,"",px(L.lw-4-2*inset,h),px(inset,y),size,color)
  l.Name=name;l.TextTruncate=Enum.TextTruncate.AtEnd
  return l
 end
 local header=words("Region",inset-3,20,12,mint)
 header.Font=Enum.Font.GothamBold
 local y=roomy and height-137 or 32
 local name=words("DestinationName",y,roomy and 46 or 24,roomy and 21 or 15,white)
 name.Font=Enum.Font.GothamBold
 local help=words("Tip",y+(roomy and 48 or 25),roomy and 72 or height-y-31,roomy and 15 or 13,rgb(205,221,245))
 help.TextYAlignment=Enum.TextYAlignment.Top
 local badge,tones={},nil
 if roomy then
  tones={}
  local center=(y+38)*.5
  local max=math.min(y-45,tall and 105 or 66)
  local pitch=(L.lw-2*inset)/36
  for i=-17,17 do
   local size=math.max(4,max*(.16+.66*(math.sin(i*.55)^2)+.13*math.cos(i*.8)))
   local bar=ui.frame(panel,"Wave",px(math.max(2,pitch*.45),size),px(L.lw*.5+i*pitch,center),math.abs(i)<=5 and gold or mint)
   bar.AnchorPoint=Vector2.new(.5,.5)
   bar.BackgroundTransparency=.1+math.abs(i)*.034
   table.insert(tones,bar)
  end
  if api.RouteEmblems and api.RouteEmblems.icon then
   for _,id in {"training","hall_portal"} do
    badge[id]=api.RouteEmblems.icon(panel,id,px(L.lw*.5,center),px(max,max),2)
   end
  end
 end
 local function refresh(item)
  header.Text=string.upper(item.group)..proximity(ui,item)
 end
 return function(item)
  refresh(item)
  name.Text=item.nameLong or item.name
  local text=item.tip or tips[item.id] or "Follow your guide to the next step of your objective."
  if item.level then
   text=string.format("Watch for %s. Rewards require level %d and 5%% of the boss’s health in damage.",item.attack,item.level)
  elseif item.kind~="place" and item.kind~="speaker" then
   text=item.kind=="quest" and "Continue your current objective. The guide follows the next location." or "Follow your guide to meet the resident."
  end
  help.Text=text
  if tones then
   for id,icon in pairs(badge) do icon.Visible=item.id==id end
   for index,bar in ipairs(tones) do bar.Visible=not badge[item.id] or math.abs(index-18)*((L.lw-2*inset)/36)>badge[item.id].Size.X.Offset*.6 end
  end
 end,panel,refresh
end

function Board.Draw(api,data,city,ui,layout,travel)
 local card,button,label,frame=ui.card,ui.button,ui.label,ui.frame
 local groups,current,recommended=Board.Groups(api,data,workspace:GetServerTimeNow())
 local surveys=groups.Survey
 local categories=#surveys>0 and expeditionFilters or filters
 local c=card(ui.height)
 c.Name="RouteBoard"
 if data.cityCrestPass then
  c.Name="CityCrestMap"
  ui.crest(c,{frame=frame,label=label})
  local surface=frame(c,"Routes",UDim2.new(1,0,1,-38),px(0,38))
  surface.BackgroundTransparency=1
  c=surface
 end
 local L=layout
 local holder=frame(c,"MapHolder",px(L.mw,L.mh),px(L.mx,L.my))
 local view=city.create(holder,true)
 view.dot.ZIndex=10
 if L.wide and L.my>=44 then
  local heading=label(c,"NEXUS CITY     /     N ↑",px(L.mw,28),px(6,L.my-36),14,mint)
  heading.Font=Enum.Font.GothamBold;heading.TextXAlignment=Enum.TextXAlignment.Center
  local legend=label(c,"Gold • You      Red • PvP",px(L.mw,32),px(6,L.my+L.mh+6),13,gold)
  legend.TextXAlignment=Enum.TextXAlignment.Center
 end
 if city.Chart then city.Chart(view,L.mw,L.mh) end
 local rail=Instance.new("ScrollingFrame")
 rail.Name="RouteList";rail.Size=px(L.lw,L.lh);rail.Position=px(L.lx,L.ly)
 rail.BackgroundTransparency=1;rail.BorderSizePixel=0;rail.ScrollBarThickness=4
 rail.ScrollBarImageColor3=mint;rail.ScrollingDirection=Enum.ScrollingDirection.Y;rail.Parent=c
 local selectedTitle=label(c,"",px(L.side,L.wide and 44 or L.mh-96),px(L.x,L.wide and L.bottom or L.top),13,white)
 selectedTitle.Name="RouteTitle";selectedTitle.Font=Enum.Font.GothamBold
 selectedTitle.TextXAlignment=Enum.TextXAlignment.Center;selectedTitle.TextTruncate=Enum.TextTruncate.AtEnd
 local function apply()
  if api.routeBrowse.guide~=api.guideSelection then ui.redraw();return end
  if matches(api.guideSelection,current) then
   api.clearGuide();ui.redraw()
  elseif api.resolveGuide(current.kind,current.id) then
   api.selectGuide(current.kind,current.id)
   api.routeBrowse.guide=api.guideSelection
   ui.close()
  end
 end
 local guide=button(c,"RouteGuide","GUIDE",px(L.side,44),px(L.x,L.bottom),apply,mint)
 guide.TextColor3=ink
 local medals
 if api.partyWorld then
  medals=button(c,"MasteryBook","",px(104,44),px(L.x,L.bottom),function() api.openParty(true) end,tile)
  medals.TextSize=12;medals.TextWrapped=true
  local function refresh()
   local count=ui.playerGui:GetAttribute("MasteryWeekly")
   medals.Text="MASTERY\nWeekly "..(count or "–").."/3"
  end
  refresh()
  local listener=ui.playerGui:GetAttributeChangedSignal("MasteryWeekly"):Connect(refresh)
  medals.Destroying:Connect(function() listener:Disconnect() end)
 end
 local jump=travel and travel:FindFirstChild("WorldTravel")
 if jump then
  jump.Parent=c;travel:Destroy()
  jump.Text="TRAVEL TO\nPVP ARENA";jump.TextSize=12
 end
 local key=label(c,"You • Gold\nPvP • Red",px(L.side,44),px(L.x,L.bottom-49),12,gold)
 key.TextXAlignment=Enum.TextXAlignment.Center
 local chips,rows,marks,facets={},{},{},{}
 local layer,panel,show,refresh
 local function selectItem(item,bring)
  current=item
  local group=item.group
  api.routeBrowse={group=group,kind=item.kind,id=item.id,guide=api.guideSelection,quest=data.activeQuest}
  local extra=item.id=="hall_portal" and jump or group=="Bosses" and medals or nil
  if medals then medals.Visible=extra==medals end
  if jump then jump.Visible=extra==jump end
  local tail=L.wide and extra and 106 or 0
  local actionWidth=L.wide and math.min(118,math.floor((L.side-tail)*.44)) or L.side
  local gx=L.x+L.side-actionWidth
  guide.Position=px(gx,L.bottom);guide.Size=px(actionWidth,44)
  if extra then
   extra.Position=L.wide and px(gx-tail,L.bottom) or px(L.x,L.bottom-49)
   extra.Size=px(L.wide and tail-6 or L.side,44)
  end
  key.Visible=not extra and not L.wide
  if L.wide then selectedTitle.Size=px(L.side-actionWidth-tail-3,44) end
  local active=matches(api.guideSelection,item)
  guide.Text=active and "CLEAR" or "GUIDE";guide.BackgroundColor3=active and gold or mint
  local locked=item.deadline and item.deadline>workspace:GetServerTimeNow()
  key.Text=item.note or "You • Gold\nPvP • Red"
  local hint=item.status or active and "Guiding" or locked and "Reward locked" or item.level and ("Rewards "..item.level.."+") or item==recommended and "Suggested" or "Selected"
  selectedTitle.Text=show and L.wide and string.upper(hint) or item.name.."\n"..hint
  if show then show(item) end
  local chosen=rows[item]
  for entry,row in pairs(rows) do
   local on=entry==item
   if entry.survey then
    row.Text=entry.number.."  "..entry.name.."\n"..entry.status
    local facet=facets[entry]
    if facet then
     facet.BackgroundColor3=entry.bound and mint or entry.survey.site.color
     facet.BackgroundTransparency=entry.bound and 0 or .25
     facet.Rotation=entry.bound and 0 or 45
    end
   end
   row.BackgroundColor3=on and rgb(32,99,117) or tile
   row.TextColor3=on and mint or white
   marks[entry].BackgroundColor3=on and mint or ink
   marks[entry].TextColor3=on and ink or white
   marks[entry].ZIndex=on and 8 or 7
  end
  for id,b in pairs(chips) do
   b.BackgroundColor3=id==group and gold or tile
   b.TextColor3=id==group and ink or white
   b.NextSelectionDown=chosen
  end
  ui.tab.NextSelectionDown=chips[group]
  guide.NextSelectionUp=chosen;guide.NextSelectionLeft=extra or chosen
  if extra then extra.NextSelectionRight=guide;extra.NextSelectionUp=chosen;extra.NextSelectionLeft=chosen end
  if bring then
   local top=chosen.Position.Y.Offset
   rail.CanvasPosition=Vector2.new(0,math.clamp(rail.CanvasPosition.Y,math.max(0,top+44-L.lh),top))
  end
 end

 local function syncSurveys()
  local changed,count,total=updateSurveys(surveys,ui.player)
  if changed then chips.Survey.Text="Survey\n"..count.."/"..total end
  return changed
 end
 view.refreshRoute=function()
  if not ui.alive() then return end
  if syncSurveys() and current.group=="Survey" then selectItem(current,false)
  elseif refresh then refresh(current) end
 end

 local function browse(group,preferred)
  if layer then layer:Destroy() end
  layer=frame(view.map,"Pins",px(L.mw,L.mh),px((L.projection-L.mw)*.5,0));layer.BackgroundTransparency=1;layer.ZIndex=6
  for _,row in pairs(rows) do row:Destroy() end
  table.clear(rows);table.clear(marks);table.clear(facets)
  local items=groups[group]
  local used={}
  local cols=L.lw>=270 and (#items>2 or L.lh<150) and 2 or 1
  local span=math.floor((L.lw-4)/cols)
  local height=math.ceil(#items/cols)*49-5
  if panel then panel:Destroy() end
  show,panel,refresh=details(api,ui,c,L,L.lh-height)
  rail.Size=px(L.lw,math.min(L.lh,height))
  rail.CanvasPosition=Vector2.zero
  rail.CanvasSize=px(0,height)
  for index,item in ipairs(items) do
   local coord=city.Project(item.position.X,item.position.Z)
   local tx,ty=coord.X.Scale*L.projection+(L.mw-L.projection)*.5,coord.Y.Scale*L.mh
   local x,y=Board.Place(L.mw,L.mh,used,tx,ty)
   local delta=Vector2.new(x-tx,y-ty)
   if delta.Magnitude>11 then
    local line=frame(layer,"Leader",px(delta.Magnitude,2),px((tx+x)*.5,(ty+y)*.5),ink)
    line.AnchorPoint=Vector2.new(.5,.5);line.Rotation=math.deg(math.atan2(delta.Y,delta.X));line.ZIndex=6
    local anchor=frame(layer,"Waypoint",px(6,6),px(tx-3,ty-3),ink)
    anchor.ZIndex=6
   end
   local tag=tostring(index)
   item.number=tag
   local key=item.kind=="place" or item.kind=="boss" or item.kind=="speaker"
   local suffix=key and item.id or item.kind.."_"..item.id
   local pin=button(layer,"RoutePin_"..suffix,"",px(44,44),px(x-22,y-22),function()
    if rows[item] then selectItem(item,true) end
   end)
   pin.BackgroundTransparency=1;pin.Selectable=false;pin.ZIndex=7
   if item.survey and item.survey.site then
    local crystal=Instance.new("Frame")
    crystal.Name="Shard";crystal.Size=px(26,26);crystal.Position=px(9,9)
    crystal.BorderSizePixel=0;crystal.ZIndex=6;crystal.Parent=pin
    facets[item]=crystal
   end
   local mark=label(pin,tag,px(23,23),px(10,10),13,white)
   mark.Font=Enum.Font.GothamBold;mark.TextXAlignment=Enum.TextXAlignment.Center
   mark.BackgroundTransparency=0;mark.BorderSizePixel=0
   local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=mark
   local edge=Instance.new("UIStroke");edge.Color=item.level and rgb(224,182,255) or gold;edge.Thickness=1.5
   edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;edge.Parent=mark
   local name=item.level and item.name.." · "..item.level or item.name
   local row=button(rail,"RouteRow_"..suffix,tag.."   "..name,px(span-5,44),
    px((index-1)%cols*span,math.floor((index-1)/cols)*49),function()
     if not rows[item] then return end
     selectItem(item,false)
     if api.gamepad then ui.gui.SelectedObject=guide end
    end)
   row.TextSize=(span<173 or item.survey) and 12 or 14;row.TextWrapped=true
   row.SelectionGained:Connect(function()
    if rows[item]==row and row.Parent and ui.alive() then selectItem(item,true) end
   end)
   rows[item]=row;marks[item]=mark
  end
  for index,item in ipairs(items) do
   local row=rows[item]
   row.NextSelectionUp=rows[items[index-cols]] or chips[group]
   row.NextSelectionDown=rows[items[index+cols]] or guide
   row.NextSelectionLeft=rows[items[index-1]] or chips[group]
   row.NextSelectionRight=rows[items[index+1]] or guide
  end
  local suggested=if recommended and recommended.group==group then recommended else nil
  selectItem(preferred or suggested or items[1],true)
 end
 local pitch=(L.fw+4)/#categories
 local short={Training="Train",Bosses="Boss",Activities="Play"}
 for index,group in ipairs(categories) do
  local caption=pitch<74 and short[group] or group
  local chip=button(c,"RouteFilter_"..group,caption,px(pitch-4,44),px(L.fx+(index-1)*pitch,6),function()
   if current.group~=group then browse(group) end
   if api.gamepad then ui.gui.SelectedObject=rows[current] end
  end)
  chip.TextSize=pitch>=94 and 14 or 12
  if pitch<74 then
   chip.TextScaled=true
   local fit=Instance.new("UITextSizeConstraint")
   fit.MinTextSize=10;fit.MaxTextSize=12;fit.Parent=chip
  end
  chip.NextSelectionUp=ui.tab
  chips[group]=chip
 end
 for index,group in ipairs(categories) do
  local chip=chips[group]
  chip.NextSelectionLeft=chips[categories[index-1]]
  chip.NextSelectionRight=chips[categories[index+1]]
 end
 syncSurveys()
 browse(current.group,current)
 return view
end
return Board

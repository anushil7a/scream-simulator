-- North is -Z. Use the selected world's bounds; retain the archived-city projection when disabled.
local Config=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local CityMap={}
local gold=Color3.fromRGB(255,205,111)
local cream=Color3.fromRGB(239,244,240)
local function box(parent,name,x,z,w,h,color)
 local f=Instance.new('Frame');f.Name=name;f.BorderSizePixel=0;f.BackgroundColor3=color
 f.Position=UDim2.fromScale(x,z);f.Size=UDim2.fromScale(w,h);f.Parent=parent;return f
end
local function text(parent,value,size,color)
 local t=Instance.new('TextLabel');t.BackgroundTransparency=1;t.Size=UDim2.fromScale(1,1)
 t.Font=Enum.Font.GothamBold;t.Text=value;t.TextSize=size;t.TextColor3=color or cream;t.Parent=parent;return t
end
local function position(x,z)
 local minimum=Config.CompactCity and Config.MapMin
 local maximum=Config.CompactCity and Config.MapMax
 local minX,minZ=minimum and minimum.X or -720,minimum and minimum.Z or -600
 local width,depth=maximum and maximum.X-minX or 1440,maximum and maximum.Z-minZ or 1200
 return UDim2.fromScale(math.clamp((x-minX)/width,0,1),math.clamp((z-minZ)/depth,0,1))
end
CityMap.Project=position
CityMap.aspectRatio=Config.CompactCity and (Config.MapMax.X-Config.MapMin.X)/(Config.MapMax.Z-Config.MapMin.Z) or 1.2
local arenaStart=position(Config.ZoneMin.X,Config.ZoneMin.Z)
local arenaEnd=position(Config.ZoneMax.X,Config.ZoneMax.Z)
local arenaX,arenaZ=arenaStart.X.Scale,arenaStart.Y.Scale
local arenaWidth,arenaHeight=arenaEnd.X.Scale-arenaX,arenaEnd.Y.Scale-arenaZ
CityMap.arenaPercent=math.floor(arenaWidth*arenaHeight*100+.5)
local CompactLayout=Config.CompactCity and require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CompactLayout"))
local landmarks=CompactLayout and CompactLayout.MapLandmarks or {
 {name='1 · Plaça del Sol / spawn',x=-600,z=240},
 {name='2 · Rambla gardens',x=-360,z=240},
 {name='3 · Basilica',x=120,z=-240},
 {name='4 · Market',x=120,z=0},
 {name='5 · Old town',x=600,z=0},
 {name='6 · Beach & promenade',x=0,z=515},
 {name='7 · Timber pier',x=525,z=537},
 {name='8 · Training fighters',x=-320,z=545},
}
-- Locations use the same static catalog as the server encounters.
local bosses=CompactLayout and require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BossCatalog")).Entries or {}
-- A boss and its venue share one map pin at identical world coordinates.
local sharedPin,siteName={},{}
for i,v in ipairs(landmarks) do
 for j,boss in ipairs(bosses) do
  if v.x==boss.x and v.z==boss.z then
   sharedPin[i]=true
   siteName[j]=v.name:gsub("^%d+ ","")
  end
 end
end
local trainingBadges={
 TrainingPad1={label="L1",color=Color3.fromRGB(111,196,180)},
 TrainingPad2={label="L25",color=Color3.fromRGB(219,120,94)},
 TrainingPad3={label="L60",color=Color3.fromRGB(240,192,89)},
}
-- The exact server footprint is projected, never expanded to its bounding box.
-- Exterior segments come from the shared union, so clipped safe corridors have no false seams.
function CityMap.GardenPvp(map,compact)
 if not CompactLayout then return end
 for index,rect in ipairs(CompactLayout.GardenPvpRects or {}) do
  local start=position(rect.minX,rect.minZ);local finish=position(rect.maxX,rect.maxZ)
  local fill=box(map,'GardenPvp_'..index,start.X.Scale,start.Y.Scale,
   finish.X.Scale-start.X.Scale,finish.Y.Scale-start.Y.Scale,Color3.fromRGB(205,69,67))
  fill.BackgroundTransparency=.6;fill.ZIndex=2;fill.Active=false;fill.Selectable=false;fill.Interactable=false
 end
 for index,edge in ipairs(CompactLayout.GardenPvpEdges or {}) do
  local start=position(math.min(edge.x1,edge.x2),math.min(edge.z1,edge.z2))
  local finish=position(math.max(edge.x1,edge.x2),math.max(edge.z1,edge.z2))
  local line=box(map,'GardenPvpEdge_'..index,start.X.Scale,start.Y.Scale,0,0,Color3.fromRGB(250,143,128))
  local thickness=compact and 1 or 2
  if edge.x1==edge.x2 then
   line.AnchorPoint=Vector2.new(.5,0);line.Size=UDim2.new(0,thickness,finish.Y.Scale-start.Y.Scale,0)
  else
   line.AnchorPoint=Vector2.new(0,.5);line.Size=UDim2.new(finish.X.Scale-start.X.Scale,0,0,thickness)
  end
  line.ZIndex=3;line.Active=false;line.Selectable=false;line.Interactable=false
 end
end
function CityMap.create(parent,compact)
 local map=box(parent,'CityMap',.5,.5,1,1,Color3.fromRGB(47,69,69));map.AnchorPoint=Vector2.new(.5,.5)
 local ratio=Instance.new('UIAspectRatioConstraint');ratio.AspectRatio=CityMap.aspectRatio;ratio.AspectType=Enum.AspectType.FitWithinMaxSize;ratio.Parent=map
 if CompactLayout then
  local mapCorner=Instance.new('UICorner');mapCorner.CornerRadius=UDim.new(0,4);mapCorner.Parent=map
  local mapBorder=Instance.new('UIStroke');mapBorder.Name='MapBorder';mapBorder.Color=Color3.fromRGB(115,148,148);mapBorder.Thickness=1;mapBorder.Transparency=.35;mapBorder.Parent=map
 end
 box(map,'Arena',arenaX,arenaZ,arenaWidth,arenaHeight,Color3.fromRGB(111,66,69))
 if CompactLayout then
  local width=Config.MapMax.X-Config.MapMin.X;local depth=Config.MapMax.Z-Config.MapMin.Z
  -- Flat region silhouettes follow the new authoritative island schema.
  for _,region in ipairs(CompactLayout.MapRegions or {}) do
   local start=position(region.x-region.width/2,region.z-region.depth/2)
   box(map,'Region_'..region.name,start.X.Scale,start.Y.Scale,region.width/width,region.depth/depth,region.color)
  end
  -- Match the actual shared beach/courtyard footprints and frame the southern surf edge.
  for _,part in ipairs(CompactLayout.PartSpecs) do
   if part.id=="HubPaving" or part.id=="Beach" then
    local start=position(part.position.X-part.size.X/2,part.position.Z-part.size.Z/2)
    local isBeach=part.id=="Beach"
    box(map,isBeach and 'Beach' or 'Courtyard',start.X.Scale,start.Y.Scale,part.size.X/width,part.size.Z/depth,isBeach and Color3.fromRGB(179,153,104) or Color3.fromRGB(61,86,85))
    if isBeach then
     local shore=position(part.position.X-part.size.X/2,Config.MapMax.Z-9)
     box(map,'Shoreline',shore.X.Scale,shore.Y.Scale,part.size.X/width,9/depth,Color3.fromRGB(64,134,152))
    end
   end
  end
  -- Static footprints share the world's source dimensions; no replicated enemy markers.
  -- Deliberately flat, quiet geometry keeps the tiny map cheaper than a second 3D world.
  for _,part in ipairs(CompactLayout.PartSpecs) do
   local architecture=part.id:match('^MarketHouse') or part.id:match('^OldTownHouse') or part.id:match('^Basilica') or part.id:match('^GardenBed')
   local training=part.id:match('^TrainingPad')
   local cover=part.kind=='cover'
   local court=part.id=='Court'
   if architecture or training or cover or court then
    local roundPad=training and part.shape=="Cylinder"
    local spanX=roundPad and part.size.Y or part.size.X
    local start=position(part.position.X-spanX/2,part.position.Z-part.size.Z/2)
    local color=architecture and Color3.fromRGB(173,181,167) or training and part.color or cover and Color3.fromRGB(166,131,111) or Color3.fromRGB(110,157,148)
    local footprint=box(map,'Footprint_'..part.id,start.X.Scale,start.Y.Scale,spanX/width,part.size.Z/depth,color)
    if roundPad then
     local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(.5,0);corner.Parent=footprint
    end
    local tier=trainingBadges[part.id]
    if tier and not compact then
     local badge=box(map,'TrainingTier_'..part.id,0,0,0,0,tier.color)
     badge.Size=UDim2.fromOffset(24,17);badge.AnchorPoint=Vector2.new(.5,.5)
     -- Keep the pad centers clear for the player arrow. Fan the outer labels out on small maps.
     local pad=position(part.position.X,part.position.Z)
     local spread=part.id=="TrainingPad1" and -5 or part.id=="TrainingPad3" and 5 or 0
     badge.Position=UDim2.new(pad.X.Scale,spread,pad.Y.Scale,-19);badge.ZIndex=3
     local edge=Instance.new('UIStroke');edge.Color=Color3.fromRGB(22,39,46);edge.Thickness=1;edge.Parent=badge
     local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(0,4);corner.Parent=badge
     local words=text(badge,tier.label,11,Color3.fromRGB(22,39,46));words.ZIndex=4
    end
   end
  end
  for _,road in ipairs(CompactLayout.MapRoads) do
   local start=position(road.x-road.width/2,road.z-road.depth/2)
   box(map,road.name,start.X.Scale,start.Y.Scale,road.width/width,road.depth/depth,Color3.fromRGB(201,186,153))
  end
 else
 box(map,'Beach',0,1030/1200,1,170/1200,Color3.fromRGB(179,153,104))
 -- PasseigMaritim and TimberPier dimensions mirror the generated waterfront.
 box(map,'Promenade',0,(401-26+600)/1200,1,52/1200,Color3.fromRGB(201,186,153))
 box(map,'TimberPier',(525-14+720)/1440,(537-62.5+600)/1200,28/1440,125/1200,Color3.fromRGB(111,82,56))
 -- Street widths and extents are world-derived, not decorative subdivisions.
 for x=-720,720,240 do box(map,'Avenue',math.max(0,(x+720-14)/1440),0,(x==-720 or x==720) and 14/1440 or 28/1440,.8,Color3.fromRGB(34,47,54)) end
 for z=-600,360,240 do box(map,'Street',0,math.max(0,(z+600-14)/1200),1,z==-600 and 14/1200 or 28/1200,Color3.fromRGB(34,47,54)) end
 end
 if CompactLayout then
  for _,route in ipairs(CompactLayout.GuidanceSpecs) do
   if route.id:match('^Route') then
    local start=position(route.position.X-route.size.X/2,route.position.Z-route.size.Z/2)
    box(map,'Route_'..route.id,start.X.Scale,start.Y.Scale,route.size.X/(Config.MapMax.X-Config.MapMin.X),route.size.Z/(Config.MapMax.Z-Config.MapMin.Z),Color3.fromRGB(221,201,143))
   end
  end
 end
 CityMap.GardenPvp(map,compact)
 local boundary=box(map,'ArenaBoundary',arenaX,arenaZ,arenaWidth,arenaHeight,cream);boundary.BackgroundTransparency=1
 local stroke=Instance.new('UIStroke');stroke.Color=Color3.fromRGB(247,139,120);stroke.Thickness=2;stroke.Parent=boundary
 for i,v in ipairs(compact and {} or landmarks) do
  if sharedPin[i] or (CompactLayout and v.name=="2 Training") then continue end
  local pin=box(map,'Landmark'..i,0,0,0,0,Color3.fromRGB(22,39,46));pin.Size=UDim2.fromOffset(23,23);pin.AnchorPoint=Vector2.new(.5,.5);pin.Position=position(v.x,v.z);pin.ZIndex=3
  if CompactLayout then
   -- Give nearby pins breathing room on narrow maps without shrinking their text.
   pin.Size=UDim2.fromScale(.08,.08*CityMap.aspectRatio)
   local size=Instance.new('UISizeConstraint');size.MinSize=Vector2.new(18,18);size.MaxSize=Vector2.new(23,23);size.Parent=pin
   local pinStroke=Instance.new('UIStroke');pinStroke.Color=Color3.fromRGB(168,186,184);pinStroke.Thickness=1;pinStroke.Transparency=.35;pinStroke.Parent=pin
  end
  local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(1,0);corner.Parent=pin;local words=text(pin,tostring(i),13);words.ZIndex=4
 end
 for i,boss in ipairs(compact and {} or bosses) do
  local pin=box(map,'BossPin_'..boss.id,0,0,0,0,Color3.fromRGB(62,46,85))
  pin.AnchorPoint=Vector2.new(.5,.5);pin.Size=UDim2.fromOffset(23,18);pin.Position=position(boss.x,boss.z);pin.ZIndex=3
  local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(0,4);corner.Parent=pin
  local edge=Instance.new('UIStroke');edge.Color=Color3.fromRGB(218,192,241);edge.Thickness=1;edge.Parent=pin
  local words=text(pin,'B'..i,11);words.ZIndex=4
 end
 local dot=box(map,'Player',0,0,0,0,gold);dot.Size=UDim2.fromOffset(compact and 8 or 18,compact and 8 or 18);dot.AnchorPoint=Vector2.new(.5,.5);dot.ZIndex=5
 dot.Visible=false
 local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(1,0);corner.Parent=dot
 local markerStroke=Instance.new('UIStroke');markerStroke.Color=Color3.fromRGB(18,31,39);markerStroke.Thickness=compact and 2 or 1;markerStroke.Parent=dot
 local arrow
 if not compact then arrow=text(dot,'▲',14,Color3.fromRGB(19,32,40));arrow.ZIndex=6 end
 return {map=map,dot=dot,arrow=arrow}
end
-- The route browser can afford more contrast and landmarks than the HUD.
-- These layers share the existing world projection, including arena bounds.
function CityMap.Chart(view,width,height)
 local map=view.map
 local rgb=Color3.fromRGB
 map.BackgroundColor3=rgb(16,58,87)
 local water=Instance.new("UIGradient")
 water.Rotation=70;water.Color=ColorSequence.new(rgb(97,179,230),rgb(218,255,244));water.Parent=map
 local palette={Academy=rgb(198,167,112),Music=rgb(109,91,155),Volcano=rgb(99,64,79),
  Gardens=rgb(59,125,90),Stadium=rgb(141,153,151),Coast=rgb(222,186,126),
  Sports=rgb(68,140,115),Shrine=rgb(156,113,198)}
 for _,area in ipairs(map:GetChildren()) do
  local id=area.Name:match("^Region_(.+)")
  if id and palette[id] then
   area.BackgroundColor3=palette[id]
   local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,5);corner.Parent=area
   local outline=Instance.new("UIStroke")
   outline.Color=cream;outline.Thickness=1;outline.Transparency=.7;outline.Parent=area
  elseif area.Name:match("^Route_") then area.BackgroundColor3=rgb(249,228,171) end
 end
 if width>=220 then
  for _,boss in ipairs(bosses) do
   local pos=position(boss.x,boss.z)
   local arena=box(map,"Ring_"..boss.id,pos.X.Scale,pos.Y.Scale,
    2*boss.radius/(Config.MapMax.X-Config.MapMin.X),2*boss.radius/(Config.MapMax.Z-Config.MapMin.Z),rgb(37,28,69))
   arena.AnchorPoint=Vector2.new(.5,.5);arena.BackgroundTransparency=.55
   local rim=Instance.new("UIStroke");rim.Color=rgb(240,217,255);rim.Transparency=.23;rim.Parent=arena
   local round=Instance.new("UICorner");round.CornerRadius=UDim.new(.5,0);round.Parent=arena
  end
  local size=math.max(width,height)
  for step=1,math.floor(size/48) do
   local coord=step*48/size
   if coord>=1 then break end
   local v=box(map,"Grid",coord,0,0,1,cream);v.Size=UDim2.new(0,1,1,0);v.BackgroundTransparency=.91;v.ZIndex=2
   local h=box(map,"Grid",0,coord,1,0,cream);h.Size=UDim2.new(1,0,0,1);h.BackgroundTransparency=.91;h.ZIndex=2
  end
 end
 view.dot.Size=UDim2.fromOffset(13,13)
 view.arrow=text(view.dot,'▲',11,rgb(19,32,40));view.arrow.ZIndex=11
end
function CityMap.overview(parent)
 local view=CityMap.create(parent,true)
 for _,boss in ipairs(bosses) do
  local pin=box(view.map,"Boss_"..boss.id,0,0,0,0,Color3.fromRGB(223,177,255))
  pin.Size=UDim2.fromOffset(6,6);pin.AnchorPoint=Vector2.new(.5,.5);pin.Position=position(boss.x,boss.z);pin.ZIndex=3
  local border=Instance.new("UIStroke");border.Color=Color3.fromRGB(48,29,67);border.Parent=pin
 end
 return view.dot
end
function CityMap.update(view,root)
 if not view or not view.map.Parent then return end
 if view.refreshRoute then view.refreshRoute() end
 view.dot.Visible=root~=nil and root.Parent~=nil
 if view.overview then view.overview.Visible=view.dot.Visible end
 if not view.dot.Visible then return end
 view.dot.Position=position(root.Position.X,root.Position.Z)
 if view.overview then view.overview.Position=view.dot.Position end
 local look=root.CFrame.LookVector
 if view.arrow then view.arrow.Rotation=math.deg(math.atan2(look.X,-look.Z)) end
end
-- Reserve the compact HUD's left column and combat/talk controls below.
function CityMap.MiniLayout(viewport,touch,testTools)
 local available=viewport.X>=280 and viewport.Y>=(touch and 315 or 168)
 local width=math.min(160,viewport.X-278)
 -- The quest tracker is wider than the HUD. Stay above it or to its right.
 -- 86px for geography above the tracker after the top inset, header and gap.
 width=math.min(width,math.max(86*CityMap.aspectRatio+16,viewport.X-328))
 if touch then width=math.min(width,(viewport.Y-269-(testTools and 52 or 0))*CityMap.aspectRatio+16) end
 -- Reserve the notification's maximum bounded height before expanding.
 -- At extremely short heights even the 44px launcher can share a long toast's
 -- area; keep navigation available rather than hide or shrink urgent text.
 local notificationTop=math.min(viewport.Y*.72,viewport.Y-(touch and 203 or 110))-viewport.Y*.35
 local mapHeightBudget=notificationTop-14-8-(testTools and 52 or 0)
 width=math.min(width,(mapHeightBudget-52)*CityMap.aspectRatio+16)
 local expanded=width>=96 and viewport.Y>=(testTools and 412 or 360)
 if not expanded then return {width=math.min(90,math.max(44,viewport.X-220)),height=44,expanded=false,available=available} end
 return {width=width,height=52+(width-16)/CityMap.aspectRatio,expanded=true,available=available}
end
function CityMap.MiniUpdate(view,root,now,visible)
 if not view or not view.map.Parent then return end
 if not visible or not root or not root.Parent then
  view.dot.Visible=false;view.nextUpdate=nil;view.lastRoot=nil;return
 end
 if view.lastRoot==root and view.nextUpdate and now<view.nextUpdate then return end
 view.lastRoot=root;view.nextUpdate=now+.1
 CityMap.update(view,root)
end
CityMap.legend='1  Plaça del Sol / spawn     2  Rambla gardens\n3  Basilica     4  Market     5  Old town\n6  Beach & promenade     7  Timber pier\n8  Training fighters (west beach)'
CityMap.legendHeight=94
CityMap.mapHelp="Gold arrow: you and your facing direction. Red: PvP. Green and sand: safe. Pale coast path: promenade."
CityMap.activityHelp="Coffee: collect at the west café, then check your objective for the assigned stop. Race: lifeguard start to east promenade finish. PvP ends at the marked district boundary."
if CompactLayout then
 CityMap.mapHelp="Gold: you. Red: PvP."
 CityMap.activityHelp="Pale café path: safe. PvP ends at marked boundaries."
 local places,encounters={},{}
 for i,landmark in ipairs(landmarks) do
  if sharedPin[i] then continue end
  if landmark.name=="2 Training" then
   table.insert(places,"L1 Rookie / L25 Brawler / L60 Elite")
  else table.insert(places,landmark.name) end
 end
 for i,boss in ipairs(bosses) do
  local place=siteName[i] and (siteName[i].." / ") or ""
  encounters[i]=string.format("B%d  %s%s · Lv %d+",i,place,boss.shortName or boss.name,boss.level)
 end
 CityMap.places=places
 CityMap.encounters=encounters
end
return CityMap

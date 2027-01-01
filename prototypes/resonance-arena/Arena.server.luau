-- Standalone arena and portal-layout playtest.
local travelGate=script.Parent:FindFirstChild("TravelGate")
local crossPlace=travelGate and require(travelGate)
local trainingDestination=crossPlace and "OVERWORLD" or "TRAINING LANDING"
if not crossPlace then
 assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0,
  "Open the unpublished Resonance Arena draft in Studio")
end

local Layout=require(game:GetService("ReplicatedStorage").Shared.ResonanceLayout)
local PortalTravel=not crossPlace and require(script.Parent.PortalTravel)
local Lighting=game:GetService("Lighting")
-- Fixed blue hour. Warm the leading edges of metal while keeping a
-- cool fill on the shaded side of avatars, cabinets and galleries.
Lighting.TimeOfDay="18:27:00"
Lighting.Brightness=2.25
Lighting.Ambient=Color3.fromRGB(146,159,196)
Lighting.OutdoorAmbient=Color3.fromRGB(171,183,215)
Lighting.ColorShift_Top=Color3.fromRGB(47,25,13)
Lighting.ColorShift_Bottom=Color3.fromRGB(8,13,30)
Lighting.EnvironmentDiffuseScale=.16
Lighting.EnvironmentSpecularScale=.48
-- Keep the entire duel diameter and nearby crossings clear. Separate
-- distant speaker towers from the playable floor without a post effect.
Lighting.FogColor=Color3.fromRGB(52,71,140)
Lighting.FogStart=166
Lighting.FogEnd=1000
local sky=Instance.new("Sky")
sky.Name="HallSky"
sky.SunAngularSize=6
sky.MoonAngularSize=8
sky.StarCount=450
sky.Parent=Lighting

local world=Instance.new("Folder")
world.Name="ResonanceArena"
local ink=Color3.fromRGB(26,34,47)
local slate=Color3.fromRGB(48,62,79)
local deck=Color3.fromRGB(60,76,109)
local trim=Color3.fromRGB(114,128,150)
local gold=Color3.fromRGB(255,203,99)
local blue=Color3.fromRGB(81,221,214)
local paper=Color3.fromRGB(239,249,248)
local routeBlue=Color3.fromRGB(133,169,216)
local plastic=Enum.Material.SmoothPlastic
local neon=Enum.Material.Neon

local function block(parent,name,size,cf,color,solid,material)
 local part=Instance.new("Part")
 part.Name=name
 part.Size=size
 part.CFrame=cf
 part.Color=color
 part.Material=material or plastic
 part.Anchored=true
 part.CanCollide=solid
 part.CanQuery=solid
 part.CanTouch=false
 part.CastShadow=solid
 part.Parent=parent
 return part
end

local function box(parent,name,x,y,z,w,h,d,color,solid,material)
 return block(parent,name,Vector3.new(w,h,d),CFrame.new(x,y,z),color,solid,material)
end

local function disk(parent,name,position,diameter,height,color)
 local part=block(parent,name,Vector3.new(height,diameter,diameter),CFrame.new(position)*CFrame.Angles(0,0,math.pi/2),color,false)
 part.Shape=Enum.PartType.Cylinder
 return part
end

local function stageBar(parent,name,from,to,height,depth,color)
 local span=to-from
 local pose=CFrame.new((from+to)/2)*CFrame.Angles(0,0,math.atan2(span.Y,span.X))
 return block(parent,name,Vector3.new(span.Magnitude+height/2,height,depth),pose,color,false)
end

local function signFace(plate,face)
 local gui=Instance.new("SurfaceGui")
 gui.Face=face or Enum.NormalId.Front
 gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
 gui.PixelsPerStud=40
 gui.LightInfluence=0
 gui.Parent=plate
 return gui
end

local function lettering(plate,title,body,accent,face)
 local gui=signFace(plate,face)
 if face==Enum.NormalId.Back then gui.Name="ArrivalFace" end
 local header=Instance.new("TextLabel")
 header.Size=UDim2.fromScale(.94,.58)
 header.Position=UDim2.fromScale(.03,.05)
 header.BackgroundTransparency=1
 header.TextColor3=accent
 header.Font=Enum.Font.GothamBold
 header.TextScaled=true
 header.Text=title
 header.Parent=gui
 local sub=header:Clone()
 sub.Size=UDim2.fromScale(.94,.25)
 sub.Position=UDim2.fromScale(.03,.67)
 sub.TextColor3=paper
 sub.Text=body
 sub.Parent=gui
 return sub,header
end

local function sign(parent,name,x,y,z,w,h,title,body,accent,face)
 local plate=box(parent,name,x,y,z,w,h,.45,ink,false)
 return plate,lettering(plate,title,body,accent,face)
end


local cabinetBlue=Color3.fromRGB(43,50,86)
-- Fixed-size backlit panels add no collision or per-frame updates.
local function panel(part,face,w,h,name)
 local gui=Instance.new("SurfaceGui")
 gui.Name=name or "Marquee"
 gui.Face=face
 gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 gui.CanvasSize=Vector2.new(w,h)
 gui.LightInfluence=0
 gui.Active=false
 gui.Parent=part
 return function(x,y,width,height,color,role)
  local frame=Instance.new("Frame")
  if role then frame.Name=role end
  frame.BorderSizePixel=0
  frame.BackgroundColor3=color
  frame.Position=UDim2.fromScale(x,y)
  frame.Size=UDim2.fromScale(width,height)
  frame.Parent=gui
  return frame
 end
end

local violet=Color3.fromRGB(168,131,248)
local ice=Color3.fromRGB(79,195,237)
local midnight=Color3.fromRGB(17,22,49)
local brass=Color3.fromRGB(202,151,82)
-- Fixed artwork only. Use the enclosures and records as their own canvas
-- instead of floating geometry, real lights or per-frame animation.
local function brushed(frame,tint,angle)
 local k=ColorSequenceKeypoint.new
 local wash=Instance.new("UIGradient")
 wash.Color=ColorSequence.new({
  k(0,midnight),k(.08,tint:Lerp(slate,.5)),k(.23,tint),k(.32,tint:Lerp(paper,.44)),
  k(.41,tint),k(.78,tint:Lerp(midnight,.58)),k(.93,slate),k(1,midnight),
 })
 wash.Rotation=angle
 wash.Parent=frame
end
local function circle(paint,w,h,color,role,stroke)
 local area=paint(.5-w/2,.5-h/2,w,h,color,role)
 Instance.new("UICorner",area).CornerRadius=UDim.new(.5,0)
 if stroke then
  area.BackgroundTransparency=1
  local edge=Instance.new("UIStroke")
  edge.Thickness=stroke;edge.Color=color;edge.Parent=area
 end
 return area
end
-- Print seven square-ended lamps on one strip. A single ColorSequence
-- has too few keys for six hard gaps. Cut the upper three in alpha and
-- paint the remaining three in the recessed well's own color.
local function meterPrint(paint,x,y,w,h,tint)
 local strip=paint(x,y,w,h,paper,"MeterPrint")
 strip.ZIndex=2
 local fill=Instance.new("UIGradient")
 fill.Rotation=90
 local alpha,key=NumberSequenceKeypoint.new,ColorSequenceKeypoint.new
 local mask={alpha(0,0)}
 local colors={key(0,gold)}
 local period=.094/.616
 for i=1,6 do
  local nextTop=i*period
  local endBar=nextTop-.042/.616
  local previous=if i==1 then gold elseif i==2 then deck else tint:Lerp(ink,.05*(7-i))
  local nextColor=if i==1 then deck else tint:Lerp(ink,.05*(6-i))
  if i<=3 then
   table.insert(mask,alpha(endBar,0));table.insert(mask,alpha(endBar+.005,1))
   table.insert(mask,alpha(nextTop-.005,1));table.insert(mask,alpha(nextTop,0))
  else
   table.insert(colors,key(endBar,previous));table.insert(colors,key(endBar+.005,midnight))
   table.insert(colors,key(nextTop-.005,midnight))
  end
  if i<=3 then table.insert(colors,key(endBar,previous)) end
  table.insert(colors,key(nextTop,nextColor))
 end
 table.insert(mask,alpha(1,0));table.insert(colors,key(1,tint))
 fill.Transparency=NumberSequence.new(mask)
 fill.Color=ColorSequence.new(colors)
 fill.Parent=strip
end
local function driver(cap,face,tint)
 -- The cylinder axis points along -Z. Draw the diaphragm on the outward
 -- end only and leave the edge clear of the exposed luminous surround.
 local paint=panel(cap,face>0 and Enum.NormalId.Left or Enum.NormalId.Right,96,96,"DriverFace")
 cap.DriverFace.MaxDistance=125
 brushed(circle(paint,.9,.9,paper,"VoiceCoil"),tint,51)
 circle(paint,.72,.72,midnight,"Surround")
 brushed(circle(paint,.49,.49,paper,"Dome"),trim,125)
end
-- The same double cone artwork fits flat reverse faces, low baffles,
-- hanging arrays and tall architectural stacks without adding ray targets.
local function printCone(paint,cy,span,aspect,tint)
 local function disc(scale,color,role)
  local w=span*scale
  local d=paint(.5-w*.5,cy-w*aspect*.5,w,w*aspect,color,role)
  Instance.new("UICorner",d).CornerRadius=UDim.new(.5,0)
  return d
 end
 disc(1,tint==violet and Color3.fromRGB(173,72,248) or Color3.fromRGB(14,208,248),"DriverRim")
 disc(.62,midnight,"Recess")
 brushed(disc(.54,paper,"VoiceCoil"),tint,51)
 disc(.43,midnight,"Surround")
 brushed(disc(.30,paper,"Dome"),trim,125)
end

-- Bass = spindle, Pulse = waveform, Echo = paired angles. Read the
-- matching tally from the entrance towards the stage, even without color.
local function symbol(paint,bay,x,y,w,h)
 local column=bay.x<0 and "BASS" or bay.x>0 and "ECHO" or "PULSE"
 local row=bay.z>0 and 1 or bay.z<0 and 3 or 2
 local tint=bay.x<0 and violet or bay.x>0 and ice or gold
 local function mark(cx,cy,size,height,angle,role,color)
  local piece=paint(x+(cx-size/2)*w,y+(cy-height/2)*h,size*w,height*h,color or tint,role or "BaySymbol")
  piece.Rotation=angle or 0
  return piece
 end
 if column=="BASS" then
  local disc=mark(.23,.5,.39,.91)
  Instance.new("UICorner",disc).CornerRadius=UDim.new(.5,0)
  mark(.23,.5,.16,.37,45,nil,midnight)
 elseif column=="PULSE" then
  for i,len in {.52,.98,.34} do mark(.23+(i-2)*.14,.5,.085,len,9) end
 else
  for i=0,1 do
   for half=-1,1,2 do mark(.13+i*.19,.50+half*.18,.23,.18,-half*49) end
  end
 end
 for i=1,row do mark(.74+(i-(row+1)/2)*.154,.5,.093,.70,0,"RowBar",paper) end
 return column.." "..row
end

local function caption(surface,text,x,y,width,height)
 local word=Instance.new("TextLabel")
 word.Name="BayName";word.Text=text;word.TextScaled=true
 word.Font=Enum.Font.GothamBold;word.TextColor3=paper
 word.BackgroundTransparency=1;word.Active=false
 word.Position=UDim2.fromScale(x,y);word.Size=UDim2.fromScale(width,height)
 word.Parent=surface
end

local function meterBank(cabinet,face,tint,name,reactive,printed,bay,portal)
 local ratio=cabinet.Size.X/cabinet.Size.Y
 local meter=panel(cabinet,face,288,math.round(288/ratio),name)
 local surface=cabinet[name]
 surface.MaxDistance=cabinet.Name=="LineArrayCabinet" and 780 or 180
 -- The two proximity banks on approach and the four adjoining cabinets
 -- keep their live response. Other meters print all seven lamps in one strip.
 for _,side in {-1,1} do
  local x=.44+side*.31
  local tray=meter(x-.022,.168,.164,.746,midnight,"FaderWell")
  Instance.new("UICorner",tray).CornerRadius=UDim.new(.1,0)
  local rim=Instance.new("UIStroke")
  rim.Color=trim;rim.Thickness=1.5;rim.Parent=tray
  brushed(meter(.49+side*.458,.11,.02,.82,paper,"EdgeRail"),brass,90)
  if reactive then
   for i=0,6 do
    local light=meter(x,.8-i*.094,.12,.052,i==6 and gold or i==5 and deck or tint:Lerp(ink,.05*i),"MeterSegment")
    light.ZIndex=2
   end
  else
   meterPrint(meter,x,.236,.12,.616,tint)
  end
 end
 if printed then
  for _,y in {.31,.69} do printCone(meter,y,math.min(.414,.33/ratio),ratio,tint) end
  if cabinet.Name~="SpeakerCover" then
   brushed(meter(.015,.012,.97,.044,paper,"GoldCap"),brass,0)
  end
  local w=.235/ratio
  local code=symbol(meter,bay,.5-w*.5,.871,w,.103)
  surface:SetAttribute("BayCode",code)
  if portal then
   -- Keep the return chevrons to either side of the cones, clear of both meters.
   local side=math.sign(cabinet.CFrame.Position.X)
   for _,cx in {.315,.685} do
    for half=-1,1,2 do
     meter(cx-.044,.484+half*.036,.088,.032,blue,"HomeArrow").Rotation=-half*side*42
    end
   end
  end
 end
end
local function speaker(parent,x,z,face,spec,bay)
 local width,height,depth=spec.width,spec.height,spec.depth
 local name=spec.role=="duel" and "DuelBaffle" or spec.role=="stage" and "StageAmplifier" or "SpeakerCover"
 local cabinet=box(parent,name,x,height/2,z,width,height,depth,cabinetBlue,true,Enum.Material.Metal)
 local approach=not spec.role and z>=Layout.ApproachZ-42 and math.abs(x)<60
 local tint=x<0 and violet or ice
 local portal=z==Layout.Hall.depth/2-54
 local front=face>0 and Enum.NormalId.Back or Enum.NormalId.Front
 local back=face>0 and Enum.NormalId.Front or Enum.NormalId.Back
 meterBank(cabinet,front,tint,approach and face>0 and "Marquee" or "SpeakerMeter",approach and face>0,spec.role~=nil,bay)
 local reverse=portal and "PortalGuide" or approach and face<0 and "Marquee" or "ReverseDrivers"
 meterBank(cabinet,back,tint,reverse,reverse=="Marquee",true,bay,portal)
 if spec.role then return end
 -- Keep the existing three-dimensional surrounds on the approach face.
 local plane=z+face*depth/2
 local accent=x<0 and Color3.fromRGB(111,70,155) or Color3.fromRGB(37,123,147)
 for _,y in ipairs({height*.31,height*.69}) do
  local cone=block(parent,"SpeakerCone",Vector3.new(.16,height*.33,height*.33),
   CFrame.new(x,y,plane+face*.04)*CFrame.Angles(0,math.pi/2,0),accent,false,neon)
  cone.Shape=Enum.PartType.Cylinder
  local center=block(parent,"DustCap",Vector3.new(.19,height*.2,height*.2),
   CFrame.new(x,y,plane+face*.17)*CFrame.Angles(0,math.pi/2,0),ink,false)
  center.Shape=Enum.PartType.Cylinder
  center.Material=Enum.Material.Metal
  driver(center,face,tint)
 end
 box(parent,"SpeakerHeader",x,height-.40,z,width+.16,.52,depth+.4,gold,false,Enum.Material.Metal)
end

local function portal(parent,name,position,title,body,action,travelTo,apron,apronShell)
 local x,y,z=position.X,position.Y,position.Z
 local overworldGate=apron and crossPlace
 if apron then
  box(apronShell,name.."Deck",apron.x,y+.035,apron.z,apron.width,.06,apron.depth,slate,false)
  local stripe=.78
  local front=apron.z-apron.depth/2
  box(apronShell,"SafeApronThreshold",apron.x,y+.072,front+stripe/2,apron.width,.012,stripe,blue,false)
  for _,side in ipairs({-1,1}) do
   local edge=apron.x+side*(apron.width-stripe)/2
   box(apronShell,"SafeApronEdge",edge,y+.072,apron.z+stripe/2,stripe,.012,apron.depth-stripe,blue,false)
   -- Echo the rally waveform on the safe side, clear of the spawn disc.
   for i,length in ipairs({1.2,2.1,1.2}) do
    box(apronShell,"BoundaryBeat",apron.x+side*(6.6+i*1.15),y+.072,front+stripe+.35+length/2,.62,.012,length,blue,false)
   end
  end
 else
  box(parent,name.."Deck",x,y+.03,z-3,19,.06,22,slate,false)
 end
 for _,side in ipairs({-1,1}) do
  box(parent,name.."Pillar",x+side*8,y+7,z,2.3,14,3,ink,true)
  box(parent,name.."VerticalLight",x+side*7,y+6,z-1.55,.45,12,.16,blue,false,neon)
  box(parent,name.."ApproachRail",x+side*4,y+.08,z-9,.3,.06,12,blue,false)
 end
 local header=box(parent,name.."Header",x,y+14,z,18.3,2,3,ink,true)
 box(parent,name.."Light",x,y+13.25,z-1.56,15,.24,.18,blue,false,neon)
 box(parent,name.."Threshold",x,y+.09,z-1,14,.1,1.1,blue,false,neon)
 -- The Hall return camera can sit behind this arch. Leave its opening clear.
 if not apron then
  local field=box(parent,name.."Field",x,y+6.5,z+.6,13.6,12.9,.13,blue,false,neon)
  field.Transparency=.77
 end
 local waveY=apron and 14 or 6.5
 local waveZ=apron and -1.62 or .48
 local waveScale=apron and .15 or 1
 -- The upper board names the city from the floor. From spawn, the arch itself is in view.
 local farTitle,detail=title,body
 if overworldGate then
  farTitle,detail=body,title.." PORTAL"
  waveY,waveZ=15.38,-1.92
 end
 for i,height in ipairs({1.1,2.4,4.4,7.1,4.4,2.4,1.1}) do
  box(parent,name.."Wave",x+(i-4)*1.12,y+waveY,z+waveZ,.32,height*waveScale,.14,blue,false,neon)
 end
 local _,subtitle=sign(parent,name.."Sign",x,y+17.6,z-1.55,29,5.8,farTitle,detail,blue)
 if overworldGate then
  subtitle.Position=UDim2.fromScale(.11,.155)
  subtitle.Size=UDim2.fromScale(.78,.69)
  subtitle.Parent=signFace(header,Enum.NormalId.Front)
 end
 local anchor=box(parent,name.."PromptAnchor",x,y+3.2,z-3,1,1,1,ink,false)
 anchor.Transparency=1
 local prompt=Instance.new("ProximityPrompt")
 prompt.Name=name
 prompt.ActionText=action
 prompt.ObjectText=title
 prompt.HoldDuration=.25
 prompt.MaxActivationDistance=10
 prompt.RequiresLineOfSight=false
 if crossPlace and apron then
  prompt:SetAttribute("TouchLandscapeUIOffset",Vector2.new(32,60))
  prompt:AddTag("HallTravelPortal")
 end
 prompt.Parent=anchor
 if crossPlace then
  crossPlace.Bind(prompt)
 else
  prompt.Triggered:Connect(function(player)
   PortalTravel.Move(player,anchor,prompt.MaxActivationDistance,travelTo)
  end)
 end
end

-- Repeat the three local calls in one fixed print on each existing
-- gallery wall. The bright horizontal lamp at 12 studs stays unobscured.
local function galleryCalls(wall,side)
 local w=wall.Size.Z
 local paint=panel(wall,side<0 and Enum.NormalId.Right or Enum.NormalId.Left,math.round(w*3),48,"GalleryCallouts")
 local surface=wall.GalleryCallouts
 surface.MaxDistance=380
 for _,bay in Layout.Bays do
  local row=math.sign(bay.z)
  local cx=.5+(side*row*157+math.sign(bay.x)*38)/w
  local tint=bay.x<0 and violet or bay.x>0 and ice or gold
  paint(cx-17/w,.32,34/w,.57,midnight,"SeatBanner")
  paint(cx-16/w,.34,32/w,.035,tint,"SeatStripe")
  local name=symbol(paint,bay,cx-15/w,.455,12/w,.325)
  caption(surface,name,cx-2/w,.46,17/w,.305)
 end
end

-- This cylinder's +X cap is horizontal. Turn the lettering towards spawn.
-- The central mixing desk covers the middle; use the exposed near arc there.
local function labelRecord(record,bay)
 local print=panel(record,Enum.NormalId.Right,160,160,"RecordBadge")
 local surface=record.RecordBadge
 surface.MaxDistance=170;surface.LightInfluence=.18
 local centre=bay.x==0 and bay.z==0
 local field=print(0,0,1,1,midnight,"Callout")
 field.BackgroundTransparency=1;field.Rotation=90
 local function stamp(...)
  local mark=print(...)
  mark.Parent=field
  return mark
 end
 local name
 if centre then
  name=symbol(stamp,bay,.25,.758,.5,.20)
  caption(field,name,.28,.10,.44,.115)
 else
  name=symbol(stamp,bay,.155,.26,.69,.30)
  caption(field,name,.155,.61,.69,.155)
 end
 surface:SetAttribute("BayCode",name)
end

local arena=Instance.new("Folder")
arena.Name="Hall"
arena.Parent=world
local hallShell=Instance.new("Model")
hallShell.Name="HallShell"
hallShell.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
hallShell.Parent=arena
local hall=Layout.Hall
local floor=box(hallShell,"ArenaFloor",hall.x,-1.5,hall.z,hall.width,3,hall.depth,deck,true,Enum.Material.Concrete)
local edgeX,edgeZ=hall.width/2,hall.depth/2
local routeTurn=Layout.HallEntry.z
local stripeWidth,innerLane=2,Layout.InnerLane
local outerLane=Layout.OuterLane
local turnEnd=outerLane-stripeWidth/2
for _,side in ipairs({-1,1}) do
 box(hallShell,"BackWall",0,8,side*(edgeZ-1),hall.width,16,2,ink,true)
 local wall=box(hallShell,"SideWall",side*(edgeX-1),8,0,2,16,hall.depth-4,ink,true)
 galleryCalls(wall,side)
 box(arena,"SideTrack",side*(edgeX-15),.035,0,2.25,.06,hall.depth-30,gold,false)
 -- Let each stripe end at its neighbor's edge to avoid coplanar paint.
 box(arena,"TrainingLane",side*outerLane,.035,stripeWidth/4,stripeWidth,.06,routeTurn*2+stripeWidth/2,routeBlue,false)
 box(arena,"TrainingTurn",side*(turnEnd+Layout.Apron.halfWidth)/2,.035,routeTurn,
  turnEnd-Layout.Apron.halfWidth,.06,stripeWidth,routeBlue,false)
 for _,z in {-Layout.CrossingZ,Layout.CrossingZ} do
  -- Retain the desk opening and stage setback. Join the south leg to the entry.
  local startZ,endZ=-edgeZ+39,-11
  if z>0 then startZ,endZ=11,routeTurn-stripeWidth/2 end
  box(arena,"CenterLane",side*innerLane,.035,(startZ+endZ)/2,stripeWidth,.06,endZ-startZ,gold:Lerp(deck,.28),false)
  box(arena,"BayCrossing",side*(innerLane+outerLane)/2,.035,z,
   outerLane-innerLane-stripeWidth,.06,stripeWidth,routeBlue,false)
 end
 box(arena,"WallLight",side*(edgeX-2.06),12,0,.11,.29,hall.depth-8,side<0 and brass or ice:Lerp(ink,.42),false,neon)
end

-- The stage and gallery scenery begin behind the existing perimeter walls.
local shell=Color3.fromRGB(51,63,81)
local fascia=Color3.fromRGB(139,153,168)
local amber=Color3.fromRGB(217,174,102)
local stage=Instance.new("Model")
stage.Name="ConcertStage"
-- Keep the far-end silhouette visible from arrival even if streaming is enabled.
stage.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
stage.Parent=arena
local stageZ=-edgeZ
box(stage,"StageFoundation",0,5,stageZ-27,288,26,54,shell,false,Enum.Material.Concrete)
box(stage,"StageApron",0,19,stageZ-24,284,2,48,brass,false,Enum.Material.Metal)
box(stage,"StageBack",0,56.5,stageZ-51,220,77,6,midnight,false,Enum.Material.DiamondPlate)
box(stage,"Canopy",0,98,stageZ-28,167,6,54,ink,false,Enum.Material.Metal)
local brow=box(stage,"CanopyFascia",0,97,stageZ-.5,166,5,1,fascia,false)
local browLight=panel(brow,Enum.NormalId.Back,512,16)
do
 local k=ColorSequenceKeypoint.new
 Instance.new("UIGradient",browLight(0,0,1,1,paper)).Color=ColorSequence.new({
  k(0,violet),k(.32,midnight),k(.47,brass),k(.5,gold),k(.53,brass),k(.68,midnight),k(1,ice),
 })
end
-- The canopy carries a stepped organ. The lower register sits forward,
-- framing a taller gold pipe. Keep every base flush with the original roof.
for i,h in {65,38,88,125,88,38,65} do
 local x=(i-4)*22
 local rank=math.abs(i-4)
 local pipe=box(stage,"Resonator",x,101+h/2,stageZ-39+rank*9,21-rank,h,21,midnight,false,Enum.Material.Metal)
 local light=panel(pipe,Enum.NormalId.Back,96,256)
 local tint=i==4 and gold or (i<4 and violet or ice):Lerp(midnight,rank==2 and .37 or .05)
 local wash=Instance.new("UIGradient",light(.04,0,.92,1,paper))
 wash.Rotation=90
 -- Bake the cap and reveal into the wash to avoid a second draw per pipe.
 wash.Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,i==4 and gold or paper),
  ColorSequenceKeypoint.new(1.8/h,paper),
  ColorSequenceKeypoint.new(2/h,ink),
  ColorSequenceKeypoint.new(4/h,ink),
  ColorSequenceKeypoint.new(4.2/h,tint),
  ColorSequenceKeypoint.new(1,slate),
 })
 local flute=light(.14,5/h,.72,1-5/h,paper,"Fluting")
 flute.ZIndex=2
 brushed(flute,tint,0)
 local mouth=light(.24,6/h,.52,math.min(.18,7/h),midnight,"PipeMouth")
 mouth.ZIndex=3
 local lip=light(.24,6/h+.018,.52,.016,brass,"PipeLip")
 lip.ZIndex=4
end
-- Seat the display against the stage wall while keeping the front screen
-- in its original plane so the illuminated waveform stays flush.
box(stage,"DisplayCabinet",0,55,stageZ-44.25,144,54,7.5,brass,false,Enum.Material.Metal)
local screen=box(stage,"DisplayFace",0,55,stageZ-40,133,44,1,midnight,false)
do
 -- A tuned dial behind the live-looking gold pulse. Animate nothing here:
 -- the fast, bright cues on the play floor exclusively belong to combat.
 local paint=panel(screen,Enum.NormalId.Back,798,264,"StageDial")
 local rim=Color3.fromRGB(126,119,193)
 circle(paint,.312,.945,rim,"Halo",6)
 circle(paint,.276,.835,brass,"Trim",3)
 -- Leave the centre clear. In Studio a filled dial can sort ahead of the
 -- real zigzag even though that geometry sits proud of the panel.
 for _,side in {-1,1} do
  local tint=side<0 and violet or ice
  for i=1,5 do
   local h=.85-i*.123
   local x=.49+side*(.158+i*.052)
   local v=paint(x,.5-h*.5,.021,h,tint:Lerp(midnight,.22+.094*i),"WaveEcho")
   v.BackgroundTransparency=.58
   v.Rotation=side*16
  end
  -- Brass meter ticks like those on the cabinet faces below.
  for i=-3,3 do
   local a=i*.35
   local tick=paint(.49+side*.138*math.cos(a),.487+.417*math.sin(a),.02,.026,i==0 and paper or brass,"DialTick")
   tick.Rotation=side*math.deg(a)
  end
 end
end
for _,side in {-1,1} do
 local front=stageZ-5
 local low=Vector3.new(side*139,20,front)
 local high=Vector3.new(side*80,98,front)
 local tint=side<0 and violet or ice
 stageBar(stage,"CanopyColumn",low,high,15,9,slate).Material=Enum.Material.Metal
 local bevel=stageBar(stage,"ColumnFascia",low+Vector3.new(0,0,4.5),high+Vector3.new(0,0,4.5),6,1,fascia)
 local strip=panel(bevel,Enum.NormalId.Back,256,8)
 brushed(strip(.02,0,.96,1,paper),tint,90)
 stageBar(stage,"CanopyRearColumn",low-Vector3.new(0,0,43),high-Vector3.new(0,0,43),10,8,shell)
 box(stage,"ArrayCrossbeam",side*97,76,stageZ-26.5,5,5,43,shell,false)
 box(stage,"ArrayRigging",side*97,71,stageZ-19,4,18,3,trim,false)
 local array=box(stage,"LineArrayCabinet",side*97,43,stageZ-18,29,42,8,cabinetBlue,false,Enum.Material.Metal)
 meterBank(array,Enum.NormalId.Back,tint,"ArrayMeters",false,true,{x=side,z=-1})
 -- Reuse the three old grille parts as a recessed frame. Leave both
 -- diaphragms clear instead of crossing them with solid slats.
 for _,edge in {-1,1} do
  box(stage,"LineArrayGrille",side*97+edge*14.14,43,stageZ-13.8,.72,42,.4,
   brass,false,Enum.Material.Metal)
 end
 box(stage,"LineArrayGrille",side*97,22.4,stageZ-13.8,27.56,.8,.4,brass,false,Enum.Material.Metal)
end

-- Wrap the bowl with a second scale of the same two-driver cabinets used
-- as cover. Print the surrounds on the tower's existing face. Only the
-- architectural shell is 3D, so no extra surfaces, lights or ray targets.
local function wallStack(body,paint,accent)
 body.Material=Enum.Material.Metal
 body.Color=midnight
 local width,height=body.Size.X,body.Size.Y
 local ratio=width/height
 paint(.045,.01,.91,.56,cabinetBlue,"Baffle")
 brushed(paint(.055,.012,.89,.015,paper,"Crown"),brass,90)
 for _,x in {.064,.868} do
  paint(x,.047,.068,.445,midnight,"FaderWell")
  meterPrint(paint,x+.006,.06,.056,.415,accent)
  brushed(paint(x<.5 and .025 or .943,.04,.032,.52,paper,"EdgeRail"),gold,90)
 end
 printCone(paint,.045+.29*ratio,.58,ratio,accent)
 printCone(paint,.045+1.05*ratio,.72,ratio,accent)
 paint(.17,.055+1.41*ratio,.66,.008,brass,"BassPort")
end
local function tower(x,z,y,width,accent,style)
 local body=block(stage,"SoundTower",Vector3.new(width,y+90,width*.75),
  CFrame.lookAt(Vector3.new(x,y/2-45,z),Vector3.new(0,y/2-45,0)),Color3.fromRGB(28,38,67),false)
 -- Preserve square pixels on the driver prints so rounded corners meet.
 local pixels=style=="stack" and math.round(112*body.Size.Y/width) or 256
 local light=panel(body,Enum.NormalId.Front,style=="stack" and 112 or 128,pixels)
 if style=="stack" then
  wallStack(body,light,x<0 and violet or ice)
  return
 end
 local dim=Color3.fromRGB(73,91,133)
 local mirrored=x<0
 local function band(l,t,w,h,color)
  return light(mirrored and 1-l-w or l,t,w,h,color)
 end
 if style=="spire" or style=="beacon" then
  local h=style=="spire" and 32 or 45
  local crown=block(stage,"TowerCrown",Vector3.new(width*.57,h,width*.47),
   body.CFrame*CFrame.new(0,(body.Size.Y+h)/2,0),slate,false)
  local trimLight=panel(crown,Enum.NormalId.Front,96,80)
  trimLight(.06,.09,.88,.075,accent)
  trimLight(.1,.24,.8,.45,ink)
  for i=0,4 do
   light(.14+.16*i,.025,.074,.5-math.abs(i-2)*.13,i==2 and accent or dim)
  end
  return
 end
 local ledge=style=="terrace"
 local margin=ledge and .08 or .24
 band(.05,.028,.90,.015,accent)
 if not ledge then
  band(.07,.055,.066,.6,accent)
  band(.15,.055,.028,.42,dim)
 end
 -- Plain frames share the panel draw. Vary the occupied bays by floor.
 local bright=dim:Lerp(accent,.68)
 local seed=math.floor(x/25)
 for row=1,math.floor(y/27) do
  local top=.01+row*22/(y+90)
  local step=(.94-margin)/4
  local lit=(row+seed)%5
  for i=0,3 do
   if (row*3+i+seed)%7~=0 then
    band(margin+step*i,top,step*.80,6/(y+90),i==lit and bright or dim)
   end
  end
 end
 if ledge and z>400 then
  block(stage,"TowerStep",Vector3.new(width*.66,24,width*.62),
   body.CFrame*CFrame.new(math.sign(x)*width*.12,body.Size.Y/2+12,0),ink,false)
 end
end
for _,side in {-1,1} do
 local accent=side<0 and violet or ice
 tower(side*112,stageZ-168,side<0 and 149 or 170,66,accent)
 tower(side*193,stageZ-67,146,76,accent,"stack")
 tower(side*256,stageZ-199,side<0 and 211 or 173,80,accent,"spire")
 tower(side*386,stageZ-169,side<0 and 127 or 144,99,accent,"terrace")
 tower(side*(edgeX+105),-229,159,86,amber,"stack")
 tower(side*(edgeX+138),-14,210,98,accent,"stack")
 tower(side*(edgeX+100),175,116,95,amber,"terrace")
 tower(side*(edgeX+80),305,167,79,accent,"stack")
 tower(side*291,edgeZ+141,side<0 and 109 or 143,91,accent,"terrace")
 tower(side*153,edgeZ+186,side<0 and 177 or 148,76,accent,"beacon")
 tower(side*445,edgeZ+107,side<0 and 87 or 104,66,amber)
end
local equalizer=panel(stage.StageBack,Enum.NormalId.Back,512,160)
for side=-1,1,2 do
 -- A pair of stepped meter bands sits above the screen. Point toward the
 -- waveform without taking the shape or gold of the floor's rally mark.
 local tint=side<0 and violet or ice
 for index=0,6 do
  local u=.025+index*.039
  local energy=equalizer(.48+side*u,.045,.034,.055,tint:Lerp(midnight,index*.12),"Headroom")
  energy.Rotation=-side*18
 end
 for i=1,6 do
  local height=({.33,.51,.73,.64,.29,.46})[i]
  local offset=.335+(i-1)*.026
  equalizer(.49+side*offset,.51-height/2,.018,height,i%3==0 and amber or tint,"SpectrumBar")
 end
end
local wave={Vector2.new(-52,55),Vector2.new(-26,63),Vector2.new(-16,47),
 Vector2.new(-2,72),Vector2.new(11,39),Vector2.new(23,62),Vector2.new(36,55),Vector2.new(52,55)}
for i=2,#wave do
 local from,to=wave[i-1],wave[i]
 stageBar(stage,"WaveDisplay",Vector3.new(from.X,from.Y,stageZ-39.4),
  Vector3.new(to.X,to.Y,stageZ-39.4),3.15,.4,Color3.fromRGB(233,150,59)).Material=neon
end

local function seats(tier,side,row)
 -- One static face per riser. The gaps between blocks mark the aisles.
 local surface=Instance.new("SurfaceGui")
 surface.Name="Seating"
 surface.Face=side<0 and Enum.NormalId.Right or Enum.NormalId.Left
 surface.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 surface.CanvasSize=Vector2.new(tier.Size.Z*4,28)
 surface.LightInfluence=.24
 surface.Active=false
 local gaps={NumberSequenceKeypoint.new(0,0)}
 for i=1,5 do
  local x=i/6
  table.insert(gaps,NumberSequenceKeypoint.new(x-.018,0))
  table.insert(gaps,NumberSequenceKeypoint.new(x,1))
  table.insert(gaps,NumberSequenceKeypoint.new(x+.018,0))
 end
 table.insert(gaps,NumberSequenceKeypoint.new(1,0))
 local spacing=NumberSequence.new(gaps)
 local accent=side<0 and Color3.fromRGB(219,164,81) or Color3.fromRGB(76,184,202)
 -- Six head silhouettes cut from one strip. The same mask repeats with
 -- each bank, preserving the gaps in the aisles and avoiding animated NPCs.
 local crowd={NumberSequenceKeypoint.new(0,1)}
 for j=1,6 do
  local x=(j-.5)/6
  table.insert(crowd,NumberSequenceKeypoint.new(x-.042,1))
  table.insert(crowd,NumberSequenceKeypoint.new(x,0))
  table.insert(crowd,NumberSequenceKeypoint.new(x+.042,1))
 end
 table.insert(crowd,NumberSequenceKeypoint.new(1,1))
 local silhouettes=NumberSequence.new(crowd)
 for i=-3,3 do
  local back=Instance.new("Frame")
  back.Name="Bank"
  back.BorderSizePixel=0
  back.Position=UDim2.new(.5,i*156-68,0,9)
  back.Size=UDim2.fromOffset(136,10)
  back.BackgroundColor3=Color3.new(1,1,1)
  local band=Instance.new("UIGradient")
  band.Transparency=spacing
  band.Color=ColorSequence.new((i+row)%3==0 and accent or Color3.fromRGB(85,108,145),midnight)
  band.Rotation=0
  band.Parent=back
  local pan=back:Clone()
  pan.Name="SeatEdge"
  pan.Position=back.Position+UDim2.fromOffset(0,11)
  pan.Size=UDim2.fromOffset(136,4)
  pan.BackgroundColor3=accent
  pan.Parent=surface
  local heads=Instance.new("Frame")
  heads.Name="Audience";heads.BorderSizePixel=0
  heads.Size=UDim2.fromOffset(136,10)
  heads.Position=UDim2.fromOffset(0,-8)
  heads.BackgroundColor3=(row+i)%2==0 and trim or accent
  local silhouettesMask=Instance.new("UIGradient")
  silhouettesMask.Transparency=silhouettes;silhouettesMask.Parent=heads
  heads.Parent=back
  local wand=Instance.new("Frame")
  wand.Name="GlowStick";wand.BorderSizePixel=0
  wand.BackgroundColor3=(i+row)%3==0 and paper or side<0 and violet or ice
  wand.Position=UDim2.fromOffset(19+((i*3+row*2)%5)*23,-7)
  wand.Size=UDim2.fromOffset(3,12);wand.Rotation=17*side*((i+row)%2==0 and -1 or 1)
  wand.ZIndex=2;wand.Parent=back
  back.Parent=surface
 end
 surface.Parent=tier
end

for _,side in {-1,1} do
 local gallery=Instance.new("Model")
 gallery.Name=side<0 and "WestGallery" or "EastGallery"
 gallery.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 gallery.Parent=arena
 local z=Layout.GalleryZ
 for i=0,2 do
  -- Stack instead of nesting the slabs so the outer faces never share depth.
  local width,height=48-i*12,i==0 and 18 or 7
  local tier=box(gallery,"GalleryTier",side*(edgeX+48-width/2),18+i*7-height/2,z,
   width,height,300-i*10,i==0 and shell or ink,false)
  if i>0 then seats(tier,side,i) end
 end
 -- Aisles line up with the second gap either side of center (156 px at 4 px/stud).
 for _,offset in {-58.5,58.5} do
  local low=Vector3.new(side*(edgeX+2),15.2,z+offset)
  local high=Vector3.new(side*(edgeX+24),29.2,z+offset)
  block(gallery,"GalleryAisle",Vector3.new(4.5,6.2,(high-low).Magnitude),
   CFrame.lookAt((low+high)/2,high),trim,false)
 end
 local canopyDepth=264
 if side<0 then
  box(gallery,"GalleryCap",side*(edgeX+24),49,z,48,4,282,ink,false,Enum.Material.Metal)
  box(gallery,"GalleryFascia",side*(edgeX+.8),49,z,2,2,281.6,violet:Lerp(ink,.38),false,neon)
  -- Twin gold harp frames rise from the canopy above the west supports.
  for _,span in {-1,1} do
   local peak=Vector3.new(-edgeX-41,76,z+span*43)
   for _,offset in {0,128} do
    local base=Vector3.new(peak.X,50,z+span*offset)
    block(gallery,"HarpChord",Vector3.new(3,2.5,(peak-base).Magnitude+1),
     CFrame.lookAt((base+peak)/2,peak),amber,false)
   end
   for i=1,3 do
    local rise=(peak.Y-50)*i/4
    box(gallery,"HarpString",peak.X,50+rise/2,z+span*(128-85*i/4),1.2,rise,1.2,fascia,false)
   end
  end
 else
  -- The outer ledger retains the pier tie; the exposed pitches form the soffit.
  box(gallery,"AcousticLedger",edgeX+41,49,z,8,4,canopyDepth,shell,false)
 end
 local northZ,foldZ,southZ=z-132,z+48,z+132
 local northY,foldY,southY=58,78,54
 local function roofHeight(pierZ)
  if pierZ<foldZ then return northY+(foldY-northY)*(pierZ-northZ)/(foldZ-northZ) end
  return foldY+(southY-foldY)*(pierZ-foldZ)/(southZ-foldZ)
 end
 for _,offset in {-128,0,128} do
  local pierZ=z+offset
  box(gallery,"GalleryPier",side*(edgeX+41),39.5,pierZ,5,15,7,trim,false)
  if side<0 then
   -- Fans carry the wide eave. Stay outside the wall and clear of the seats.
   local foot=Vector3.new(-edgeX-41,33,pierZ)
   for _,wing in {-1,1} do
    local tip=Vector3.new(-edgeX-4,47.5,math.clamp(pierZ+wing*32,z-137,z+137))
    block(gallery,"EaveStrut",Vector3.new(2.1,2.6,(tip-foot).Magnitude),
     CFrame.lookAt((tip+foot)/2,tip),amber,false)
   end
  else
   local top=roofHeight(pierZ)-1.1
   local foot=Vector3.new(edgeX+41,47,pierZ)
   local head=Vector3.new(foot.X,top,pierZ)
   local eave=Vector3.new(edgeX+4,top,pierZ)
   box(gallery,"AcousticStanchion",foot.X,(foot.Y+top)/2,pierZ,4,top-foot.Y,4,trim,false)
   stageBar(gallery,"AcousticRib",eave,head,2.3,4,trim)
   stageBar(gallery,"AcousticRib",eave+Vector3.new(8,0,0),foot+Vector3.new(0,3,0),2.3,3,shell)
  end
 end
 if side>0 then
  local north=Vector3.new(edgeX+22,northY,northZ)
  local fold=Vector3.new(north.X,foldY,foldZ)
  local south=Vector3.new(north.X,southY,southZ)
  local edgeTint=ice:Lerp(ink,.4)
  local function roofSpan(name,from,to,width,thickness,color)
   local pose=CFrame.lookAt((from+to)/2,to)
   return block(gallery,name,Vector3.new(width,thickness,(to-from).Magnitude+1),pose,color,false)
  end
  -- The southern pitch is shorter and steeper so the fold reads from the fighting floor.
  roofSpan("AcousticPanel",north,fold,40,1.8,slate)
  roofSpan("AcousticPanel",fold,south,40,1.8,deck)
  local edge=Vector3.new(-20,-.4,0)
  roofSpan("AcousticFascia",north+edge,fold+edge,1.25,2.6,edgeTint).Material=neon
  roofSpan("AcousticFascia",fold+edge,south+edge,1.25,2.6,edgeTint).Material=neon
 end
end

-- Keep grooves under the raised routes, outside the cabinets and clear of the rally mark.
local score=Instance.new("SurfaceGui")
score.Name="VinylInlays"
score.Face=Enum.NormalId.Top
score.Active=false
score.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
-- Roblox Top runs toward -Z across the canvas and +X down it.
score.CanvasSize=Vector2.new(hall.depth,hall.width)
score.LightInfluence=.45
score.Parent=floor
for _,bay in ipairs(Layout.Bays) do
 -- Route the two floor pinstripes inside the cabinet ring. The physical
 -- records keep their full 67-stud diameter and original four layers.
 for i,radius in {48,Layout.OuterGroove} do
  local ring=Instance.new("Frame")
  if radius==Layout.OuterGroove then ring.Name=("DuelRing_%d_%d"):format(bay.x,bay.z) end
  ring.AnchorPoint=Vector2.new(.5,.5)
  ring.BackgroundTransparency=1
  ring.Position=UDim2.fromOffset(hall.depth/2-bay.z,hall.width/2+bay.x)
  ring.Size=UDim2.fromOffset(radius*2,radius*2)
  Instance.new("UICorner",ring).CornerRadius=UDim.new(.5,0)
  local groove=Instance.new("UIStroke")
  groove.Thickness=i==1 and 2 or 1
  groove.Color=bay.x<0 and violet or bay.x>0 and ice or amber
  groove.Transparency=i==1 and .56 or .75
  groove.Parent=ring
  ring.Parent=score
 end
end
-- Paired fader ticks lead from the rally point to the first record.
for _,side in {-1,1} do
 for i,length in {4,8,12,7,3} do
  local tick=Instance.new("Frame")
  tick.Name="FaderTick"
  tick.AnchorPoint=Vector2.new(.5,.5)
  tick.Position=UDim2.fromOffset(hall.depth/2-(Layout.ApproachZ+79-i*5),hall.width/2+side*(21+length/2))
  tick.Size=UDim2.fromOffset(2,length)
  tick.BorderSizePixel=0
  tick.BackgroundColor3=side<0 and violet or ice
  tick.Parent=score
 end
end
-- Directional cuts printed into the deck. Gold points up the open axis,
-- the two meter colours peel towards cover and blue leads back to spawn.
-- World +X is canvas down and world -Z is canvas right.
local function laneArrow(x,z,angle,tint,kind)
 for _,side in {-1,1} do
  local arm=Instance.new("Frame")
  arm.Name=kind
  arm.AnchorPoint=Vector2.new(.5,.5)
  arm.Position=UDim2.fromOffset(hall.depth/2-z-side*3*math.sin(math.rad(angle)),
    hall.width/2+x+side*3*math.cos(math.rad(angle)))
  arm.Size=UDim2.fromOffset(9,2)
  arm.Rotation=angle-side*45
  arm.BorderSizePixel=0
  arm.BackgroundColor3=tint
  arm.Parent=score
 end
end
for _,side in {-1,1} do
 laneArrow(side*40,202,side*50,side<0 and violet or ice,"WingCut")
 for _,z in {-126,124} do laneArrow(side*(outerLane+7),z,180,routeBlue,"HomeCut") end
 laneArrow(0,Layout.CrossingZ*side,0,gold,"PushCut")
end
local bays={}
for _,bay in ipairs(Layout.Bays) do
 local group=Instance.new("Model")
 group.Name=string.format("CombatBay_%d_%d",bay.x,bay.z)
 group.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 group.Parent=arena
 bays[bay]=group
 -- Keep the record stack above the crossing lane tops (y=.065).
 disk(group,"RecordOuter",Vector3.new(bay.x,.075,bay.z),67,.06,ink)
 disk(group,"RecordGroove",Vector3.new(bay.x,.107,bay.z),55,.06,bay.x<0 and violet or ice)
 local vinyl=disk(group,"RecordInner",Vector3.new(bay.x,.139,bay.z),53.5,.06,Color3.fromRGB(33,43,68))
 local label=disk(group,"RecordLabel",Vector3.new(bay.x,.171,bay.z),20,.06,bay.x==0 and amber or deck)
 label.Material=Enum.Material.Metal
 label.Color=midnight
 labelRecord(label,bay)
 -- The top of these cylinders is +X. Leave the separate centre label
 -- clear and lay the grooves on a single occluded print on each record.
 local paint=panel(vinyl,Enum.NormalId.Right,320,320,"DeckGrooves")
 vinyl.DeckGrooves.MaxDistance=122
 vinyl.DeckGrooves.LightInfluence=.38
 local tint=bay.x<0 and violet or bay.x>0 and ice or amber
 for _,diameter in {.47,.51,.71,.76,.81,.92} do
  local band=diameter==.51 or diameter==.81
  local colour=band and tint:Lerp(slate,.49) or slate:Lerp(trim,.32)
  circle(paint,diameter,diameter,colour,"PressedGroove",band and 2.8 or 1.5)
 end
end
for _,cover in ipairs(Layout.Speakers) do
 local nearest,distance
 for _,bay in ipairs(Layout.Bays) do
  local d=(cover.x-bay.x)^2+(cover.z-bay.z)^2
  if not distance or d<distance then nearest,distance=bay,d end
 end
 -- The flank's visible drivers point home so newcomers see both cover
 -- choices on approach. The opposing bank faces the stage.
 local face=cover.z>=nearest.z and 1 or -1
 if cover.wing then face=math.sign(cover.z) end
 speaker(bays[nearest],cover.x,cover.z,face,cover,nearest)
end

-- The two entrance cabinets carry lighting booms over the first combat bay.
-- From spawn these frame the rally even when the distant stage is culled.
local rigs=Instance.new("Model")
rigs.Name="EntranceLighting"
rigs.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
rigs.Parent=arena
for _,side in {-1,1} do
 local function point(x,y)
  return Vector3.new(side*x,y,Layout.ApproachZ+42)
 end
 local foot,elbow,tip=point(53,12.4),point(49,26),point(36,29)
 box(rigs,"MountShoe",foot.X,12.4,foot.Z,6,.8,4,slate,false)
 stageBar(rigs,"LightingMast",foot,elbow,2.8,2.8,shell)
 stageBar(rigs,"LightingBoom",elbow,tip,2.3,2.8,shell)
 stageBar(rigs,"BoomStay",point(52,17),point(41,27.8),.7,.9,fascia)
 for _,x in {37,43} do
  local lamp=point(x,28.2-(x-36)*3/13)
  box(rigs,"FloodHousing",lamp.X,lamp.Y,lamp.Z,3.6,1.9,3.1,ink,false)
  box(rigs,"FloodLens",lamp.X,lamp.Y-.16,lamp.Z+1.61,2.65,.79,.14,Color3.fromRGB(248,157,76),false,neon)
 end
end

-- A meeting point in the first beam's range, inside the PvP floor.
-- The sign sits on the existing east speaker. The lane stays open to crossfire.
local rally=Instance.new("Model")
rally.Name="PulseRally"
rally.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
rally.Parent=arena
local rallyX,rallyZ=Layout.Rally.x,Layout.Rally.z
disk(rally,"RallyRim",Vector3.new(rallyX,.036,rallyZ),24,.06,gold)
disk(rally,"RallyInlay",Vector3.new(rallyX,.071,rallyZ),22.5,.06,ink)
for i,length in ipairs({3,7,13,8,4}) do
 box(rally,"PulseBar",rallyX+(i-3)*2.35,.117,rallyZ,1.05,.025,length,gold,false)
end
for _,side in {-1,1} do
 local from=Vector3.new(side*8,.095,Layout.Apron.startZ-2)
 local to=Vector3.new(rallyX+side*4,.095,rallyZ+13)
 local seam=CFrame.lookAt((from+to)/2,to)
 block(rally,"LeadIn",Vector3.new(.55,.035,(to-from).Magnitude),seam,gold,false)
end
local signZ=edgeZ-54
for _,x in {22.5,29.5} do
 box(rally,"SignBracket",x,10.575,signZ,.45,1.15,.6,trim,false)
end
local rallyBoard,rallyHint=sign(rally,"RallySign",24.6,13.65,signZ,15.5,5,"RALLY POINT","",gold,Enum.NormalId.Back)

-- Paired Halls have no NPC opponents. Keep the existing sign useful between matches.
if crossPlace then
 local players=game:GetService("Players")
 local function updateRally(leaving)
  local count=0
  for _,player in players:GetPlayers() do
   if player~=leaving then count+=1 end
  end
  rallyHint.Text=count<2 and "TRAINING IN OVERWORLD" or "DUELS & TRAVEL"
 end
 players.PlayerAdded:Connect(function() updateRally() end)
 players.PlayerRemoving:Connect(updateRally)
 updateRally()
end
local _,returnTitle=lettering(rallyBoard,trainingDestination,"AT SPAWN  →",blue,Enum.NormalId.Front)
-- Keep the first letter clear of the left status stack on approach.
returnTitle.Size=UDim2.fromScale(.76,.56)
returnTitle.Position=UDim2.fromScale(.20,.05)

local console=Layout.Desk
local desk=box(arena,"MixingDesk",console.x,4.5,console.z,console.width,9,console.depth,ink,true)
box(arena,"ConsoleShell",0,8.15,0,29.5,1,8.5,trim,false)
-- Print both meter banks on the desk, freeing eight parts for the skyline.
for _,face in {Enum.NormalId.Front,Enum.NormalId.Back} do
 local paint=panel(desk,face,384,128)
 for i,h in {.24,.43,.34,.5,.28,.4,.19,.32} do
  local x=.1+(i-1)*.108
  paint(x,.2,.048,.59,slate)
  paint(x,.79-h,.048,h,i<=4 and violet or ice)
  paint(x,.73-h,.048,.035,gold)
 end
end
local _,returnDirection=sign(arena,"TrainingReturnMarquee",console.x,12.4,
 console.z+console.depth/2+.23,console.width,7.2,"PVP AHEAD",trainingDestination.." BEHIND YOU",blue,Enum.NormalId.Back)
returnDirection.Position=UDim2.fromScale(.03,.64)
returnDirection.Size=UDim2.fromScale(.94,.32)
local spectrum=panel(arena.TrainingReturnMarquee,Enum.NormalId.Front,320,80)
for i=1,17 do
 local h=.14+.62*math.abs(math.sin(i*.71)*math.cos(i*.34))
 spectrum(.055+(i-1)*.053,.5-h/2,.031,h,violet:Lerp(ice,(i-1)/16),"SpectrumBar")
end
sign(arena,"HallSign",0,13.3,-edgeZ+2.225,32,5,"RESONANCE HALL","PVP ARENA",gold,Enum.NormalId.Back)

-- Wayfinding lives at full scale near the stations, where it can actually be read.
for _,side in {-1,1} do
 for _,z in {-edgeZ+52,-61,Layout.CrossingZ+95,routeTurn} do
  -- Keep placards clear of the blue path and set the last pair behind
  -- the corner. The arrow still points along the painted return lane.
  local x=side*(edgeX-42)
  local boardZ=z==routeTurn and z+5 or z
  box(arena,"TrainingSignPost",x,3.5,boardZ+.33,.54,7,.54,trim,false)
  local _,sub=sign(arena,"TrainingDirection",x,7,boardZ,16,4,
   z==routeTurn and (side==1 and "→ " or "← ")..trainingDestination or trainingDestination,
   "FOLLOW THE BLUE LINE",routeBlue,Enum.NormalId.Front)
  sub.TextWrapped=true
 end
end
-- Keep the plate above the touch HUD and west of the center duel lane.
-- A single outboard mast leaves the full width of the spawn approach clear.
local entrySignX,entrySignY,entrySignZ=-9.5,16.85,Layout.Apron.startZ-11
local entryWidth=10.25
do
 -- Clear the walking line from the apron to the west speaker pocket.
 local mastX=-42
 local left,right=mastX-.675,entrySignX+entryWidth/2
 local beamY=entrySignY-2.3
 local height=beamY-.25
 box(arena,"ApronSignPost",mastX,height/2,entrySignZ,1.35,height,1.05,slate,true)
 box(arena,"ApronSignRail",(left+right)/2,beamY,entrySignZ,right-left,.5,.74,slate,false)
 box(arena,"ApronSignLight",mastX,height/2,entrySignZ+.55,.21,height-1.2,.05,blue,false,neon)
 box(arena,"ApronSignEdge",entrySignX+.6,beamY,entrySignZ+.40,8.8,.10,.06,blue,false,neon)
end
local apronBoard=sign(arena,"ApronEntrySign",entrySignX,entrySignY,entrySignZ,entryWidth,4.1,
 "RESONANCE HALL","PvP PAST CYAN LINE",blue,Enum.NormalId.Back)

lettering(apronBoard,"SPAWN","SAFE INSIDE CYAN LINE",blue,Enum.NormalId.Front)

local entry=Layout.HallEntry
disk(arena,"SpawnMark",Vector3.new(entry.x,.075,entry.z),11,.06,slate)
disk(arena,"SpawnRing",Vector3.new(entry.x,.107,entry.z),8,.06,gold)
disk(arena,"SpawnCenter",Vector3.new(entry.x,.139,entry.z),7,.06,slate)
local spawn=Instance.new("SpawnLocation")
spawn.Name="ProtectedHallSpawn"
spawn.Size=Vector3.new(5,.2,5)
spawn.CFrame=CFrame.lookAt(Vector3.new(entry.x,.1,entry.z),Vector3.new(entry.x,.1,entry.z-10))
spawn.Transparency=1
spawn.Anchored=true
spawn.CanCollide=false
spawn.CanTouch=false
spawn.CanQuery=false
spawn.Duration=0
spawn.Parent=arena

local arrival=Layout.PracticeEntry
portal(arena,"TrainingPortal",Vector3.new(Layout.HallPortal.x,0,Layout.HallPortal.z),trainingDestination,
 crossPlace and "NEXUS CITY" or "RETURN TO PRACTICE",crossPlace and "Travel to overworld" or "Return to training",
 CFrame.lookAt(Vector3.new(arrival.x,3.5,arrival.z),Vector3.new(Layout.PracticePortal.x,3.5,Layout.PracticePortal.z)),Layout.ApronFootprint(),hallShell)
if crossPlace then
 world.Parent=workspace
 local point=Vector3.new(entry.x,3.8,entry.z)
 crossPlace.BindArrival(CFrame.lookAt(point,point-Vector3.zAxis),
  "PvP beyond the cyan line. Overworld portal behind spawn.")
 return
end

local training=Instance.new("Folder")
training.Name="TrainingPreview"
training.Parent=world
local practice=Layout.Practice
box(training,"TrainingDeck",practice.x,-1.5,practice.z,practice.width,3,practice.depth,deck,true)
local railHeight=practice.railHeight
for _,side in ipairs({-1,1}) do
 box(training,"SideRail",practice.x+side*(practice.width/2-1),railHeight/2,practice.z,2,railHeight,practice.depth,ink,true)
 box(training,"EndRail",practice.x,railHeight/2,practice.z+side*(practice.depth/2-1),practice.width-4,railHeight,2,ink,true)
end
sign(training,"ArrivalSign",practice.x-20,10,practice.z+10,25,4.8,"TRAINING LANDING","LOCAL PREVIEW",blue)
portal(training,"ArenaPortal",Vector3.new(Layout.PracticePortal.x,0,Layout.PracticePortal.z),"RESONANCE HALL","RETURN TO THE ARENA","Return to arena",
 CFrame.lookAt(Vector3.new(entry.x,3.5,entry.z),Vector3.new(entry.x,3.5,0)))
world.Parent=workspace

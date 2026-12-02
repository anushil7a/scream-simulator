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
Lighting.ClockTime=16.6
Lighting.Brightness=2.1
Lighting.Ambient=Color3.fromRGB(113,119,141)
Lighting.OutdoorAmbient=Color3.fromRGB(143,153,173)

local world=Instance.new("Folder")
world.Name="ResonanceArena"
local ink=Color3.fromRGB(26,34,47)
local slate=Color3.fromRGB(48,62,79)
local deck=Color3.fromRGB(89,101,117)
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
end

local function sign(parent,name,x,y,z,w,h,title,body,accent,face)
 local plate=box(parent,name,x,y,z,w,h,.45,ink,false)
 local gui=Instance.new("SurfaceGui")
 gui.Face=face or Enum.NormalId.Front
 gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
 gui.PixelsPerStud=40
 gui.LightInfluence=0
 gui.Parent=plate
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
 return plate,sub
end

local function speaker(parent,x,z,face,spec)
 local width,height,depth=spec.width,spec.height,spec.depth
 box(parent,"SpeakerCover",x,height/2,z,width,height,depth,ink,true)
 local front=z+face*(depth/2+.06)
 -- The visible baffles are flush with the solid cover and never catch the player.
 box(parent,"Baffle",x,height/2,front,width-2,height-1.1,.12,slate,false)
 for _,y in ipairs({height*.31,height*.69}) do
  local cone=block(parent,"SpeakerCone",Vector3.new(.16,height*.33,height*.33),
   CFrame.new(x,y,front+face*.15)*CFrame.Angles(0,math.pi/2,0),trim,false)
  cone.Shape=Enum.PartType.Cylinder
  local center=block(parent,"DustCap",Vector3.new(.19,height*.2,height*.2),
   CFrame.new(x,y,front+face*.28)*CFrame.Angles(0,math.pi/2,0),ink,false)
  center.Shape=Enum.PartType.Cylinder
 end
 box(parent,"SpeakerHeader",x,height-.65,front+face*.19,width-5,.26,.16,gold,false,neon)
end

local function portal(parent,name,position,title,body,action,travelTo,apron)
 local x,y,z=position.X,position.Y,position.Z
 if apron then
  box(parent,name.."Deck",apron.x,y+.035,apron.z,apron.width,.06,apron.depth,slate,false)
  local stripe=.32
  local front=apron.z-apron.depth/2
  box(parent,"SafeApronThreshold",apron.x,y+.072,front+stripe/2,apron.width,.012,stripe,blue,false)
  for _,side in ipairs({-1,1}) do
   local edge=apron.x+side*(apron.width-stripe)/2
   box(parent,"SafeApronEdge",edge,y+.072,apron.z+stripe/2,stripe,.012,apron.depth-stripe,blue,false)
  end
 else
  box(parent,name.."Deck",x,y+.03,z-3,19,.06,22,slate,false)
 end
 for _,side in ipairs({-1,1}) do
  box(parent,name.."Pillar",x+side*8,y+7,z,2.3,14,3,ink,true)
  box(parent,name.."VerticalLight",x+side*7,y+6,z-1.55,.45,12,.16,blue,false,neon)
  box(parent,name.."ApproachRail",x+side*4,y+.08,z-9,.3,.06,12,blue,false)
 end
 box(parent,name.."Header",x,y+14,z,18.3,2,3,ink,true)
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
 for i,height in ipairs({1.1,2.4,4.4,7.1,4.4,2.4,1.1}) do
  box(parent,name.."Wave",x+(i-4)*1.12,y+waveY,z+waveZ,.32,height*waveScale,.14,blue,false,neon)
 end
 sign(parent,name.."Sign",x,y+17.6,z-1.55,29,5.8,title,body,blue)
 local anchor=box(parent,name.."PromptAnchor",x,y+3.2,z-3,1,1,1,ink,false)
 anchor.Transparency=1
 local prompt=Instance.new("ProximityPrompt")
 prompt.Name=name
 prompt.ActionText=action
 prompt.ObjectText=title
 prompt.HoldDuration=.25
 prompt.MaxActivationDistance=10
 prompt.RequiresLineOfSight=false
 prompt.Parent=anchor
 if crossPlace then
  crossPlace.Bind(prompt)
 else
  prompt.Triggered:Connect(function(player)
   PortalTravel.Move(player,anchor,prompt.MaxActivationDistance,travelTo)
  end)
 end
end

local arena=Instance.new("Folder")
arena.Name="Hall"
arena.Parent=world
local hall=Layout.Hall
box(arena,"ArenaFloor",hall.x,-1.5,hall.z,hall.width,3,hall.depth,deck,true,Enum.Material.Concrete)
local edgeX,edgeZ=hall.width/2,hall.depth/2
local routeTurn=Layout.HallEntry.z
for _,side in ipairs({-1,1}) do
 local outerLane=edgeX-30
 box(arena,"BackWall",0,8,side*(edgeZ-1),hall.width,16,2,ink,true)
 box(arena,"SideWall",side*(edgeX-1),8,0,2,16,hall.depth-2,ink,true)
 box(arena,"SideTrack",side*(edgeX-15),.035,0,.5,.06,hall.depth-30,gold,false)
 box(arena,"TrainingLane",side*outerLane,.035,0,.28,.06,routeTurn*2,routeBlue,false)
 box(arena,"TrainingTurn",side*(outerLane+Layout.Apron.halfWidth)/2,.035,routeTurn,
  outerLane-Layout.Apron.halfWidth,.06,.28,routeBlue,false)
 -- Two direct routes bypass the central desk. The south split meets the
 -- blue threshold without forcing a fight through the protected entry.
 for _,z in {-176,176} do
  box(arena,"CenterLane",side*18,.035,z,.28,.06,330,routeBlue,false)
  box(arena,"BayCrossing",side*190,.035,z,344,.06,.28,routeBlue,false)
 end
 for _,z in {-250,0,250} do
  box(arena,"WallLight",side*(edgeX-2.06),12,z,.11,.35,112,trim,false)
  for index=1,7 do
   local barHeight=2+math.sin(index*1.1)^2*6
   box(arena,"Equalizer",side*(edgeX-2.2),6,z+index*6-24,.2,barHeight,2,index%2==0 and gold or trim,false)
  end
 end
end

local bays={}
for _,bay in ipairs(Layout.Bays) do
 local group=Instance.new("Model")
 group.Name=string.format("CombatBay_%d_%d",bay.x,bay.z)
 group.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 group.Parent=arena
 bays[bay]=group
 disk(group,"RecordOuter",Vector3.new(bay.x,.035,bay.z),67,.06,slate)
 disk(group,"RecordGroove",Vector3.new(bay.x,.067,bay.z),55,.06,trim)
 disk(group,"RecordInner",Vector3.new(bay.x,.099,bay.z),53.5,.06,slate)
 disk(group,"RecordLabel",Vector3.new(bay.x,.131,bay.z),20,.06,deck)
end
for _,cover in ipairs(Layout.Speakers) do
 local nearest,distance
 for _,bay in ipairs(Layout.Bays) do
  local d=(cover.x-bay.x)^2+(cover.z-bay.z)^2
  if not distance or d<distance then nearest,distance=bay,d end
 end
 speaker(bays[nearest],cover.x,cover.z,cover.z>=nearest.z and 1 or -1,cover)
end

-- A meeting point in the first beam's range, inside the PvP floor.
-- The sign sits on the existing east speaker. The lane stays open to crossfire.
local rally=Instance.new("Model")
rally.Name="PulseRally"
rally.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
rally.Parent=arena
local rallyZ=Layout.Apron.startZ-24
disk(rally,"RallyRim",Vector3.new(0,.036,rallyZ),24,.06,gold)
disk(rally,"RallyInlay",Vector3.new(0,.071,rallyZ),22.5,.06,ink)
for i,length in ipairs({3,7,13,8,4}) do
 box(rally,"PulseBar",(i-3)*2.35,.117,rallyZ,1.05,.025,length,gold,false)
end
for _,side in {-1,1} do
 local from=Vector3.new(side*8,.095,Layout.Apron.startZ-2)
 local to=Vector3.new(side*4,.095,rallyZ+13)
 local seam=CFrame.lookAt((from+to)/2,to)
 block(rally,"LeadIn",Vector3.new(.55,.035,(to-from).Magnitude),seam,gold,false)
end
local signZ=edgeZ-54
for _,x in {24,32} do
 box(rally,"SignBracket",x,11.15,signZ,.45,2.3,.6,trim,false)
end
sign(rally,"RallySign",28,14.6,signZ,17,5,"RALLY POINT","MEET AT THE GOLD PULSE",gold,Enum.NormalId.Back)

local console=Layout.Desk
box(arena,"MixingDesk",console.x,4.5,console.z,console.width,9,console.depth,ink,true)
box(arena,"ConsoleShell",0,8.15,0,29.5,1,8.5,trim,false)
for _,side in ipairs({-1,1}) do
 for i=1,8 do
  local h=1+(i%3)*.63
  box(arena,"ChannelMeter",i*2.6-11.7,5.7,side*4.05,.5,h,.14,gold,false)
 end
end
local _,returnDirection=sign(arena,"TrainingReturnMarquee",console.x,12.4,
 console.z+console.depth/2+.23,console.width,7.2,"PVP AHEAD",trainingDestination.." BEHIND YOU",blue,Enum.NormalId.Back)
returnDirection.Position=UDim2.fromScale(.03,.64)
returnDirection.Size=UDim2.fromScale(.94,.32)
sign(arena,"HallSign",0,13.3,-edgeZ+2.4,32,5,"RESONANCE HALL","PVP ARENA",gold,Enum.NormalId.Back)
for _,side in ipairs({-1,1}) do
 for i,height in ipairs({1.4,3.2,5.6,8.9,6.5,4.3,2.6}) do
  box(arena,"StageWave",side*(19+i*2.3),7,-edgeZ+2.2,1.15,height,.25,trim,false)
 end
end

-- Wayfinding lives at full scale near the stations, where it can actually be read.
for _,side in {-1,1} do
 for _,z in {-304,-72,150,routeTurn} do
  local x=side*(edgeX-39)
  box(arena,"TrainingSignPost",x,3.5,z+.33,.54,7,.54,trim,false)
  local _,sub=sign(arena,"TrainingDirection",x,7,z,16,4,
   z==routeTurn and (side==1 and "← " or "→ ")..trainingDestination or trainingDestination,
   "FOLLOW THE BLUE LINE",routeBlue,Enum.NormalId.Front)
  sub.TextWrapped=true
 end
end
-- Leave the center of the entrance clear at third-person camera height.
local entrySignX,entrySignZ=-12,Layout.Apron.startZ-5
for _,side in {-1,1} do
 box(arena,"ApronSignPost",entrySignX+side*7,4.05,entrySignZ-.33,.42,8.1,.42,trim,true)
end
sign(arena,"ApronEntrySign",entrySignX,8.6,entrySignZ,15.2,3.5,"RESONANCE HALL","CROSS THE LINE TO ENTER PvP",blue,Enum.NormalId.Back)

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
 crossPlace and "NEXUS ARRIVAL" or "RETURN TO PRACTICE",crossPlace and "Travel to overworld" or "Return to training",
 CFrame.lookAt(Vector3.new(arrival.x,3.5,arrival.z),Vector3.new(Layout.PracticePortal.x,3.5,Layout.PracticePortal.z)),Layout.ApronFootprint())
if crossPlace then
 world.Parent=workspace
 local point=Vector3.new(entry.x,3.8,entry.z)
 crossPlace.BindArrival(CFrame.lookAt(point,point-Vector3.zAxis),
  "Safe arrival. The blue line marks the arena. The overworld portal is behind you.")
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

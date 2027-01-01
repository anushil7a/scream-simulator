-- Local renderer check using generated Hall geometry, simulated services and clock.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local function signal()
 local s={}
 function s:Connect(cb)
  self.cb=cb
  return {Disconnect=function() self.cb=nil end}
 end
 return s
end
local function folder(children)
 children.WaitForChild=function(self,name) return assert(self[name],name) end
 return children
end
for _,key in {"Destroying","DescendantAdded","DescendantRemoving"} do
 local s=signal()
 rb.implementProperty("Folder",key,function() return s end)
end
local function read(name) return fs.readFile("prototypes/resonance-arena/"..name..".luau") end
local layout=luau.load(read("Layout"))()
local remotes=folder({Effect={OnClientEvent=signal()}})
local config={ResonanceLayout=layout,InArena=function(p)
 return layout.Contains(layout.Hall,p) and p.Y>=0 and p.Y<=16 and not layout.IsSafeApron(p)
end}
local shared=folder({ResonanceLayout=layout,Config=config})
local players={GetPlayers=function() return {} end,PlayerAdded=signal(),PlayerRemoving=signal()}
local services={ReplicatedStorage=folder({Shared=shared,ScreamRemotes=remotes}),
 Players=players,RunService={Heartbeat=signal()},GuiService={ReducedMotionEnabled=false},Lighting=rb.Instance.new("Lighting")}
local gate={Bind=function() end,BindArrival=function() end}
local env=table.clone(rb)
env.workspace=rb.Instance.new("Folder")
env.script={Parent={FindFirstChild=function() return gate end}}
env.game={GetService=function(_,key)return (assert(services[key], "Unexpected service in the Hall feedback fixture"))end}
env.require=function(module)
 assert(module==layout or module==gate or module==config, "Unexpected module in the Hall feedback fixture")
 return module
end
luau.load(read("Arena.server"),{environment=env})()
local hall=env.workspace.ResonanceArena.Hall
local shell=hall.HallShell
assert(shell:IsA("Model") and shell.ModelStreamingMode==rb.Enum.ModelStreamingMode.Persistent,"Hall shell can stream out")
local counts={ArenaFloor=1,BackWall=2,SideWall=2,TrainingPortalDeck=1,SafeApronThreshold=1,SafeApronEdge=2,BoundaryBeat=6}
for _,part in shell:GetChildren() do
 assert(counts[part.Name] and counts[part.Name]>0,"Unexpected persistent Hall shell part "..part.Name)
 counts[part.Name]-=1
 local solid=part.Name=="ArenaFloor" or part.Name=="BackWall" or part.Name=="SideWall"
 assert(part:IsA("BasePart") and part.Anchored and not part.CanTouch,"Shell part moved or gained touch events")
 assert(part.CanCollide==solid and part.CanQuery==solid and part.CastShadow==solid,"Shell part flags changed")
end
for name,left in counts do assert(left==0,"Missing persistent Hall shell part "..name) end
local sky=services.Lighting.HallSky
assert(sky:IsA("Sky") and sky.StarCount==450 and sky.SunAngularSize==6 and sky.MoonAngularSize==8,"Missing Hall sky treatment")
assert(services.Lighting.TimeOfDay=="18:27:00" and not services.Lighting:FindFirstChildOfClass("BloomEffect"),"Hall lost blue hour or gained bloom")
-- Lune stores the CFrame but does not synthesize the Position accessor.
for _,part in hall:GetDescendants() do
 if part:IsA("BasePart") then part.Position=part.CFrame.Position end
end
local root={Position=rb.Vector3.new(0,3,layout.HallEntry.z)}
local player={Character={FindFirstChild=function() return root end},BossReducedEffects=false}
function player:GetAttribute(key) return self[key] end
players.LocalPlayer=player
local time=10
local deferred={}
env.task={defer=function(fn) table.insert(deferred,fn) end}
env.os={clock=function()return time end}
env.workspace=folder({ScreamSimulatorWorld=folder({Hall=hall}),GetServerTimeNow=env.os.clock})
env.script={Destroying=signal()}
local code=fs.readFile("src/StarterPlayer/StarterPlayerScripts/HallFeedback.client.luau")
local launch=luau.load(code,{environment=env})
launch()
local event=remotes.Effect.OnClientEvent
local heartbeat=services.RunService.Heartbeat
local function step(seconds)
 time+=seconds
 heartbeat.cb(seconds)
end
local function cast(position,kind)
 event.cb(kind or "SustainedBeam",position,1,nil,rb.Vector3.xAxis,30,7)
end
local deck=shell.TrainingPortalDeck
local badge=deck.HallBoundary
local rim=shell.ArenaFloor.VinylInlays["DuelRing_0_"..layout.ApproachZ]:FindFirstChildOfClass("UIStroke")
local original=rim.Color
player.DuelCentre=rb.Vector3.new(0,3.8,layout.ApproachZ)
root.Position=player.DuelCentre
step(.11)
assert(rim.Color==rb.Color3.fromRGB(255,203,99) and rim.Thickness==2, "Duel ring did not highlight in gold inside the play area")
player.BossReducedEffects=true
root.Position+=rb.Vector3.xAxis*45
step(.11)
assert(rim.Color==rb.Color3.fromRGB(255,128,93) and rim.Thickness==3, "Duel ring did not warn near its outer edge")
player.DuelCentre=nil
player.BossReducedEffects=false
root.Position=rb.Vector3.new(0,3,layout.HallEntry.z)
step(.11)
assert(rim.Color==original and rim.Thickness==1, "Duel ring did not restore its prior color and width")
-- Bound the rotated stroke rectangles on the surface's longitudinal axis.
for _,line in badge:GetDescendants() do
 if line:IsA("Frame") and line.Size.X.Offset>0 then
  local a=math.rad(line.Rotation)
  local half=(math.abs(math.cos(a))*line.Size.X.Offset+math.abs(math.sin(a))*line.Size.Y.Offset)/32
  local center=deck.Size.Z-line.Position.X.Offset/16
  assert(center-half>.78 and center+half<3.5,"Floor crest overlaps threshold or spawn disc")
 end
end
local function mark(active)
 step(.11)
 assert(badge.Enabled and badge.Shield.Visible~=active and badge.Crossed.Visible==active, "Boundary crest did not show the current protection state")
 assert((badge.WaveFill.BackgroundColor3==rb.Color3.fromRGB(255,203,99))==active, "Boundary crest fill did not match the active state")
end
assert(not badge.AlwaysOnTop and not badge.Active, "Boundary crest can intercept input or render over scenery")
mark(false)
-- Streaming can remove the whole deck without destroying its descendants.
local old=badge
hall.DescendantRemoving.cb(deck)
hall.DescendantRemoving.cb(old)
deck.Parent=nil
assert(not old.Enabled and #deferred==1, "Old boundary crest was not hidden and queued for cleanup")
table.remove(deferred)()
step(.11)
assert(not deck:FindFirstChild("HallBoundary"),"Old boundary remained on the detached deck")
deck.Parent=hall
hall.DescendantAdded.cb(deck)
hall.DescendantAdded.cb(deck)
local count=0
for _,item in deck:GetChildren() do
 if item.Name=="HallBoundary" then count+=1 end
end
badge=deck.HallBoundary
assert(count==1 and badge~=old,"Reattached deck must have a single fresh boundary")
mark(false)
-- Reattach before deferred destruction. Cleanup must spare the new crest.
old=badge
hall.DescendantRemoving.cb(old)
hall.DescendantRemoving.cb(deck)
deck.Parent=nil
deck.Parent=hall
hall.DescendantAdded.cb(deck)
assert(not old.Enabled and #deferred==1, "Old boundary crest was not hidden and queued for cleanup")
table.remove(deferred)()
badge=deck.HallBoundary
assert(badge~=old, "Boundary crest was not replaced after reattachment")
mark(false)
player.ProtectionEnds=time+1
root.Position=rb.Vector3.new(0,3,layout.Apron.startZ-.1)
mark(false)
step(1)
mark(true)
for _,x in {15.99,16,16.01,16,15.99} do
 root.Position=rb.Vector3.new(x,3,layout.Apron.startZ)
 mark(x>16)
end
root.Position=rb.Vector3.new(0,3,layout.Rally.z)
local near,distant
local meters,bars=0,0
for _,item in hall:GetDescendants() do
 if item.Name=="MeterSegment" then
  meters+=1
  if item.Parent.Parent.Position.Z>layout.Rally.z and item.BackgroundColor3~=rb.Color3.fromRGB(255,203,99) then near=item end
 elseif item.Name=="SpectrumBar" then
  bars+=1
  if item.Parent.Parent.Name=="StageBack" then distant=item end
 end
end
assert(meters==84 and bars==29, "Hall speaker meter or desk bar count changed")
-- All nine record calls recur on the same bay's reverse faces and in
-- both galleries. No overlay is allowed to mask combatants.
local records,printed,galleries,cabinets={},0,0,{}
local function checkCode(surface,marks)
 local code=assert(surface:GetAttribute("BayCode"))
 local n=0
 for _,item in marks:GetChildren() do if item.Name=="RowBar" then n+=1 end end
 assert(marks.BaySymbol and n==tonumber(code:sub(-1)) and n>=1 and n<=3, "Speaker badge lost its bay symbol or lane count")
 assert(not surface.Active and not surface.AlwaysOnTop, "Speaker badge can intercept input or render over scenery")
 return code
end
for _,item in hall:GetDescendants() do
 if item.Name=="RecordBadge" then
  local key=checkCode(item,item.Callout)
  local centre=item.Parent.Position
  local column=centre.X<0 and "BASS" or centre.X>0 and "ECHO" or "PULSE"
  assert(key==column.." "..(centre.Z>0 and 1 or centre.Z<0 and 3 or 2), "Record badge identifies the wrong bay")
  assert(not records[key], "A bay has more than one record badge");records[key]=item.Parent.Parent
 elseif item.Name=="DuelBaffle" or item.Name=="StageAmplifier" or item.Name=="SpeakerCover" then
  table.insert(cabinets,item)
 end
end
local nr=0;for _ in records do nr+=1 end
assert(nr==9 and #cabinets==66, "Hall record or tactical cabinet count changed")
for _,item in hall:GetDescendants() do
 if item.Name=="GalleryCallouts" then
  local seen,n={},0
  for _,word in item:GetChildren() do
   if word.Name=="BayName" then
    assert(records[word.Text] and not seen[word.Text], "Gallery callout duplicates a bay or names an unknown one");seen[word.Text]=true;n+=1
   end
  end
  assert(n==9, "Gallery callout does not name every bay");galleries+=1
 elseif item:IsA("SurfaceGui") and item:GetAttribute("BayCode") and item.Name~="RecordBadge" then
  local code=checkCode(item,item)
  if item.Name~="ArrayMeters" then
   assert(records[code]==item.Parent.Parent,"Speaker sends players to another record")
  end
  local rims,coils,caps,rails,wells=0,0,0,0,0
  for _,part in item:GetChildren() do
   if part.Name=="DriverRim" then
    rims+=1
    local size=item.Parent.Size
    assert(math.abs(part.Size.X.Scale*size.X-part.Size.Y.Scale*size.Y)<.001, "Compact speaker driver appears stretched")
   elseif part.Name=="VoiceCoil" then coils+=1
   elseif part.Name=="Dome" then caps+=1;assert(part:FindFirstChildOfClass("UIGradient"))
   elseif part.Name=="EdgeRail" then rails+=1
   elseif part.Name=="FaderWell" then wells+=1 end
  end
  assert(rims==2 and coils==2 and caps==2 and rails==2 and wells==2, "Dual speaker print lost matching driver details")
  printed+=1
 end
end
assert(printed==88 and galleries==2, "Printed speaker face or gallery callout count changed")
-- Use one moving virtual camera. Test both directions and a steady view.
local V=rb.Vector3.new
local lens={ViewportSize=rb.Vector2.new(1200,720),FieldOfView=70,calls=0}
local selected
function lens:WorldToViewportPoint(point)
 self.calls+=1
 return point==selected and V(600,360,250) or V(-500,0,250)
end
env.workspace.CurrentCamera=lens
for _,body in cabinets do
 selected=body.Position
 for _,side in {-1,1} do
  lens.CFrame=rb.CFrame.new(selected+V(0,5,side*250))
  step(.2)
  local print=assert(body:FindFirstChild("HallDistanceFace"),"Far face missing")
  assert(print.Face==(side>0 and rb.Enum.NormalId.Back or rb.Enum.NormalId.Front), "Compact cabinet graphics appeared on the wrong face")
  local lamps,rims,facets=0,0,0
  for _,part in print:GetChildren() do
   assert(part:IsA("Frame") and #part:GetChildren()==0,"Distant print has extra render layers")
   if part.Name=="Facet" then
    assert(part.Rotation%45==0 and part.Rotation~=0, "Compact driver facet rotation lost its diagonal alignment")
    local ratio=part.Size.Y.Scale*print.CanvasSize.Y/(part.Size.X.Scale*print.CanvasSize.X)
    assert(math.abs(ratio-(math.sqrt(2)-1))<.001,"Irregular driver facet")
    facets+=1
   end
   if part.Name=="Lamp" then lamps+=1 elseif part.Name=="DriverRim" then rims+=1 end
  end
  local expected=body.Name~="SpeakerCover"
  for _,panel in body:GetChildren() do
   if panel~=print and panel:IsA("SurfaceGui") then
    assert(not panel.Enabled, "Distant speaker displayed an original panel over its compact face")
    if panel.Face==print.Face and panel:GetAttribute("BayCode") then expected=true end
   end
  end
  assert(rims==(expected and 2 or 0) and lamps==14 and facets==(expected and 18 or 0), "Compact speaker print lost driver details or lamps")
  assert(#print:GetChildren()<=41, "Compact speaker print exceeded its component budget")
  local snapshot=lens.calls
  step(.25);assert(lens.calls==snapshot and print==body.HallDistanceFace, "Stationary camera rebuilt or relaid out the compact print")
 end
 lens.CFrame=rb.CFrame.new(selected+V(0,0,-92))
 step(.2);assert(body:FindFirstChild("HallDistanceFace"),"Early handoff")
 lens.CFrame=rb.CFrame.new(selected+V(0,0,-87))
 step(.2);assert(not body:FindFirstChild("HallDistanceFace"),"Missing close art")
 lens.CFrame=rb.CFrame.new(selected+V(0,0,-92))
 step(.2);assert(not body:FindFirstChild("HallDistanceFace"),"Camera bob toggled artwork")
 lens.CFrame=rb.CFrame.new(selected+V(0,3,19))
 step(.2)
 assert(not body:FindFirstChild("HallDistanceFace"), "Compact cabinet print remained after moving near the cabinet")
 for _,face in body:GetChildren() do if face:IsA("SurfaceGui") then assert(face.Enabled, "Original cabinet panel did not return at close range") end end
end
print("PASS nine records, two gallery callouts, 88 printed faces, 132 simulated distance transitions")
local tint,size=near.BackgroundColor3,distant.Size
cast(root.Position,"TestBeam")
step(.11)
assert(near.BackgroundColor3==tint, "Test Beam unexpectedly activated the near meter")
for _=1,40 do cast(root.Position) end
step(.11)
assert(near.BackgroundColor3~=tint and distant.Size==size, "Near cast failed to brighten locally or affected a distant meter")
local peak=near.BackgroundColor3
step(.065)
assert(near.BackgroundColor3==peak, "Brief feedback hold did not preserve the meter peak")
step(.65)
assert(near.BackgroundColor3==tint, "Near meter did not recover its idle color")
root.Position=rb.Vector3.new(0,3,layout.Combat.minZ+23)
cast(root.Position)
step(.11)
assert(distant.Size~=size and near.BackgroundColor3==tint, "Distant cast missed its meter or changed the near meter")
services.GuiService.ReducedMotionEnabled=true
step(.11)
assert(distant.Size==size, "Reduced-motion setting did not reset the distant meter")
services.GuiService.ReducedMotionEnabled=false
player.BossReducedEffects=true
cast(root.Position)
step(.11)
assert(distant.Size==size, "Reduced effects setting permitted a meter pulse")
player.BossReducedEffects=false
cast(root.Position)
step(.11)
assert(distant.Size~=size, "Restored effects setting did not allow a distant pulse")
env.script.Destroying.cb()
for _,body in cabinets do
 assert(not body:FindFirstChild("HallDistanceFace"), "Feedback teardown left a compact cabinet print attached")
 for _,face in body:GetChildren() do if face:IsA("SurfaceGui") then assert(face.Enabled, "Feedback teardown did not restore original cabinet panels") end end
end
assert(not event.cb and not heartbeat.cb and not deck:FindFirstChild("HallBoundary") and distant.Size==size, "Feedback teardown left listeners, floor crest, or animated meters")
config.ResonanceLayout=nil
launch()
assert(not event.cb and not heartbeat.cb and not deck:FindFirstChild("HallBoundary"), "Non-Hall startup attached Hall-only feedback")
print("PASS simulated Hall floor crossing, shield expiry, 113 strip frames, local range, burst, decay, motion settings, cleanup and non-Hall exit")

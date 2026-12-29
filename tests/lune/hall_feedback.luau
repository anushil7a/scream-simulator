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
 Players=players,RunService={Heartbeat=signal()},GuiService={ReducedMotionEnabled=false},Lighting={}}
local gate={Bind=function() end,BindArrival=function() end}
local env=table.clone(rb)
env.workspace=rb.Instance.new("Folder")
env.script={Parent={FindFirstChild=function() return gate end}}
env.game={GetService=function(_,key)return assert(services[key])end}
env.require=function(module)
 assert(module==layout or module==gate or module==config)
 return module
end
luau.load(read("Arena.server"),{environment=env})()
local hall=env.workspace.ResonanceArena.Hall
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
local deck=hall.TrainingPortalDeck
local badge=deck.HallBoundary
local rim=hall.ArenaFloor.VinylInlays["DuelRing_0_"..layout.ApproachZ]:FindFirstChildOfClass("UIStroke")
local original=rim.Color
player.DuelCentre=rb.Vector3.new(0,3.8,layout.ApproachZ)
root.Position=player.DuelCentre
step(.11)
assert(rim.Color==rb.Color3.fromRGB(255,203,99) and rim.Thickness==2)
player.BossReducedEffects=true
root.Position+=rb.Vector3.xAxis*45
step(.11)
assert(rim.Color==rb.Color3.fromRGB(255,128,93) and rim.Thickness==3)
player.DuelCentre=nil
player.BossReducedEffects=false
root.Position=rb.Vector3.new(0,3,layout.HallEntry.z)
step(.11)
assert(rim.Color==original and rim.Thickness==1)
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
 assert(badge.Enabled and badge.Shield.Visible~=active and badge.Crossed.Visible==active)
 assert((badge.WaveFill.BackgroundColor3==rb.Color3.fromRGB(255,203,99))==active)
end
assert(not badge.AlwaysOnTop and not badge.Active)
mark(false)
-- Streaming can remove the whole deck without destroying its descendants.
local old=badge
hall.DescendantRemoving.cb(deck)
hall.DescendantRemoving.cb(old)
deck.Parent=nil
assert(not old.Enabled and #deferred==1)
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
assert(not old.Enabled and #deferred==1)
table.remove(deferred)()
badge=deck.HallBoundary
assert(badge~=old)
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
assert(meters==84 and bars==29)
local tint,size=near.BackgroundColor3,distant.Size
cast(root.Position,"TestBeam")
step(.11)
assert(near.BackgroundColor3==tint)
for _=1,40 do cast(root.Position) end
step(.11)
assert(near.BackgroundColor3~=tint and distant.Size==size)
local peak=near.BackgroundColor3
step(.065)
assert(near.BackgroundColor3==peak)
step(.65)
assert(near.BackgroundColor3==tint)
root.Position=rb.Vector3.new(0,3,layout.Combat.minZ+23)
cast(root.Position)
step(.11)
assert(distant.Size~=size and near.BackgroundColor3==tint)
services.GuiService.ReducedMotionEnabled=true
step(.11)
assert(distant.Size==size)
services.GuiService.ReducedMotionEnabled=false
player.BossReducedEffects=true
cast(root.Position)
step(.11)
assert(distant.Size==size)
player.BossReducedEffects=false
cast(root.Position)
step(.11)
assert(distant.Size~=size)
env.script.Destroying.cb()
assert(not event.cb and not heartbeat.cb and not deck:FindFirstChild("HallBoundary") and distant.Size==size)
config.ResonanceLayout=nil
launch()
assert(not event.cb and not heartbeat.cb and not deck:FindFirstChild("HallBoundary"))
print("PASS simulated Hall floor crossing, shield expiry, 113 strip frames, local range, burst, decay, motion settings, cleanup and non-Hall exit")

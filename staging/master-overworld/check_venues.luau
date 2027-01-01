-- From checkout root: lune run staging/master-overworld/check_venues.luau
-- Exercise the staged modules in memory without starting Studio or a build.
local fs,rb,luau=require("@lune/fs"),require("@lune/roblox"),require("@lune/luau")
local V,C=rb.Vector3.new,rb.CFrame.new
local function node(parent,name,class)
    local p=rb.Instance.new(class or "Folder")
    p.Name,p.Parent=name,parent
    return p
end
local function part(parent,name,pos)
    local p=node(parent,name,"Part")
    -- Lune models Position separately from CFrame.
    p.CFrame,p.Position,p.Size=C(pos),pos,V(2,2,.16)
    p.Color=rb.Color3.fromRGB(45,54,65)
    p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
    return p
end
local function execute(file,env)
    return luau.load(fs.readFile("staging/master-overworld/"..file..".luau"),{environment=env})()
end
local root=node(nil,"Workspace")
local world=node(root,"ScreamSimulatorWorld")
local stage=node(world,"MasterOverworld")
local court=node(stage,"Anthem court")
local field=part(court,"Anthem stage",V(-330,.107,120))
local beat=part(court,"Beat",V(-330,.123,164))
local ramp=part(world,"GardenArena",V(-240,8,110))
ramp.Size=V(36,1,101.27)
ramp.CFrame=C(-240,8,110)*rb.CFrame.Angles(0,-math.pi/2,0)*rb.CFrame.Angles(math.atan(.16),0,0)
execute("Venues",rb)(stage)
local gates=stage["Anthem gates"]
local counts={}
for _,p in gates:GetChildren() do
    assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery,p.Name)
    assert(p.Material~=rb.Enum.Material.Neon,p.Name)
    counts[p.Name]=(counts[p.Name] or 0)+1
    if p.Name=="Landing" then
        local localTop=ramp.CFrame:PointToObjectSpace(p.CFrame*V(0,p.Size.Y/2,0))
        assert(math.abs(localTop.Y-ramp.Size.Y/2-.0685)<.001 and math.abs(localTop.Z)+p.Size.Z/2<ramp.Size.Z/2)
        continue
    end
    local offset=p.CFrame.Position-field.Position
    local perpendicular=math.min(math.abs(offset.X),math.abs(offset.Z))
    local half=p.Size.X/2 -- local X spans the aisle in both portal frames
    if p.CFrame.Y-p.Size.Y/2<16 and p.CFrame.Y+p.Size.Y/2>.25 then
        assert(perpendicular-half>12.5,"Gate narrowed the opening at "..p.Name)
    end
    assert(math.max(math.abs(offset.X),math.abs(offset.Z))-p.Size.Z/2>48,"Reached fighting ring")
end
assert(counts["Anthem fan"]==18 and counts.Trident==6 and counts.Pilaster==4 and counts.Landing==8)
assert(#gates:GetChildren()<=155)

local function signal()
    local s={}
    function s:Connect(fn)
        s.callback=fn
        return {Disconnect=function()s.callback=nil end}
    end
    return s
end
local now=100
local heartbeat,destroy=signal(),signal()
local player={Character=node(root,"Character"),GetAttribute=function()return false end}
local gui={ReducedMotionEnabled=false}
local services={RunService={Heartbeat=heartbeat},Players={LocalPlayer=player},GuiService=gui}
local env=table.clone(rb)
env.game={GetService=function(_,service)return services[service] end}
env.workspace={GetServerTimeNow=function()return now end,FindFirstChild=function(_,name)return root:FindFirstChild(name) end}
env.script={Destroying=destroy}
local folder=node(world,"BossEncounters")
local avatar=part(player.Character,"HumanoidRootPart",field.Position)
local aurelia=node(folder,"aurelia")
part(aurelia,"Core",field.Position)
local typhon=node(folder,"typhon")
local core=part(typhon,"Core",V(8,33,-282))
local bar=part(world,"EqualizerBar0",V(8,35,-318))
local cone=part(node(node(world,"Map10Finishing"),"North"),"NorthAudio0Driver1_2",V(8,70,-410))
local base,home,size=bar.Color,bar.CFrame,bar.Size
local function step(dt)
    now+=dt
    heartbeat.callback(dt)
end
execute("VenueResponse.client",env)
step(.3)
assert(beat.Color==base and bar.Color==base,"Idle venue changed")
typhon:SetAttribute("VenueCounterAt",now)
step(.3)
assert(bar.Color==base,"Distant response played")
aurelia:SetAttribute("VenueCounterAt",now-2)
step(.3)
assert(beat.Color==base,"Stale response replayed")
aurelia:SetAttribute("VenueCounterAt",now)
step(.4)
assert(beat.Color~=base and bar.Color==base,"Aurelia did not answer in isolation")
step(.7)
assert(beat.Color==base,"Beat stayed lit")
avatar.CFrame,avatar.Position=core.CFrame,core.Position
typhon:SetAttribute("VenueCounterAt",now)
step(.5)
assert(bar.Size.Y>size.Y and bar.Size.Y<=6.72 and cone.Color~=base,"Missing meter or cone response")
assert(math.abs(bar.CFrame.Y-bar.Size.Y/2-home.Y+size.Y/2)<.001,"Meter moved off baseline")
gui.ReducedMotionEnabled=true
step(.12)
assert(bar.Size==size and bar.CFrame==home and bar.Color~=base,"Reduced motion must stay still")
folder.Parent=nil
step(.11)
assert(cone.Color==base and bar.Color==base,"Response leaked into next room")
folder.Parent=world
step(.11)
assert(bar.Color==base,"Old stamp replayed")
typhon:SetAttribute("VenueCounterAt",now)
step(.3)
assert(bar.Color~=base)
destroy.callback()
assert(not heartbeat.callback and bar.Color==base and cone.Color==base,"Cleanup failed")
print("PASS",#gates:GetChildren(),"venue parts, aisle clearance, ramp, counter timing, isolation, comfort and teardown")

-- Run offline from the checkout with: lune run tests/lune/hall_footprint.luau
-- Generate the paired Hall with Lune's Roblox datatypes on both revisions.
-- The two service doubles skip player events and travel. No Studio physics.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local process=require("@lune/process")
local baseline="01e33bb28636eb4ebfd8a8236df8c60bffab9818"
local measure=fs.readFile("tests/StudioHallFootprint.luau")

local function build(before)
    local function source(name)
        local path="prototypes/resonance-arena/"..name
        if not before then return fs.readFile(path) end
        local result=process.exec("git",{"show",baseline..":"..path})
        assert(result.ok,result.stderr)
        return result.stdout
    end
    local layout=luau.load(source("Layout.luau"))()
    local signal={Connect=function() end}
    local services={
        Players={GetPlayers=function() return {} end,PlayerAdded=signal,PlayerRemoving=signal},
        ReplicatedStorage={Shared={ResonanceLayout=layout}},
        Lighting={},
        RunService={IsServer=function()return true end,IsStudio=function()return true end},
    }
    local gate={Bind=function() end,BindArrival=function() end}
    local env={
        game={GetService=function(_,service)return assert(services[service])end,GameId=0,PlaceId=0},
        script={Parent={FindFirstChild=function() return gate end}},
        require=function(mod) assert(mod==gate or mod==layout) return mod end,
        workspace=rb.Instance.new("Folder"),
    }
    for _,name in {"Instance","Enum","Vector3","Vector2","CFrame","Color3","ColorSequence","ColorSequenceKeypoint",
        "NumberSequence","NumberSequenceKeypoint","UDim2","UDim"} do
        env[name]=rb[name]
    end
    luau.load(source("Arena.server.luau"),{environment=env})()
    local world=env.workspace.ResonanceArena
    world.Name="ScreamSimulatorWorld"
    local result=luau.load(measure,{environment=env})()
    if not before then
        local mast=world.Hall.ApronSignPost
        local corners={}
        for _,p in world.Hall:GetDescendants() do
            if p.Name=="TrainingDirection" and p.CFrame.Position.Z>layout.HallEntry.z then
                local face=p:FindFirstChildOfClass("SurfaceGui")
                assert(face.Face==rb.Enum.NormalId.Front,"Turn placard must face the return lane")
                local side=math.sign(p.CFrame.Position.X)
                local direction=if side<0 then "← " else "→ "
                for _,label in face:GetChildren() do
                    if label:IsA("TextLabel") and label.Text==direction.."OVERWORLD" then
                        corners[side]=true
                    end
                end
            end
            if p.Name~="SpeakerCover" then continue end
            local d=p.CFrame.Position-mast.CFrame.Position
            local half=(p.Size+mast.Size)/2
            assert(math.max(math.abs(d.X)-half.X,math.abs(d.Z)-half.Z)>=4,
                "Entrance mast closes the four-stud passage beside cover")
        end
        assert(corners[-1] and corners[1],"Portal arrow should turn toward center on both lanes")
        assert(layout.GalleryZ-132>-layout.Hall.depth/2+100,"Gallery crowds the main stage")
        assert(math.abs(result.reachable4x4/343434.7825-.7)<.001,"Second Hall size target missed")
    end
    local inventory,towers,lights,vents={},{},0,0
    for _,part in world.Hall:GetDescendants() do
        if part:IsA("BasePart") then
            inventory[part.Name]=(inventory[part.Name] or 0)+1
        end
        if part.Name=="SoundTower" then table.insert(towers,part) end
        if part.Name=="CabinetVent" then
            local body=part.Parent
            local position=body.CFrame.Position
            assert(body.Name=="SpeakerCover" and math.abs(position.X)==27 and math.abs(position.Z)==24)
            assert(part.Face==(position.Z>0 and rb.Enum.NormalId.Front or rb.Enum.NormalId.Back),"Vents hide drivers")
            assert(not part.Active and not part.AlwaysOnTop and part.MaxDistance<=130)
            assert(#part:GetChildren()==1 and part.Louvers:FindFirstChildOfClass("UIGradient"))
            vents+=1
            lights+=#part:GetChildren()
        end
        if part:IsA("SurfaceGui") and part.Name=="Marquee" then
            local owner=part.Parent.Name
            if owner=="TrainingReturnMarquee" or owner=="MixingDesk" or owner=="SoundTower" or owner=="TowerCrown" then
                lights+=#part:GetChildren()
            end
        end
    end
    if not before then assert(vents==4,"Expected four mixing desk cabinet vents") end
    assert(lights<=440 and #towers==22,"Hall skyline budget changed")
    for i,tower in towers do
        local function center(p) return rb.Vector2.new(p.CFrame.Position.X,p.CFrame.Position.Z) end
        local function radius(p) return rb.Vector2.new(p.Size.X,p.Size.Z).Magnitude/2 end
        for j=1,i-1 do
            local other=towers[j]
            assert((center(tower)-center(other)).Magnitude>radius(tower)+radius(other),"Tower footprints touch")
        end
    end
    result.displayFrames=lights
    return result,inventory
end
local previous,inventory=build(true)
local current,updated=build(false)
for name,n in inventory do assert(updated[name]==n,"Part count changed: "..name) end
assert(previous.parts==current.parts)
print("Baseline",previous)
print("Candidate",current)
print(string.format("Connected area reduction %.3f%%",100*(1-current.reachable4x4/previous.reachable4x4)))
print(string.format("Further reduction from first cut %.3f%%",100*(1-current.reachable4x4/343434.7825)))

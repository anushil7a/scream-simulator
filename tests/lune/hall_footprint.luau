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
        Lighting=rb.Instance.new("Lighting"),
        RunService={IsServer=function()return true end,IsStudio=function()return true end},
    }
    local gate={Bind=function() end,BindArrival=function() end}
    local env={
        game={GetService=function(_,service)return (assert(services[service], "Unexpected service in the Hall footprint fixture"))end,GameId=0,PlaceId=0},
        script={Parent={FindFirstChild=function() return gate end}},
        require=function(mod) assert(mod==gate or mod==layout, "Unexpected module in the Hall footprint fixture") return mod end,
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
        -- Compare with the 222c4a4 Hall before adding 16 + 4 new solid bodies.
        local extra=16*(12+4)*(4+4)+4*(16+4)*(6+4)
        assert(math.abs(result.reachable4x4+extra-240458.7824)<.01,"Unexpected 4x4 area change")
        assert(math.abs(result.reachablePoint+16*12*4+4*16*6-249526.7825)<.01,"Unexpected point area change")
        assert(result.duelBaffles==16 and result.stageAmplifiers==4 and result.interiorObstacles==70, "Hall tactical cover or obstacle count changed")
        local found={}
        for _,part in world.Hall:GetDescendants() do
            if part.Name~="DuelBaffle" and part.Name~="StageAmplifier" then continue end
            local match
            for _,s in layout.Speakers do
                if not s.role then continue end
                if s.x==part.CFrame.Position.X and s.z==part.CFrame.Position.Z then match=s;break end
            end
            assert(match and not found[match] and part.Size==rb.Vector3.new(match.width,match.height,match.depth), "Tactical speaker is missing, duplicated, or sized incorrectly")
            assert(part.Name==(match.role=="duel" and "DuelBaffle" or "StageAmplifier"), "Tactical speaker role does not match its instance name")
            found[match]=true
        end
        for _,s in layout.Speakers do if s.role then assert(found[s],"Missing tactical cover") end end
    end
    local inventory,towers,lights,vents={},{},0,0
    local inlays,drivers,heads,torches,pipeFaces,stageFaces,tiers=0,0,0,0,0,0,0
    local surfaces,decor=0,0
    local panels,cabinets,arrays,localArt={},0,0,0
    local reverse,newFaces,badges=0,0,0
    for _,part in world.Hall:GetDescendants() do
        if not before then
            if part:IsA("SurfaceGui") then
                surfaces+=1
                local body=part.Parent
                local newBody=body.Name=="DuelBaffle" or body.Name=="StageAmplifier"
                if body.Name=="SpeakerCover" or body.Name=="DustCap" or part.Name=="DeckGrooves" or part.Name=="RecordBadge" or newBody then
                    assert(part.MaxDistance>0 and part.MaxDistance<=180 and not part.AlwaysOnTop and not part.Active, "Hall print exceeded its distance or interaction budget")
                    local sign=(part.Face==rb.Enum.NormalId.Back or part.Face==rb.Enum.NormalId.Left) and 1 or -1
                    if part.Name=="DeckGrooves" or part.Name=="RecordBadge" then sign=0 end
                    if part.Name=="RecordBadge" then badges+=1 end
                    if newBody or part.Name=="ReverseDrivers" or part.Name=="PortalGuide" then
                        assert(part:FindFirstChild("DriverRim") and part:FindFirstChild("Dome"), "Speaker face lost a driver rim or dome")
                        assert(part:FindFirstChild("BaySymbol") and part:FindFirstChild("RowBar"), "Speaker face lost its bay symbol or row bar")
                        if newBody then
                            assert(part:FindFirstChild("GoldCap"))
                            newFaces+=1
                        elseif part.Name=="ReverseDrivers" then reverse+=1 end
                    end
                    localArt+=#part:GetDescendants()
                    table.insert(panels,{x=body.CFrame.Position.X,z=body.CFrame.Position.Z,sign=sign,
                        range=part.MaxDistance,children=#part:GetDescendants()})
                end
            end
            if part:IsA("GuiObject") or part:IsA("UIComponent") then decor+=1 end
            if part.Name=="DeckGrooves" then
                local disc=part.Parent
                assert(disc.Name=="RecordInner" and part.Face==rb.Enum.NormalId.Right, "Record print is not on the inner record's upper face")
                assert(disc.CFrame.RightVector.Y>.999 and not part.Active and not part.AlwaysOnTop, "Record print faces the wrong way or can obscure the scene")
                assert(part.MaxDistance<=150 and #part:GetChildren()==6, "Record print exceeded its distance or component budget")
                inlays+=1
            elseif part.Name=="DriverFace" then
                local cap=part.Parent
                assert(cap.Name=="DustCap" and not cap.CanQuery and not cap.CanCollide, "Dust cap artwork is attached to a physical or incorrect part")
                assert(not part.Active and not part.AlwaysOnTop and part.MaxDistance<=125, "Dust cap artwork exceeded its distance or interaction budget")
                assert(part.VoiceCoil and part.Surround and part.Dome, "Dust cap artwork lost a coil, surround, or dome")
                drivers+=1
            elseif part.Name=="SpeakerCover" then
                cabinets+=1
                local cones,forward=0,nil
                for _,p in part.Parent:GetChildren() do
                    if p.Name~="DustCap" then continue end
                    local d=p.CFrame.Position-part.CFrame.Position
                    if math.abs(d.X)>.001 or math.abs(math.abs(d.Z)-part.Size.Z/2-.17)>.001 then continue end
                    local sign=math.sign(d.Z)
                    assert(not forward or forward==sign, "Cabinet drivers disagree on the forward face")
                    forward=sign;cones+=1
                    assert(p.DriverFace.Face==(sign>0 and rb.Enum.NormalId.Left or rb.Enum.NormalId.Right), "Cabinet driver face points away from its intended viewing side")
                end
                assert(cones==2, "Cabinet is missing one of its drivers")
                local front,rear
                for _,gui in part:GetChildren() do
                    if not gui:IsA("SurfaceGui") then continue end
                    if gui.Face==(forward>0 and rb.Enum.NormalId.Back or rb.Enum.NormalId.Front) then front=gui
                    elseif gui.Face==(forward>0 and rb.Enum.NormalId.Front or rb.Enum.NormalId.Back) then rear=gui end
                end
                assert(front and rear and (rear.Name=="PortalGuide" or rear.Name=="ReverseDrivers" or rear.Name=="Marquee"), "Cabinet lost its front or rear face artwork")
                assert(rear:FindFirstChild("FaderWell") and rear:FindFirstChild("DriverRim") and rear:FindFirstChild("Dome"), "Rear face lost its fader well, rim, or dome")
                local wells,rails,segments=0,0,0
                for _,item in front:GetChildren() do
                    assert(item.Position.X.Scale+item.Size.X.Scale<.35 or item.Position.X.Scale>.65,"Meter obscures cone")
                    if item.Name=="FaderWell" then wells+=1;assert(item:FindFirstChildOfClass("UIStroke")) end
                    if item.Name=="EdgeRail" then rails+=1 end
                    if item.Name=="MeterSegment" then segments+=1 end
                    if item.Name=="MeterPrint" then
                        local gradient=item:FindFirstChildOfClass("UIGradient")
                        assert(gradient.Color.Keypoints[1].Value==rb.Color3.fromRGB(255,203,99), "Speaker accent gradient no longer begins with gold")
                        assert(#gradient.Color.Keypoints==20 and #gradient.Transparency.Keypoints==14, "Speaker accent gradient keypoint inventory changed")
                        segments+=7
                    end
                end
                assert(wells==2 and rails==2 and segments==14, "Speaker array lost its wells, rails, or meter segments")
            elseif part.Name=="LineArrayCabinet" then
                assert(part.ArrayMeters.MeterPrint and part.ArrayMeters.FaderWell, "Speaker array lost its meter print or fader well")
                arrays+=1
            elseif part.Name=="Audience" then
                assert(part.Parent.Name=="Bank" and part:FindFirstChildOfClass("UIGradient"),"Missing masked crowd")
                heads+=1
            elseif part.Name=="GlowStick" then
                torches+=1
            elseif part.Name=="Fluting" then
                assert(part.Parent.Parent.Name=="Resonator" and part:FindFirstChildOfClass("UIGradient"), "Resonator print lost its gradient or has an unexpected parent")
                local pipe,roof=part.Parent.Parent,world.Hall.ConcertStage.Canopy
                local d=pipe.CFrame.Position-roof.CFrame.Position
                assert(math.abs(d.Y-(pipe.Size.Y+roof.Size.Y)*.5)<.001,"Pipe detached from canopy")
                assert(math.abs(d.X)*2+pipe.Size.X<=roof.Size.X and math.abs(d.Z)*2+pipe.Size.Z<=roof.Size.Z,
                    "Acoustic pipe extends past canopy")
                assert(not pipe.CanCollide and not pipe.CanTouch and not pipe.CanQuery and pipe.Anchored, "Resonator pipe moved or gained physical flags")
                pipeFaces+=1
            elseif part.Name=="StageDial" then
                assert(part.Face==rb.Enum.NormalId.Back and not part.Active and not part.AlwaysOnTop, "Rear display face interaction or orientation changed")
                assert(part.Parent.Name=="DisplayFace" and part:FindFirstChild("Halo"), "Display artwork lost its halo or attached to the wrong face")
                assert(not part:FindFirstChild("Membrane"),"A filled dial buries the waveform")
                for _,item in part:GetChildren() do
                    if item.Name=="WaveEcho" then assert(item.BackgroundTransparency>=.5, "Display trim became too opaque") end
                end
                stageFaces+=1
            elseif part.Name=="Seating" then
                assert(#part:GetChildren()==14, "Seating print component count changed")
                tiers+=1
            end
        end
        if part:IsA("BasePart") then
            inventory[part.Name]=(inventory[part.Name] or 0)+1
        end
        if part.Name=="SoundTower" then table.insert(towers,part) end
        if part.Name=="CabinetVent" then
            local body=part.Parent
            assert(body.Name=="SpeakerCover", "Louver artwork is attached to the wrong cabinet type")
            assert(not part.Active and not part.AlwaysOnTop and part.MaxDistance<=130, "Louver artwork exceeded its distance or interaction budget")
            assert(#part:GetChildren()==(before and 1 or 5) and part.Louvers:FindFirstChildOfClass("UIGradient"), "Louver print lost its gradient or changed component count")
            vents+=1
            if before then lights+=#part:GetChildren() end
        end
        if part:IsA("SurfaceGui") and part.Name=="Marquee" then
            local owner=part.Parent.Name
            if owner=="TrainingReturnMarquee" or owner=="MixingDesk" or owner=="SoundTower" or owner=="TowerCrown" then
                lights+=#part:GetChildren()
            end
        end
    end
    if not before then
        local stacks=0
        for _,tower in towers do
            if not tower.Marquee:FindFirstChild("DriverRim") then continue end
            local position=tower.CFrame.Position
            local radius=rb.Vector2.new(tower.Size.X,tower.Size.Z).Magnitude/2
            assert(math.abs(position.X)-radius>layout.Hall.width/2 or math.abs(position.Z)-radius>layout.Hall.depth/2,
                "Speaker stack intrudes onto the floor")
            assert(tower.Anchored and not tower.CanCollide and not tower.CanQuery and not tower.CanTouch, "Distant speaker tower moved or gained physical flags")
            local face=tower.Marquee
            assert(not face.Active and not face.AlwaysOnTop and face.Face==rb.Enum.NormalId.Front, "Distant speaker face orientation or interaction flags changed")
            local drivers=0
            for _,print in face:GetChildren() do
                if print.Name~="DriverRim" then continue end
                local w,h=print.Size.X.Scale,print.Size.Y.Scale
                assert(math.abs(w*tower.Size.X-h*tower.Size.Y)<.001,"Tower surround distorted")
                assert(math.abs(w*face.CanvasSize.X-h*face.CanvasSize.Y)<1,"Driver print stretched")
                assert((1-print.Position.Y.Scale-h)*tower.Size.Y>106,"Lower driver hidden below perimeter")
                drivers+=1
            end
            assert(drivers==2, "Distant tower lost a matching driver set")
            stacks+=1
        end
        assert(stacks==8,"Incomplete perimeter sound system")
        assert(vents==0 and cabinets==46 and arrays==2,"Incomplete venue system")
        assert(reverse==42 and newFaces==40 and badges==9,"Incomplete art on return or matched faces")
        assert(pipeFaces==7 and stageFaces==1,"Missing organ fluting or waveform stage")
        assert(heads==28 and torches==28 and tiers==4,"Incomplete audience")
        assert(inlays==9 and drivers==92,"Missing deck or foreground driver finish")
        -- Count even occluded faces, including those within one half-cell of a
        -- sample. Ignore vertical distance. Bound distant and close art separately.
        local peak,components=0,0
        for x=-240,240,8 do for z=-288,288,8 do
            local n,c=0,0
            for _,face in panels do
                local dx,dz=x-face.x,z-face.z
                if dz*face.sign>=-4 and dx*dx+dz*dz<=(face.range+10)^2 then
                    n+=1;c+=face.children
                end
            end
            peak=math.max(peak,n);components=math.max(components,c)
        end end
        print("Speaker and record peak",peak,components,"including occluded panels")
        print("All static plus range peak",surfaces-#panels+peak,decor-localArt+components)
        print("Static Hall budget",surfaces,"surfaces",decor,"GUI objects and components")
        -- 193 previous near faces + two sides on 20 covers + 9 vinyl
        -- badges, with just two gallery callouts added to the static set.
        -- The added reverse driver art is budgeted separately from map parts.
        assert(#panels==193+40+9 and surfaces<=257+40+9+2 and decor<=5120, "Static Hall artwork exceeded its count or component budget")
        assert(surfaces-#panels<=66 and decor-localArt<=1080, "Non-panel artwork exceeded the static display budget")
        assert(peak<=68 and components<=1380,"Speaker and record print budget exceeded")
        assert(surfaces-#panels+peak<=134 and decor-localArt+components<=2460, "Combined Hall artwork exceeded its peak display budget")
    end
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
assert(previous.parts+20==current.parts and updated.DuelBaffle==16 and updated.StageAmplifier==4, "Tactical cover inventory or total added part count changed")
print("Baseline",previous)
print("Candidate",current)
print(string.format("Connected area reduction %.3f%%",100*(1-current.reachable4x4/previous.reachable4x4)))
print(string.format("Further reduction from first cut %.3f%%",100*(1-current.reachable4x4/343434.7825)))

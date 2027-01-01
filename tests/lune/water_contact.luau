-- Simulated shoreline and server frame. Real oriented part math, no physics.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local V,C=rb.Vector3.new,rb.CFrame.new
local step,casts=nil,0
local run={PostSimulation={Connect=function(_,cb) assert(not step) step=cb end}}
local world={Terrain={}}
-- No generated Overworld or retry remote in this isolated shoreline suite.
function world:FindFirstChild() return nil end
function world:Raycast(origin,delta,params)
    casts+=1
    assert(not params.IgnoreWater and params.FilterType==rb.Enum.RaycastFilterType.Include)
    assert(#params.FilterDescendantsInstances==1 and params.FilterDescendantsInstances[1]==world.Terrain)
    assert(origin.Y>0 and origin.Y+delta.Y< -4)
    if origin.Z>10 then return nil end
    local material=origin.X>=0 and rb.Enum.Material.Water or rb.Enum.Material.Sand
    return {Material=material,Position=V(origin.X,-4,origin.Z)}
end
local env=table.clone(rb)
env.game={GetService=function(_,key) assert(key=="RunService") return run end}
env.workspace=world
env.RaycastParams={new=function() return {} end}
local hazard=luau.load(fs.readFile("staging/master-overworld/WaterHazard.luau"),{environment=env})()
local player={Parent=true}
local sessions={[player]={}}
hazard(sessions)
local cases=0
local function body(parent,name,cf,size)
    local p=rb.Instance.new("Part")
    p.Name=name
    p.Size=size or V(1,2,1)
    p.CFrame=cf
    p.Position=cf.Position
    p.Parent=parent
end
local function probe(label,cf,expectDeath,options)
    local opt=options or {}
    local c=rb.Instance.new("Model")
    c.Parent=rb.Instance.new("Folder")
    body(c,"HumanoidRootPart",cf+V(0,2,0))
    local h=rb.Instance.new("Humanoid")
    h.Health=100
    h.Parent=c
    body(c,opt.name or "Left Leg",cf,opt.size)
    local acc=rb.Instance.new("Accessory")
    acc.Parent=c
    body(acc,"Handle",C(2,-6,0))
    rb.Instance.new("ForceField").Parent=c
    player.Character=c
    sessions[player].character=if opt.stale then nil else c
    local before=casts
    step()
    assert(h.Health==(if expectDeath then 0 else 100),label)
    if opt.noRays then assert(casts==before,label.." queried terrain") end
    if expectDeath then
        local done=casts
        step()
        assert(casts==done,"Dead players must not re-trigger")
    end
    cases+=1
end
probe("high jump",C(2,20,0),false,{noRays=true})
probe("dry deck over sea",C(2,1.1,0),false,{noRays=true})
probe("near miss",C(2,-2.94,0),false)
probe("heel touches",C(2,-3,0),true)
probe("ankle submerged",C(2,-3.2,0),true)
probe("one toe past shoreline",C(-.4,-3.2,0),true)
probe("dry sand",C(-2,-3.2,0),false)
probe("empty space",C(2,-3.2,12),false)
probe("old character",C(2,-4,0),false,{stale=true,noRays=true})
probe("fast fall",C(2,-18,0),true)
probe("R15 foot",C(2,-3.8,0),true,{name="RightFoot",size=V(.6,.5,1)})
probe("angled arm",C(2,-3,0)*rb.CFrame.Angles(0,0,math.pi/6),true,{name="Left Arm"})
probe("dry horizontal arm",C(2,-3,0)*rb.CFrame.Angles(0,0,math.pi/2),false,{name="Left Arm"})
print("PASS "..cases.." water contact cases, simulated terrain")

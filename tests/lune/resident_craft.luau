-- Lune instances and CFrames. The tagged scene and clock are local fixtures,
-- with no claim about native network ownership or humanoid foot contacts.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local V,C=rb.Vector3.new,rb.CFrame.new
local function signal()
    return {Connect=function(self,callback)
        self.fire=callback
        return {Disconnect=function()self.fire=nil end}
    end}
end
local add,remove,frame,stop=signal(),signal(),signal(),signal()
local reduced=false
local viewer={GetAttribute=function(_,name)assert(name=="BossReducedEffects");return reduced end}
local shared={WaitForChild=function(_,name)return name end}
local services={
    ReplicatedStorage={WaitForChild=function()return shared end},
    Players={LocalPlayer=viewer},GuiService={ReducedMotionEnabled=false},
    RunService={PreSimulation=frame},
    CollectionService={
        GetInstanceAddedSignal=function()return add end,
        GetInstanceRemovedSignal=function()return remove end,
        GetTagged=function()return {} end,
    }
}
local clock=0
local world=rb.Instance.new("Workspace")
local camera=rb.Instance.new("Camera")
camera.CFrame=C(0,3,10)
world.CurrentCamera=camera
local env=table.clone(rb)
env.script={Destroying=stop}
env.workspace=world
camera.Name="CurrentCamera"
camera.Parent=world
env.game={GetService=function(_,name)return services[name] end}
env.require=function(name)
    if name=="TrainingRules" then return {Windup=1.1} end
    assert(name=="Config")
    return {}
end
env.readClock=function()return clock end
local source=fs.readFile("src/StarterPlayer/StarterPlayerScripts/Residents.client.luau")
local mock=source:gsub("workspace:GetServerTimeNow%(%)","readClock()")
local api=luau.load(mock.."\nreturn {leg=legPose,rigs=rigs,count=function()return costumes end}",{environment=env})()
local checks=0
local function check(ok,reason)
    checks+=1
    assert(ok,reason)
end
-- Shoe dimensions from World.makeBot. Contact leg moves backward by 1.84
-- studs over its planted half-cycle, and the other shoe clears the floor.
for step=0,120 do
    local phase=step/120
    local joint=api.leg(phase,1)
    local heel=joint*V(0,-1.995,.51)
    local toe=joint*V(0,-1.995,-.71)
    local minY=math.min(heel.Y,toe.Y)
    check(minY>=-1.9951,"Toe penetrated the floor")
    if phase<=.5 then
        check(math.abs(minY+1.995)<.0001,"Planted heel lifted")
        check(math.abs((joint*V(0,-2,0)).Z+.92-phase*3.68)<.0001,"Foot drifts")
    elseif phase==.75 then
        check(minY> -1.77,"Swing foot never lifted")
    end
end
local function actor(role,tier,concept)
    local m=rb.Instance.new("Model")
    m.Parent=world
    m:SetAttribute("Role",role)
    m:SetAttribute("ResidentActive",true)
    if tier then m:SetAttribute("TrainingTier",tier) end
    if concept then m:SetAttribute("SupportConcept",concept);m:SetAttribute("Working",true) end
    for _,name in {"Torso","HumanoidRootPart","Left Arm","Right Arm","Left Leg","Right Leg"} do
        local p=rb.Instance.new("Part")
        p.Name=name;p.CFrame=C(0,3,0);p.Position=p.CFrame.Position
        p.AssemblyLinearVelocity=V(0,0,0)
        p.Parent=m
    end
    for _,name in {"Left Hip","Right Hip","RootJoint","Neck","Left Shoulder","Right Shoulder"} do
        local motor=rb.Instance.new("Motor6D")
        motor.Name=name;motor.Transform=rb.CFrame.identity;motor.Parent=m.Torso
        if name:find("Hip") then motor.Part0=m.Torso;motor.Part1=m[name:gsub("Hip","Leg")] end
    end
    local h=rb.Instance.new("Humanoid")
    h.Health=100;h.FloorMaterial=rb.Enum.Material.Concrete;h.Parent=m
    add.fire(m)
    return m
end
local function tick(n)
    for _=1,n do clock+=1/30;frame.fire(1/30) end
end
local function audit(m,label)
    local clothes=assert(m:FindFirstChild("ResidentTailoring"))
    check(clothes:FindFirstChild(label),label.." missing")
    local n=#clothes:GetChildren()
    check(n>=4 and n<=12,"Garment budget")
    for _,part in clothes:GetChildren() do
        check(not part.Anchored and not part.CanQuery and not part.CanCollide and not part.CanTouch
            and part.Massless and not part.CastShadow,"Unsafe cosmetic")
        local weld=assert(part:FindFirstChildOfClass("WeldConstraint"))
        check(weld.Part0.Parent==m and weld.Part1==part,"Detached garment")
    end
end
-- Separating-axis test for oriented boxes. Use World.luau dimensions in
-- torso space and the controller's actual eased Motor6D transforms.
local function clear(a,size,b,other,label)
    local axes={a.RightVector,a.UpVector,a.LookVector,b.RightVector,b.UpVector,b.LookVector}
    for i=1,3 do
        for j=4,6 do
            local axis=axes[i]:Cross(axes[j])
            if axis.Magnitude>.00001 then table.insert(axes,axis.Unit) end
        end
    end
    local depth=math.huge
    for _,axis in axes do
        local x=a:VectorToObjectSpace(axis):Abs():Dot(size)
        local y=b:VectorToObjectSpace(axis):Abs():Dot(other)
        depth=math.min(depth,(x+y)/2-math.abs((a.Position-b.Position):Dot(axis)))
    end
    check(depth<.001,label.." penetration "..tostring(depth))
end
local function armPose(t,d)
    local joint=t[d<0 and "Left Shoulder" or "Right Shoulder"]
    return C(d,.5,0)*joint.Transform*C(d*.5,-.5,0)
end
local function trainerSweep(m,tier)
    local t=m.Torso
    local heavy=tier=="brawler"
    local size=heavy and V(1.23,.98,1.19) or V(1.06,.58,1.06)
    tick(12)
    m:SetAttribute("TrainingWindupEnds",clock+1.1)
    for sample=1,60 do
        if sample==34 then
            m:SetAttribute("TrainingWindupEnds",nil)
            m:SetAttribute("TrainingReleaseAt",clock)
        end
        tick(1)
        for _,d in {-1,1} do
            local arm=armPose(t,d)
            local glove=arm*C(0,heavy and -.48 or -.66,0)
            local head=C(0,1,0)*t.Neck.Transform*C(0,.5,0)
            clear(glove,size,C(),V(2,2,1),tier.." glove/torso")
            clear(glove,size,C(d*.48,.12,-.58),V(.73,1.28,.18),tier.." glove/plate")
            clear(arm*C(0,.58,0),V(1.03,.9,1.03),head,V(1.1,1.1,1.1),tier.." sleeve/head")
            local hip=t[d<0 and "Left Hip" or "Right Hip"].Transform
            local shoe=C(0,3,0)*t.RootJoint.Transform*C(.5*d,-1,0)*hip*C(0,-1.78,-.1)
            local bottom=math.huge
            for _,x in {-.525,.525} do
                for _,z in {-.61,.61} do bottom=math.min(bottom,(shoe*V(x,-.215,z)).Y) end
            end
            check(math.abs(bottom)<.0001,tier.." sole lost floor")
        end
    end
end
for _,spec in {{"rookie","Hand tape"},{"brawler","Glove knuckles"},{"elite","Shoulder wing"}} do
    local m=actor("Fighter",spec[1])
    tick(3)
    audit(m,spec[2])
    trainerSweep(m,spec[1])
    m.HumanoidRootPart.AssemblyLinearVelocity=V(0,0,-7)
    tick(16)
    check(m.Torso["Left Shoulder"].Transform.LookVector.Y>.20,"Dropped walking guard")
    m:SetAttribute("ResidentActive",false)
    tick(1)
    check(api.count()==0 and not m:FindFirstChild("ResidentTailoring"),"Inactive details")
    m:SetAttribute("ResidentActive",true)
    tick(1)
    audit(m,spec[2])
    remove.fire(m)
end
-- Parse the actual authored dimensions and orientation. Use a rotated torso
-- so a world-axis offset cannot pass for a local instrument attachment.
local busker=actor("Busker")
local worldSource=fs.readFile("src/ServerScriptService/World.luau")
local angle=assert(worldSource:match('"GuitarNeck",Vector3.new%(.35,2.3,.17%),CFrame.new%(%-.3,.9,%-.92%)%*CFrame.Angles%(0,0,([^\n]-)%),Color3'))
local tilt=if angle=="math.atan2(.5,1.65)" then math.atan2(.5,1.65) else assert(tonumber(angle))
assert(worldSource:find('{"GuitarBridge",.64,.12,.08,.2,-.75,-1.19,',1,true))
busker.Torso.CFrame=C(0,3,0)*rb.CFrame.Angles(.15,.46,0)
local function attach(name,size,pose)
    local p=rb.Instance.new("Part")
    p.Name=name;p.Size=size;p.CFrame=busker.Torso.CFrame*pose;p.Parent=busker
    return p
end
local bridge=attach("WorkerFinishGuitarBridge",V(.64,.12,.08),C(.2,-.75,-1.19))
local neck=attach("GuitarNeck",V(.35,2.3,.17),C(-.3,.9,-.92)*rb.CFrame.Angles(0,0,tilt))
tick(2)
audit(busker,"Instrument string")
local strings=0
local function seated(part,point)
    local q=part.CFrame:PointToObjectSpace(point):Abs()-part.Size/2
    return math.max(q.X,q.Y,q.Z)<=.001
end
for _,p in busker.ResidentTailoring:GetChildren() do
    if p.Name~="Instrument string" then continue end
    strings+=1
    check(p.CFrame.UpVector:Dot(neck.CFrame.UpVector)>.9999,"String crosses the neck")
    check(seated(bridge,p.CFrame*V(0,-p.Size.Y/2,0)),"String end misses bridge")
    check(seated(busker.ResidentTailoring["Guitar nut"],p.CFrame*V(0,p.Size.Y/2,0)),"String end misses nut")
end
check(strings==2,"Missing guitar string")
remove.fire(busker)
for _,spec in {{"NPC-05","Level tick"},{"NPC-07","Speaker cage"},{"NPC-08","Rescue band"},{"NPC-09","Book spine"}} do
    local m=actor("Local",nil,spec[1])
    for sample=1,120 do
        m:SetAttribute("Working",sample~=60)
        tick(1)
        for _,d in {-1,1} do
            local arm=armPose(m.Torso,d)
            local wrist=arm*C(0,-.72,0)
            local size=V(1,.56,1)
            clear(wrist,size,C(),V(2,2,1),spec[1].." wrist/chest")
            if spec[1]=="NPC-05" then
                clear(wrist,size,C(0,-.7,-1),V(2.6,.3,1.25),"Marina/deck")
                clear(wrist,size,C(d*.8,-.5,-1),V(.6,.1,.65),"Marina/pad")
            elseif spec[1]=="NPC-07" then
                clear(wrist,size,C(d*.66,-.72,-.69),V(.55,.6,.3),"Sparks/pouch")
            elseif spec[1]=="NPC-08" then
                clear(arm,V(1,2,1),C(0,0,-.6),V(2.12,1.6,.2),"Kai/vest")
            elseif d==-1 then
                clear(arm*C(0,-.7,-.65),V(.9,1.1,.3),C(),V(2,2,1),"Lyra/book")
            end
        end
    end
    tick(12)
    audit(m,spec[2])
    if spec[1]=="NPC-07" then
        local cage=m.ResidentTailoring["Speaker cage"]
        local front=m.Torso.CFrame:PointToObjectSpace(cage.CFrame.Position).Z-cage.Size.Z/2
        check(front<=1.20 and front>=1.18,"Speaker cage misses cone face")
    end
    local right=m.Torso["Right Shoulder"]
    local prior=right.Transform.LookVector
    tick(12)
    check((prior-right.Transform.LookVector).Magnitude>.01,"Frozen work motion")
    reduced=true
    tick(24)
    prior=right.Transform.LookVector
    tick(15)
    check((prior-right.Transform.LookVector).Magnitude<.0001,"Reduced work motion changed")
    reduced=false;remove.fire(m)
end
local crowd={}
for i=1,12 do crowd[i]=actor("Tourist") end
tick(1);check(api.count()==1,"Burst allocated a whole crowd")
tick(12);check(api.count()==8,"Crowd detail limit")
camera.CFrame=C(0,3,99)
tick(4);check(api.count()==8,"Detail flickers at threshold")
camera.CFrame=C(0,3,120)
tick(4);check(api.count()==0,"Distant costume retained")
camera.CFrame=C(0,3,10)
tick(12)
stop.fire()
check(api.count()==0 and not frame.fire and not add.fire and not remove.fire,"Leaked controller")
print("PASS",checks,"resident costume, stride, role and cleanup checks with Lune instances and simulated actors")

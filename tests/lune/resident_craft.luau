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
local add,remove,frame,stop,qualityChanged=signal(),signal(),signal(),signal(),signal()
local settings={SavedQualityLevel=rb.Enum.SavedQualitySetting.Automatic}
local watches=0
function settings:GetPropertyChangedSignal(name)
    assert(name=="SavedQualityLevel","Expected SavedQualityLevel")
    watches+=1
    return qualityChanged
end
local style=luau.load(fs.readFile("src/ReplicatedStorage/Shared/BeamStyle.luau"),{environment={
    UserSettings=function()return {GetService=function()return settings end} end,
}})()
local function setQuality(level)
    settings.SavedQualityLevel=level
    qualityChanged.fire()
end
local reduced=false
local viewer={GetAttribute=function(_,name)assert(name=="BossReducedEffects","Expected BossReducedEffects");return reduced end}
local hall=false
local shared={
    WaitForChild=function(_,name)
        assert(not hall or name=="Config","Hall loaded an Overworld dependency")
        return name
    end,
    FindFirstChild=function(_,name)
        assert(not hall,"Hall searched for the quality module")
        assert(name=="BeamStyle","Expected BeamStyle")
        return name
    end,
}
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
    if name=="BeamStyle" then return style end
    assert(name=="Config","Expected Config")
    return hall and {ResonanceLayout={}} or {}
end
env.readClock=function()return clock end
local source=fs.readFile("src/StarterPlayer/StarterPlayerScripts/Residents.client.luau")
local mock=source:gsub("workspace:GetServerTimeNow%(%)","readClock()")
local function start()
    return luau.load(mock.."\nreturn {leg=legPose,count=function()return costumes end}",{environment=env})()
end
local api=start()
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
            local profile=m:FindFirstChild("ResidentProfile")
            if profile then
                for _,part in profile:GetChildren() do
                    local body=part:FindFirstChildOfClass("WeldConstraint").Part0
                    local pose=(body==m.Head and head or C())*body.CFrame:ToObjectSpace(part.CFrame)
                    clear(glove,size,pose,part.Size,tier.." glove/"..part.Name)
                    if body==m.Head then
                        clear(arm*C(0,.58,0),V(1.03,.9,1.03),pose,part.Size,tier.." shoulder/"..part.Name)
                    end
                end
            end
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
for sample=1,360 do
    local interrupted=sample>180 and sample%30>=8 and sample%30<18
    busker:SetAttribute("Working",not interrupted or sample>270)
    busker:SetAttribute("Gesturing",interrupted and sample>270)
    tick(1)
    for _,side in {-1,1} do
        local arm=armPose(busker.Torso,side)
        local wrist=arm*C(0,-.72,0)
        local size=V(1,.56,1)
        clear(wrist,size,C(),V(2,2,1),"Busker hand/chest")
        clear(wrist,size,C(.2,-.35,-.9),V(1.5,1.7,.5),"Busker hand/soundboard")
    end
end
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
                local glove=arm*C(0,-.685,0)
                clear(glove,V(1.025,.65,1.025),C(d*.66,-.72,-.69),V(.55,.6,.3),"Workshop glove/pouch")
                clear(glove,V(1.025,.65,1.025),C(0,.25,-.55),V(.42,.42,.13),"Workshop glove/dial")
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
    local span=0
    for _=1,120 do
        tick(1)
        span=math.max(span,(prior-right.Transform.LookVector).Magnitude)
    end
    check(span>.01,"Frozen work motion "..spec[1])
    reduced=true
    tick(24)
    prior=right.Transform.LookVector
    tick(15)
    check((prior-right.Transform.LookVector).Magnitude<.0001,"Reduced work motion changed")
    reduced=false;remove.fire(m)
end
-- Close portraits stay on the client. Their welded headpieces replace
-- only generic layers and must relinquish them on stream-out or teardown.
local function portrait(role,tier,concept,name)
    local m=actor(role,tier,concept)
    m:SetAttribute("DisplayName",name)
    m:SetAttribute("WorkUniform",not concept and not tier)
    local head=rb.Instance.new("Part")
    head.Name="Head";head.CFrame=C(0,4.5,0)*rb.CFrame.Angles(.06,.14,0);head.Parent=m
    local old=rb.Instance.new("Part")
    old.Name="Hair";old.LocalTransparencyModifier=.125;old.Parent=m
    return m,head,old
end
for _,spec in {
    {"Vendor",nil,"NPC-07","Tinker Sparks","Brass loupe"},
    {"Local",nil,"NPC-05","DJ Marina","Monitor cup"},
    {"Local",nil,"NPC-08","Lifeguard Kai","Rescue lens"},
    {"Local",nil,"NPC-09","Archivist Lyra","Quill"},
    {"CafeWorker",nil,nil,"Julia Ferrer","Cafe rosette"},
    {"Vendor",nil,nil,"Pau Vidal","Delivery stamp"},
    {"Gardener",nil,nil,"Mar Soler","Petal"},
    {"Soccer",nil,nil,"Nick Booty","Captain stripe"},
    {"Busker",nil,nil,"Eric Sol","Tour glasses"},
    {"Fighter",nil,nil,"Arena coach","Whistle"},
    {"Sanitation",nil,nil,"Biel Roca","Helmet rib"},
    {"BeachWorker",nil,nil,"Nora","Sun stripe"},
    {"Artist",nil,nil,"Laia","Studio beret"},
    {"Commuter",nil,nil,"Boardwalk runner","Visor peak"},
    {"Fighter","rookie",nil,"Rookie · Lv 1","Tie tail"},
    {"Fighter","rookie",nil,"Tidekeeper apprentice · Lv 1","Wave fin"},
    {"Fighter","brawler",nil,"Brawler · Lv 25","Ear pad"},
    {"Fighter","elite",nil,"Elite · Lv 60","Temple wing"},
} do
    local m,head,old=portrait(spec[1],spec[2],spec[3],spec[4])
    tick(4)
    local items=assert(m:FindFirstChild("ResidentProfile"),spec[4].." missing fitted costume")
    check(items:FindFirstChild(spec[5]),"No unique detail: "..spec[4])
    check(#items:GetChildren()<=18,"Portrait detail budget: "..spec[4])
    check(old.LocalTransparencyModifier==1,"Original hair clips hat")
    if spec[3]=="NPC-07" then
        local crown=items["Copper crown"]
        for _,name in {"Cropped hair","Nape","Copper crest","Sparks quiff"} do
            -- Require a common interior point in both ellipsoids, not
            -- just touching the crown's conservative bounding box.
            local lock=items[name]
            local midpoint=(crown.CFrame.Position+lock.CFrame.Position)*.5
            for _,piece in {crown,lock} do
                local offset=piece.CFrame:PointToObjectSpace(midpoint)
                check((offset/(piece.Size*.5)).Magnitude<.93,"Detached Tinker hair: "..name)
            end
        end
        check(m.ResidentTailoring:FindFirstChild("Workshop glove"),"Missing work glove")
    end
    if spec[2] then
        check(items:FindFirstChild("Club enamel"),"No academy badge")
        trainerSweep(m,spec[2])
    end
    for _,p in items:GetChildren() do
        local weld=assert(p:FindFirstChildOfClass("WeldConstraint"))
        check(weld.Part0.Parent==m and weld.Part1==p,"Portrait not attached")
        check(not p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery
            and not p.CastShadow and p.Massless,"Decoration changed movement")
        local localFrame=weld.Part0.CFrame:ToObjectSpace(p.CFrame)
        for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
            local tip=localFrame*(p.Size*V(x,y,z)*.5)
            if weld.Part0==head then
                check(tip.Y<1.39 and tip.Y>=-.5 and math.abs(tip.X)<1.28,
                    "Headwear reached shoulders or nameplate: "..spec[4].." "..p.Name)
            elseif weld.Part0==m.Torso then
                check(math.abs(tip.X)<=1.01 and tip.Y<1.03 and tip.Y> -1.05,"Collar crossed joint: "..p.Name)
            end
        end end end
    end
    tick(5)
    check(m:FindFirstChild("ResidentProfile")==items,"Near costume rebuilt every frame")
    camera.CFrame=C(0,3,79);tick(5)
    check(not m:FindFirstChild("ResidentProfile") and old.LocalTransparencyModifier==.125,"LOD failed to restore originals")
    camera.CFrame=C(0,3,10);tick(5)
    check(m:FindFirstChild("ResidentProfile") and old.LocalTransparencyModifier==1,"Return to close range lost model")
    m:SetAttribute("ResidentActive",false);tick(1)
    check(not m:FindFirstChild("ResidentProfile") and old.LocalTransparencyModifier==.125,"Inactive profile retained")
    remove.fire(m)
end
do
    local group={}
    for i=1,8 do group[i]=portrait("Fighter","rookie",nil,"Rookie") end
    tick(12)
    local function fitted(m) return m:FindFirstChild("ResidentProfile")~=nil end
    local function countFits()
        local count=0
        for _,m in group do if fitted(m) then count+=1 end end
        return count
    end
    check(watches==1 and api.count()==8 and countFits()==4,"Automatic quality limits")

    -- Place the four existing portraits nearest, so both layers need trimming.
    table.sort(group,function(a,b) return fitted(a) and not fitted(b) end)
    for i,m in group do m.HumanoidRootPart.Position=V(i*4,3,0) end
    local trainer=group[1]
    local shoulder=trainer.Torso["Right Shoulder"]
    trainer:SetAttribute("TrainingWindupEnds",clock+.72)
    setQuality(rb.Enum.SavedQualitySetting.QualityLevel3)

    local before=shoulder.Transform
    for _=1,3 do
        clock+=1/120;frame.fire(1/120)
        check(shoulder.Transform==before,"Near animation ran ahead of 30 Hz")
    end
    check(api.count()==4 and countFits()==2,"Low quality limits")
    for i,m in group do
        check((m:FindFirstChild("ResidentTailoring")~=nil)==(i<=4),"Costume eviction ignored distance")
        check(fitted(m)==(i<=2),"Portrait eviction ignored distance")
        check(m.Hair.LocalTransparencyModifier==(i<=2 and 1 or .125),"Eviction failed to restore the base hair")
    end

    clock+=1/120;frame.fire(1/120)
    check(shoulder.Transform~=before,"Trainer windup missed the first 30 Hz update")
    local quest=group[8]
    quest:SetAttribute("Role","Vendor")
    quest:SetAttribute("SupportConcept","NPC-07")
    quest:SetAttribute("Working",true)
    local prior=quest.Torso["Right Shoulder"].Transform
    tick(12)
    check(quest.Torso["Right Shoulder"].Transform~=prior and quest:GetAttribute("Working"),
        "Undressed quest resident lost its work pose")
    check(api.count()==4 and countFits()==2,"Low tier cosmetics grew back")

    setQuality(rb.Enum.SavedQualitySetting.Automatic)
    before=shoulder.Transform
    clock+=1/120;frame.fire(1/120)
    check(shoulder.Transform~=before,"Automatic quality failed to restore per-frame animation")
    tick(12)
    check(api.count()==8 and countFits()==4,"Automatic quality did not restore both budgets")
    for _,m in group do remove.fire(m) end
end
-- The two front captures had both arms out in parallel. Exercise the
-- complete role cycles, including carried vs free hands and interruptions.
local function armAngles(m)
    local t=m.Torso
    return t["Left Shoulder"].Transform.LookVector.Y,t["Right Shoulder"].Transform.LookVector.Y
end
local function footContact(m,standing)
    local t=m.Torso
    local lowest=math.huge
    for _,side in {-1,1} do
        local joint=t[side<0 and "Left Hip" or "Right Hip"]
        local heel=C(0,3,0)*t.RootJoint.Transform*C(side*.5,-1,0)*joint.Transform*C(0,-1.78,-.1)
        local bottom=heel.Position.Y-.525*math.abs(heel.RightVector.Y)
            -.215*math.abs(heel.UpVector.Y)-.61*math.abs(heel.LookVector.Y)
        check(bottom>-.0001,"Shoe entered the floor")
        if standing then check(bottom<.0001,"Working stance lost shoe contact") end
        lowest=math.min(lowest,bottom)
    end
    check(lowest<.0001,"Both feet floated")
end
for _,case in {{"Vendor","NPC-07"},{"CafeWorker"},{"Vendor"},{"Fighter"},{"Busker"}} do
    local m=actor(case[1],nil,case[2])
    local name=case[2] or case[1]
    m:SetAttribute("WorkStarted",clock)
    m:SetAttribute("Working",false)
    tick(23)
    local left,right=armAngles(m)
    check(math.min(left,right)<.4,name.." no resting hand")
    m:SetAttribute("Working",true)
    local low,high,asymmetric=1,-1,0
    for _=1,160 do
        tick(1)
        footContact(m,true)
        left,right=armAngles(m)
        if math.abs(left-right)>.18 then asymmetric+=1 end
        low,high=math.min(low,right),math.max(high,right)
        if case[2]=="NPC-07" or case[1]=="CafeWorker" then
            check(math.min(left,right)<.7,name.." parallel raised arms")
        end
    end
    check(high-low>.21 and asymmetric>25,name.." missing deliberate work cycle")
    if case[1]=="CafeWorker" then
        m:SetAttribute("WorkStep",2)
        m.HumanoidRootPart.AssemblyLinearVelocity=V(0,0,-9)
        tick(24)
        for _=1,48 do
            tick(1)
            footContact(m,false)
            local tray=m.Torso.RootJoint.Transform*armPose(m.Torso,-1)*C(0,-1,-.6)*rb.CFrame.Angles(-.8,0,0)
            check(tray.UpVector.Y>.99999,"Tray rocked while walking")
            local l,r=armAngles(m)
            check(l>.69 and r<.50,"Carry hand or counterbalance lost")
        end
    end
    m.HumanoidRootPart.AssemblyLinearVelocity=V(0,0,0)
    m:SetAttribute("Working",false);m:SetAttribute("WorkStep",1)
    m:SetAttribute("Gesturing",true);tick(20)
    left,right=armAngles(m)
    check(math.abs(left-right)>.20,name.." missed the conversation")
    m:SetAttribute("Gesturing",false);tick(20)
    m.Humanoid.Health=0;tick(20)
    left,right=armAngles(m)
    check(math.max(math.abs(left),math.abs(right))<.005,name.." kept posing on defeat")
    remove.fire(m)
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
check(api.count()==0 and not frame.fire and not add.fire and not remove.fire and not qualityChanged.fire,
    "Leaked controller")

hall=true
start()
check(not frame.fire and not add.fire and not remove.fire and watches==1,"Hall installed Overworld subscriptions")
stop.fire()

hall=false
shared.FindFirstChild=nil
api=start()
for i=1,8 do crowd[i]=portrait("Fighter","rookie",nil,"Rookie") end
tick(12)
local fitted=0
for _,m in crowd do if m:FindFirstChild("ResidentProfile") then fitted+=1 end end
check(api.count()==8 and fitted==4,"Missing quality module did not fall back to normal limits")
stop.fire()
print("PASS",checks,"resident costume, stride, role and cleanup checks with Lune instances and simulated actors")

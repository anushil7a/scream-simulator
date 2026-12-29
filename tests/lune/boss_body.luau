-- From the checkout run lune run tests/lune/boss_body.luau.
-- Offline geometric verification with authored Blender data and Lune datatypes.
-- No simulated damage, physics, occlusion, or claims about Studio here.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local V,CF=rb.Vector3,rb.CFrame
local env={Vector3=V,CFrame=CF,Color3=rb.Color3,Enum=rb.Enum}
local function loadShared(name)
    return luau.load(fs.readFile("src/ReplicatedStorage/Shared/"..name..".luau"),{environment=env})()
end
local layout=loadShared("CompactLayout")
env.script={Parent={CompactLayout=layout}}
env.require=function(module) assert(module==layout) return module end
local roster=loadShared("BossCatalog").Entries
local appearance=loadShared("BossVisualData")
local motion=loadShared("BossPose")
local patterns=loadShared("BossPatterns")
local combat=loadShared("VoiceCombat")
env.script.Parent.VoiceCombat=combat
env.require=function(module) assert(module==combat) return module end
local body=loadShared("BossBody")
local tiers={}
for level=0,100,10 do
    table.insert(tiers,combat.Stats(math.max(1,level),1,false,false,1))
end

-- Choose visible anatomy explicitly, independently of the collision filter.
-- These include solid blocks, cylinders, and vertex-only surface components.
local targets={
    metronome={"Helmet","ClockCase","Arm","Gauntlet","Greave","Boot"},
    golem={"Skull","StoneChest","ArmPiston","Fist","Greave","Boot"},
    typhon={"TremorHelmet","TremorCuirass","UpperArm","TremorGauntlet","Greave","Boot"},
    aurelia={"GoldCorinthianHelm","AnthemCuirass","Arm","GildedBracer","Greave","Boot"},
    ignis={"VisoredHelm","ArmoredTorso","UpperArm","Gauntlet","Greave","Boot"},
    leviathan={"GullHead","CaptainCoat","CaptainArm","CaptainHand","CaptainHook","CaptainLeg","CaptainPeg","CaptainBoot","CaptainToe"},
    conductor={"CarvedFace","Waistcoat","Sleeve","Glove","Trouser","Shoe"},
}
local excluded={
    metronome={"CrescentBlade","SickleEdge","SickleHandle"},
    aurelia={"TridentShaft","TridentBlade","RoundShieldFace","ShieldBoss"},
    typhon={"MaceHead","MaceShaft"},
    ignis={"AzureFlame","HelmFlameCore","FlameCore","TuningForkTine","ForkBridge","MicHead"},
    leviathan={"CutlassBlade","CutlassGrip","SirenLip","SirenBarrel"},
    conductor={"BatonTip","BatonShaft","OrbitBell0","OrbitBell5","BellCrown","Clapper"},
}
local function center(entry)
    if entry.position then return V.new(table.unpack(entry.position)) end
    -- A triangle centroid is guaranteed to be on the authored surface. Avoid
    -- recomputing the implementation's component bounds as the test oracle.
    local face=entry.triangles[1]
    local result=V.zero
    for _,i in face do result+=V.new(table.unpack(entry.vertices[i+1])) end
    return result/3
end
local function selectParts(entries,names)
    local selected={}
    for _,name in names do
        local count=#selected
        for _,entry in entries do
            if name==entry.name then table.insert(selected,{entry}) end
        end
        assert(#selected>count,"Missing authored part "..name)
    end
    return selected
end
-- Derive aim positions through the actual client animation path. Each local
-- Lune Part stands for one probe point rather than the complete visible mesh.
-- This deliberately avoids the server's Motion.Pose shortcut and box math.
local function animate(spec,anatomy,accessories,frame,case,now)
    local model=rb.Instance.new("Model")
    model.Parent=rb.Instance.new("Folder")
    local probes,full,quiet={},{},{}
    for _,set in {anatomy,accessories} do
        for _,single in set do
            local entry=single[1]
            local probe=rb.Instance.new("Part")
            probe.Name=entry.name
            probe.CFrame=CF.new(center(entry)*spec.scale)
            probe.Parent=model
            probes[entry]=probe
        end
    end
    local actor=motion.new(model,spec.id,V.zero,spec.scale)
    -- Settle at the chosen yaw before sampling a moving frame.
    assert(actor:Step(frame,"Idle",now-.1,.1,false,now-.1))
    for _,reduced in {false,true} do
        assert(actor:Step(frame,case.state,now,1/60,reduced,now-case.age,case.attack))
        local positions=reduced and quiet or full
        for entry,probe in probes do positions[entry]=probe.CFrame.Position end
    end
    actor:Destroy()
    model.Parent:Destroy()
    return full,quiet
end
local function cases(spec)
    local out={{state="Idle",age=.42,yaw=0},{state="Moving",age=.36,yaw=1.23}}
    for _,turn in {1,2,5} do
        local style=assert(patterns.Build(spec.id,turn,3,5,spec.radius,spec.moveLeash).style)
        local timing={style=style,startAt=10,attackAt=12,recovery=.6,serial=turn,impactSerial=turn,impactAt=12}
        table.insert(out,{state="Windup",age=.68,yaw=.6*turn,attack=timing})
        table.insert(out,{state="Windup",age=1.63,yaw=-.8*turn,attack=timing})
        table.insert(out,{state="Recovery",age=.105,yaw=1.45*turn,attack=timing})
        table.insert(out,{state="Recovery",age=.35,yaw=-.36*turn,attack=timing})
    end
    return out
end
local rays,isolated,rest,misses,props,errors=0,0,0,0,0,0
local tierRays,edges=0,0
local function check(ok,...)
    if not ok then
        errors+=1
        if errors<=12 then print("FAIL",...) end
    end
end
assert(#roster==7)
-- Compare the actual motion against the same rig without its secondary keys.
-- Pose cancellation must drop the pickup quietly and never invent a stroke.
do
    local source=fs.readFile("src/ReplicatedStorage/Shared/BossPose.luau")
    local neutral,count=source:gsub("local phrase=phrasing%[action%]","local phrase=nil")
    assert(count==1)
    local flat=luau.load(neutral,{environment=env})()
    for _,spec in roster do
        for _,turn in {1,2,5} do
            local id=spec.id
            local style=patterns.Build(id,turn,3,5,spec.radius,spec.moveLeash).style
            local cast={style=style,startAt=10,attackAt=10+spec.windup,recovery=.6,
                serial=turn,impactSerial=turn,impactAt=10+spec.windup}
            local function sample(rig,group,phase,t)
                local epoch=phase=="Windup" and cast.startAt or cast.impactAt
                return rig.Pose(id,group,epoch+t,phase,t,1,false,cast)
            end
            local function change(phase,t)
                local delta=0
                for _,group in {"armL","armR"} do
                    local a=sample(motion,group,phase,t)
                    local b=sample(flat,group,phase,t)
                    delta=math.max(delta,(a.UpVector-b.UpVector).Magnitude)
                end
                return delta
            end
            assert(change("Windup",spec.windup*.34)>.09,style.." missing its early silhouette")
            assert(change("Recovery",.35)>.05,style.." missing its recovery")
            assert(change("Windup",spec.windup)<1e-5 and change("Recovery",.105)<1e-5,style.." changed contact timing")
            if id=="conductor" then
                local grip,tip
                for _,part in appearance[id] do
                    if part.name=="BatonGrip" then grip=V.new(table.unpack(part.position)) end
                    if part.name=="BatonTip" then tip=V.new(table.unpack(part.position)) end
                end
                for step=0,120 do
                    local phase=step<80 and "Windup" or "Recovery"
                    local t=step<80 and spec.windup*step/80 or (step-80)*.015
                    local hand=sample(motion,"armR",phase,t)
                    local p=hand*grip
                    local shaft=hand*tip-p
                    for row=1,3 do
                        local bell=sample(motion,"bell"..(row*2),phase,t)
                        local center=bell*V.new(({2.05,2.65,2.8})[row],7.8-(row-1)*1.45,.3)
                        local closest=p+shaft*math.clamp((center-p):Dot(shaft)/shaft:Dot(shaft),0,1)
                        assert((closest-center).Magnitude>.75,style.." baton entered a bell")
                    end
                end
            end
            local mid=spec.windup*.34
            for _,group in {"armL","armR"} do
                local first=sample(motion,group,"Windup",mid)
                local canceled=motion.Pose(id,group,10+mid,"Recovery",0,1,false,cast)
                assert((first.Position-canceled.Position).Magnitude<1e-4,style.." cancellation snapped out of its pickup")
            end
            if style=="Riptide" then
                for _,part in appearance[id] do
                    if part.name=="CutlassBlade" then
                        local tip=V.new(table.unpack(part.vertices[#part.vertices]))
                        local p=sample(motion,"armL","Windup",spec.windup)*tip
                        assert(p.Y>8 and p.X< -1.5 and p.Z< -2,"Captain did not clear his hat with the raised blade")
                    end
                end
            elseif style=="DrumRoll" then
                local function height(side,fraction)
                    local pose=sample(motion,side<0 and "armL" or "armR","Windup",spec.windup*fraction)
                    return (pose*V.new(side*3.05,2.2,-1.39)).Y
                end
                assert(height(1,.34)>height(-1,.34)+2 and height(-1,1)>height(1,1)+2,"Drum roll did not alternate mallets")
            elseif style=="EclipseChord" then
                for _,part in appearance[id] do
                    if part.name=="BatonTip" then
                        local tip=V.new(table.unpack(part.position))
                        local lifted=sample(motion,"armR","Windup",spec.windup)*tip
                        local out=sample(motion,"armR","Windup",mid)*tip
                        assert(out.X>lifted.X+.8 and lifted.Y>out.Y+1.5,"Baton skipped the outward pickup")
                    end
                end
            end
        end
    end
    print("PASS pickup, committed pose and recovery across 21 styles at authored windups")
end
for _,spec in roster do
    local id=spec.id
    local entries=assert(appearance[id])
    local anatomy=selectParts(entries,targets[id])
    local accessories=selectParts(entries,excluded[id] or {})
    assert(#anatomy>=10,id.." incomplete bilateral anatomy")
    for _,case in cases(spec) do
        local state,attack=case.state,case.attack
        local now=(state=="Recovery" and 12 or 10)+case.age
        local ground=V.new(spec.x,spec.y or 0,spec.z)
        local core=CF.new(ground+V.yAxis*spec.aimHeight)*CF.Angles(0,case.yaw,0)
        local frame=CF.lookAt(ground,ground+core.LookVector)
        local function cast(parts,origin,direction,length,width,override)
            return body.Hit(spec,parts,motion,core,override or state,now,case.age,attack,origin,direction,length,width)
        end
        local full,quiet=animate(spec,anatomy,accessories,frame,case,now)
        local function expectHit(parts,name,origin,point,width,length)
            local d=(point-origin).Unit
            local depth,sample,leave=cast(parts,origin,d,length,width)
            local ok=depth and depth>=0 and depth<=(point-origin).Magnitude+.005 and leave>=depth and leave<=length
                and sample and (sample-origin-d*depth).Magnitude<=combat.CoreRadius(length,width,depth)+.005
            check(ok,id,state,attack and attack.style,name,width,depth,leave)
        end
        for _,single in anatomy do
            local part=single[1]
            local target=full[part]
            for _,side in {V.xAxis,-V.xAxis,V.zAxis,-V.zAxis} do
                local origin=ground+side*21+V.yAxis*4.5
                expectHit(entries,part.name,origin,target,tiers[11].width,tiers[11].range)
                rays+=1
            end
            -- Place the eye on the near side of this target. Each cast uses
            -- the real full-power range and width for the milestone level.
            local flat=(target-ground)*V.new(1,0,1)
            local near=ground+V.yAxis*4.5+(flat.Magnitude>.01 and flat.Unit or V.zAxis)*17
            for _,stats in tiers do
                assert((target-near).Magnitude<stats.range,"Target outside test range "..id.." "..part.name)
                expectHit(entries,part.name,near,target,stats.width,stats.range)
                tierRays+=1
            end
            -- A zero-width centerline through this component alone cannot pass
            -- because another part or the old central target was in the way.
            local eye=ground+V.new(13,4.5,-16)
            expectHit(single,part.name,eye,target,0,54.75)
            isolated+=1
            expectHit(single,part.name,eye,quiet[part],0,54.75)
            rest+=1
        end
        for _,single in accessories do
            local eye=ground+V.new(4,4.5,19)
            local part=single[1]
            check(not cast(single,eye,(full[part]-eye).Unit,54.75,4),id,state,"accessory",part.name)
            props+=1
        end
        local eye=ground+V.new(0,4.5,23)
        local toward=(core.Position-eye).Unit
        for _,test in {
            {eye,toward,1,4}, -- too short
            {eye,-toward,54.75,4}, -- facing away
            {eye,V.xAxis,54.75,4}, -- off axis
            {ground+V.new(0,38,23),-V.zAxis,54.75,7}, -- sky
            {ground+V.new(21,13,23),-V.zAxis,54.75,4}, -- beside rig
            {eye,toward,54.75,4,"Defeated"},
            {eye,V.zero,54.75,4},
            {eye,toward,0,4},
            {eye,toward,54.75,-1},
            {eye,toward,math.huge,4},
        } do
            check(not cast(entries,table.unpack(test)),id,state,"unexpected hit",test[1],test[2])
            misses+=1
        end
        if state=="Idle" and id=="metronome" then
            local boot=selectParts(entries,{"Boot"})[1]
            local half=V.new(table.unpack(boot[1].size))*(spec.scale*.5)
            local point=full[boot[1]]
            local eye=point+V.zAxis*16
            local front=16-half.Z
            local depth,sample,leave=cast(boot,eye,-V.zAxis,30,4)
            assert(math.abs(depth-front)<.001 and math.abs(leave-(16+half.Z))<.001)
            assert((sample-(point+V.zAxis*half.Z)).Magnitude<.001)
            edges+=1
            -- Compare a centerline, side graze and two diagonal offsets to a
            -- two-stud beam radius. The last lies in the expanded box only.
            for _,offset in {V.zero,V.new(half.X+1.9,0,0),half*V.new(1,1,0)+V.new(1.3,1.3,0)} do
                assert(not cast(boot,eye+offset,-V.zAxis,front-.05,4),"Reached past clipped endpoint")
                if offset.Magnitude==0 then
                    check(cast(boot,eye,-V.zAxis,front+.05,4),"Missed on-axis point")
                else
                    check(not cast(boot,eye+offset,-V.zAxis,front+.05,4),"Tip caught an off-axis part",offset)
                    check(cast(boot,eye+offset,-V.zAxis,30,4),"Missed shaft graze",offset)
                end
                edges+=2
            end
            local corner=eye+half*V.new(1,1,0)+V.new(1.5,1.5,0)
            assert(not cast(boot,corner,-V.zAxis,30,4),"Empty diagonal corner hit")
            edges+=1
            -- The near boot face is parallel to the tip's cross section.
            -- Its closest edge is the first point able to touch the cone.
            for _,stats in tiers do
                for _,section in {{.60,.5},{.94,.25},{.97,.125}} do
                    local clipped=front/section[1]
                    local radius=stats.width*section[2]
                    local boundary=eye+V.xAxis*(half.X+radius)
                    local origin=boundary-V.xAxis*.015
                    local hit,contact=cast(boot,origin,-V.zAxis,clipped,stats.width)
                    check(hit and hit<=clipped and (contact-origin+V.zAxis*hit).Magnitude<=combat.CoreRadius(clipped,stats.width,hit)+.001,
                        "Missed tier contact",stats.width,section[1])
                    check(not cast(boot,boundary+V.xAxis*.015,-V.zAxis,clipped,stats.width),
                        "FX-only hit outside tier core",stats.width,section[1])
                    edges+=2
                end
            end
            -- These reviews originally used a flat cap at 'range'. Move
            -- that disk to the exact shaft/tip join, then pull the beam
            -- back until the graze sits outside the tapered tip.
            for _,ray in {
                {V.new(-11.423627,4.9,-23.63399),V.new(.27138674,-.07667639,.95941126).Unit,21.9},
                {V.new(.17652331,4.9,-22.67576),V.new(-.2173995,-.115096875,.969273).Unit,20.02},
            } do
                local origin,direction,range=table.unpack(ray)
                local t,contact=body.Hit(spec,entries,motion,CF.new(0,14,0),"Idle",10,10,nil,origin,direction,range/.88,4)
                check(t and t>0 and t<=range and (contact-origin-direction*t).Magnitude<=2.001,
                    "Missed oblique Metronome graze",range,t,contact)
                check(not body.Hit(spec,entries,motion,CF.new(0,14,0),"Idle",10,10,nil,origin,direction,range,4),
                    "Oblique graze extended beyond the tip")
                edges+=2
            end
            -- The old clipped cylinder reached this boot at 20. The new
            -- pointed tip falls short until the full-width section arrives.
            local slant=V.new(.6,0,-.8)
            local tip=point+V.new(half.X,0,half.Z+1.05)
            local start=tip-slant*20
            local witness=point+V.new(half.X-1.55,0,half.Z)
            local projected=(witness-start):Dot(slant)
            assert(projected<20 and (witness-start-slant*projected).Magnitude<1.88)
            check(not cast(boot,start,slant,20,4),"Flat cap registered beyond the tapered tip")
            check(cast(boot,start,slant,23,4),"Full-width shaft missed boot face interior")
            check(not cast(boot,start,slant,19.5,4),"Oblique beam exceeded its range")
            edges+=2
            -- A real Greave face sits inside the near end of this beam. The
            -- closest box point to the eye alone projects behind the origin.
            local from=V.new(-2.4372003,4.9811897,-2.2402582)
            local ray=V.new(-.8283035,-.08803398,-.5533202).Unit
            local shin=V.new(-3.192,3.5933332,-1.428)
            local forward=(shin-from):Dot(ray)
            assert(forward>.29 and (shin-from-ray*forward).Magnitude<1.76)
            local hit,near=body.Hit(spec,entries,motion,CF.new(0,14,0),"Idle",10,10,nil,from,ray,30,4)
            check(hit and hit>0 and hit<=30 and (near-from-ray*hit).Magnitude<=2.001,"Missed close Metronome greave")
            local away=point+V.new(half.X+1,0,half.Z+.05)
            check(not cast(boot,away,V.zAxis,30,4),"Beam caught a component entirely behind the origin")
            edges+=2
        end
    end
end
assert(errors==0,tostring(errors).." geometric failures")
assert(edges==82 and tierRays==isolated*11)
print("PASS 7 bosses, 21 attacks",rays,"four-side rays",tierRays,"tier rays",isolated,"isolated contacts",rest,"reduced-motion contacts",
    props,"excluded accessory probes",edges,"boundary checks",misses,"background, range, invalid input and defeat controls. Offline Lune only.")

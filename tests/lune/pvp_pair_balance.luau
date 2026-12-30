-- Offline, from checkout: lune run tests/lune/pvp_pair_balance.luau ../Play/local-rehearsal-<digest>
-- Uses actual generated geometry rules and server functions. Two mock players,
-- clear sightlines and an ideal ballistic path. No transport or engine physics.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local serde=require("@lune/serde")
local luau=require("@lune/luau")
local args=require("@lune/process").args
local arg=args[1]
local baseline=args[2]=="--baseline"
assert(arg and arg:match("local%-rehearsal%-%x+$"),"Expected a reviewed local rehearsal")
local manifest=serde.decode("json",fs.readFile(arg.."/pair.json"))
if baseline then assert(manifest.sourceSha256:sub(1,12)=="8e47691e2548","Expected the original paired baseline") end
assert(manifest.mode=="local-rehearsal" and manifest.universeId==0 and manifest.rootPlaceId==0
    and manifest.persistentProfiles==false and #manifest.places==2)
local total=0
local function check(ok,msg)
    assert(ok,msg)
    total+=1
end
local function between(source,first,last)
    local a=assert(source:find(first,1,true),first)
    local b=assert(source:find(last,a+1,true),last)
    return source:sub(a,b-1)
end
-- Only the paired modules and their in-memory data projection run here.
-- Retain each place's own Config, including the Hall's separate quest catalog.
local writers={}
local function loadWriter(role,ss,src,requireShared)
    local services={
        ReplicatedStorage={Shared={Config="Config",ProfileLease="ProfileLease"}},
        RunService={IsStudio=function()return true end},
        HttpService={GenerateGUID=function()return "fixture-"..role end},
    }
    local deps={Config=requireShared("Config"),ProfileLease=requireShared("ProfileLease")}
    local env={
        game={GameId=0,PlaceId=0,JobId="",GetService=function(_,name)return assert(services[name],name) end},
        require=function(name)return assert(deps[name],name) end,
        warn=function(msg)error(msg)end,
    }
    local function bound(name)
        local module=ss:FindFirstChild(name)
        check(module and module:IsA("ModuleScript") and src:find("local "..name.."=require(script.Parent."..name..")",1,true),
            role.." missing server binding for "..name)
        return luau.load(module.Source,{environment=env,debugName=role.."/"..name})()
    end
    local profiles,records=bound("Profiles"),bound("PlayerRecords")
    local fresh=profiles.Default()
    check(src:find("s.records=PlayerRecords.new(s)",1,true) and fresh.schemaVersion==6 and not next(fresh.records),role.." session defaults")
    local old=profiles.Sanitize({schemaVersion=5,level=17,coins=59,records={casts=77},journey={route="Voice"}})
    check(old.schemaVersion==6 and not next(old.records) and not old.legacyProgress and old.coins==59
        and old.level==17 and old.journey.route=="Voice",role.." v5 migration")
    writers[role]={profiles=profiles,records=records}
end
local function roundTrip()
    local expected={casts=12,connects=8,damage=313.25,best=47.75,dodges=9,bossWins=3,trainerWins=5,pvpWins=4,
        assists=2,duels=6,duelWins=2,duelDraws=1,dashStandard=14567,dashBoosted=12345,precision=21,chain=39,tempo=67}
    local seed=writers.Overworld.profiles.Default()
    seed.records=table.clone(expected)
    for step,role in {"Overworld","Hall","Overworld"} do
        local writer=writers[role]
        local s={data=writer.profiles.Sanitize(seed)}
        local tracker=writer.records.new(s)
        local view=tracker:Snapshot()
        check(s.data.schemaVersion==6 and s.data.records~=seed.records and not next(view.visit),role.." snapshot isolation")
        for key,value in expected do
            check(s.data.records[key]==value and view.career[key]==value,role.." lost "..key)
        end
        if step==1 then
            check(tracker:Time("Standard",12.765),"Overworld dash record")
            expected.dashStandard=12765
        elseif step==2 then
            s.hallDuel={token=1}
            check(tracker:Duel("win"),"Hall win record")
            expected.duels+=1;expected.duelWins+=1
        end
        seed=writer.profiles.Sanitize(s.data)
    end
    print("PASS paired v5 migration and v6 personal records, Overworld -> Hall -> Overworld (in memory)")
end
local function run(record)
    local hall=record.role=="Hall"
    assert(record.file==(hall and "ResonanceHall" or "MasterOverworld").."-LocalRehearsal.rbxl")
    local bytes=fs.readFile(arg.."/"..record.file)
    assert(serde.hash("sha256",bytes)==record.sha256 and record.placeId==0 and record.destinationPlaceId==0)
    local world=rb.deserializePlace(bytes)
    local ss=world:GetService("ServerScriptService")
    local shared=world:GetService("ReplicatedStorage").Shared
    local src=ss.Bootstrap.Source
    local own=ss.Entitlements.Source
    local V=rb.Vector3.new
    local modules={}
    local env={Vector3=rb.Vector3,Color3=rb.Color3,CFrame=rb.CFrame,Enum=rb.Enum,Vector2=rb.Vector2}
    env.script={Parent={WaitForChild=function(_,name)return name end}}
    local function evaluate(code)
        return luau.load(code,{environment=env})()
    end
    env.require=function(name)
        if not modules[name] then modules[name]=evaluate(shared[name].Source) end
        return modules[name]
    end
    local cfg=env.require("Config")
    if not baseline then loadWriter(record.role,ss,src,env.require) end
    env.Config=cfg
    env.Rules=evaluate(ss.CombatRules.Source:match("^[^\n]+\n(.*)"))
    local clock=0
    env.os={clock=function()return clock end}
    env.workspace={GetServerTimeNow=function()return clock+500 end,Gravity=196.2}
    env.World={Bots={}}
    env.beamObstruction=function()return nil end
    env.audible=function()return true end
    env.owned={};env.departed={};env.sessions={}
    local ledger=env.require("BoostLedger")
    env.Commerce={Multiplier=function(p,k)return ledger.Multiplier(p.ledger,k,clock) end}
    env.Entitlements={HasStudioMovement=function()return false end}
    for _,name in {"HasDoubleSpeed","HasDoubleXP","HasEncore","HasEchoBoard","HasMovement","CanUseMovement"} do
        local functionText=assert(own:match("function Entitlements%."..name.."%([^\n]+"))
        if not functionText:match("end$") then functionText=assert(own:match("function Entitlements%."..name.."%(.-\nend")) end
        evaluate(functionText)
    end
    env.parts=function(p)return p.Character,p.root,p.h end
    env.effect={FireClient=function(_,p,kind,origin,id,impulse,ceiling,started,character)
        check(kind=="ExtraJump" and id==p.UserId and character==p.Character and started==clock+500,"Wrong jump recipient")
        check(ceiling>origin.Y and impulse>0 and impulse<=45,"Invalid server jump grant")
        local v=p.root.AssemblyLinearVelocity
        p.root.AssemblyLinearVelocity=V(v.X,impulse,v.Z)
    end}
    env.cancelSustained=function() end
    env.VoiceCombat={Cancel=function()end}
    local function serverFn(name)
        return evaluate(assert(src:match("local function "..name.."%(.-\nend")).."\nreturn "..name)
    end
    env.actorHit=serverFn("actorHit")
    env.sameCombatMode=serverFn("sameCombatMode")
    local board=serverFn("boardAllowed")
    local reward=serverFn("rewardAmount")
    env.stepSprint=serverFn("stepSprint")
    local tick=evaluate("return function(p,s,r,h,now,dt) local running=stepSprint(s,r,h,now,dt)\n"
        ..between(src,"h.WalkSpeed=now<(s.knockedUntil","h.JumpPower=s.jumpPower")
        ..assert(src:match('p:SetAttribute%("SprintCharge",s.sprintCharge%);p:SetAttribute%("SprintCooldown"[^\n]+')).."\nend")
    local dodge=evaluate(between(src,"local function dodge(p,sideIntent)","local direction,side,front=").."return true end return dodge")
    local extra=evaluate("return function(p,s,now) "..between(src,'elseif verb=="ExtraJump" then','elseif verb=="Sprint" then')
        :gsub('elseif verb=="ExtraJump" then','').." end")
    local function player(id)
        local obj={UserId=id,Character={},root={AssemblyLinearVelocity=V(12,0,0)},h={Health=100,FloorMaterial=rb.Enum.Material.Grass}}
        function obj:GetAttribute(k)return self[k]end
        function obj:SetAttribute(k,v)self[k]=v end
        env.sessions[obj]={protectedUntil=0,dodgingUntil=0,nextDodge=0,sprintLockedUntil=0,sprintCharge=cfg.SprintDuration,voice={}}
        return obj,env.sessions[obj]
    end
    local a=player(1)
    local b,sb=player(2)
    env.Players={GetPlayers=function()return {a,b} end}
    local resolve=serverFn("resolveSustained")
    local zones={}
    if hall then
        local z=cfg.ResonanceLayout.Apron.startZ
        zones.Hall={V(0,3,z-6),V(0,3,z-1),V(0,3,z)}
    else
        -- At ground height a Garden terrace surrounds this edge. Only the
        -- upper Bowl has an independent cutoff at radius 58.
        local c=cfg.CityLayout.MasterArenaCenter+V(cfg.CityLayout.MasterArenaRadius,3,0)
        check(cfg.InArena(c+V(.1,0,0)) and not cfg.InMeridianBowl(c+V(.1,0,0)),"Garden overlap")
        c=V(c.X,cfg.CityLayout.GardenPvpMaxY+1,c.Z)
        zones.Bowl={c-V(6,0,0),c,c+V(.1,0,0)}
        local edge=cfg.CityLayout.GardenPvpEdges[1]
        local mid=V((edge.x1+edge.x2)/2,19,(edge.z1+edge.z2)/2)
        local inside=V(edge.inX,0,edge.inZ)
        zones.Garden={mid+inside*6,mid+inside*.1,mid-inside*.1}
    end
    local function cast(first,second,level)
        local delta=second.root.Position-first.root.Position
        local ids,details,beam=resolve({character=first.Character,player=first,origin=first.root.Position,position=first.root.Position},delta.Unit,cfg.VoiceCombat.Stats(level or 10,1,false),clock)
        return #ids,#beam.dodged
    end
    for name,zone in zones do
        clock+=20
        a.root.Position=zone[1];b.root.Position=zone[2]
        check(cfg.InArena(zone[1]) and cfg.InArena(zone[2]) and not cfg.InArena(zone[3]),"Wrong boundary "..name)
        for _,paid in {false,true} do
            b.root.AssemblyLinearVelocity=V(12,0,0)
            b.DoubleSpeedPass=paid;b.DoubleXPPass=paid;b.EchoBoardPass=paid;env.owned[b]=paid
            b.ledger=paid and {ends={xp=clock+2,coins=clock+2}} or nil
            for _,level in {1,10,20,30,40,50,60,70,80,90,100} do
                check(cast(a,b,level)==1 and cast(b,a,level)==1,"Open target "..name)
                b.root.Position=zone[3]
                check(cast(a,b,level)==0 and cast(b,a,level)==0,"Safe border "..name)
                b.root.Position=zone[2]
            end
            for _,flag in {"flight","testBaseline","pveOnly"} do
                sb[flag]=true
                check(cast(a,b)==0 and cast(b,a)==0,"Cross-mode damage "..flag)
                sb[flag]=nil
            end
            sb.protectedUntil=clock+.25
            check(cast(a,b)==0,"Spawn protection")
            clock+=.25
            check(cast(a,b)==1,"Spawn grace did not expire")
            check(reward(b,sb,"xp",10)==(paid and 20 or 10) and reward(b,sb,"coins",10)==(paid and 20 or 10),"Timed reward stacking")
            check(board(b,sb,b.root,b.h,clock)==(paid and not hall),"Board world check")
            sb.lastTravelCombatAt=clock
            check(not board(b,sb,b.root,b.h,clock+3.99),"Board bypassed combat")
            sb.lastTravelCombatAt=nil
            sb.sprintRequested=false
            tick(b,sb,b.root,b.h,clock,0)
            check(b.h.WalkSpeed==(paid and 32 or 16) and not b.Sprinting,"Walk speed")
            sb.sprintRequested=true
            tick(b,sb,b.root,b.h,clock,0)
            check(b.h.WalkSpeed==(paid and 70 or 35) and b.Sprinting,"Sprint speed")
            sb.doubleSpeedOff=true
            tick(b,sb,b.root,b.h,clock,0)
            check(b.h.WalkSpeed==35,"Precision override")
            sb.doubleSpeedOff=false
            tick(b,sb,b.root,b.h,clock+10,10)
            check(b.SprintCharge==0 and b.SprintCooldown==5 and not b.Sprinting,"Sprint exhaustion")
            clock+=15
            tick(b,sb,b.root,b.h,clock,5)
            check(b.SprintCharge==10 and b.Sprinting,"Sprint recovery")
            check(dodge(b) and b.DodgeReady==clock+504,"First dodge")
            check(math.abs(b.ExtraDodgeReady-clock-500-.6)<1e-5,"Wrong charge deadline")
            local n,evade=cast(a,b)
            check(n==0 and evade==1,"First dodge should evade")
            tick(b,sb,b.root,b.h,clock,0)
            check(b.h.WalkSpeed==0 and not b.Sprinting,"Dodge stacked extra speed")
            clock+=.61
            check((dodge(b)==true)==paid,"Extra dodge eligibility")
            local hit,secondEvade=cast(a,b)
            check(hit==(paid and 0 or 1) and secondEvade==(paid and 1 or 0),"Extra dodge did not match entitlement")
            clock+=.61
            check(not dodge(b) and cast(a,b)==1,"Third dodge bypassed charge budget")
            clock+=2.79
            check(dodge(b) and cast(a,b)==0,"Four-second evasion")
            clock+=5
            sb.sprintRunning=false;sb.sprintCharge=cfg.SprintDuration
            b.h.FloorMaterial=rb.Enum.Material.Air
            sb.jumpOriginY=zone[2].Y
            b.root.AssemblyLinearVelocity=V(0,0,0)
            extra(b,sb,clock)
            check(b.root.AssemblyLinearVelocity.Y==(paid and 45 or 0),"Extra jump ownership")
            b.root.AssemblyLinearVelocity=V(0,0,0)
            extra(b,sb,clock+.5)
            check(b.root.AssemblyLinearVelocity.Y==0,"Repeated extra jump")
            b.h.FloorMaterial=rb.Enum.Material.Grass
        end
        print("PASS",name,"both directions, 11 tiers, speed and dodge timers")
    end
    local start=if hall then zones.Hall[2] else zones.Garden[2]
    b.h.FloorMaterial=rb.Enum.Material.Air
    for _,paid in {false,true} do
        env.owned[b]=paid
        sb.jumpOriginY=start.Y
        b.root.Position=start
        b.root.AssemblyLinearVelocity=V(0,50,0)
        local peak,above,count=start.Y,0,0
        -- Approximate unobstructed vertical motion, 60 Hz. No engine physics.
        for frame=1,120 do
            clock+=1/60
            if frame%16==0 then extra(b,sb,clock) end
            local vy=b.root.AssemblyLinearVelocity.Y
            local g=env.workspace.Gravity
            b.root.Position+=V(0,vy/60-.5*g/3600,0)
            b.root.AssemblyLinearVelocity=V(0,vy-g/60,0)
            peak=math.max(peak,b.root.Position.Y)
            if b.root.Position.Y<start.Y then break end
            count+=1
            if not cfg.InArena(b.root.Position) then above+=1 end
        end
        print(record.role,"jump probe paid",paid,"peak Y",peak,"outside frames",above,"of",count)
        if baseline and paid then
            check(above>0,"Original vertical exit no longer reproduced")
        else
            check(above==0,"Vertical exit while jumping in "..record.role)
        end
        check(not paid or peak>start.Y+8,"Additional jump unavailable in "..record.role)
    end
    world:Destroy()
end
for _,record in manifest.places do run(record) end
if not baseline then roundTrip() end
print("PASS",total,"paired PvP source checks, no native transport or physics")

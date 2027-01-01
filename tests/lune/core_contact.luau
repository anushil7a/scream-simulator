-- Run from the checkout with lune run tests/lune/core_contact.luau.
-- Real Vector3 math and production resolvers. The screen, sessions and
-- actors are fixtures. No Studio physics, network or health changes.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local V=rb.Vector3.new
local server="src/ServerScriptService/"
local shared="src/ReplicatedStorage/Shared/"
local env=table.clone(rb)
local function load(source)
    return luau.load(source,{environment=env})()
end
local combat=load(fs.readFile(shared.."VoiceCombat.luau"))
local checks=0
local function check(ok,reason)
    assert(ok,reason)
    checks+=1
end

-- Sample the specified full shaft, shoulder and narrowing tip at known
-- fractions. Use signed offsets in world space, including diagonal aim.
local diameters={.52,.62,.82,1.10,1.40,1.82,2.23,2.75,3.32,4.15,5.10}
local sections={{.5,1},{.88,1},{.91,.75},{.94,.5},{.97,.25}}
local base=V(-20,6,12)
for index,width in diameters do
    local level=math.max(1,(index-1)*10)
    local stats=combat.Stats(level,1,false)
    check(math.abs(stats.width-width)<.00001,"Unexpected diameter at level "..level)
    for _,dir in {V(0,0,1),V(.6,0,-.8)} do
        local side=V(dir.Z,0,-dir.X)
        for _,section in sections do
            local point=base+dir*(stats.range*section[1])
            local radius=width*section[2]/2
            for _,sign in {-1,1} do
                for _,edge in {-.015,.015} do
                    local label=("L%d at %.2f range, edge %+.3f"):format(level,section[1],edge)
                    local rayPoint=point+side*(sign*(radius+edge))
                    local hit=combat.InBeam(base,dir,rayPoint,stats.range,width,0)
                    check(hit==(edge<0),"Core point "..label)
                    for _,offset in {-1.5,0,1.5} do
                        local actor=point+side*(sign*(radius+1+edge))+V(0,offset,0)
                        local touched=combat.InBeam(base,dir,actor,stats.range,width,1,1.5)
                        check(touched==(edge<0),"Actor "..offset.." "..label)
                    end
                end
            end
        end
        check(not combat.InBeam(base,dir,base-dir,stats.range,width,1,1.5),"Rear contact")
        check(not combat.InBeam(base,dir,base+dir*(stats.range+.1),stats.range,width,1,1.5),"Range bypass")
    end
end

-- The same head-height ray can hit an actor but must not gain an actor's
-- vertical span when it passes a ball or any other ordinary sphere.
local stem=V(0,1.5,0)
local forward=V(0,0,1)
local root=V(0,0,20)
check(combat.InBeam(stem,forward,root,30,.52,1,1.5),"Missed starter head shot")
check(not combat.InBeam(stem,forward,root,30,.52,1),"Head-height padding on a sphere")
for _,height in {-1.5,1.5} do
    local endpoint=root+V(0,height,0)
    local axis=(endpoint+V(0,height*3,0)).Unit
    local muzzle=endpoint-axis*20
    check(combat.InBeam(muzzle,axis,root,30,.52,1,1.5),"Pitched shot missed actor")
    check(not combat.InBeam(muzzle,axis,root+V(2,0,0),30,.52,1,1.5),"Pitched shot inflated core")
end

-- Compare inclined shots to direct sampling of the vertical target segment.
-- The samples straddle the start of the taper, where raising a point can
-- either increase or decrease its reach depending on the pitch of the shot.
-- No production contact helper is used to compute the expected result.
for _,dy in {-.8,-.3,.3,.8} do
    local dir=V(0,dy,math.sqrt(1-dy*dy))
    for _,depth in {25.4,26.4,27.6,29.5} do
        for _,lateral in {1.10,2.15,2.85,3.10} do
            for _,height in {-1.45,1.45} do
                local target=dir*depth+V(lateral,height*dir.Z,-height*dir.Y)
                local function clearance(y)
                    local p=target+V(0,y,0)
                    local d=p:Dot(dir)
                    if d<0 or d>30 then return math.huge end
                    local core=if d<=26.4 then 2.075 else 2.075*(30-d)/3.6
                    return (p-dir*d).Magnitude-1-core
                end
                local best=math.huge
                for i=-150,150 do best=math.min(best,clearance(i/100)) end
                local hit,offset=combat.InBeam(rb.Vector3.zero,dir,target,30,4.15,1,1.5)
                if math.abs(best)>.01 then
                    check(hit==(best<0),("Pitched taper at %g depth, %g pitch, %g lateral, %g height"):format(depth,dy,lateral,height))
                end
                if hit then
                    check(math.abs(offset)<=1.5 and clearance(offset)<.001,"Contact sample outside visible core")
                end
            end
        end
    end
end

-- Clip casts against a finite screen on z=10. At x=.575 the screen can
-- hide either the root or the head without intersecting the beam axis.
local config={VoiceCombat=combat,InArena=function() return true end}
local screen
local world={}
local blocker={Parent=world,IsA=function() return false end}
function world:Raycast(origin,delta,params)
    assert(params.RespectCanCollide and params.FilterType==rb.Enum.RaycastFilterType.Exclude)
    if not screen or delta.Z<=0 then return nil end
    local t=(10-origin.Z)/delta.Z
    if t<0 or t>1 then return nil end
    local p=origin+delta*t
    if p.X>=screen[1] and p.X<=screen[2] and p.Y>=screen[3] and p.Y<=screen[4] then
        return {Distance=delta.Magnitude*t,Position=p,Instance=blocker}
    end
end
env.workspace=world
env.RaycastParams={new=function() return {} end}
env.game={GetService=function(_,name)
    assert(name=="ReplicatedStorage")
    return {Shared={Config=config,VoiceCombat=combat}}
end}
env.require=function(module)
    assert(module==config or module==combat)
    return module
end
env.Config=config
env.VoiceCombat=combat
env.Rules=load(fs.readFile(server.."CombatRules.luau"))
local attacker={Character={},UserId=1}
local victim={Character={},UserId=2}
local target={Parent=true}
local session={protectedUntil=0,dodgingUntil=0,testBaseline={}}
env.sessions={[attacker]={protectedUntil=0,testBaseline={}},[victim]=session}
env.Players={GetPlayers=function() return {attacker,victim} end}
env.parts=function(p)
    if p==victim then return victim.Character,target,{Health=100} end
    return attacker.Character,{Position=rb.Vector3.zero},{Health=100}
end
env.World={Bots={}}
env.sameCombatMode=function() return true end
env.toolAuthorized=function() return true end
env.TestBeamRules={LocalFixture=function() return false end}
env.canDamageBots=function() return true end
env.TrainingRules={Radius=32}
local source=fs.readFile(server.."Bootstrap.server.luau")
local function section(first,last)
    local a=assert(source:find("local function "..first.."(",1,true),first)
    local b=assert(source:find("local function "..last.."(",a,true),last)
    return source:sub(a,b-1)
end
local resolve,test=load(section("audible","canCapture")
    ..section("beamObstruction","applyTestBeam")
    ..section("resolveSustained","clearTrainingStrike")
    .."return resolveSustained,resolveTestBeam")
local ctx={player=attacker,character=attacker.Character,root={Position=rb.Vector3.zero},
    position=rb.Vector3.zero,origin=stem}
local trainer={id=3,alive=true,training={},root=target,model={},start=root}
local function sample(name,level,x,barrier,expected)
    screen=barrier
    target.Position=root+V(x,0,0)
    local stats=combat.Stats(level,1,false)
    env.World.Bots={}
    local ids,details,beam=resolve(ctx,forward,stats,10)
    check(#ids==(expected and 1 or 0) and (details["player:2"]~=nil)==expected,name.." PvP")
    check(beam.width==stats.width,name.." wire width")
    local testIds,testDetails=test(attacker,env.sessions[attacker],ctx,forward,stats,10)
    check(#testIds==#ids and (testDetails["player:2"]~=nil)==expected,name.." Test Beam")
    env.World.Bots={trainer}
    local _,both=resolve(ctx,forward,stats,10)
    check((both["bot:3"]~=nil)==expected,name.." trainer")
end
sample("Open player and trainer",1,1.15,nil,true)
sample("Open but outside starter",1,1.32,nil,false)
sample("Below level 90 threshold",10,2.7,nil,false)
sample("Inside level 90",90,2.7,nil,true)
sample("Outside level 90",90,3.2,nil,false)
sample("Beyond clipped range",100,0,{-2,2,-2,3},false)
sample("Root screened",1,1.15,{.40,.70,0,1.05},false)
sample("Head screened",1,1.15,{.40,.70,1.10,2},false)
sample("Screen moved aside",1,1.15,{.75,1.20,-1,2},true)
print(("PASS %d core and actor checks across 11 levels, simulated cover and sessions"):format(checks))

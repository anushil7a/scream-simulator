-- Actual crossing generator and WaterHazard with synthetic raycasts and players.
-- No native physics, networking, loading, saving or real character deaths.
local fs=require("@lune/fs")
local roblox=require("@lune/roblox")
local luau=require("@lune/luau")
local V,CF=roblox.Vector3.new,roblox.CFrame.new
local inst=roblox.Instance.new
local function make(parent,name,kind)
    local obj=inst(kind or "Folder")
    obj.Name=name
    obj.Parent=parent
    return obj
end
local world=make(nil,"ScreamSimulatorWorld")
local stage=make(world,"MasterOverworld")
local east=make(make(world,"Map10Finishing"),"East")
for i=0,3 do
    make(east,"EastTetherAnchor"..i,"Part").Position=V(142+i*60,51,-400)
    make(east,"EastTetherClamp"..i,"Part")
end
for side=0,1 do
    for i=0,15 do
        for _,kind in {"A-1","A1","B-1","B1"} do make(world,"Chain"..side.."_"..i..kind,"Part") end
    end
end
local layout={ShrineStart=V(214,32,-250),ShrineEnd=V(268,64,-390)}
local base="staging/master-overworld/"
local generator=fs.readFile(base.."Regions.luau")
local function slice(a,b)
    local start=assert(generator:find(a,1,true))
    return generator:sub(start,assert(generator:find(b,start,true))-1)
end
local env=table.clone(roblox)
env.game={GetService=function()return {Shared={CompactLayout=layout}} end}
env.require=function(module)return module end
local chainBuilder=slice("local V, CF, A","local function rod(")
    ..slice("local function chainCrossing(","local function fallingLight(").."return chainCrossing"
luau.load(chainBuilder,{environment=env})()(stage)
local chain=stage["Astral Chains"]
local count,solid,cuffs,plates=0,0,0,{}
local low,high=10,0
for _,part in chain:GetChildren() do
    count+=1
    local id=part:GetAttribute("BeatIndex")
    if id then
        solid+=1
        assert(part.Name=="Beat"..id and part.CanCollide and part.CanQuery and part.Anchored)
        plates[id]=part
        -- CFrame and Position are separate fields in this offline DataModel.
        part.Position=part.CFrame.Position
    else
        assert(not part.CanCollide and not part.CanTouch and not part.CanQuery,part.Name)
        if part.Name=="Rest cuff" then cuffs+=1 end
    end
end
assert(count<220 and solid==16 and cuffs==8)
for i=0,15 do
    local part=plates[i]
    local bar=chain["Chain1_"..i.."B1"]
    assert(not bar:FindFirstChildOfClass("SurfaceGui"), "Jump faces should read through shape and trim alone")
    assert((bar.CFrame.Position-part.Position):Dot(part.CFrame.LookVector)<0)
    if i>0 then
        local last=plates[i-1]
        local span=(part.Position-last.Position):Dot(part.CFrame.LookVector)
        local gap=span-(last.Size.Z+part.Size.Z)/2
        assert(gap>4.25 and gap<5.7 and part.Position.Y-last.Position.Y<3,"gap "..i)
        low,high=math.min(low,gap),math.max(high,gap)
    end
end
print(("Astral Chains: %d children, %d solids, %d cuffs, 15 gaps %.2f–%.2f"):format(count,solid,cuffs,low,high))

local t,step,reply,pad,dry,surface
local replicated={ScreamRemotes={},Shared={Config={WalkSpeed=16,SprintSpeed=35}}}
local casts=0
local spawn=make(world,"SafeSpawn","SpawnLocation")
spawn.Position=V(-300,33,-260)
local shore=make(world,"Shore","Part")
local services={
    RunService={PostSimulation={Connect=function(_,f)step=f end}},
    ReplicatedStorage=replicated,
}
local scene={Terrain={}}
function scene:FindFirstChild(name)assert(name==world.Name);return world end
function scene:GetServerTimeNow()return t+500 end
function scene:Raycast(origin,delta,params)
    if delta.Y==-6 then
        casts+=1
        if pad then return {Instance=pad,Normal=V(0,1,0)} end
    elseif origin.Y==4 then
        if not dry then return {Material=roblox.Enum.Material.Water,Position=V(origin.X,-4,origin.Z)} end
    else
        local expected=layout.ShrineStart+V(0,0,7)
        assert((origin-expected-V(0,8,0)).Magnitude<.001 and params.RespectCanCollide)
        if surface then return {Instance=surface,Material=roblox.Enum.Material.Slate,Normal=V(0,1,0),Position=expected} end
    end
end
local env2=table.clone(roblox)
env2.require=function(module)assert(module==replicated.Shared.Config);return module end
env2.game={GetService=function(_,name)return assert(services[name])end}
env2.workspace=scene
env2.os={clock=function()return t end}
env2.Instance={new=function(name)
    assert(name=="RemoteEvent")
    return {OnServerEvent={Connect=function(_,cb)reply=cb end}}
end}
env2.RaycastParams={new=function()return {}end}
local sessions={}
luau.load(fs.readFile(base.."WaterHazard.luau"),{environment=env2})()(sessions)
local player={}
local function avatar(s,pos)
    local r={Position=pos,Anchored=false}
    local h={Health=100,MaxHealth=100,WalkSpeed=16,FloorMaterial=roblox.Enum.Material.Metal}
    local c={Parent=true,Humanoid=h,HumanoidRootPart=r}
    local foot={Size=V(1,2,1),IsA=function(_,k)return k=="BasePart" end}
    function c:GetChildren()foot.CFrame=CF(r.Position-V(0,2,0));return {foot} end
    function c:FindFirstChild(name)return self[name]end
    function c:FindFirstChildOfClass(name)return self[name]end
    function c:SetAttribute(key,value)self[key]=value end
    function c:PivotTo(cf)self.pivots=(self.pivots or 0)+1;r.Position=cf.Position end
    s.character=c
    player.Character=c
    return c,r,h
end
local function fall(id,mutate)
    t,pad,dry,surface=100,plates[id],false,shore
    local s={data={level=10,xp=42,coins=7}}
    sessions[player]=s
    local c,r,h=avatar(s,pad.Position+V(0,3,0))
    if mutate then mutate("before",s,c,r,h) end
    step()
    t+=.8
    r.Position=V(r.Position.X,-2,r.Position.Z-2)
    if mutate then mutate("after",s,c,r,h) end
    step()
    assert(h.Health==0 and not c.pivots and not c.ShoreRetryUntil)
    return s,c
end
local function respawn(s)
    t+=5
    local c,r,h=avatar(s,spawn.Position+V(0,3,0))
    s.protectedUntil=t+5
    c.SpawnProtection=true
    step()
    return c,r,h
end
-- A Studio walk-off left the root just beyond a plate for 64 ms while
-- FloorMaterial still reported DiamondPlate. Do not extend the old sample.
for _,pause in {.11,.32} do
    t,pad,dry,surface=100,plates[5],false,shore
    local s={}
    sessions[player]=s
    local c,r,h=avatar(s,pad.Position+V(3,4,0))
    h.FloorMaterial=roblox.Enum.Material.DiamondPlate
    step()
    pad=nil
    t+=pause
    r.Position+=V(1.7,0,0)
    step()
    assert((s.shoreFoot~=nil)==(pause<.2),"Missed walk-off or stale contact")
    if s.shoreFoot then assert(s.shoreFoot.at==100) end
    t+=.06
    h.FloorMaterial=roblox.Enum.Material.Air
    step()
    t+=.7
    r.Position+=V(11,-48,0)
    step()
    assert(h.Health==0 and (respawn(s).ShoreRetryUntil~=nil)==(pause<.2))
end
-- Integrate airborne movement from real generated pad centres. No ray
-- can keep confirming a plate once the character has left it.
local function missed(id,speed,vertical,drift,invalid)
    t,pad,dry,surface=100,plates[id],false,shore
    local s={data={level=10,xp=42,coins=7}}
    sessions[player]=s
    local origin=pad.Position+V(0,3,0)
    local c,r,h=avatar(s,origin)
    h.WalkSpeed=speed
    step()
    assert(s.shoreFoot and s.shoreFoot.character==c)
    pad=nil
    h.FloorMaterial=roblox.Enum.Material.Air
    local samples=casts
    local duration=(vertical+math.sqrt(vertical^2+392.4*(origin.Y+1.1)))/196.2
    local stride=drift*speed
    for i=1,12 do
        local dt=duration*i/12
        t=100+dt
        r.Position=origin+stride*dt+V(0,vertical*dt-98.1*dt*dt,0)
        if invalid=="warp" and i==4 then r.Position+=V(40,0,0) end
        if invalid=="overspeed" then r.Position+=drift*dt*34 end
        if invalid=="dry" and i==4 then h.FloorMaterial=roblox.Enum.Material.Slate end
        if invalid=="dry" and i==5 then h.FloorMaterial=roblox.Enum.Material.Air end
        if invalid=="beam" then s.testBeam=i==4 and {} or nil end
        if invalid=="anchored" then r.Anchored=i==4 end
        if invalid=="other death" and i==5 then h.Health=0 end
        if invalid=="vehicle" then s.echoBoard=i==6 and {} or nil end
        if invalid=="transfer" then s.portalTransfer=i==5 end
        if invalid=="dash" then s.dashRun=i==6 and {} or nil end
        step()
    end
    assert(h.Health==0 and not c.pivots)
    if not invalid then assert(casts==samples,"Airborne path added floor probes") end
    local fresh=respawn(s)
    assert((fresh.ShoreRetryUntil~=nil)==(not invalid),"Unexpected retry for "..tostring(invalid).." at "..speed)
    reply(player,fresh,true)
    assert((fresh.pivots==1)==(not invalid),"Incorrect retry with "..speed.." stud movement")
end
for _,id in {0,8,15} do
    for _,speed in {16,32,35,70} do
        for _,vertical in {0,50} do
            for _,dir in {V(1,0,0),V(-1,0,0),V(0,0,-1)} do
                missed(id,speed,vertical,dir)
            end
        end
    end
end
for _,invalid in {"warp","overspeed","dry","beam","anchored","other death","vehicle","transfer","dash"} do
    missed(8,35,50,V(1,0,0),invalid)
end
missed(8,105,50,V(1,0,0),"cap")
print("PASS 72 ballistic crossing falls including double speed and ten unrelated or invalid paths")
for id=0,15 do
    local s,dead=fall(id)
    reply(player,dead,true)
    assert(not dead.pivots)
    local c,r=respawn(s)
    assert(c.ShoreRetryUntil==t+505)
    reply({},c,true);reply(player,dead,true);reply(player,c,"true")
    assert(c.ShoreRetryUntil and not c.pivots)
    reply(player,c,true);reply(player,c,true)
    assert(c.pivots==1 and not c.ShoreRetryUntil and r.Position==V(214,36,-243))
    assert(s.data.xp==42 and s.data.coins==7 and s.data.level==10 and s.protectedUntil==t+5)
end
for _,invalid in {
    function(phase)if phase=="before" then pad=nil end end,
    function(phase,s)if phase=="after" then s.lastTravelCombatAt=t-1 end end,
    function(phase,s,c,r)if phase=="after" then r.Position=V(120,-3,-300) end end,
    function(phase,s,c,r)r.Anchored=true end,
    function(phase,s,c,r,h)h.FloorMaterial=roblox.Enum.Material.Air end,
    function(phase,s)s.flight={} end,
    function(phase,s)s.dashRun={} end,
    function(phase,s)s.testBeam={} end,
    function(phase,s)s.sustained={protocol={active={}}} end,
    function(phase)if phase=="after" then t+=4 end end,
} do
    local s=fall(5,invalid)
    local c=respawn(s)
    reply(player,c,true)
    assert(not c.ShoreRetryUntil and not c.pivots)
end
for _,invalid in {
    function(s,c)reply(player,c,false) end,
    function(s,c)respawn(s) end,
    function(s,c)t+=5 end,
    function(s,c)c.SpawnProtection=nil end,
    function(s,c)c.Humanoid.Health=0 end,
    function(s,c,r)r.Position=spawn.Position+V(16,3,0) end,
    function(s)s.lastTravelCombatAt=t end,
    function(s)s.portalTransfer=true end,
    function(s)s.voice={capture=true} end,
    function(s)s.flight=true end,
    function()surface=nil end,
    function()surface=plates[8] end,
} do
    local s=fall(10)
    local c,r=respawn(s)
    assert(c.ShoreRetryUntil)
    invalid(s,c,r)
    reply(player,c,true)
    assert(not c.pivots)
end
print("PASS all 16 landings, death-only retry, normal spawn, combat locks, no checkpoint, malformed and stale requests, dismissal and replay")

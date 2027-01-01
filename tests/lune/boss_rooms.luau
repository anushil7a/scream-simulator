-- Run from checkout: lune run tests/lune/boss_rooms.luau
-- Real Rooms, Roster, BossService, BossRules and Delivery. In-process signals,
-- tree, clocks and players only. No Studio, transport, accounts or profile writes.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local n=0
local function check(condition,label)
    assert(condition,label)
    n+=1
end
local function signal()
    local listeners={}
    local event={}
    function event:Connect(fn)
        local c={Connected=true}
        function c:Disconnect() listeners[self]=nil;self.Connected=false end
        listeners[c]=fn
        return c
    end
    function event:Fire(...) for _,fn in listeners do fn(...) end end
    return event
end
local function node(class,name,parent)
    local o={ClassName=class,Name=name or class,children={},attributes={},
        ChildAdded=signal(),ChildRemoved=signal(),AttributeChanged=signal(),Destroying=signal(),moved=signal()}
    function o:IsA(kind) return self.ClassName==kind end
    function o:FindFirstChild(key)
        for _,v in self.children do if v.Name==key then return v end end
    end
    function o:FindFirstChildOfClass(kind)
        for _,v in self.children do if v:IsA(kind) then return v end end
    end
    function o:WaitForChild(key) return self:FindFirstChild(key) end
    function o:GetPropertyChangedSignal(key) assert(key=="CFrame");return self.moved end
    function o:GetAttribute(key) return self.attributes[key] end
    function o:SetAttribute(key,value)
        self.attributes[key]=value
        self.AttributeChanged:Fire(key)
    end
    function o:Clone()
        local copy=node(self.ClassName,self.Name)
        copy.attributes=table.clone(self.attributes)
        copy.CFrame=self.CFrame
        for _,v in self.children do v:Clone().Parent=copy end
        return copy
    end
    function o:Destroy()
        if self.destroyed then return end
        self.destroyed=true
        self.Destroying:Fire()
        self.Parent=nil
        for _,v in table.clone(self.children) do v:Destroy() end
    end
    setmetatable(o,{
        __index=function(t,key)
            if key=="Parent" then return rawget(t,"parent") end
            if key=="CFrame" then return rawget(t,"frame") end
            return t:FindFirstChild(key)
        end,
        __newindex=function(t,key,value)
            if key=="CFrame" then rawset(t,"frame",value);t.moved:Fire();return end
            if key~="Parent" then rawset(t,key,value);return end
            local old=t.Parent
            if old==value then return end
            rawset(t,"parent",value)
            if old then table.remove(old.children,table.find(old.children,t));old.ChildRemoved:Fire(t) end
            if value then table.insert(value.children,t);value.ChildAdded:Fire(t) end
        end,
    })
    o.Parent=parent
    return o
end

local function load(path,env)
    return luau.load(fs.readFile("src/"..path..".luau"),{environment=env})()
end
local clock=100
local workspace=node("Workspace")
function workspace:GetServerTimeNow() return 10000+clock end
local spec={id="metronome",name="Fixture",level=10,x=0,z=0,health=100,scale=1,aimHeight=5,
    radius=18,engageHeight=8,color={1,2,3},moveLeash=4,moveSpeed=2,interval=4,windup=1.5,recovery=.6}
local shared={
    Config={InArena=function(pos)return pos.X>100 end},
    BossCatalog={Entries={spec},Respawn=90,RewardCooldown=300,ResetAfter=20,CreditExpiry=20},
    BossRules=require("../../src/ReplicatedStorage/Shared/BossRules"),
    BossMotion=require("../../src/ReplicatedStorage/Shared/BossMotion"),
    BossPatterns=require("../../src/ReplicatedStorage/Shared/BossPatterns"),
}
local modules={PartyRoster=require("../../src/ServerScriptService/PartyRoster"),PartyNpcRewards={}}
modules.BossMastery=require("../../src/ServerScriptService/BossMastery")
local env=table.clone(rb)
env.Instance={new=node}
env.script={Parent=modules}
env.os={clock=function()return clock end}
env.workspace=workspace
env.game={GetService=function(_,kind)assert(kind=="ReplicatedStorage");return {Shared=shared} end}
env.require=function(v)return assert(v) end
modules.BossService=load("ServerScriptService/BossService",env)
local Rooms=load("ServerScriptService/BossRooms",env)
local outside,inside=rb.Vector3.new(0,2,4),rb.Vector3.new(101,2,4)
local function fixture()
    local f={actors={},sessions={},paid={},denied={}}
    local remote={OnServerEvent=signal(),FireClient=function(_,p,view,_,vitals)
        if vitals then p.vitals=vitals else p.snapshot=view end
    end}
    local function parts(p)return p.Character,p.root,p.humanoid end
    f.rooms=Rooms.new(remote,f.sessions,parts,{
        player=function(id)return f.actors[id] end,
        rewardIdentity=function(p)return f.sessions[p].token end,
        context=function(p)return {position=p.root.Position,identity=f.sessions[p].token,level=95} end,
        reward=function(p,_,share)f.paid[p]=(f.paid[p] or 0)+share end,
        rewardCoolingDown=function(p)f.denied[p]=true end,
    })
    function f.add(id,noGui)
        local p=node("Player","P"..id)
        p.UserId=id;p.Character=node("Model");p.root={Position=outside}
        p.humanoid={FloorMaterial=rb.Enum.Material.Grass}
        if not noGui then node("PlayerGui","PlayerGui",p) end
        f.actors[id]=p
        f.sessions[p]={token={},voice={},sustained={protocol={}}}
        f.rooms:Add(p)
        return p
    end
    function f.remove(p)
        f.rooms:Remove(p)
        f.sessions[p]=nil;f.actors[p.UserId]=nil
    end
    function f.act(p,verb,arg)
        clock+=.25
        remote.OnServerEvent:Fire(p,verb,arg)
    end
    function f.invite(p,q)
        f.act(p,"invite",q.UserId)
        return assert(f.rooms.roster:View(q,workspace:GetServerTimeNow()).incoming[1]).id
    end
    function f.step(dt)
        clock+=dt or .3
        f.rooms:Step(clock)
    end
    function f.boss(p)return f.rooms:List(p)[1] end
    return f
end

do
    local f=fixture()
    local a,b,c=f.add(1,true),f.add(2),f.add(3)
    local room=f.rooms.byPlayer[a]
    local boss=f.boss(a)
    check(not room.channels[a] and not boss.views[a],"Missing PlayerGui created a phantom delivery")
    node("PlayerGui","PlayerGui",a)
    f.step()
    check(room.channels[a].Parent==a.PlayerGui and boss.views[a].Core.CFrame==boss.root.CFrame,"Late PlayerGui did not sync")
    local old=room.channels[a]
    old:Destroy();f.step()
    check(room.channels[a]~=old and room.channels[a].Parent==a.PlayerGui,"Lost delivery never recreated")
    check(f.boss(b)~=boss and not f.rooms:CanHit(boss,b,clock) and f.rooms:Hit(boss,b,20,clock)==0,"Foreign room damage")
    local serial=f.invite(a,b)
    for _,p in {a,b} do
        p.root.Position=inside
        f.act(b,"accept",serial)
        check(not f.sessions[b].grouped and f.boss(b)~=boss,"Accepted invite across PvP boundary")
        p.root.Position=outside
    end
    f.sessions[b].lastTravelCombatAt=clock
    f.act(b,"accept",serial)
    check(not f.sessions[b].grouped,"Joined during post-combat lock")
    clock+=10
    local previous=f.rooms.byPlayer[b]
    f.act(b,"accept",serial)
    check(previous.service.folder.destroyed and f.boss(b)==boss and f.sessions[a].pveOnly and f.sessions[b].pveOnly,"Outside join failed")
    check(boss.views[a]~=boss.views[b] and not boss.views[c],"Cross-owner replica")
    check(f.rooms:Hit(boss,a,60,clock)==60,"Missing first hit")
    f.step()
    check(boss.views[a].DodgeWarning and boss.views[b].DodgeWarning and not f.boss(c).views[c].DodgeWarning,"Warning isolation")
    check(boss.views[b]:GetAttribute("BossHealth")==40 and f.boss(c).views[c]:GetAttribute("BossHealth")==100,"HP isolation")
    f.act(b,"leave")
    check(f.boss(b)==boss,"Left active boss combat")
    check(f.rooms:Hit(boss,b,100,clock)==40 and f.paid[a]==.6 and f.paid[b]==.4 and not f.paid[c],"Split or overkill")
    check(not boss.views[b].DodgeWarning and not f.rooms:RewardDeadlines(c.UserId),"KO warning or cooldown leaked")
    local paidUntil=f.rooms:RewardDeadlines(b.UserId).metronome
    check(paidUntil==workspace:GetServerTimeNow()+300,"Wrong deadline epoch")
    a.root.Position=inside;b.root.Position=inside
    f.act(a,"kick",b.UserId)
    check(f.sessions[a].partyExitLock and f.sessions[b].partyExitLock and not boss.views[b],"Kick lost exit protection")
    check(f.boss(b).health==0 and not f.rooms:CanHit(f.boss(b),b,clock),"Solo switch revived dead boss")
    a.root.Position=outside;b.root.Position=outside
    f.step(91)
    check(not f.sessions[a].pveOnly and not f.sessions[b].pveOnly and f.boss(b).health==100,"Exit or respawn stuck")
    f.rooms:Hit(f.boss(b),b,100,clock)
    check(f.denied[b] and f.paid[b]==.4 and f.rooms:RewardDeadlines(2).metronome==paidUntil,"Party switch reset or extended cooldown")
    f.remove(b);b=f.add(2)
    check(f.rooms:RewardDeadlines(2).metronome==paidUntil and f.boss(b).health==0,"Reconnect lost cooldown or respawn")
    f.step(210)
    check(not f.rooms:RewardDeadlines(2) and not next(f.rooms.respawns),"Deadlines not retired")
    f.rooms:Hit(f.boss(b),b,100,clock)
    check(f.paid[b]==1,"Expiry failed to restore eligibility")
    f.remove(a);f.remove(b);f.remove(c)
    check(not next(f.rooms.groups) and not next(f.rooms.byPlayer) and room.service.folder.destroyed,"Room leaked")
    for _,connection in room.connections do check(not connection.Connected,"Replica listener leaked") end
end

do
    local f=fixture()
    local a,b=f.add(1),f.add(2)
    f.act(b,"accept",f.invite(a,b))
    local boss=f.boss(a)
    f.rooms:Hit(boss,a,10,clock)
    f.act(b,"leave")
    check(f.boss(b)==boss,"First departure ignored fight lock")
    clock+=21
    f.rooms:Hit(boss,a,10,clock)
    f.sessions[b].sustained.protocol.active={}
    f.act(b,"leave")
    check(f.boss(b)==boss,"Escaped while firing")
    f.sessions[b].sustained.protocol.active=nil
    f.rooms:Hit(boss,b,10,clock)
    f.act(b,"leave")
    check(f.boss(b)==boss,"Escaped with recent personal damage")
    clock+=21
    f.rooms:Hit(boss,a,10,clock)
    f.act(b,"leave")
    check(f.boss(b)~=boss and not boss.credit[b.UserId],"Teammate prevented safe departure")
end
do
    local f=fixture()
    local a,b=f.add(1),f.add(2)
    local invite=f.invite(a,b)
    b.humanoid.FloorMaterial=rb.Enum.Material.Air
    f.act(b,"accept",invite)
    check(not f.sessions[b].grouped,"Airborne join changed PvP eligibility")
    b.humanoid.FloorMaterial=rb.Enum.Material.Grass
    f.act(b,"accept",f.invite(a,b))
    check(f.sessions[b].grouped,"Landing prevented legitimate party join")
    b.humanoid.FloorMaterial=rb.Enum.Material.Air
    f.remove(a)
    check(f.sessions[b].pveOnly and b:GetAttribute("PartyExitLock"),"Airborne disconnect bypassed exit lock")
    f.step()
    check(f.sessions[b].pveOnly,"Travel over safe ground dropped exit lock")
    b.humanoid.FloorMaterial=rb.Enum.Material.Grass
    b.root.Position=inside;f.step()
    check(f.sessions[b].pveOnly,"Landing inside PvP dropped exit lock")
    b.root.Position=outside;f.step()
    check(not f.sessions[b].pveOnly and not b:GetAttribute("PartyExitLock"),"Safe landing retained lock")
end
for _,kind in {"sustained","capture","testBeam"} do
    for _,location in {inside,outside} do
        local f=fixture()
        local a,b=f.add(1),f.add(2)
        f.act(b,"accept",f.invite(a,b))
        local s=f.sessions[b]
        local held=if kind=="sustained" then s.sustained.protocol elseif kind=="capture" then s.voice else s
        local key=if kind=="sustained" then "active" else kind
        held[key]={}
        b.root.Position=location
        f.remove(a)
        check(not s.grouped and s.pveOnly and b:GetAttribute("PartyExitLock"),"Disconnect unlocked a held "..kind)
        b.root.Position=outside;f.step()
        check(s.pveOnly,"Held cast converted to PvP on crossing")
        b.root.Position=inside;held[key]=nil;f.step()
        check(s.pveOnly,"Unlock inside arena")
        b.root.Position=outside;f.step()
        check(not s.pveOnly and not b:GetAttribute("PartyExitLock"),"Safe exit failed")
    end
end

-- Run the real LocalScript separately. Only the client replica changes parents.
for _,order in {"worldFirst","folderFirst","alreadyPresent"} do
    local worldRoot=node("Workspace")
    local player=node("Player")
    local gui=node("PlayerGui","PlayerGui",player)
    local world=node("Model","ScreamSimulatorWorld")
    local channel=node("ScreenGui","BossDelivery")
    local folder=node("Folder","BossEncounters")
    local scriptNode=node("LocalScript")
    if order=="alreadyPresent" then world.Parent=worldRoot;channel.Parent=gui;folder.Parent=channel end
    load("StarterPlayer/StarterPlayerScripts/BossDelivery.client",{
        script=scriptNode,workspace=worldRoot,
        game={GetService=function(_,name)assert(name=="Players");return {LocalPlayer=player} end},
    })
    if order~="alreadyPresent" then
        channel.Parent=gui
        if order=="worldFirst" then world.Parent=worldRoot else folder.Parent=channel end
        check(not world.BossEncounters,"Mounted incomplete transfer")
        if order=="worldFirst" then folder.Parent=channel else world.Parent=worldRoot end
    end
    check(world.BossEncounters==folder,"Late replica missing: "..order)
    local interim=node("ScreenGui","BossDelivery",gui)
    check(folder.destroyed and not world.BossEncounters,"Old private view remained visible")
    local replacement=node("ScreenGui","BossDelivery",gui)
    local late=node("Folder","BossEncounters",interim)
    local current=node("Folder","BossEncounters",replacement)
    interim:Destroy();channel:Destroy()
    check(late.destroyed and world.BossEncounters==current and #world.children==1,"Stale delivery displaced new party")
    replacement:Destroy()
    check(current.destroyed and not world.BossEncounters,"Detached replica leaked")
    local abandoned=node("ScreenGui","BossDelivery",gui)
    abandoned.Parent=nil
    node("Folder","BossEncounters",abandoned)
    check(not world.BossEncounters,"Removed pending channel mounted")
    local final=node("ScreenGui","BossDelivery",gui)
    local last=node("Folder","BossEncounters",final)
    scriptNode:Destroy()
    check(last.destroyed and not world.BossEncounters,"Script teardown leaked presentation")
end
do
    local f=fixture()
    local a,b,c=f.add(1),f.add(2),f.add(3)
    f.sessions[a].data={level=95}
    f.sessions[b].data={level=1}
    b.humanoid.Health=100
    f.act(a,"propose",spec.id)
    check(not a.snapshot.rally,"Solo ballot")
    f.act(b,"accept",f.invite(a,b))
    f.act(b,"propose",spec.id)
    f.act(a,"propose","free text")
    check(not a.snapshot.rally and not b.snapshot.rally,"Unauthorized proposal")
    f.rooms.cooldowns[spec.id..":1"]={expiresAt=clock+60,displayUntil=workspace:GetServerTimeNow()+60}
    f.act(a,"propose",spec.id);f.step(1)
    local id=a.snapshot.rally.id
    check(b.snapshot.rally.id==id and not c.snapshot.rally,"Wrong party")
    check(a.vitals["2"]==100 and not c.vitals and not a.vitals["3"],"Health updates crossed a party boundary")
    b.humanoid.MaxHealth=200;b.humanoid.Health=90;f.step(.6)
    check(a.vitals["2"]==45 and b.vitals["2"]==45,"Lost health change")
    check(b.snapshot.members[1].eligible and b.snapshot.members[1].lock and not b.snapshot.members[2].eligible,"Eligibility")
    f.act(b,"ready",id-1);f.act(b,"endVote",id)
    check(b.snapshot.members[2].reply=="Waiting","Stale ballot or member cancellation")
    f.act(b,"ready",id);f.step(1)
    check(a.snapshot.members[2].reply=="Ready" and b.root.Position==outside,"Ready changed position")
    b.humanoid.Health=0;f.step(1)
    f.act(b,"ready",id)
    check(a.snapshot.members[2].reply=="Waiting" and b.snapshot.members[2].reply=="Waiting","Death")
    b.humanoid.Health=100;f.act(b,"pass",id)
    check(b.snapshot.members[2].reply=="Pass","Decline")
    f.step(181);f.act(b,"ready",id)
    check(not b.snapshot.rally and not a.snapshot.rally,"Expired signal")
    f.act(a,"propose",spec.id)
    check(a.snapshot.rally.id~=id,"Reused serial")
    f.act(c,"accept",f.invite(a,c));f.step(1)
    check(not a.snapshot.rally and not b.snapshot.rally,"New member inherited vote")
    f.step(16);f.act(a,"propose",spec.id);f.remove(a);f.step(1)
    check(not b.snapshot.rally and not c.snapshot.rally,"Leader disconnect")
end
do
    -- Real commit, impact, return, and lethal contribution in the private room.
    local f=fixture()
    local a=f.add(1)
    local s=f.sessions[a]
    s.data={level=95};s.acceptedCasts=1;s.rewardIdentity=s.token
    f.rooms.callbacks.canCounter=function()return true end
    local boss=f.boss(a)
    f.rooms:Hit(boss,a,7,clock);f.step()
    check(boss.strike and boss.strike.marked[a.UserId],"Participant not marked")
    a.root.Position=rb.Vector3.new(10,2,3)
    f.step(1.6)
    check(boss.credit[a.UserId].counter and not s.data.bossMastery,"No setup or premature award")
    f.rooms:Hit(boss,a,3,clock)
    check(not s.data.bossMastery,"Ongoing cast consumed the counter")
    f.step(5)
    s.acceptedCasts=2
    f.rooms:Hit(boss,a,90,clock)
    check(s.data.bossMastery.medals.metronome and a.snapshot.mastery.award=="Offbeat","Final tick medal lost")
    check(a.snapshot.mastery.awardId=="metronome","Counter award lost the boss portrait")
    check(a.snapshot.mastery.temporary,"Temporary medal missing no-save warning")
    s.canSave=true;f.act(a,"Sync")
    check(not a.snapshot.mastery.temporary,"Persistent medal mislabeled temporary")
    check(f.paid[a]==1 and boss.health==0,"Medal changed payout")
    check(not boss.views[a]:GetAttribute("VenueCounterAt"),"Unrelated boss lit the venue")
end
for _,id in {"aurelia","typhon"} do
    spec.id=id
    local f=fixture()
    local a,b=f.add(1),f.add(2)
    f.act(b,"accept",f.invite(a,b))
    local boss=f.boss(a)
    local s=f.sessions[a]
    s.data={level=95};s.acceptedCasts=1;s.rewardIdentity=s.token
    local function stamp(p) return boss.views[p]:GetAttribute("VenueCounterAt") end
    check(f.boss(b)==boss and f.rooms:Hit(boss,a,10,clock)==10 and not stamp(a),"Ordinary hit lit the venue")
    local strike={at=clock,x=0,z=0,style=id=="typhon" and "DrumRoll" or "AnthemLanes",shapes={{angle=0,length=20}}}
    local function evade()
        s.lastDodge=clock
        check(modules.BossMastery.Evade(s,a,boss,strike,clock,rb.Vector3.new(3,2,0),false),"Failed counter setup")
    end
    evade()
    f.rooms:Hit(boss,a,5,clock)
    check(not stamp(a),"Evading without a return cast lit the venue")
    s.acceptedCasts+=1
    f.rooms:Hit(boss,a,10,clock)
    local first=stamp(a)
    check(first==workspace:GetServerTimeNow() and not stamp(b) and not boss.model:GetAttribute("VenueCounterAt"),
        "Counter stamp missing or leaked outside private delivery")
    clock+=1
    f.rooms:Hit(boss,a,5,clock)
    check(stamp(a)==first,"Additional damage replayed the response")
    evade()
    s.acceptedCasts+=1
    f.rooms:Hit(boss,a,70,clock)
    check(stamp(a)==workspace:GetServerTimeNow() and not stamp(b) and boss.health==0,
        "Repeated lethal counter failed without a fresh medal")
    spec.id="metronome"
end
print("PASS",n,"boss room and delivery checks with mocked players, clocks and replication")

-- Execute in Server during a solo zero-ID Overworld Play session. This is a
-- service integration test with synthetic contributions, participants and clock.
-- No live player profiles, currency, saves or remote events are accessed.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning() and game.PlaceId==0 and game.GameId==0)
assert(workspace:GetAttribute("LocalSustainedPrototype")==true)
assert(workspace.ScreamSimulatorWorld:FindFirstChild("MasterOverworld"))
local Catalog=require(game.ReplicatedStorage.Shared.BossCatalog)
local BossService=require(game.ServerScriptService.BossService)
local sandbox=Instance.new("Folder") -- unparented: invisible to the running world
local function exercise()
    local actors,awards,notices,results={},{},{},{}
    for id=1,5 do actors[id]={UserId=id,identity={},level=100} end
    local function record(ledger,spec,id,value)
        ledger[spec.id]=ledger[spec.id] or {}
        assert(not ledger[spec.id][id],"Duplicate callback for "..spec.id)
        ledger[spec.id][id]=value
    end
    local service=BossService.new(sandbox,{
        player=function(id) return actors[id] end,
        context=function(p)
            return {level=p.level,position=p.position,identity=p.identity,inPvp=false}
        end,
        rewardIdentity=function(p) return p.identity end,
        reward=function(p,spec,share)
            record(awards,spec,p.UserId,share)
        end,
        rewardCoolingDown=function(p,spec,seconds)
            record(notices,spec,p.UserId,seconds)
        end,
    })
    assert(#service.bosses==7)
    local function participants(b)
        for _,p in actors do
            p.level=b.spec.level
            p.position=b.center+Vector3.new(0,3,12)
        end
    end
    local function strike(b,id,damage,expected,time)
        assert(service:Hit(b,actors[id],damage,time)==expected,"Unexpected damage: "..b.spec.id)
        assert(b.health==b.model:GetAttribute("BossHealth"),"HP replication source diverged")
    end
    local first=os.clock()+1
    local deadline={}
    for _,b in service.bosses do
        participants(b)
        local spec=b.spec
        local hp=spec.health
        local low=math.floor(hp*.10)
        local assist=math.floor(hp*.60)
        local finish=hp-low-assist
        actors[1].level=1
        strike(b,1,low,low,first-.6)
        assert(b.credit[1] and b.credit[1].identity==actors[1].identity,"Missing retaliation participant")
        -- Reaching the threshold mid-fight must not retroactively qualify early damage.
        actors[1].level=spec.level
        strike(b,2,assist,assist,first-.3)
        strike(b,3,hp,finish,first)
        strike(b,3,10,0,first+.2)
        assert(b.model:GetAttribute("BossState")=="Defeated" and not next(b.credit))
        local paid=assert(awards[spec.id])
        assert(not paid[1] and service:RewardDeadlines(1)==nil,"Below-level hits claimed a reward")
        assert(paid[2]==assist/hp and paid[3]==finish/hp and not notices[spec.id])
        deadline[spec.id]=service:RewardDeadlines(2)[spec.id]
        assert(math.abs(service:RewardDeadlines(3)[spec.id]-deadline[spec.id])<.1)
        results[spec.id]={hp=hp,uncredited=low,assist=paid[2],finisher=paid[3],
            baseCoins=math.floor(spec.coins*paid[2])+math.floor(spec.coins*paid[3]),
            baseXP=math.floor(spec.xp*paid[2])+math.floor(spec.xp*paid[3])}
    end
    table.clear(awards)
    local repeatAt=first+Catalog.Respawn+1
    service:Step(repeatAt-.9)
    for _,b in service.bosses do
        participants(b)
        local id,hp=b.spec.id,b.spec.health
        assert(b.health==hp and b.model:GetAttribute("BossRespawnAt")==nil)
        local repeating,stale=math.floor(hp*.4),math.floor(hp*.15)
        strike(b,2,repeating,repeating,repeatAt-.6)
        strike(b,4,stale,stale,repeatAt-.4)
        actors[4].identity={} -- simulated session change before the kill
        strike(b,5,1,1,repeatAt-.2)
        local remainder=hp-repeating-stale-1
        strike(b,1,hp,remainder,repeatAt)
        local paid=assert(awards[id])
        assert(paid[1]==remainder/hp and not paid[2] and not paid[4] and not paid[5],"Repeat payout leak")
        assert(service:RewardDeadlines(2)[id]==deadline[id],"Second kill extended cooldown")
        assert(math.abs(notices[id][2]-(first+Catalog.RewardCooldown-repeatAt))<.01)
        assert(service:RewardDeadlines(4)==nil and service:RewardDeadlines(5)==nil)
        results[id].newcomer=paid[1]
        results[id].remaining=notices[id][2]
    end
    table.clear(awards)
    table.clear(notices)
    local expiry=first+Catalog.RewardCooldown
    service:Step(expiry)
    assert(not service:RewardDeadlines(2))
    for _,b in service.bosses do
        participants(b)
        strike(b,2,b.spec.health,b.spec.health,expiry)
        assert(awards[b.spec.id][2]==1 and not notices[b.spec.id])
        results[b.spec.id].afterExpiry=awards[b.spec.id][2]
    end
    return {scope="Isolated BossService, synthetic players and clock, no profile writes",
        respawn=Catalog.Respawn,cooldown=Catalog.RewardCooldown,rows=results}
end
local ok,result=pcall(exercise)
sandbox:Destroy()
assert(ok,result)
return game:GetService("HttpService"):JSONEncode(result)

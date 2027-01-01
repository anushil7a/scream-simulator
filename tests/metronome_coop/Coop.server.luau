task.spawn(function()
    local result={base=coopBase,players={},hitCount=0}
    local function waitFor(test,seconds,label)
        local deadline=os.clock()+seconds
        repeat
            local value = test()
            if value then return value end
            task.wait(.05)
        until os.clock() > deadline
        error("Timed out waiting for "..label)
    end
    local ok,failure=xpcall(function()
        assert(localFixture and RunService:IsStudio() and game.PlaceId==0 and game.GameId==0 and coopTest:GetTestArgs()=="MetronomeCoopQA")
        local players=waitFor(function()
            local list=Players:GetPlayers()
            if #list~=2 then return end
            for _,player in ipairs(list) do if not sessions[player] or not parts(player) then return end end
            return list
        end,23,"two initialized local players")
        table.sort(players,function(a,b)return a.UserId<b.UserId end)
        assert(players[1].UserId~=players[2].UserId)
        local records={}
        for _,player in ipairs(players) do
            local session=sessions[player]
            assert(not session.canSave and not session.testBaseline and session.data.level==1)
            local record={id=player.UserId,hits=0,damage=0,rewards={},receiptCount=0}
            records[player]=record;table.insert(result.players,record)
        end
        -- Exercise real server validation on this disposable two-player rehearsal.
        -- Do not bypass the party panel's Sync cooldown, eligibility or invitation checks.
        local leader,guest=players[1],players[2]
        assert(bosses:List(leader)~=bosses:List(guest),"Players did not start in separate rooms")
        waitFor(function()
            return os.clock()>=math.max(bosses.nextAction[leader] or 0,bosses.nextAction[guest] or 0)
        end,3,"party action cooldown")
        bosses:Handle(leader,"invite",guest.UserId)
        local invite=assert(bosses.roster:View(guest,workspace:GetServerTimeNow()).incoming[1],"Party invite rejected")
        assert(invite.userId==leader.UserId,"Unexpected party invitation")
        bosses:Handle(guest,"accept",invite.id)
        local joint=bosses:List(leader)
        assert(joint==bosses:List(guest) and sessions[leader].grouped and sessions[guest].grouped,"Party acceptance failed")
        local boss
        for _,candidate in ipairs(joint) do if candidate.spec.id=="metronome" then boss=candidate;break end end
        assert(boss and boss.health==boss.spec.health and not boss.strike)
        waitFor(function()return boss.views[leader] and boss.views[guest] end,4,"private boss deliveries")
        assert(boss.views[leader]~=boss.views[guest],"Boss presentation must be private")
        for _,player in players do boss.views[player]:SetAttribute("CoopJointQA",true) end
        result.partyAccepted=true
        local event=Instance.new("RemoteEvent");event.Name="MetronomeCoopFixture"
        event.OnServerEvent:Connect(function(player,kind,a,b)
            local record=records[player]
            if not record then return end
            if kind=="ready" then record.ready=true
            elseif kind=="attune" then record.promptShown=a==true;record.localSurvey=b==true
            elseif kind=="receipt" and type(a)=="string" and #a<300 then
                record.receiptCount+=1
                record.receipt=a
            end
        end)
        event.Parent=remotes
        waitFor(function()return records[players[1]].ready and records[players[2]].ready end,10,"both fixture clients")
        local shard=workspace.ScreamSimulatorWorld.MasterOverworld["Resonance Trail"]["Chronos District resonance shard"]
        local ray=RaycastParams.new();ray.RespectCanCollide=true
        ray.FilterDescendantsInstances={players[1].Character,players[2].Character,boss.model}
        local function seat(player,point,aim)
            local character,root=parts(player)
            local hit=workspace:Raycast(point+Vector3.new(0,10,0),Vector3.new(0,-20,0),ray)
            assert(hit and hit.Normal.Y>.9,"Missing clear stance ground")
            local position=hit.Position+Vector3.new(0,3.3,0)
            character:PivotTo(CFrame.lookAt(position,Vector3.new(aim.X,position.Y,aim.Z)))
            root.AssemblyLinearVelocity=Vector3.zero
            return position
        end
        for index,player in ipairs(players) do
            local session=sessions[player]
            session.data.level=30;session.data.sound=Config.SoundForLevel(30).id
            syncHealth(player,false)
            session.protectedUntil=0
            player:SetAttribute("ProtectionEnds",0)
            seat(player,shard.Position+Vector3.new((index*2-3)*2,0,5),shard.Position)
            state(player)
        end
        waitFor(function()
            return players[1]:GetAttribute("SurveyedRegion1") and players[2]:GetAttribute("SurveyedRegion1")
                and records[players[1]].localSurvey and records[players[2]].localSurvey
        end,15,"both independent real shard holds")
        coopHit=function(player,target,amount)
            if target~=boss or not records[player] then return end
            local record=records[player]
            record.hits+=1;record.damage+=amount;result.hitCount+=1
        end
        coopReward=function(player,spec,share,xp,coins)
            if spec.id=="metronome" and records[player] then table.insert(records[player].rewards,{share=share,xp=xp,coins=coins}) end
        end
        for index,player in ipairs(players) do
            local record,session=records[player],sessions[player]
            local spot=seat(player,boss.center+Vector3.new((index*2-3)*9,0,14),boss.center)
            assert(not Config.InArena(spot) and not workspace:Raycast(spot,boss.root.Position-spot,ray),"Combat stance obstructed")
            record.before={xp=session.data.xp,coins=session.data.coins,level=session.data.level}
        end
        event:SetAttribute("ShotAt",workspace:GetServerTimeNow()+1.2)
        waitFor(function()return boss.health==0 end,18,"ordinary beams to defeat Metronome")
        waitFor(function()return records[players[1]].receipt and records[players[2]].receipt end,3,"two real reward packets")
        task.wait(.25)
        local total=0
        for _,player in ipairs(players) do
            local record,session=records[player],sessions[player]
            assert(bosses:List(player)==joint and boss.views[player]:GetAttribute("BossHealth")==boss.health,
                "Shared defeat not visible in private delivery")
            total+=record.damage
            record.after={xp=session.data.xp,coins=session.data.coins,level=session.data.level}
            record.survey=player:GetAttribute("ClearedSurvey1")==true
            record.cooldown=(bosses:RewardDeadlines(player.UserId) or {}).metronome
            assert(record.damage>=boss.spec.health*.05 and #record.rewards==1 and record.survey and record.cooldown,"Missing distinct contribution or reward")
            local reward=record.rewards[1]
            assert(math.abs(reward.share-record.damage/boss.spec.health)<1e-6,"Reward share differs from actual beam damage")
            assert(reward.xp==math.floor(boss.spec.xp*reward.share) and reward.coins==math.floor(boss.spec.coins*reward.share),"Reward did not match contribution")
            assert(record.after.level==record.before.level and record.after.xp-record.before.xp==reward.xp
                and record.after.coins-record.before.coins==reward.coins,"Wallet or XP delta differs from credited reward")
            local expected = string.format("%s defeated · +%d XP · +%d coins · Regional survey completed",
                boss.spec.name, reward.xp, reward.coins)
            assert(record.receiptCount == 1 and record.receipt == expected,
                "Expected one client receipt matching own payout and survey completion")
        end
        assert(math.abs(total-boss.spec.health)<1e-4,"Observed damage does not account for the defeat")
        result.bossHealth=boss.health
    end,debug.traceback)
    coopDone = true
    coopHit = nil
    coopReward = nil
    result.ok = ok
    result.error = not ok and failure or nil
    coopTest:EndTest(game:GetService("HttpService"):JSONEncode(result))
end)

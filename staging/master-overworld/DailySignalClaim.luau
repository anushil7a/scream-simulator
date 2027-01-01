local Daily = require(game:GetService("ReplicatedStorage").Shared.DailySignalAmount)

return function(sessions, isClosing, state, grantXP, persistent)
    return function(player, day)
        local session = sessions[player]
        if not session or isClosing() then return end
        if session.testBaseline or session.flight or session.portalTransfer or (persistent and (not session.canSave or session.saveDelayed or session.autosaveInFlight)) then
            state(player, "Daily signal unavailable during test mode or while saving is unavailable.")
            return
        end
        local data = session.data
        local record = persistent and data or session
        local tier,index,claimed = Daily.Status(day,record.dailySignalDay,record.dailySignalStreak)
        if claimed then
            state(player, "Daily signal already collected today.")
            return
        end
        local coins,xp = Daily.Reward(tier,index,data.level>=100)
        local room = 1000000000-data.coins
        coins = math.min(coins,room)
        if coins<=0 and xp<=0 then
            state(player, "Daily signal available once there is room in your coin wallet.")
            return
        end
        -- Mark the claim before XP can emit a level-up state; both changes save together.
        record.dailySignalDay,record.dailySignalStreak = day,(tier-1)*7+index
        data.coins += coins
        local credited = xp>0 and grantXP(player,xp,true) or 0
        local converted = math.min(math.floor((xp-credited)/4),room-coins)
        data.coins += converted
        coins += converted
        if session.journey and coins>0 then session.journey("Reward") end
        if persistent then session.nextAutosaveAt = 0 end
        player:SetAttribute("StagedDailySignalDay",day)
        player:SetAttribute("DailySignalStreak",record.dailySignalStreak)
        local reward = (coins>0 and "+"..coins.." coins" or "") .. (credited>0 and (coins>0 and " · " or "").."+"..credited.." XP" or "")
        state(player,"Tier "..tier.." · Day "..index.." claimed · "..reward..(persistent and ". Saves with your progress." or " · local session."))
    end
end

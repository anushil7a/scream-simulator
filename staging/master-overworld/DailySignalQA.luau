return function(sessions, isClosing, state)
    return function(player, day)
        local session = sessions[player]
        if not session or isClosing() then return end
        if not session.canSave or session.testBaseline or session.portalTransfer or session.saveDelayed or session.autosaveInFlight then
            state(player, "Daily signal needs an active save. Try again when saving is available.")
            return
        end
        local data = session.data
        if data.dailySignalDay and data.dailySignalDay >= day then
            state(player, "Daily signal already collected today.")
            return
        end
        local amount = math.min(10, 1000000000 - data.coins)
        if amount <= 0 then
            state(player, "Daily signal available once there is room in your coin wallet.")
            return
        end
        -- Save the wallet and its claim marker through the same fenced profile snapshot.
        data.dailySignalDay = day
        data.coins += amount
        session.nextAutosaveAt = 0
        player:SetAttribute("StagedDailySignalDay", day)
        state(player, "Daily signal credited +" .. amount .. " coins. Saves with your progress.")
    end
end

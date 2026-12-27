local Daily = {}
-- Coins fund the starter megaphone by the fifth claim. XP is divisible by
-- four at every tier so the level-cap conversion keeps its full value.
local rewards = {{30,0},{0,60},{40,0},{0,120},{50,0},{0,160},{120,280}}

function Daily.Status(day,lastDay,streak)
    local claimed = lastDay ~= nil and lastDay >= day
    local count = 1
    -- A missed UTC day pauses the track. The persisted streak is a claim
    -- index, not elapsed days. Never back-pay or erase prior progress.
    if lastDay then
        count = math.clamp(streak or 1,1,28)
        if not claimed then count = count == 28 and 22 or count+1 end
    end
    return math.floor((count-1)/7)+1,(count-1)%7+1,claimed
end

function Daily.Reward(tier,index,maxLevel)
    local base = rewards[index]
    local scale = 5+(tier-1)
    local coins,xp = math.floor(base[1]*scale/5),math.floor(base[2]*scale/5)
    if maxLevel then return coins+math.floor(xp/4),0 end
    return coins,xp
end

return Daily

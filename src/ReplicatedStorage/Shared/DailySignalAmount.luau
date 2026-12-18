local Daily = {}
local rewards = {{20,0},{0,50},{25,0},{0,80},{35,0},{0,120},{100,240}}

function Daily.Status(day,lastDay,streak)
    local claimed = lastDay ~= nil and lastDay >= day
    local count = 1
    if lastDay and lastDay >= day-1 then
        count = math.clamp(streak or 1,1,28)
        if not claimed then count = count == 28 and 22 or count+1 end
    end
    return math.floor((count-1)/7)+1,(count-1)%7+1,claimed
end

function Daily.Reward(tier,index,maxLevel)
    local base = rewards[index]
    local scale = 1+(tier-1)*.25
    local coins,xp = math.floor(base[1]*scale),math.floor(base[2]*scale)
    if maxLevel then return coins+math.floor(xp/4),0 end
    return coins,xp
end

return Daily

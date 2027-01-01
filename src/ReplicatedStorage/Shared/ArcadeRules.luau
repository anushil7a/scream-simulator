-- The client can reconstruct the display from mode + seed. Only the server's
-- own chart, run state and elapsed time determine a result. No wall clock,
-- services, player data or global random state are used in this module.
local Rules = {}
local counts = {precision=16, chain=18, tempo=20}
local epsilon = 1e-7

local function finite(n)
    return type(n)=="number" and n==n and math.abs(n)<math.huge
end

-- A shuffled four-lane bag gives each hand equal work across a full set.
-- For memory rounds draw independently so the fourth light isn't a giveaway.
-- Integer products are below 2^53 on every client and on the server.
local function lanePicker(seed, memory)
    local value = seed%2147483646+1
    local function draw(count)
        value = value*48271%2147483647
        return 1+math.floor(value*count/2147483647)
    end
    draw(1);draw(1)
    local previous, bag = nil, {}
    return function()
        if memory then
            local lane = draw(previous and 3 or 4)
            if previous and lane>=previous then lane+=1 end
            previous=lane
        else
            if #bag==0 then
                for i=1,4 do bag[i]=i end
                for i=4,2,-1 do
                    local j=draw(i)
                    bag[i],bag[j]=bag[j],bag[i]
                end
                if bag[4]==previous then
                    local swap=draw(3)
                    bag[4],bag[swap]=bag[swap],bag[4]
                end
            end
            previous=table.remove(bag)
        end
        return previous
    end
end

function Rules.Build(mode,seed)
    local count=counts[mode]
    if not count or not finite(seed) or seed%1~=0 or math.abs(seed)>=2^53 then return nil end
    local nextLane=lanePicker(seed,mode=="chain")
    local notes=table.create(count)
    -- Author in integer milliseconds to avoid accumulated drift. API times
    -- are seconds since GO, including visual lead-ins and dark intervals.
    local function note(group,show,at,opens,closes)
        notes[#notes+1]=table.freeze({
            lane=nextLane(), group=group, show=show/1000, at=at/1000,
            open=opens/1000, close=closes/1000,
        })
    end
    local cursor=500
    if mode=="precision" then
        for i=1,count do
            local stop=cursor+950-20*(i-1)
            note(i,cursor,cursor,cursor,stop)
            cursor=stop+250
        end
    elseif mode=="chain" then
        for round=1,4 do
            local length=round+2
            local opens=cursor+550*length+450
            local closes=opens+length*1000
            for i=1,length do
                note(round,cursor+550*(i-1),opens,opens,closes)
            end
            cursor=closes+650
        end
    else
        for i=1,count do
            local at=2000+(i-1)*750
            note(i,at-1500,at,at-290,at+290)
        end
    end
    return table.freeze({mode=mode,notes=table.freeze(notes),duration=notes[count].close,maxScore=count*100})
end

function Rules.New(chart)
    if type(chart)~="table" or type(chart.notes)~="table" or #chart.notes~=counts[chart.mode] then return nil end
    return {chart=chart,index=1,score=0,streak=0,bestStreak=0,hits=0,perfect=0,done=false,lastTime=0}
end

function Rules.Step(state,t)
    if state.done or not finite(t) or t<state.lastTime then return state.done end
    state.lastTime=t
    local notes=state.chart.notes
    while state.index<=#notes and t>notes[state.index].close+epsilon do
        state.streak=0
        state.index+=1
    end
    state.done=state.index>#notes
    return state.done
end

function Rules.Press(state,t,lane)
    if not finite(t) or t<state.lastTime or not finite(lane) or lane%1~=0 or lane<1 or lane>4 then return nil end
    if Rules.Step(state,t) then return nil end
    local index=state.index
    local notes=state.chart.notes
    local current=notes[index]
    if t+epsilon<current.open then return nil end
    state.index+=1
    state.done=state.index>#notes
    if current.lane~=lane then
        state.streak=0
        return "miss",index
    end
    local mode=state.chart.mode
    local perfect=mode=="chain" or math.abs(t-current.at)<=(mode=="tempo" and .13 or .32)+epsilon
    state.hits+=1
    state.streak+=1
    state.bestStreak=math.max(state.bestStreak,state.streak)
    if perfect then state.perfect+=1 end
    state.score+=perfect and 100 or 65
    return perfect and "perfect" or "good",index
end

return table.freeze(Rules)

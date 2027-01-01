-- Server decisions only. Route is first accepted input, never recording status.
-- Independent branches must not be later onboarding steps: Roblox backfills skipped steps.
local Journey = {}

local function submit(player, name, step, label, route)
    local analytics = game:GetService("AnalyticsService")
    if name == "Entry" then
        analytics:LogOnboardingFunnelStepEvent(player,1,label)
        return
    end
    local fields = {[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = route or "Unselected"}
    -- The stable key is scoped to this player by Roblox. One first journey across both places.
    analytics:LogFunnelStepEvent(player,name,"first",step,label,fields)
end

local solo = {Garden=true, Litter=true, Delivery=true, Race=true, Soccer=true}

function Journey.Bind(session, emit)
    local record = session.data.journey or {}
    session.data.journey = record
    local function once(key, name, step, label)
        if record[key] then return end
        if pcall(emit,name,step,label,record.route) then record[key] = true end
    end
    local function choose(route)
        if not record.route then record.route = route end
        once("started","FirstAction",1,"Chose activity")
    end
    return function(event, value)
        if session.testBaseline or session.flight or session.data.journey ~= record then return end
        if event == "Enter" then
            once("entry","Entry",1,"Entered world")
        elseif event == "Cast" or event == "Contact" then
            choose(if value == true then "Hold" else "Voice")
            if event == "Contact" and record.started then
                once("success","FirstAction",2,"Contact or solo completion")
            end
        elseif (event == "Quest" or event == "Complete") and solo[value] then
            choose("Solo")
            if event == "Complete" and record.started then
                once("success","FirstAction",2,"Contact or solo completion")
            end
        elseif event == "Reward" then
            once("earned","FirstReward",1,"Earned XP or coins")
        elseif event == "Level" then
            once("ten","FirstStyle",1,"Reached level 10")
        elseif event == "Boss" then
            once("boss","FirstEncounter",1,"Damaged boss")
        elseif event == "Win" and record.boss then
            once("won","FirstEncounter",2,"Contributed to defeat")
        elseif event == "Hall" then
            once("hall","RoundTrip",1,"Entered Hall")
        elseif event == "Return" and record.hall then
            once("home","RoundTrip",2,"Arrived from Hall")
        end
    end
end

function Journey.Start(player,session,hall,preview)
    -- Do not send events or stamp real completion flags from rehearsal / QA.
    if preview or not session.canSave or game.PlaceId == 0 or game.GameId == 0
        or game:GetService("RunService"):IsStudio() then return end
    local source = script.Parent:FindFirstChild("TravelSettings")
    if not source then return end
    local pair = require(source)
    if pair.rehearsal or not pair.persistent or pair.universe ~= game.GameId or pair.source ~= game.PlaceId then return end
    local mark = Journey.Bind(session,function(...) submit(player,...) end)
    session.journey = mark
    mark("Enter")
    if hall then
        mark("Hall")
    else
        local ok, join = pcall(player.GetJoinData,player)
        if ok and join and join.SourceGameId == game.GameId and join.SourcePlaceId == pair.destination then
            mark("Return")
        end
    end
end

return Journey

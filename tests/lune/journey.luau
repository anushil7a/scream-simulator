-- Pure server journey decisions plus the real submission adapter against an isolated sink.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local root = "src/ServerScriptService/"
local calls = {}
local studio = false
local fake = {GameId=777, PlaceId=2}
local settings = {universe=777, source=2, destination=3, persistent=true}
local sink = {}
function sink:LogOnboardingFunnelStepEvent(_, step, name)
    assert(step == 1 and name == "Entered world")
    table.insert(calls,"Entry")
end
function sink:LogFunnelStepEvent(_,name,id,step,_,fields)
    assert(id=="first" and fields.CustomField01)
    for key in fields do assert(key=="CustomField01") end
    table.insert(calls,name..step..fields.CustomField01)
end
function fake:GetService(name)
    if name=="RunService" then return {IsStudio=function() return studio end} end
    assert(name=="AnalyticsService")
    return sink
end
local Journey = luau.load(fs.readFile(root.."Journey.luau"),{environment={
    game=fake, script={Parent={FindFirstChild=function() return settings end}},
    require=function(m) return m end,
    Enum={AnalyticsCustomFieldKeys={CustomField01={Name="CustomField01"}}}
}})()
local source
local player = {GetJoinData=function()return {SourceGameId=777,SourcePlaceId=source} end}
local function join(data,hall,preview,save)
    local s={data=table.clone(data),canSave=save~=false}
    if data.journey then s.data.journey=table.clone(data.journey) end
    Journey.Start(player,s,hall,preview)
    return s
end
studio=true
assert(not join({},true).journey)
studio=false
assert(not join({},true,true).journey and not join({},false,false,false).journey)
settings.rehearsal=true
assert(not join({},false).journey)
settings.rehearsal=false
assert(#calls==0)
local s=join({},false)
s.testBaseline={}
s.journey("Cast",true)
s.journey("Contact")
s.journey("Win")
s.journey("Reward")
s.testBaseline=nil
s.journey("Return")
s.journey("Quest","Underdog")
s.journey("Win")
assert(#calls==1)
for i=1,50 do
    s.journey("Cast",true)
    s.journey("Contact",true)
    s.journey("Cast",false)
    s.journey("Boss")
    s.journey("Reward")
    s.journey("Win")
    s.journey("Level")
end
s=join(s.data,true)
s=join(s.data,false)
assert(not s.data.journey.home)
source=3
s=join(s.data,false)
s=join(s.data,false)
assert(table.concat(calls,",")=="Entry,FirstAction1Hold,FirstAction2Hold,FirstEncounter1Hold,FirstReward1Hold,FirstEncounter2Hold,FirstStyle1Hold,RoundTrip1Hold,RoundTrip2Hold")
for _,route in {"Voice","Solo"} do
    local a=join({},false)
    if route=="Solo" then a.journey("Quest","Race");a.journey("Complete","Race")
    else a.journey("Cast");a.journey("Contact") end
    assert(calls[#calls]=="FirstAction2"..route)
end
local daily = luau.load(fs.readFile("staging/master-overworld/DailySignalClaim.luau"),{environment={
    game={GetService=function() return {Shared={DailySignalAmount={}}} end},
    require=function() return {Status=function()return 1,1,false end, Reward=function()return 30,0 end} end
}})()
local d=join({level=1,coins=0},false)
local claim=daily({[player]=d},function()return false end,function()end,error,true)
function player:SetAttribute() end
claim(player,12)
assert(d.data.coins==30 and d.data.journey.earned and calls[#calls]=="FirstReward1Unselected")
local errors=0
local retry=Journey.Bind({data={}},function()
    errors+=1
    if errors==1 then error("offline") end
end)
for _=1,3 do retry("Reward") end
assert(errors==2)
-- Exercise the actual profile projection. Do not copy arbitrary fields.
local profiles = fs.readFile(root.."Profiles.luau")
local block=assert(profiles:match('(if type%(raw%.journey%).-)if type%(raw%.combatChallenges%)'))
local project = luau.load("return function(raw) local data={} "..block.." return data.journey end")()
assert(project(s.data).home and project(s.data).route=="Hold")
assert(next(project({journey={route="Name",userId=3,won="true",input=0.1}}))==nil)
print("PASS Journey: 3 routes, 9 milestones, duplicate/rejoin, server source, disconnected sink, QA exclusion, bounded profile")

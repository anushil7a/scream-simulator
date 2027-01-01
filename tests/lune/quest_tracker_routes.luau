-- Exercise the two Studio tracker drivers without a live place. TextFits is
-- deliberately injected here. Only Studio can measure actual text rendering.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local process=require("@lune/process")
local shared="src/ReplicatedStorage/Shared/"
local function source(path)
 return (fs.readFile(path):gsub("\r",""))
end
local layout=luau.load(source(process.args[1] or shared.."CompactLayout.luau"),{
 environment={Color3=rb.Color3,Vector3=rb.Vector3}
})()
local config={CompactCity=true,DeliveryStops=layout.DeliveryStops}
local catalog=source(shared.."Config.luau")
local definitions=assert(catalog:match("Config.Quests={.-for _,quest in ipairs%(Config.Quests%) do.- end\n"))
local getQuest=assert(catalog:match("function Config.GetQuest%(id%).-if Config.CompactCity then.-\nend"))
luau.load(definitions..getQuest,{environment={Config=config}})()
local guide=luau.load(source(shared.."QuestGuide.luau"))()
local textSource=assert(source("src/StarterPlayer/StarterPlayerScripts/Client.client.luau"):match("tracked.Text=q and [^\n]*"))
local function run(failure)
 local player,original={},{}
 local session={data={quests=original}}
 local tracked={Text="",TextFits=true}
 local result
 local workspace={SetAttribute=function(self,k,v)self[k]=v end,GetAttribute=function(self,k)return self[k]end}
 local services={
  RunService={IsStudio=function()return true end},
  Players={GetPlayers=function()return {player} end},
  ReplicatedStorage={Shared={QuestGuide=guide}},
  HttpService={JSONEncode=function(_,tbl) result=tbl;return "" end},
 }
 local game={Players=services.Players,PlaceId=0,GameId=0,GetService=function(_,k)return services[k] end}
 local samples={}
 local function state()
  if not session.activeQuest then return end
  local q=config.GetQuest(session.activeQuest)
  assert(q and not q.retired,"Retired quest entered tracker")
  local v=session.data.quests[q.id]
  local delivery
  for _,stop in config.DeliveryStops do
   if stop.id==session.deliveryStop then delivery=stop.name end
  end
  local step=guide.Step(q,v.progress,session.carrying,session.raceStart~=nil,nil,delivery)
  local data={questStep=step,questTime=0}
  luau.load(textSource,{environment={tracked=tracked,data=data,q=q,v=v}})()
  table.insert(samples,tracked.Text)
 end
 local env={game=game,workspace=workspace,Config=config,tracked=tracked,require=function(x)return x end,
  task={spawn=function(fn)fn()end,wait=function()end},sessions={[player]=session},state=state,
  parts=function()return true end,stopQuest=function()session.activeQuest=nil end}
 luau.load(source("tests/StudioQuestGuide.server.luau"),{environment=env})()
 assert(workspace.QuestGuideFixtureDone and session.data.quests==original)
 local idx=0
 env.task.wait=function()
  idx+=1
  tracked.Text=samples[idx]
  tracked.TextFits=not (idx==2 and failure=="clip")
  if failure=="route" and idx==#samples-1 then tracked.Text="Wrong destination" end
  workspace.QuestGuideFixtureDone=idx==#samples
 end
 luau.load(source("tests/StudioQuestGuide.client.luau"),{environment=env})()
 assert(result.passed==(failure==nil))
 if failure=="clip" then assert(next(result.clipped)) end
 if failure=="route" then assert(#result.missing==1 and result.missing[1]:find("Deliver to the",1,true)) end
 return #samples
end
local count=run(nil)
run("clip")
run("route")
print("PASS",count,"mock tracker variants, clipping and wrong delivery controls")

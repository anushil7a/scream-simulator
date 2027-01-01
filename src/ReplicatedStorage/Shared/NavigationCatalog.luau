-- Read-only destinations. Selection belongs to the client, never to quest acceptance.
local Config=require(script.Parent:WaitForChild("Config"))
local BossCatalog=require(script.Parent:WaitForChild("BossCatalog"))
local TrainingRules=require(script.Parent:WaitForChild("TrainingRules"))
local Catalog={Places={
 {id="spawn",label="Spawn"},{id="training",label="Training"},{id="arena",label="Arena"},
 {id="gardens",label="Gardens"},{id="market",label="Market / café"},{id="coast",label="Coast"},
}}
if Config.CompactCity and Config.CityLayout.AmphitheatreEntrance then
 table.insert(Catalog.Places,{id="amphitheatre",label="Amphitheatre entrance",position=Config.CityLayout.AmphitheatreEntrance})
end
if Config.CompactCity and not Config.ResonanceLayout then
 local soccer=Config.CityLayout.Soccer
 if soccer and soccer.center then table.insert(Catalog.Places,{id="pitch",label="Nick’s pitch",position=soccer.center}) end
 local volley=Config.CityLayout.Volley
 if volley then table.insert(Catalog.Places,{id="volley",label="Mic Volley",position=volley.board}) end
 for _,marker in ipairs(Config.CityLayout.QuestMarkers or {}) do
  if marker.action=="RaceStart" then
   table.insert(Catalog.Places,{id="dash",label="Boardwalk Dash",position=marker.position})
   break
  end
 end
end
local function eligible(q,data)
 local progress=(data.quests or {})[q.id]
 return not q.retired and (q.menuAvailable==true or (data.availableQuests or {})[q.id]==true or data.activeQuest==q.id)
  and not (progress and (progress.claimed or (progress.progress or 0)>=q.goal))
end
local function target(position,label)
 return position and {position=position,label=label} or nil
end
function Catalog.Resolve(kind,id,data)
 if not Config.CompactCity or type(id)~="string" then return nil end
 data=data or {}
 if kind=="boss" then
  for _,boss in ipairs(BossCatalog.Entries) do
   if boss.id==id then
    local floor=boss.y or 0
    return {position=Vector3.new(boss.x,floor+3,boss.z),label=boss.name.." · Lv "..boss.level,minimumLevel=boss.level,
     encounter=type(boss.radius)=="number" and type(boss.engageHeight)=="number"
      and {floor=floor,radius=boss.radius,height=boss.engageHeight} or nil}
   end
  end
 elseif kind=="place" then
  if id=="training" then
   local tier=TrainingRules.Recommended(data.level or 1)
   local index=table.find(TrainingRules.Tiers,tier)
   local home=Config.CityLayout.TrainingHomes[index]
   if not home then return nil end
   -- The fighter crosses the center as it roams. Stop routing inside its patrol
   -- area and let the spar guide handle reach. Keep the prior vertical tolerance.
   local pad=target(Vector3.new(home.x,home.y+3,home.z),tier.name.." Training · Lv "..tier.level)
   pad.encounter={floor=pad.position.Y,radius=TrainingRules.RoamRadius,height=8}
   return pad
  end
  for index,place in ipairs(Catalog.Places) do
   if place.id==id then
    if place.position then return target(place.position,place.label) end
    local landmark=Config.CityLayout.MapLandmarks[index]
    return landmark and target(Vector3.new(landmark.x,(landmark.y or 0)+3,landmark.z),place.label) or nil
   end
  end
 elseif kind=="quest" then
  local quest=Config.GetQuest(id)
  if quest and eligible(quest,data) then return (data.questNavigation or {})[id] end
 end
 return nil
end
-- Build once after World.Build. Giver starts and quest assignments are static for
-- this world; rebuild this index if a future caller rebuilds/replaces the world.
-- An entry (even with no position) preserves the first-giver semantics.
function Catalog.IndexQuestGivers(bots)
 local index={}
 for _,bot in ipairs(bots) do
  for _,id in ipairs(bot.questIds or {}) do
   if index[id]==nil then index[id]={position=bot.start} end
  end
 end
 return index
end
-- Server-only call with authoritative session and the prebuilt giver index. This never
-- changes quest state and never exports soccer lost-ball positions or puzzle gates.
function Catalog.QuestTargets(session,givers)
 local result={}
 if not Config.CompactCity then return result end
 local data=session.data
 local eligibility={quests=data.quests,availableQuests=data.availableQuests,activeQuest=session.activeQuest}
 local function marker(action,origin)
  local nearest,nearestDistance=nil,math.huge
  for _,m in ipairs(Config.CityLayout.QuestMarkers) do
   if m.action==action and not (session.collected or {})[m.id] then
    if not origin then return target(m.position,m.text) end
    local x,z=m.position.X-origin.X,m.position.Z-origin.Z
    local distance=x*x+z*z
    if distance<nearestDistance then nearest,nearestDistance=m,distance end
   end
  end
  if nearest then return target(nearest.position,nearest.text) end
 end
 for _,q in ipairs(Config.Quests) do
  if eligible(q,eligibility) then
   local giver=givers[q.id]
   local destination=giver and target(giver.position,"Talk to "..(q.giver or "quest giver")) or nil
   if q.id=="arena_assist" then destination=target(Config.CityLayout.Teleports.Arena,"Arena · team effort") end
   if session.activeQuest==q.id then
    if q.id=="garden" then destination=marker("Garden",session.questMarkerOrigin)
    elseif q.id=="beach" then destination=marker("Litter",session.questMarkerOrigin)
    elseif q.id=="delivery" then
     if session.carrying then
      local stop=Config.GetDeliveryStop(session.deliveryStop)
      destination=stop and target(stop.position,stop.name) or nil
     else destination=marker("Pickup") end
    elseif q.id=="crowd" then destination=target(Config.CityLayout.CrowdApproach,"West courtyard")
    elseif q.id=="sprint" then
     local action=session.raceStart and "RaceFinish" or "RaceStart"
     destination=marker(action)
     if destination then destination.action=action end
    elseif q.id=="dodge" or q.id=="arena" then destination=target(Config.CityLayout.Teleports.Arena,"Arena · "..q.name)
    end
   end
   result[q.id]=destination
  end
 end
 return result
end
return Catalog

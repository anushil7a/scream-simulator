-- Real map model, catalog, renderer and button callbacks. No native input or hosted actions.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local shared="ReplicatedStorage/Shared/"
local staged=require("@lune/process").args[1]
local modules={}
local function load(path,native)
 local env=table.clone(rb)
 env.script={Parent=modules}
 env.require=function(value) return value end
 env.workspace={GetServerTimeNow=function() return 100 end}
 if native then
  env.game={GetService=function() return {WaitForChild=function() return modules end} end}
 else env.Instance={new=function() return {CanvasPosition=rb.Vector2.zero} end} end
 return luau.load(fs.readFile((staged or "src").."/"..path..".luau"),{environment=env,debugName=path})()
end
function modules:WaitForChild(key) return self[key] end
local map=load("StarterPlayer/StarterPlayerScripts/RouteBoard")
local layout=load(shared.."CompactLayout")
modules.CompactLayout=layout
modules.BossCatalog=load(shared.."BossCatalog")
modules.TrainingRules=load(shared.."TrainingRules")
modules.Config={CompactCity=true,CityLayout=layout,MapMin=layout.BoundsMin,MapMax=layout.BoundsMax,
 ZoneMin=layout.ZoneMin,ZoneMax=layout.ZoneMax,GetQuest=function()return {id="garden",goal=3,menuAvailable=true}end}
local chart=load("StarterPlayer/StarterPlayerScripts/CityMap",true)
local mapView=chart.create(rb.Instance.new("Frame"),true)
chart.Chart(mapView,350,370)
for _,boss in modules.BossCatalog.Entries do
 local ring=mapView.map:FindFirstChild("Ring_"..boss.id)
 assert(ring and ring.Position==chart.Project(boss.x,boss.z))
end
assert(not chart.create(rb.Instance.new("Frame"),true).map:FindFirstChild("Ring_typhon"),"HUD inherited full chart")
if staged then modules.SurveySites=load(shared.."SurveySites") end
local nav=load(shared.."NavigationCatalog")
local api={partyWorld=true,BossCatalog=modules.BossCatalog,NavigationCatalog=nav}
local data={level=1}
local pos=layout.Spawn
local gateway
function api.resolveGuide(kind,id)
 if id=="hall_portal" then return gateway end
 if kind=="speaker" or kind=="mar" then return {position=pos,label="Speaker"} end
 return nav.Resolve(kind,id,data)
end
local groups,current=map.Groups(api,data,100)
assert(current.id=="training" and #groups.Training==2 and #groups.Travel==2)
assert(nav.Resolve("place","pitch",data).position==layout.Soccer.center)
for _,boss in modules.BossCatalog.Entries do
 data.level=boss.level
 local _,best=map.Groups(api,data,100)
 assert(best.id==boss.id)
end
data.bossRewardDeadlines={conductor=102}
local _,available=map.Groups(api,data,100)
assert(available.id=="leviathan")
data.activeQuest="garden";data.questNavigation={garden={position=pos,label="Water"}}
local _,goal=map.Groups(api,data,100)
assert(goal.id=="garden")
api.guideSelection={kind="mar",id="gardens"}
local emergency,person=map.Groups(api,data,100)
assert(person.kind=="mar" and #emergency.Activities==9)
api.guideSelection=nil;data.activeQuest=nil
gateway={position=pos,label="Portal"}
local signals={}
local function signal()
 local self={}
 function self:Connect(fn) self.call=fn;return {Disconnect=function() self.call=nil end} end
 return self
end
local region
local function object(parent,id,text,size,position)
 local obj={Parent=parent,Name=id,Text=text,Size=size,Position=position,Visible=true,SelectionGained=signal(),Destroying=signal()}
 signals[id]=obj
 if id=="Label" and parent.Name=="Destination" and not region then region=obj end
 function obj:Destroy() self.Parent=nil;if self.Destroying.call then self.Destroying.call() end end
 return obj
end
local ui={
 player={GetAttribute=function(self,key)return self[key] end},
 frame=function(p,n,s,x)return object(p,n,"",s,x)end,
 card=function(h)return object(true,"Board","",rb.UDim2.fromOffset(0,h))end,
 label=function(p,t,s,x)return object(p,"Label",t,s,x)end,
 button=function(p,n,t,s,x,call)local b=object(p,n,t,s,x);b.call=call;return b end,
 alive=function()return true end,tab={},gui={},playerGui={},
}
local weekly=signal()
function ui.playerGui:GetAttributeChangedSignal()return weekly end
function ui.playerGui:GetAttribute()return 2 end
local closed,cleared,opened,travelled=0,0,0,0
function ui.close() closed+=1 end
function ui.redraw() end
function api.selectGuide(kind,id)api.guideSelection={kind=kind,id=id}end
function api.clearGuide() cleared+=1;api.guideSelection=nil end
function api.openParty(medals)assert(medals);opened+=1 end
local city={create=function()return {dot={},map={}} end,Project=chart.Project}
local count=0
for _,size in {{260,484},{294,540},{320,580},{610,220},{470,160},{770,425},{792,700}} do
 local width,height=table.unpack(size)
 local L=assert(map.Layout(width,height,904/1072))
 assert(L.lh>=44 and L.mw>=135 and L.my+L.mh<=height and L.ly+L.lh<=height)
 local used,locations={},{}
 for i=1,9 do
  local x,y=map.Place(L.mw,L.mh,used,0,0)
  assert(x>=22 and x<=L.mw-22 and y>=22 and y<=L.mh-22)
  for _,other in locations do assert(math.abs(x-other[1])>=44 or math.abs(y-other[2])>=44) end
  table.insert(locations,{x,y})
 end
 ui.height=height
 local travel=ui.card(62)
 local jump=ui.button(travel,"WorldTravel","",nil,nil,function()travelled+=1 end)
 function travel:FindFirstChild()return jump end
 data.level=1;api.routeBrowse=nil
 region=nil
 local view=map.Draw(api,data,city,ui,L,travel)
 assert(signals.RouteRow_training and not jump.Visible and not signals.MasteryBook.Visible)
 local batches=map.Groups(api,data,100)
 if region then
  local item
  for _,candidate in ipairs(batches[api.routeBrowse.group]) do
   if candidate.id==api.routeBrowse.id then item=candidate end
  end
  local base=string.upper(item.group)
  assert(region.Text==base)
  local root={Position=item.position}
  ui.player.Character={FindFirstChild=function()return root end}
  view.refreshRoute()
  assert(region.Text==base.."  ·  Nearby","Missing near cue")
  root.Position+=rb.Vector3.new(250,0,0)
  view.refreshRoute()
  assert(region.Text==base,"Proximity stale or raw distance exposed")
  ui.player.Character=nil
 end
 if not staged then
  assert(not signals.RouteFilter_Survey and #batches.Survey==0,"Unstaged world advertised surveys")
 else
  local filter=signals.RouteFilter_Survey
  assert(filter.Size.X.Offset>=44 and filter.Size.Y.Offset==44)
  assert(filter.NextSelectionLeft==signals.RouteFilter_Travel and filter.Text=="Survey\n0/6")
  api.gamepad=true
  filter.call()
  assert(#batches.Survey==7 and ui.gui.SelectedObject==signals.RouteRow_district_metronome)
  local centers={}
  for i,entry in ipairs(batches.Survey) do
   local row=signals["RouteRow_"..entry.id]
   local pin=signals["RoutePin_"..entry.id]
   local x,y=pin.Position.X.Offset+22,pin.Position.Y.Offset+22
   assert(x>=22 and x<=L.mw-22 and y>=22 and y<=L.mh-22)
   for _,other in centers do assert(math.abs(x-other[1])>=44 or math.abs(y-other[2])>=44) end
   table.insert(centers,{x,y})
   row.SelectionGained.call()
   assert(signals.RouteGuide.NextSelectionUp==row and not api.guideSelection)
   pin.call()
   assert(not jump.Visible and api.routeBrowse.id==entry.id)
   local target=nav.Resolve("place",entry.id,data)
   if i<=6 then
    local info=entry.survey
    local site=modules.SurveySites.Entries[i]
    assert(info.index==i and info.site==site and entry.id==site.id)
    assert((entry.position-site.origin-modules.SurveySites.CrystalOffset-modules.SurveySites.ApproachOffset).Magnitude<.01)
    if site.boss=="conductor" then
     assert(target.shrine and target.shrine.start==layout.ShrineStart and target.shrine.finish==layout.ShrineEnd)
    else assert(not target.shrine) end
    assert(row.Text:find("Find crystal"))
    ui.player["ClearedSurvey"..i]=true;view.refreshRoute()
    assert(row.Text:find("Find crystal"),"Unattuned stale clear flag counted")
    ui.player["ClearedSurvey"..i]=nil
    ui.player["SeenSurveyedRegion"..i]=true;view.refreshRoute()
    assert(row.Text:find("Discovered") and filter.Text=="Survey\n"..(i-1).."/6")
    ui.player["SurveyedRegion"..i]=true;view.refreshRoute()
    assert(row.Text:find("Attuned") and filter.Text=="Survey\n"..i.."/6")
    ui.player["ClearedSurvey"..i]=true;view.refreshRoute()
    assert(row.Text:find(site.boss and "Cleared" or "Attuned"))
   else
    assert(entry.id=="timber_spur" and row.Text:find("Landmark") and not target.shrine)
   end
   assert(not api.guideSelection and not jump.Visible and travelled==0)
   row.call();assert(ui.gui.SelectedObject==signals.RouteGuide)
   signals.RouteGuide.call()
   assert(api.guideSelection.kind=="place" and api.guideSelection.id==entry.id)
   local _,saved=map.Groups(api,data,100)
   assert(saved.group=="Survey" and saved.id==entry.id)
   row.call();signals.RouteGuide.call();assert(not api.guideSelection)
   count+=1
  end
  assert(filter.Text=="Survey\n6/6")
  ui.player={GetAttribute=ui.player.GetAttribute};view.refreshRoute()
  assert(filter.Text=="Survey\n0/6","Carried another player's attunement")
  api.gamepad=false
 end
 for _,id in {"Activities","Bosses","Training","Travel"} do
  signals["RouteFilter_"..id].call()
  assert(jump.Visible==(id=="Travel") and signals.MasteryBook.Visible==(id=="Bosses"))
  if id=="Bosses" then
   assert(signals.MasteryBook.Text:find("2/3"))
   signals.MasteryBook.call()
  end
  for _,entry in batches[id] do
   local row=signals["RouteRow_"..entry.id]
   local pin=signals["RoutePin_"..entry.id]
   assert(row.Size.Y.Offset>=44 and pin.Size.X.Offset==44 and pin.Size.Y.Offset==44)
   pin.call()
   assert(jump.Visible==(entry.id=="hall_portal"))
   assert(api.routeBrowse.id==entry.id and not api.guideSelection)
   assert(signals.RouteGuide.NextSelectionUp==row)
   row.SelectionGained.call()
   assert(api.routeBrowse.id==entry.id and not api.guideSelection)
   signals.RouteGuide.call()
   assert(api.guideSelection.kind==entry.kind and api.guideSelection.id==entry.id)
   local _,remember=map.Groups(api,data,100)
   assert(remember.id==entry.id and remember.group==id)
   row.call()
   assert(signals.RouteGuide.Text=="CLEAR")
   signals.RouteGuide.call()
   assert(not api.guideSelection and travelled==0)
   count+=1
  end
 end
end
assert(count==closed and count==cleared and opened==7)
print("PASS",count,"map pin, focus, route, clear, category and travel separation cases across 7 sizes")

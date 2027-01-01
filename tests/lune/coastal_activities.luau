-- Offline sports checks using actual rules, static map data, and simulated
-- movement and clock. No live microphone, network, rendering or hosted data.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local function load(path,options)
 local env=table.clone(rb)
 for k,v in options or {} do env[k]=v end
 local text=fs.readFile("src/"..path..".luau")
 return luau.load(text,{environment=env,debugName=path})()
end
local V=rb.Vector3
local R="ReplicatedStorage/Shared/"
local rules=load(R.."CoastRules")
local layout=load(R.."CompactLayout")
local pairDir=require("@lune/process").args[1]
local pairedServer
if pairDir then
 local meta=serde.decode("json",fs.readFile(pairDir.."/pair.json"))
 assert(meta.mode=="local-rehearsal" and meta.universeId==0 and meta.persistentProfiles==false,"Expected a disposable local rehearsal with profile persistence disabled")
 local place=meta.places[2]
 assert(place.role=="Overworld" and place.placeId==0,"The second place must be the zero-ID Overworld")
 local bytes=fs.readFile(pairDir.."/"..place.file)
 assert(serde.hash("sha256",bytes)==place.sha256,"Overworld file hash differs from the rehearsal manifest")
 local world=rb.deserializePlace(bytes)
 local shared=world:GetService("ReplicatedStorage").Shared
 pairedServer=world:GetService("ServerScriptService")
 layout=luau.load(shared.CompactLayout.Source,{environment=table.clone(rb)})()
end
-- Build the quest layer with the same source variant as the routes above.
do
 local env=table.clone(rb)
 env.game={GetService=function()return {Shared={CompactLayout=layout}} end}
 env.require=function(module)return module end
 local function serverModule(name)
  local text=if pairedServer then pairedServer[name].Source else fs.readFile("src/ServerScriptService/"..name..".luau")
  return luau.load(text,{environment=env,debugName=name})()
 end
 local world=rb.Instance.new("Model")
 serverModule("CompactCity").Build(world,true)
 local deck={}
 for _,row in serverModule("Map10FinishGeometry") do
  if row[1]:match("^CoastDeckSurface") then deck[row[1]]={row[2],row[3]} end
 end
 local offset=pairDir and V.new(-48,0,-144) or V.zero
 local function close(a,b)return math.abs(a-b)<.001 end
 local function checkMarker(id,action,anchor,modelName,base,surface,detail,count)
  local marker=assert(world.QuestObjects:FindFirstChild(id),id)
  local prompt=assert(marker:FindFirstChildOfClass("ProximityPrompt"),id)
  local art=assert(marker:FindFirstChild(modelName),id)
  assert(marker.Position==anchor+offset and marker:GetAttribute("QuestAction")==action,id)
  assert(marker.Transparency==1 and not marker.CastShadow and not marker.CanCollide,id)
  assert(prompt.MaxActivationDistance==10 and prompt.Enabled and not prompt.RequiresLineOfSight,id)
  assert(art.ModelStreamingMode==rb.Enum.ModelStreamingMode.Atomic,id)
  local foot=assert(art:FindFirstChild(action=="Dropoff" and "Plinth" or "Footing"),id)
  local floor=world:FindFirstChild(surface)
  local center,size
  if floor then center,size=floor.CFrame.Position,floor.Size
  else center,size=table.unpack((assert(deck[surface],surface))) end
  assert(close(foot.CFrame.X,base.X+offset.X) and close(foot.CFrame.Z,base.Z+offset.Z),id)
  assert(close(foot.CFrame.Y-foot.Size.Y/2,center.Y+size.Y/2),"Ungrounded prop: "..id)
  local details=0
  for _,part in art:GetChildren() do
   assert(part:IsA("BasePart") and part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery
    and not part.CastShadow,id)
   assert(math.abs(part.CFrame.X-center.X)+1.4<size.X/2 and math.abs(part.CFrame.Z-center.Z)+1.4<size.Z/2,id)
   if part.Name==detail then details+=1 end
  end
  assert(details==count,id)
  if action=="Dropoff" then
   assert(marker:GetAttribute("DeliveryStop")==id and prompt.ActionText=="Deliver coffee",id)
   local approach=id=="PierDelivery" and V.new(-1,0,0) or V.new(0,0,-1)
   assert(art.BrassFascia.CFrame.LookVector:Dot(approach)>.999,id)
  end
 end
 local startSurface=pairDir and "PierLanding" or "CoastalWalk"
 checkMarker("BoardwalkStart","RaceStart",V.new(-220,2,420),"TimingFlag",V.new(-220,0,413),startSurface,"StartStripe",1)
 checkMarker("PierFinish","RaceFinish",V.new(220,2,420),"TimingFlag",V.new(220,0,420-rules.GateRadius),"CoastalWalk","FinishCheck",4)
 checkMarker("StageDelivery","Dropoff",V.new(-70,2,420),"CafeDropoff",V.new(-70,0,426),"CoastalWalk","Cup",2)
 checkMarker("LookoutDelivery","Dropoff",V.new(-220,2,500),"CafeDropoff",V.new(-214,0,500),"CoastDeckSurfaceDockMain","Cup",2)
 checkMarker("PierDelivery","Dropoff",V.new(180,4,610),"CafeDropoff",V.new(187,0,610),"CoastDeckSurfaceDockCross","Cup",2)
 print("PASS 5 coastal quest props, preserved prompts, finished floor contact and inert geometry")
 local coast=world.OceanBackdrop
 local count=0
 local level=if pairDir then -4 else coast.Sea.Position.Y+coast.Sea.Size.Y/2
 for _,p in coast:GetChildren() do
  if p.Name=="TidalShallow" or p.Name=="SurfFoam" then
   count+=1
   assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery and not p.CastShadow,"Shore trim affects gameplay")
   assert(p.CFrame.Y>level and p.CFrame.Y<=level+.35,"Shore trim detached from water surface")
  end
 end
 assert(count==(if pairDir then 36 else 30) and coast.ModelStreamingMode==rb.Enum.ModelStreamingMode.Persistent,"Shoreline budget or streaming drift")
 print("PASS",count,"shoreline pieces at waterline",level)
end
local attack=load(R.."SustainedAttack")
local start,finish=rules.Course(layout)
if pairDir then
 assert(start==V.new(-268,2,276) and finish==V.new(172,2,276),"Staged dash start or finish moved")
 assert(layout.Volley.netZ==218 and layout.Volley.board==V.new(-113,4,197),"Staged volley net or board moved")
else
 assert(start==V.new(-220,2,420) and finish==V.new(220,2,420),"Base Map10 dash start or finish moved")
end
local court=layout.Volley
local vectors={V.new(0,0,1),V.new(0,0,-1)}
local function after(pos,velocity,gravity,time)
 return pos+velocity*time-V.new(0,.5*gravity*time*time,0)
end
for _,power in {.33,.5,.8,1} do
 local v,g,land=rules.Shot(court.serve,vectors[1],power,court.netZ,court.floorBallY,false)
 assert(math.abs(v.Z-(9+6*power))<.001 and v.Y==22 and g==12,"Solo shot velocity or gravity differs from the power curve")
 assert(math.abs(land.Y-court.floorBallY)<.002,"Solo shot lands outside the ball's floor height")
 assert((after(court.serve,v,g,(land.Z-court.serve.Z)/v.Z)-land).Magnitude<.002,"Solo shot's predicted landing disagrees with its trajectory")
end
local rallies=0
for _,p1 in {.33,.6,1} do for _,p2 in {.33,.6,1} do for _,cast in {.5,4} do
 local state={duo=1,position=court.serve}
 local ready={0,0}
 local now=0
 for i=1,4 do
  local id=(i-1)%2+1
  local direction=vectors[id]
  local z=state.position.Z-direction.Z*7
  assert(z>=court.playerMin.Z and z<=court.playerMax.Z,"Modeled receiver cannot reach the return position within the court")
  assert(now>=ready[id],"Duo speed outruns existing cooldown")
  assert(rules.CanReturn(state,id,z,direction.Z,court.netZ))
  assert(not rules.CanReturn(state,id,z,-direction.Z,court.netZ),"Eligible receiver cannot return the ball toward the opponent")
  if i>1 then
   assert(not rules.CanReturn(state,state.last,z,direction.Z,court.netZ),"A receiver can return the ball in the wrong direction")
   if i>2 then assert(not rules.CanReturn(state,99,z,direction.Z,court.netZ),"The previous striker can hit again before the opponent returns") end
  end
  state.first=1;state.last=id
  if id==2 then state.second=2 end
  state.crossed=false
  ready[id]=now+cast+attack.Cooldown+.35
  local v,g,landing=rules.Shot(state.position,direction,id==1 and p1 or p2,court.netZ,court.floorBallY,true)
  local duration=(landing.Z-state.position.Z)/v.Z
  local cross=(court.netZ-state.position.Z)/v.Z
  assert(landing.Z<court.max.Z and landing.Z>court.min.Z and cross>0 and cross<duration,"Duo shot misses the receiving court or crosses the net outside flight time")
  assert(after(state.position,v,g,cross).Y>court.minimumCrossingHeight,"Duo shot does not clear the net")
  assert((after(state.position,v,g,duration)-landing).Magnitude<.002,"Duo shot's predicted landing disagrees with its trajectory")
  assert(not rules.CanReturn(state,3-id,landing.Z,-direction.Z,court.netZ),"A player outside the active duo can return the shot")
  state.crossed=true
  now+=duration-.35
  state.position=after(state.position,v,g,duration-.35)
  assert(state.position.Y>=court.floorBallY and state.position.Y<10,"The ball leaves the modeled return-height window")
 end
 rallies+=1
end end end
-- Independent sessions join a common gun, acquire elapsed gates, improve
-- the correct best, and never pay the original quest a second time.
local clock=1
local listeners={}
local run={Heartbeat={Connect=function(_,f)
 local entry={callback=f}
 table.insert(listeners,entry)
 return {Disconnect=function()entry.callback=nil end}
end}}
local function step(now)
 clock=now
 for _,entry in ipairs(listeners) do if entry.callback then entry.callback() end end
end
local config={CityLayout=layout,CompactCity=true,SprintSpeed=35}
local http={JSONEncode=function(_,v)return serde.encode("json",v) end}
local game={GetService=function(_,id)
 if id=="RunService" then return run end
 if id=="HttpService" then return http end
 if id=="ReplicatedStorage" then return {Shared={Config=config,CoastRules=rules}} end
 error(id)
end}
-- Exercise the actual scoreboard and ball adapter, including who is allowed
-- to return a shot. The mock beam intersection tests aiming separately.
do
 local list={}
 local function instance(class)
  local o={ClassName=class,attrs={}}
  if class=="Part" then o.CastShadow=true end
  table.insert(list,o)
  function o:SetAttribute(k,v)self.attrs[k]=v end
  function o:Destroy()self.Parent=nil end
  if class=="ProximityPrompt" then o.Triggered={Connect=function(_,f)o.trigger=f end} end
  return o
 end
 local mock={InBeam=function(_,dir)return dir.Z~=0 end}
 local volley=load("ServerScriptService/BeachVolley",{
  game=game,script={Parent={CombatRules=mock}},Instance={new=instance},
  require=function(m)return m end,os={clock=function()return clock end},
  workspace={GetServerTimeNow=function()return clock end},task={delay=function()end},
 })
 local function get(name)
  for _,v in list do if v.Name==name or v.ClassName==name then return v end end
  error("Missing "..name)
 end
 local function avatar(id)
  local root={Position=court.board}
  local obj={UserId=id,Character={FindFirstChild=function()return root end,
   FindFirstChildOfClass=function()return {Health=100} end,
   GetAttribute=function(self,k)return self[k] end,SetAttribute=function(self,k,v)self[k]=v end}}
  return obj,root
 end
 local courtModel=volley.Start({})
 local ball,prompt,ring,pad=get("VolleyBall"),get("ProximityPrompt"),get("Landing"),get("PredictedLanding")
 assert(pad.CastShadow==false and get("CourtReadout").CastShadow==false and ball.CastShadow==true,
  "Volley shadows must be limited to the ball")
 assert(get("BillboardGui").MaxDistance==72,"Court readout range changed")
 local left,l=avatar(1)
 local right,r=avatar(2)
 local function contact(who,root,dir)
  root.Position=rb.Vector3.new(ball.Position.X,3,ball.Position.Z-dir*7)
  return volley.Hit(who,root.Position,V.new(0,0,dir),30,1,.6)
 end
 local ticks=0
 local function tick()
  ticks+=1;clock+=1/60
  assert(ticks<1700,"Volley simulation timed out before the expected phase change")
  listeners[1].callback(1/60)
  if ball.CFrame then ball.Position=ball.CFrame.Position end
 end
 r.Position=start;prompt.trigger(right);assert(not right.Character.VolleyDuoUntil,"A player away from the court board armed duo mode")
 prompt.trigger(left);assert(left.Character.VolleyDuoUntil and not ring.Enabled,"The court board failed to arm duo mode and clear the landing ring")
 for i=1,4 do
  local id=(i-1)%2+1
  local who,root,dir=id==1 and left or right,id==1 and l or r,id==1 and 1 or -1
  assert(contact(who,root,dir))
  assert(not prompt.Enabled and ring.Enabled and not left.Character.VolleyDuoUntil,"The server rejected a valid alternating volley hit")
  local landing=pad.Position
  assert((landing.Z-court.netZ)*dir>0,"A volley hit left the serve prompt or arm timer active, or hid the landing ring")
  while courtModel.attrs.Rally<i do tick() end
  assert(courtModel.attrs.DuoReturns==i-1,"The landing marker is on the striker's side of the net")
  if i<4 then
   assert(not contact(who,root,-dir),"The server counted the wrong number of duo returns")
   repeat tick() until math.abs(landing.Z-ball.Position.Z)<2
   assert(ball.Position.Y<10,"The server accepted a volley hit aimed back toward the striker's side")
  end
 end
 assert(not ring.Enabled and courtModel.attrs.Phase=="Resetting","The volley reached its goal without clearing the ring and entering reset")
 for _=1,190 do tick() end
 assert(courtModel.attrs.Phase=="Ready" and prompt.Enabled and courtModel.attrs.BestRally==4,"The court did not restore Ready mode and retain its best rally")
 r.Position=court.board;prompt.trigger(right);assert(right.Character.VolleyDuoUntil,"The second player could not arm the court after reset")
 right,r=avatar(2)
 assert(contact(right,r,1) and not courtModel.attrs.DuoReturns,"A free-play hit was rejected or counted toward the duo rally")
 courtModel.Parent=nil;tick()
 print("PASS simulated server volley: armed serve, 3 opposite returns, marker, reset, free play")
 local soccerShot=load(R.."SoccerShot")
 local onLeaving
 local soccerGame={GetService=function(_,id)
  if id=="Players" then
   return {PlayerRemoving={Connect=function(_,callback)onLeaving=callback end}}
  end
  if id=="ReplicatedStorage" then return {Shared={Config=config,SoccerShot=soccerShot}} end
  return game:GetService(id)
 end}
 local clockReads=0
 local soccerEnv={
  game=soccerGame,script={Parent={CombatRules=mock}},Instance={new=instance},
  require=function(m)return m end,workspace={ScreamSimulatorWorld={}},
  os={clock=function()clockReads+=1;return clock end},
 }
 local connections=#listeners
 config.ResonanceLayout={}
 load("ServerScriptService/SoccerChallenge",soccerEnv)
 assert(not onLeaving and #listeners==connections,"Hall attached soccer listeners")
 config.ResonanceLayout=nil
 local soccer=load("ServerScriptService/SoccerChallenge",soccerEnv)
 assert(onLeaving and #listeners==connections+1,"Overworld did not attach soccer listeners")
 local heartbeat=listeners[#listeners].callback
 heartbeat(1/60)
 assert(clockReads==0,"Idle soccer heartbeat sampled gameplay time")
 local player,root=avatar(3)
 player.DisplayName="Nick tester"
 local failure
 local function startSoccer()
  soccer.Start(player,function()end,function()error("Soccer completed early")end,
   function(result)failure=result end)
 end
 startSoccer()
 local target=get("Target")
 assert(target.CastShadow==false and target.Material==rb.Enum.Material.Neon
  and get("ChallengeBall").CastShadow==true and get("LostTrainingBall1").CastShadow==true,
  "Only the neon soccer target should lose its shadow")
 for i,point in layout.Soccer.lost do
  root.Position=point
  assert(soccer.Collect(player,i),"Soccer did not collect a nearby lost ball")
 end
 root.Position=layout.Soccer.center
 heartbeat(1/60)
 assert(soccer.Status(player).phase=="Dribble" and target.Position==layout.Soccer.gates[1],
  "Soccer did not show the first gate after the three pickups")
 clock+=91
 heartbeat(1/60)
 assert(failure.reason=="Time's up" and not soccer.Status(player),"Soccer timeout did not clear the run")
 startSoccer()
 onLeaving(player)
 assert(not soccer.Status(player),"Soccer run survived player removal")
 print("PASS soccer: Hall inactive, idle clock skipped, target shadow, pickups, timeout and cleanup")
end
local dash=load("ServerScriptService/BoardwalkDash",{
 game=game,require=function(m)return m end,
 workspace={GetServerTimeNow=function()return clock end},
 os={clock=function()return clock end},
})
local sessions={}
local function player()
 local p={Parent=true,Position=start,Character={},attrs={},boost=false,WalkSpeed=35}
 function p:SetAttribute(key,v)self.attrs[key]=v end
 sessions[p]={data={quests={sprint={claimed=true,progress=1}},coins=50,xp=120}}
 return p
end
local function join(p)
 dash.Join(p,sessions,function(user)return user.Character,user,user end,
  {HasDoubleSpeed=function(user)return user.boost end},
  function(user,message)user.message=message end)
end
local noSprint=player()
local noSprintSession=sessions[noSprint]
noSprintSession.data.quests.sprint=nil
join(noSprint)
assert(not noSprintSession.dashRun and not noSprintSession.dashNext and not next(noSprint.attrs)
 and not noSprint.message,"A missing sprint quest changed dash state")
local a,b=player(),player()
local reports={}
sessions[a].records={Time=function(_,category,seconds)
 assert(sessions[a].dashBest[category].times[4]==seconds,"The dash result sent to Records differs from the stored class best")
 table.insert(reports,{category,seconds})
end}
local function race(speed,boost,exhaust)
 for _,p in {a,b} do p.Position=start;p.boost=boost;p.WalkSpeed=boost and 70 or 35;join(p) end
 local at=a.attrs.DashStarts
 assert(at and at==b.attrs.DashStarts and at>clock,"Players joining together did not receive one future start time")
 assert(a.attrs.DashClass==(boost and "Boosted" or "Standard"),"Dash class does not match the player's speed boost")
 local prior=sessions[a].dashBest[a.attrs.DashClass]
 if prior then
  assert(#serde.decode("json",a.attrs.DashTrail).line==20,"Lost visit trail")
 else
  assert(not a.attrs.DashTrail,"Trail leaked across classes")
 end
 local steps=math.ceil((exhaust and 10+(440-speed*10)/16 or 440/speed)*30)
 for i=0,steps do
  if exhaust and i>300 then a.WalkSpeed=16;b.WalkSpeed=16 end
  local distance=exhaust and i>300 and 10*speed+(i-300)*16/30 or i*speed/30
  a.Position=start+V.new(distance,1,0)
  b.Position=a.Position+V.new(0,0,2)
  step(at+i/30)
  if distance>=264 and distance<264+speed/30 then assert(a.attrs.DashGate==3 and a.attrs.DashSplit:find("Split 2"),"Crossing the second split failed to advance the dash gate and update its label") end
 end
 assert(not sessions[a].dashRun and not b.attrs.DashStarts,"A completed dash left an active run or countdown")
 for _,p in {a,b} do
  local s=sessions[p]
  assert(s.data.coins==50 and s.data.xp==120 and s.data.quests.sprint.claimed,"A dash rematch changed the original quest reward or claim")
  assert(p.message:find("Rematch"))
 end
end
sessions[a].data.quests.sprint.claimed=false;join(a);assert(not a.attrs.DashStarts,"A player with an unclaimed sprint quest joined a rematch")
sessions[a].data.quests.sprint.claimed=true
race(25,false);local first=sessions[a].dashBest.Standard
assert(#first.line==20 and #first.times==4 and math.abs(first.times[4]-17.6)<.01,"The first standard best is missing its 20 samples, four splits, or expected time")
assert(#reports==1 and reports[1][1]=="Standard" and reports[1][2]==first.times[4],"The first standard best was not reported to Records")
race(22,false);assert(sessions[a].dashBest.Standard==first,"A slower rematch replaced the standard best")
assert(#reports==1,"Slower dash reported")
race(35,false,true);local better=sessions[a].dashBest.Standard
assert(math.abs(better.times[4]-15.625)<.001 and better.times[4]<first.times[4],"The exhausted run did not improve the standard best at the expected time")
assert(#reports==2 and reports[2][1]=="Standard" and reports[2][2]==better.times[4],"The improved standard time was not reported to Records")
race(60,true)
assert(sessions[a].dashBest.Boosted.times[4]<better.times[4] and sessions[a].dashBest.Standard==better,"A boosted run failed to set its own best or replaced the standard best")
assert(#reports==3 and reports[3][1]=="Boosted" and reports[3][2]==sessions[a].dashBest.Boosted.times[4],"The boosted best was not reported to Records under its own class")
local function cancel(change)
 local p=player()
 sessions[p].records={Time=function()error("Interrupted race reported")end}
 join(p)
 local at=p.attrs.DashStarts
 assert(at,"The run failed to start before the interruption scenario")
 change(p,at)
 assert(not p.attrs.DashStarts and not sessions[p].dashRun and not next(sessions[p].dashBest),"An interrupted dash left an active countdown, run, or personal best")
end
cancel(function(p,t)p.Position=finish;step(t+.1)end)
cancel(function(p,t)p.Position=start+V.new(2,0,0);step(t-1)end)
cancel(function(p,t)
 -- Exhaustion returns the server's WalkSpeed to 16 after 10s.
 for i=0,379 do
  if i==300 then p.WalkSpeed=16 end
  p.Position=start+V.new(35*i/30,0,0);step(t+i/30)
 end
end)
cancel(function(p,t)p.Character={};step(t)end)
cancel(function(p,t)p.boost=true;step(t)end)
cancel(function(p,t)sessions[p].echoBoard={};step(t)end)
cancel(function(p,t)sessions[p].flight=true;step(t)end)
cancel(function(p,t)sessions[p].portalTransfer=true;step(t)end)
cancel(function(p,t)sessions[p].testBaseline={};step(t)end)
cancel(function(p,t)sessions[p].testBeam={};step(t)end)
cancel(function(p,t)
 for i=0,110 do p.Position=start+V.new(i,0,math.min(i*.5,13));step(t+i*.05) end
end)
print("PASS coastal activities",rallies,"modeled three-return rallies, shared dash start, four splits, separate visit trails and PB reports, eleven interruptions")

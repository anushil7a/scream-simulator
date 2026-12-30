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
local dir=require("@lune/process").args[1]
if dir then
 local meta=serde.decode("json",fs.readFile(dir.."/pair.json"))
 assert(meta.mode=="local-rehearsal" and meta.universeId==0 and meta.persistentProfiles==false)
 local place=meta.places[2]
 assert(place.role=="Overworld" and place.placeId==0)
 local bytes=fs.readFile(dir.."/"..place.file)
 assert(serde.hash("sha256",bytes)==place.sha256)
 local world=rb.deserializePlace(bytes)
 local shared=world:GetService("ReplicatedStorage").Shared
 layout=luau.load(shared.CompactLayout.Source,{environment=table.clone(rb)})()
end
local attack=load(R.."SustainedAttack")
local start,finish=rules.Course(layout)
if dir then
 assert(start==V.new(-268,2,276) and finish==V.new(172,2,276))
 assert(layout.Volley.netZ==218 and layout.Volley.board==V.new(-113,4,197))
else
 assert(start==V.new(-220,2,420) and finish==V.new(220,2,420))
end
local court=layout.Volley
local vectors={V.new(0,0,1),V.new(0,0,-1)}
local function after(pos,velocity,gravity,time)
 return pos+velocity*time-V.new(0,.5*gravity*time*time,0)
end
for _,power in {.33,.5,.8,1} do
 local v,g,land=rules.Shot(court.serve,vectors[1],power,court.netZ,court.floorBallY,false)
 assert(math.abs(v.Z-(9+6*power))<.001 and v.Y==22 and g==12)
 assert(math.abs(land.Y-court.floorBallY)<.002)
 assert((after(court.serve,v,g,(land.Z-court.serve.Z)/v.Z)-land).Magnitude<.002)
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
  assert(z>=court.playerMin.Z and z<=court.playerMax.Z)
  assert(now>=ready[id],"Duo speed outruns existing cooldown")
  assert(rules.CanReturn(state,id,z,direction.Z,court.netZ))
  assert(not rules.CanReturn(state,id,z,-direction.Z,court.netZ))
  if i>1 then
   assert(not rules.CanReturn(state,state.last,z,direction.Z,court.netZ))
   if i>2 then assert(not rules.CanReturn(state,99,z,direction.Z,court.netZ)) end
  end
  state.first=1;state.last=id
  if id==2 then state.second=2 end
  state.crossed=false
  ready[id]=now+cast+attack.Cooldown+.35
  local v,g,landing=rules.Shot(state.position,direction,id==1 and p1 or p2,court.netZ,court.floorBallY,true)
  local duration=(landing.Z-state.position.Z)/v.Z
  local cross=(court.netZ-state.position.Z)/v.Z
  assert(landing.Z<court.max.Z and landing.Z>court.min.Z and cross>0 and cross<duration)
  assert(after(state.position,v,g,cross).Y>court.minimumCrossingHeight)
  assert((after(state.position,v,g,duration)-landing).Magnitude<.002)
  assert(not rules.CanReturn(state,3-id,landing.Z,-direction.Z,court.netZ))
  state.crossed=true
  now+=duration-.35
  state.position=after(state.position,v,g,duration-.35)
  assert(state.position.Y>=court.floorBallY and state.position.Y<10)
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
 local left,l=avatar(1)
 local right,r=avatar(2)
 local function contact(who,root,dir)
  root.Position=rb.Vector3.new(ball.Position.X,3,ball.Position.Z-dir*7)
  return volley.Hit(who,root.Position,V.new(0,0,dir),30,1,.6)
 end
 local ticks=0
 local function tick()
  ticks+=1;clock+=1/60
  assert(ticks<1700)
  listeners[1].callback(1/60)
  if ball.CFrame then ball.Position=ball.CFrame.Position end
 end
 r.Position=start;prompt.trigger(right);assert(not right.Character.VolleyDuoUntil)
 prompt.trigger(left);assert(left.Character.VolleyDuoUntil and not ring.Enabled)
 for i=1,4 do
  local id=(i-1)%2+1
  local who,root,dir=id==1 and left or right,id==1 and l or r,id==1 and 1 or -1
  assert(contact(who,root,dir))
  assert(not prompt.Enabled and ring.Enabled and not left.Character.VolleyDuoUntil)
  local landing=pad.Position
  assert((landing.Z-court.netZ)*dir>0)
  while courtModel.attrs.Rally<i do tick() end
  assert(courtModel.attrs.DuoReturns==i-1)
  if i<4 then
   assert(not contact(who,root,-dir))
   repeat tick() until math.abs(landing.Z-ball.Position.Z)<2
   assert(ball.Position.Y<10)
  end
 end
 assert(not ring.Enabled and courtModel.attrs.Phase=="Resetting")
 for _=1,190 do tick() end
 assert(courtModel.attrs.Phase=="Ready" and prompt.Enabled and courtModel.attrs.BestRally==4)
 r.Position=court.board;prompt.trigger(right);assert(right.Character.VolleyDuoUntil)
 right,r=avatar(2)
 assert(contact(right,r,1) and not courtModel.attrs.DuoReturns)
 courtModel.Parent=nil;tick()
 print("PASS simulated server volley: armed serve, 3 opposite returns, marker, reset, free play")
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
local a,b=player(),player()
local reports={}
sessions[a].records={Time=function(_,category,seconds)
 assert(sessions[a].dashBest[category].times[4]==seconds)
 table.insert(reports,{category,seconds})
end}
local function race(speed,boost,exhaust)
 for _,p in {a,b} do p.Position=start;p.boost=boost;p.WalkSpeed=boost and 70 or 35;join(p) end
 local at=a.attrs.DashStarts
 assert(at and at==b.attrs.DashStarts and at>clock)
 assert(a.attrs.DashClass==(boost and "Boosted" or "Standard"))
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
  if distance>=264 and distance<264+speed/30 then assert(a.attrs.DashGate==3 and a.attrs.DashSplit:find("Split 2")) end
 end
 assert(not sessions[a].dashRun and not b.attrs.DashStarts)
 for _,p in {a,b} do
  local s=sessions[p]
  assert(s.data.coins==50 and s.data.xp==120 and s.data.quests.sprint.claimed)
  assert(p.message:find("Rematch"))
 end
end
sessions[a].data.quests.sprint.claimed=false;join(a);assert(not a.attrs.DashStarts)
sessions[a].data.quests.sprint.claimed=true
race(25,false);local first=sessions[a].dashBest.Standard
assert(#first.line==20 and #first.times==4 and math.abs(first.times[4]-17.6)<.01)
assert(#reports==1 and reports[1][1]=="Standard" and reports[1][2]==first.times[4])
race(22,false);assert(sessions[a].dashBest.Standard==first)
assert(#reports==1,"Slower dash reported")
race(35,false,true);local better=sessions[a].dashBest.Standard
assert(math.abs(better.times[4]-15.625)<.001 and better.times[4]<first.times[4])
assert(#reports==2 and reports[2][1]=="Standard" and reports[2][2]==better.times[4])
race(60,true)
assert(sessions[a].dashBest.Boosted.times[4]<better.times[4] and sessions[a].dashBest.Standard==better)
assert(#reports==3 and reports[3][1]=="Boosted" and reports[3][2]==sessions[a].dashBest.Boosted.times[4])
local function cancel(change)
 local p=player()
 sessions[p].records={Time=function()error("Interrupted race reported")end}
 join(p)
 local at=p.attrs.DashStarts
 assert(at)
 change(p,at)
 assert(not p.attrs.DashStarts and not sessions[p].dashRun and not next(sessions[p].dashBest))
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

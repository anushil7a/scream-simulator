"""Execute actual BossService with deterministic mocked Instances/players, not native physics."""
from pathlib import Path
import subprocess,sys,tempfile
root=Path(__file__).resolve().parents[1]
cat=(root/'src/ReplicatedStorage/Shared/BossCatalog.luau').read_text()
layout=(root/'src/ReplicatedStorage/Shared/CompactLayout.luau').read_text()
motion=(root/'src/ReplicatedStorage/Shared/BossMotion.luau').read_text()
patterns=(root/'src/ReplicatedStorage/Shared/BossPatterns.luau').read_text()
rules=(root/'src/ReplicatedStorage/Shared/BossRules.luau').read_text()
service=(root/'src/ServerScriptService/BossService.luau').read_text().split('local Service={}',1)[1]
setup=r'''
workspace={GetServerTimeNow=function()return 10000 end}
local testClock=0
local V={};V.__index=function(t,k) if k=="Magnitude" then return math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z) elseif k=="Unit" then return t/t.Magnitude else return V[k] end end
V.__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
V.__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
V.__mul=function(a,b)return Vector3.new(a.X*b,a.Y*b,a.Z*b)end
V.__div=function(a,b)return Vector3.new(a.X/b,a.Y/b,a.Z/b)end
Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},V)end}
Vector2={new=function(x,y)return {X=x,Y=y}end}
ColorSequence={new=function(t)return t end}
ColorSequenceKeypoint={new=function(t,color)return {Time=t,Value=color}end}
Color3={fromRGB=function(...)return {...}end};UDim2={new=function(...)return {...}end,fromOffset=function(...)return {...}end,fromScale=function(...)return {...}end}
UDim={new=function(scale,offset)return {Scale=scale,Offset=offset}end}
local CF={};CF.__mul=function(a,b)return setmetatable({Position=a.Position,LocalOffset=b and b.Position,Rotation=b and b.Rotation},CF) end
CFrame={new=function(pos,y,z)return setmetatable({Position=type(pos)=="number" and Vector3.new(pos,y,z) or pos},CF)end,Angles=function(...)return setmetatable({Rotation={...}},CF)end}
Enum={Material={Neon=1,SmoothPlastic=2},PartType={Cylinder=1},NormalId={Top=1,Bottom=2,Right=3},SurfaceGuiSizingMode={FixedSize=1,PixelsPerStud=2},
 ApplyStrokeMode={Border=1},BorderStrokePosition={Inner=1,Outer=2},LineJoinMode={Miter=1}}
local labelWrites=0;local created={}
Instance={new=function(class)
 local attrs={}
 local values={SetAttribute=function(_,k,v)attrs[k]=v end,GetAttribute=function(_,k)return attrs[k]end,ClassName=class,Destroy=function(self)self.destroyed=true end}
 if class=="Part" then values.CastShadow=true end
 local node=setmetatable({}, {__index=values,__newindex=function(_,key,value)
  if class=="TextLabel" and key=="Text" then labelWrites+=1 end
  if key=="CFrame" and value.Position then values.Position=value.Position end
  values[key]=value
 end});table.insert(created,node);return node
end}
'''
tests=r'''
local checks=0
local function check(v,message)assert(v,message);checks+=1 end
local users={};local contexts={};local rewards={};local cooldowns={};local damage={};local rewardIdentities={}
Catalog.Entries[1].y=32 -- exercise elevated terrain without changing production catalog
local service=Service.new({}, {
 player=function(id)return users[id]end,
 context=function(p)return contexts[p.UserId]end,
 rewardIdentity=function(p)return rewardIdentities[p.UserId]end,
 rewardCoolingDown=function(p,spec,remaining)table.insert(cooldowns,{id=p.UserId,boss=spec.id,remaining=remaining})end,
 reward=function(p,spec,share)table.insert(rewards,{id=p.UserId,coins=math.floor(spec.coins*share),xp=math.floor(spec.xp*share)})end,
 damage=function(p,amount,now,b,strike)table.insert(damage,{p=p,amount=amount,push=strike.push,kind=strike.kind,serial=strike.serial})end,
})
check(#service.bosses==#Catalog.Entries,"all catalog bosses constructed")
for _,b in pairs(service.bosses) do
 check(b.root.CastShadow==false,"Boss Core must not cast a shadow")
 check(b.model:GetAttribute("BossHealth")==b.spec.health and b.model:GetAttribute("BossMaxHealth")==b.spec.health,"initial authoritative HP")
end
local boundaries=0
for _,node in ipairs(created) do
 if node.Name=="Boundary" then
  check(node.CastShadow==false,"Boss Boundary must not cast a shadow")
  boundaries+=1
 end
end
check(boundaries>0,"Boss boundary parts must be present")
check(service.bosses[1].center.Y==32 and service.bosses[1].root.Position.Y==32+Catalog.Entries[1].aimHeight,"elevated boss ground/anchor")
check(service.bosses[1].root.Transparency==1,"obsolete box body visible")
local function nameplates()
 for _,b in ipairs(service.bosses) do
  local board=b.label.Parent
  local offset=board.StudsOffsetWorldSpace
  check(offset and offset.X==0 and offset.Y>0 and offset.Z==0 and not board.StudsOffset,
    "nameplate height must follow world up")
  local rigHeight=(b.root.Position.Y+offset.Y-b.center.Y)/b.spec.scale
  check(rigHeight>=10-1e-6 and rigHeight<=11.5+1e-6,
    "nameplate offset must place the anchor above the scaled rig from ground level")
  check(board.SizeOffset and board.SizeOffset.X==0 and board.SizeOffset.Y==.5,
    "nameplate lower edge must start at its anchor")
  check(board.Parent==b.root and board.AlwaysOnTop==false and board.MaxDistance==90,
    "nameplate lost root tracking, depth testing or draw distance")
  check(b.label.Name=="NameAndLevel" and b.label.Text==b.spec.name.." · Lv "..b.spec.level,
    "nameplate contains descriptive or transient boss copy")
  check(b.label.TextWrapped,"long boss name spills past its nameplate")
  check(b.label.Parent.Size[1]==228 and b.label.Parent.Size[2]==52 and b.label.Size[2]==-16
    and b.label.Size[3]==0 and b.label.Size[4]==44 and b.label.Position[1]==8 and b.label.Position[2]==4,
    "nameplate lost the two-line glyph/padding budget")
 end
end
nameplates()
local metroLaneService=Service.new({},service.callbacks)
local beforeIdle=labelWrites
for tick=1,100 do service:Step(tick*.11) end
check(labelWrites==beforeIdle,"identity labels rewritten in idle")
nameplates()
print("Static nameplate label writes over 100 ticks: "..(labelWrites-beforeIdle))
local targetLists={};for _,b in ipairs(service.bosses) do targetLists[b]=b.targets;check(type(b.targets)=="table","missing reusable targets") end
service:Step(12)
for b,list in pairs(targetLists) do check(b.targets==list,"idle target list churn") end
service.nextStep=0

local byId={};for _,b in ipairs(service.bosses) do byId[b.spec.id]=b end
local expected={metronome=10,aurelia=20,golem=30,typhon=40,ignis=50,leviathan=70,conductor=95}
local count=0;for id,level in pairs(expected) do count+=1;check(byId[id] and byId[id].spec.level==level,"exact requested boss level: "..id) end
check(#service.bosses==count,"exact roster")
local function player(id,b,level)
 local p={UserId=id,Character=Instance.new("Model")};local identity={};users[id]=p;rewardIdentities[id]=identity
 contexts[id]={identity=identity,position=b.center+Vector3.new(0,3,8),level=level or b.spec.level};return p
end
for _,id in ipairs({"aurelia","typhon","golem"}) do
 local b=byId[id]
 local now=1
 local challenger=player(999,b)
 local ctx=contexts[999]
 ctx.inPvp=true
 local actual=service:Hit(b,challenger,13,now)
 check(actual==(id=="aurelia" and 13 or 0),"Stadium-only admission for "..id)
 ctx.inPvp=false
 ctx.level=b.spec.level-1
 Rules.Reset(b,b.spec,0)
 check(service:Hit(b,challenger,13,now)==13,"Starter hit blocked for "..id)
 check(b.credit[999].damage==0 and b.credit[999].at==now,"Under-level hit earned reward credit")
 Rules.Reset(b,b.spec,0);contexts[999]=nil;users[999]=nil;rewardIdentities[999]=nil
end
for _,b in ipairs(service.bosses) do
 service.nextStep=0
 local p=player(1,b,b.spec.level-1)
 check(service:CanHit(b,p,1),"all tiers may engage")
 contexts[1].level=b.spec.level
 check(service:CanHit(b,p,1),"eligible hit")
 contexts[1].position=b.center+Vector3.new(b.spec.radius+1,3,0)
 check(not service:CanHit(b,p,1),"outside radius")
 contexts[1].position=b.center+Vector3.new(0,13,0)
 check(not service:CanHit(b,p,1),"roof sniping")
 contexts[1].position=b.center+Vector3.new(0,3,8)
 local hp=b.health
 check(service:Hit(b,p,0/0,1)==0 and b.health==hp,"NaN")
 check(service:Hit(b,p,math.huge,1)==0,"infinity")
 check(service:Hit(b,p,-1,1)==0,"negative")
 local q=player(2,b)
 local before=#rewards
 testClock=3.25
 service:Hit(b,p,hp*.6,2)
 check(b.model:GetAttribute("BossRespawnAt")==nil,"surviving boss published a respawn deadline")
 service:Hit(b,q,hp,3)
 check(b.model:GetAttribute("BossRespawnAt")==10000+Catalog.Respawn-.25,"respawn deadline must use server epoch and remaining duration")
 check(b.health==0 and b.readyAt==3+Catalog.Respawn,"KO cooldown")
 check(#b.targets==0,"KO retained participant references")
 check(#rewards==before+2,"assist and finisher rewarded")
 local rewardDeadline=10000+Catalog.RewardCooldown-.25
 check(service:RewardDeadlines(p.UserId)[b.spec.id]==rewardDeadline
  and service:RewardDeadlines(q.UserId)[b.spec.id]==rewardDeadline
  and service:RewardDeadlines(800)==nil,"reward deadlines are stable, private, and in the synced epoch")
 check(rewards[#rewards].coins+rewards[#rewards-1].coins<=b.spec.coins,"bounded coin pot")
 check(rewards[#rewards].xp+rewards[#rewards-1].xp<=b.spec.xp,"bounded XP pot")
 local shares={}
 for i=before+1,#rewards do shares[rewards[i].id]=rewards[i].xp end
 check(shares[p.UserId]==math.floor(b.spec.xp*.6) and shares[q.UserId]==math.floor(b.spec.xp*.4),
  "XP must follow damage even when the smaller contributor finishes")
 check(service:Hit(b,p,100,4)==0 and #rewards==before+2,"no duplicate KO")
 local respawn=4+Catalog.Respawn
 service:Step(respawn);check(b.health==hp,"respawn")
 check(b.model:GetAttribute("BossRespawnAt")==nil,"respawn did not clear the completed deadline")
 local repeatAt=respawn+1
 local noticesBefore=#cooldowns
 service:Hit(b,p,hp*.6,repeatAt-.25)
 local newcomer=player(73,b)
 local ineligible=player(74,b)
 service:Hit(b,ineligible,1,repeatAt-.125)
 service:Hit(b,newcomer,hp,repeatAt)
 check(#rewards==before+3 and rewards[#rewards].id==newcomer.UserId,"repeat defeat pays only newly eligible contributors")
 check(#cooldowns==noticesBefore+1 and cooldowns[#cooldowns].id==p.UserId and cooldowns[#cooldowns].boss==b.spec.id
  and cooldowns[#cooldowns].remaining==3+Catalog.RewardCooldown-repeatAt,"repeat defeat explains the remaining reward cooldown")
 check(service:Hit(b,p,hp,repeatAt+.25)==0 and #cooldowns==noticesBefore+1,"duplicate KO repeated the cooldown notice")
 check(service:RewardDeadlines(p.UserId)[b.spec.id]==rewardDeadline,"repeat defeat changed the published deadline")
 local expiry=3+Catalog.RewardCooldown
 service:Step(expiry);check(b.health==hp,"second respawn")
 local deadlines=service:RewardDeadlines(p.UserId)
 check(not deadlines or deadlines[b.spec.id]==nil,"expired reward deadline retained")
 service:Hit(b,p,hp,expiry)
 check(#rewards==before+4 and rewards[#rewards].id==p.UserId and #cooldowns==noticesBefore+1,"repeat defeat must not extend reward cooldown")
 check(rewards[#rewards].xp==b.spec.xp,"first eligible solo repeat must pay the full XP pot")
 local testPlayer=player(88,b)
 contexts[88].practice=true
 service:Step(expiry+Catalog.Respawn+1)
 check(service:Hit(b,testPlayer,hp,expiry+Catalog.Respawn+2)==hp,"practice could not defeat personal boss")
 check(#rewards==before+4 and not service:RewardDeadlines(88),"practice paid rewards or spent real cooldown")
 contexts[88]=nil
end
-- Every beam tier can participate. Damage before the reward level never
-- unlocks XP, a cooldown or a larger share, even on a mid-fight level-up.
for index,boss in ipairs(service.bosses) do
 local spec=boss.spec
 local now=600
 local junior=player(4000+index,boss,1)
 local ctx=contexts[junior.UserId]
 for _,level in ipairs({1,10,20,30,40,50,60,70,80,90,100}) do
  Rules.Reset(boss,spec,now);boss.readyAt=0;ctx.level=level
  check(Rules.CanHit(boss,spec,level,spec.radius,now),"pure rules rejected a playable tier")
  check(not Rules.CanHit(boss,spec,level,spec.radius+.01,now),"pure rules accepted out-of-range damage")
  check(service:Hit(boss,junior,2,now)==2 and service:Hit(boss,junior,3,now+.2)==3,"tier contact")
  local entry=boss.credit[junior.UserId]
  check(entry and entry.damage==(level>=spec.level and 5 or 0),"reward threshold changed")
  check(boss.model:GetAttribute("BossHealth")==spec.health-5,"continuous damage replication")
 end
 for _,invalid in ipairs({0,-1,0/0,math.huge,1.5,101,"1",false}) do
  ctx.level=invalid
  check(not service:CanHit(boss,junior,now),"invalid level admitted")
  check(not Rules.CanHit(boss,spec,invalid,0,now),"pure rules accepted invalid level")
  check(Rules.Hit(boss,spec,junior.UserId,ctx.identity,10,now,invalid)==0,"invalid level applied damage")
 end
 Rules.Reset(boss,spec,now);ctx.level=1
 local before=#rewards
 service:Hit(boss,junior,spec.health,now)
 check(boss.health==0 and #rewards==before and not service:RewardDeadlines(junior.UserId),"junior KO paid or consumed cooldown")
 Rules.Reset(boss,spec,now);boss.readyAt=0
 service:Hit(boss,junior,spec.health*.6,now)
 ctx.level=spec.level
 service:Hit(boss,junior,spec.health,now+.5)
 check(#rewards==before+1 and rewards[#rewards].coins==math.floor(spec.coins*.4),"pre-level damage inflated reward share")
 Rules.Reset(boss,spec,now);boss.readyAt=0;boss.model:SetAttribute("BossRespawnAt",nil)
end
-- In a melee cadence slot, a close participant wins over the distant
-- rotation target; if both are distant, the boss casts a ranged tell.
do
 local b=byId.metronome
 for _,close in ipairs({true,false}) do
  local now=close and 920 or 940
  Rules.Reset(b,b.spec,now);b.turn=1;service.nextStep=0
  local nearest=player(13,b);local distant=player(14,b)
  contexts[13].position=b.center+Vector3.new(0,3,close and 7 or 26)
  contexts[14].position=b.center+Vector3.new(25,3,0)
  service:Hit(b,nearest,1,now+2);service:Hit(b,distant,1,now+2);service:Step(now+2)
  check(b.strike and b.strike.kind==(close and "Melee" or "Ranged"),"melee selects a reachable contributor or falls back to ranged")
  local warning=b.warning
  check(warning:GetAttribute("BossAttackHint")==(close and "Avoid the kick zone" or "Leave the sweep lane"),
   "Metronome cue must describe the committed attack after melee fallback")
  local before=#damage
  service:Step(now+2+b.spec.windup+.2)
  check(not b.warning and warning.destroyed,"Metronome warning survived impact")
  if close then check(#damage==before+1 and damage[#damage].p==nearest and damage[#damage].push==4 and damage[#damage].amount==b.spec.meleeDamage,"only eligible melee victim gets the tuned strike and one shove") end
 end
end
-- Exercise each exact catalog cadence/footprint and fixed aim independently.
for _,b in ipairs(service.bosses) do
 local now=1000;Rules.Reset(b,b.spec,now);service.nextStep=0;b.turn=0;b.motion=Motion.New();b.recoverUntil=0
 local p=player(20,b);service:Hit(b,p,1,now+2)
 for i=1,2 do
  now=1002+(i-1)*b.spec.interval
  service:Step(now)
  check(b.strike and #b.strike.shapes>0,"catalog footprint "..b.spec.id)
  check(math.abs(b.strike.at-now-b.spec.windup)<.001,"catalog tell "..b.spec.id)
  check(math.abs(b.nextAttack-now-b.spec.interval)<.001,"catalog cadence "..b.spec.id)
  check(#b.strike.shapes<=16,"bounded markers "..b.spec.id)
  local style=i==1 and "Ranged" or "Melee"
  check(b.strike.kind==style and (b.strike.push~=nil)==(i==2),"one melee and one ranged mode per boss: "..b.spec.id)
  check(b.model:GetAttribute("BossAttackKind")==style and b.model:GetAttribute("BossAttackStyle")==b.strike.style,"server animation cue semantics")
  check(b.model:GetAttribute("BossAttackStartAt")==b.model:GetAttribute("BossStateAt"),"shared server start clock")
  check(type(b.model:GetAttribute("BossApproachAt"))=="number" and b.model:GetAttribute("BossApproachAt")<=b.model:GetAttribute("BossAttackStartAt"),"Missing outgoing patrol epoch")
  local before=#damage
  local impactShape=b.strike.shapes[1]
  local retreat=contexts[20].position
  contexts[20].position=b.center+Vector3.new(impactShape.x,3,impactShape.z)
  service:Step(now+b.spec.windup+.11)
  contexts[20].position=retreat
  check(#damage==before+1 and damage[#damage].p==p,"exactly one accepted impact in this actual service cast")
  check(damage[#damage].amount==(i==1 and b.spec.damage or b.spec.meleeDamage),"expected ranged/melee damage reached Bootstrap callback")
 end
end
-- New instance isolates times/cooldowns for deterministic telegraph tests.
local b=byId.metronome;Rules.Reset(b,b.spec,400);service.nextStep=0;b.turn=0
local p=player(3,b);local bystander=player(4,b)
local before=#damage
service:Step(401);check(not b.strike,"no proximity aggression")
service:Hit(b,p,10,402);service:Step(402)
check(b.strike and b.strike.at==403.5,"full fixed 1.5 second tell")
local fixed=b.strike.shapes[1]
contexts[3].position=b.center+Vector3.new(fixed.x+10*math.cos(fixed.angle),3,fixed.z-10*math.sin(fixed.angle))
service:Step(403.6);check(#damage==before,"move off fixed point avoids strike")
service:Step(407);check(b.strike~=nil,"second strike")
contexts[3].position=b.center+Vector3.new(b.strike.shapes[1].x,3,b.strike.shapes[1].z)
service:Step(409);check(#damage==before+1 and damage[#damage].p==p,"only participant hit")
service:Step(412);check(b.strike~=nil,"next strike")
contexts[3].position=b.center+Vector3.new(b.spec.radius+1,3,0)
service:Step(414);check(#damage==before+1,"escape ring avoids damage")
check(b.credit[3]~=nil and #b.targets==0,"escape loses attack targeting but keeps earned contribution")
service:Step(425);check(b.health==b.spec.health and b.strike==nil,"idle reset cleans warning and credit")
check(b.model:GetAttribute("BossHealth")==b.spec.health,"idle refill replicated to bar")
contexts[3].position=b.center+Vector3.new(17,3,0)
service:Hit(b,p,10,427);service:Step(427)
check(#b.strike.shapes==1,"edge pattern fixed")
local old=contexts[3].identity;contexts[3].identity={};rewardIdentities[3]=contexts[3].identity
service:Step(428);check(#damage==before+1 and b.credit[3]==nil,"session identity prevents stale hit")
local e={identity=old,damage=b.spec.health,at=1}
check(not Rules.Eligible(e,old,b.spec,22),"expired contribution cannot collect")
check(not Rules.Eligible(e,{},b.spec,2),"reconnect cannot collect")
check(not Rules.Eligible({identity=old,damage=1,at=1},old,b.spec,2),"AFK threshold")
-- Match the same contribution across transient combat state and defeat timing.
for index,mode in ipairs({"outside","protected","knocked","uncached character","disconnect","rejoin","test mode","expired"}) do
 local now=2000+index*30
 Rules.Reset(b,b.spec,now);b.readyAt=0;service.nextStep=0;b.turn=0
 local id=1000+index
 local contributor=player(id,b);local finisher=player(id+100,b)
 local amount=math.floor(b.spec.health*.6)
 service:Hit(b,contributor,amount,now)
 local entry=b.credit[id]
 if mode=="outside" then contexts[id].position=b.center+Vector3.new(b.spec.radius+1,3,0)
 elseif mode=="disconnect" then users[id]=nil;contexts[id]=nil
 elseif mode=="rejoin" then player(id,b)
 elseif mode=="test mode" then contexts[id]=nil;rewardIdentities[id]=nil
 elseif mode~="expired" then contexts[id]=nil end
 local defeatAt=now+1
 if mode=="expired" then
  service:Hit(b,finisher,1,now+10);defeatAt=now+21
 end
 local shouldPay=index<=4
 if mode~="uncached character" and mode~="disconnect" then
  service:Step(defeatAt)
  check((b.credit[id]==entry)==shouldPay,"incorrect contributor retention: "..mode)
  check(#b.targets<=(mode=="expired" and 1 or 0),"inactive or stale participant remained a target")
 end
 local first=#rewards+1
 service:Hit(b,finisher,b.spec.health,defeatAt+.01)
 local share
 for i=first,#rewards do if rewards[i].id==id then share=rewards[i] end end
 check((share~=nil)==shouldPay,"incorrect contributor payout: "..mode)
 if share then check(share.coins==math.floor(b.spec.coins*amount/b.spec.health)
  and share.xp==math.floor(b.spec.xp*amount/b.spec.health),"earned share changed while inactive: "..mode) end
end
Rules.Reset(b,b.spec,0);b.readyAt=0;service.nextStep=0
local insetWarningStyles={FaultLine=true,AnthemLanes=true,TridentThrust=true,TwinSirens=true,CutlassBroadside=true,BatonSweep=true}
for _,style in {"Syncopation","GoldenFan","QuarryBreak","Riptide","EclipseChord"} do insetWarningStyles[style]=true end
local function checkTopWarning(boss)
 local strike=boss.strike
 local legacy=strike.style=="PendulumSweep"
 local alpha=strike.kind=="Melee" and .27 or .45
 local inset=insetWarningStyles[strike.style]==true
 local count=0
 for _,marker in ipairs(created) do
  if marker.Parent~=boss.warning then continue end
  count+=1
  local shape=strike.shapes[count]
  check(marker:GetAttribute("BossMarkerIndex")==count,"Warning marker order not committed")
  local disk=shape.kind=="disk"
  local label=strike.style..(disk and " disk" or " bar")
  local rotation=marker.CFrame.Rotation
  check(marker.Name=="Hazard" and not marker.CanCollide and not marker.CanTouch and not marker.CanQuery
   and marker.Position.X==boss.center.X+shape.x and marker.Position.Z==boss.center.Z+shape.z,
   label.." changed marker placement or physics")
  local flatDeck=boss.spec.id=="typhon" or boss.spec.id=="conductor"
  check(math.abs(marker.Position.Y-boss.center.Y-(flatDeck and .03 or .5))<.0001,
   label.." raised the inlay through the player or buried a warning")
  if disk then
   check(marker.Shape==Enum.PartType.Cylinder and marker.Size.X==.12
    and marker.Size.Y==shape.radius*2 and marker.Size.Z==shape.radius*2
    and rotation[1]==0 and rotation[2]==0 and rotation[3]==math.pi/2,
    label.." requires its original footprint with local right pointing up")
  else
   check(marker.Shape~=Enum.PartType.Cylinder and marker.Size.X==shape.width and marker.Size.Y==.12
    and marker.Size.Z==shape.length and rotation[1]==0 and rotation[2]==shape.angle and rotation[3]==0,
    label.." requires its original width, length and yaw")
  end
  check(marker.Transparency==1 and marker.Material~=Enum.Material.Neon and not marker.CastShadow,
   label.." can wash the view from below")
  local surfaces=0
  for _,surface in ipairs(created) do
   if surface.Parent~=marker or surface.ClassName~="SurfaceGui" then continue end
   surfaces+=1
   check(surface.Name==strike.style.."Top" and surface.Face==(disk and Enum.NormalId.Right or Enum.NormalId.Top)
    and not surface.AlwaysOnTop and not surface.Active,label.." fill is not confined to the depth-tested top")
   check(surface.LightInfluence==0 and (legacy and surface.Brightness==nil or not legacy and surface.Brightness==2.5),
    label.." changed warning contrast")
   local fills=0
   for _,fill in ipairs(created) do
    if fill.Parent~=surface then continue end
    fills+=1
    check(fill.Name=="Fill" and fill.ClassName=="Frame" and fill.Size[1]==1 and fill.Size[2]==1
     and fill.BorderSizePixel==0 and fill.BackgroundColor3==marker.Color and fill.BackgroundTransparency==alpha,
     label.." lost its original warning color or alpha")
    local corners,outlines,seams=0,0,0
    for _,detail in ipairs(created) do
     if detail.Parent~=fill then continue end
     if detail.ClassName=="UIStroke" then
      outlines+=1
      check(detail.ApplyStrokeMode==Enum.ApplyStrokeMode.Border and detail.BorderStrokePosition==Enum.BorderStrokePosition.Inner
       and detail.LineJoinMode==Enum.LineJoinMode.Miter and detail.Thickness==5,
       label.." outline must stay inside its hazard footprint")
      if strike.style=="FaultLine" then
       check(detail.Color[1]==255 and detail.Color[2]==228 and detail.Color[3]==145,"Fault Line lost its inner rim")
      else
       check(detail.Color[1]==42 and detail.Color[2]==31 and detail.Color[3]==34,label.." lost the dark outline")
      end
     elseif detail.ClassName=="UIGradient" then
      seams+=1
      local keys=detail.Color
      check(detail.Rotation==90 and #keys==7 and keys[4].Time==.5 and keys[4].Value[2]==255
       and keys[3].Value[2]==80 and keys[5].Value[2]==80,"Fault Line seam must follow each lane")
     else
      corners+=1
      check(detail.ClassName=="UICorner" and detail.CornerRadius.Scale==.5 and detail.CornerRadius.Offset==0,
       label.." fill must be a true circle")
     end
    end
    check(seams==(strike.style=="FaultLine" and 1 or 0),"Fault Line gradient count changed")
    check(corners==(disk and 1 or 0),label.." wrong fill shape")
    check(outlines==(inset and 1 or 0),label.." wrong inset outline count")
    if inset then
     check(surface.SizingMode==Enum.SurfaceGuiSizingMode.PixelsPerStud and surface.PixelsPerStud==12,
      label.." outline thickness must track world size")
    end
    if disk then
     check(surface.SizingMode==Enum.SurfaceGuiSizingMode.FixedSize and surface.CanvasSize.X==surface.CanvasSize.Y,
      label.." needs a square canvas to render a circle")
    end
   end
   check(fills==1,label.." needs exactly one fill")
  end
  check(surfaces==1,label.." needs exactly one top surface")
 end
 check(count==#strike.shapes,strike.style.." changed marker count")
end
-- Every shape's true corners/circumference stay inside the public boundary.
for _,spec in ipairs(Catalog.Entries) do
 check(spec.scale==2.8 and spec.aimHeight==14 and spec.engageHeight==12,"shared scale/range definition")
 local ranged=Patterns.Build(spec.id,1,0,30,spec.radius,spec.moveLeash)
 local reach=spec.id=="conductor" and 20 or spec.id=="typhon" and 27 or 30
 check(Patterns.Hits(ranged,0,reach),"distinct ranged attack reaches farther than previous pattern")
 local melee=Patterns.Build(spec.id,2,0,8,spec.radius,spec.moveLeash)
 check(melee.push>0 and melee.push<=6.5 and not Patterns.Hits(melee,0,reach),"melee remains close and separately bounded")
 for turn=1,4 do
  local pattern=Patterns.Build(spec.id,turn,18,0,spec.radius,spec.moveLeash)
  for _,shape in ipairs(pattern.shapes) do
   if shape.kind=="disk" then
    check(math.sqrt(shape.x^2+shape.z^2)+shape.radius<=spec.radius,"disk containment")
   else
    for _,sx in ipairs({-1,1}) do for _,sz in ipairs({-1,1}) do
     local x=sx*shape.width/2;local z=sz*shape.length/2
     local wx=shape.x+math.cos(shape.angle)*x+math.sin(shape.angle)*z
     local wz=shape.z-math.sin(shape.angle)*x+math.cos(shape.angle)*z
     check(math.sqrt(wx^2+wz^2)<=spec.radius,"bar containment")
    end end
   end
   check(Patterns.Contains(shape,shape.x,shape.z),"shape center hit")
   check(not Patterns.Contains(shape,100,100),"outside shape miss")
  end
 end
 local boss=byId[spec.id];Rules.Reset(boss,spec,2000);boss.turn=0
 local attacker=player(90,boss)
 for _,off in ipairs({Vector3.new(spec.radius+.001,3,0),Vector3.new(0,12.001,0),Vector3.new(0,-12.001,0),Vector3.new(0/0,3,0),Vector3.new(math.huge,3,0)}) do
  contexts[90].position=boss.center+off
  check(not service:CanHit(boss,attacker,2002),"authoritative admission outside/invalid")
  check(service:Hit(boss,attacker,100,2002)==0 and boss.health==spec.health,"direct damage cannot bypass admission")
 end
 contexts[90].position=boss.center+Vector3.new(spec.radius,12,0)
 check(service:CanHit(boss,attacker,2002),"inclusive exact limits")
 service:Hit(boss,attacker,1,2002);service.nextStep=0;service:Step(2002)
 local warning=boss.warning
 local hint=warning:GetAttribute("BossAttackHint")
 local expectedHints={PendulumSweep="Leave the sweep lane",ResonanceKick="Avoid the kick zone",
  BellCascade="Step off the circles",OrganFlames="Step between lanes",TwinSirens="Find the center gap",
  WooferSlam="Leave the circle",FaultLine="Clear both lines",Backdraft="Leave the circle",
  CutlassBroadside="Step back or aside",BatonSweep="Step back or aside",
  TridentThrust="Step back or aside",AnthemLanes="Step between lanes",TremorSlam="Leave the circle",TremorCross="Clear both lines"}
 check(boss.strike.kind=="Ranged" and hint==expectedHints[boss.strike.style],"Wrong escape instruction for the committed pattern")
 checkTopWarning(boss)
 check(warning:GetAttribute("BossHintCenter")==boss.center
  and warning:GetAttribute("BossHintRange")==spec.radius
  and warning:GetAttribute("BossHintHeight")==spec.engageHeight,"Warning bounds differ from combat admission")
 contexts[90].position=boss.center+Vector3.new(spec.radius+1,3,0)
 service:Step(2002.2)
 check(not boss.strike and not boss.warning and warning.destroyed,"empty encounter cancels before impact")
 -- A fresh cast locks its participant set; late opt-ins get the next full tell.
 Rules.Reset(boss,spec,2100);service.nextStep=0
 contexts[90].position=boss.center+Vector3.new(0,3,8)
 service:Hit(boss,attacker,1,2102);service:Step(2102)
 local shape=boss.strike.shapes[1]
 contexts[90].position=boss.center+Vector3.new(shape.x,3,shape.z)
 local late=player(91,boss);contexts[91].position=contexts[90].position
 local bystander=player(92,boss);contexts[92].position=contexts[90].position
 service:Hit(boss,late,1,2102.2)
 local n=#damage;local oldWarning=boss.warning
 service:Step(2102+spec.windup+.1)
 check(#damage==n+1 and damage[#damage].p==attacker,"one impact, no late or passive victim")
 check(oldWarning.destroyed and not boss.warning,"impact marker cleanup")
 local melee=damage[#damage].kind=="Melee"
 check((damage[#damage].push~=nil)==melee,"only resolved melee may push")
 check(damage[#damage].amount==(melee and spec.meleeDamage or spec.damage),"one cast deals correct kind's authored damage")
 check(damage[#damage].serial==boss.model:GetAttribute("BossAttackImpactSerial"),"confirmed serial corresponds to actual hit")
 service:Step(2102+spec.windup+.3)
 check(#damage==n+1,"impact cannot repeat")
 Rules.Reset(boss,spec,2200);service.nextStep=0
 service:Hit(boss,attacker,1,2202);service:Step(2202)
 oldWarning=boss.warning
 service:Hit(boss,attacker,spec.health,2202.1)
 check(oldWarning.destroyed and not boss.strike and not boss.warning,"KO cancels pending hazard")
 Rules.Reset(boss,spec,2300);boss.motion=Motion.New();boss.turn=1;service.nextStep=0
 contexts[90].position=boss.center+Vector3.new(0,3,7)
 service:Hit(boss,attacker,1,2302);service:Step(2302)
 check(boss.strike.kind=="Melee" and boss.warning:GetAttribute("BossAttackHint")==expectedHints[boss.strike.style],
  "Melee warning omitted its escape instruction: "..boss.strike.style)
 checkTopWarning(boss)
 local rimCases={typhon={13,"TremorRim","Tremor Slam"},golem={12,"WooferRim","Woofer Slam"},
  ignis={10,"BackdraftRim","Backdraft"}}
 local rimCase=rimCases[spec.id]
 if rimCase then
  local warning=boss.warning
  local radius,rimName,styleName=table.unpack(rimCase)
  local markers,rims=0,0
  for _,node in ipairs(created) do
   if node.Parent==warning then
    markers+=1
    check(node.Name=="Hazard" and node.Shape==Enum.PartType.Cylinder and node.Size.Y==2*radius
     and not node.CanCollide and not node.CanTouch and not node.CanQuery,styleName.." footprint or physics changed")
   end
   local marker=node.Parent
   if node.Name==rimName and marker and marker.Parent==warning then
    rims+=1
    check(node.ClassName=="CylinderHandleAdornment" and node.Adornee==marker and not node.AlwaysOnTop,
     styleName.." rim must stay depth-tested on its own marker")
    check(node.Radius==radius and math.abs(node.InnerRadius-(radius-.4))<1e-6 and node.Angle==360
     and node.CFrame.Position.X-node.Height/2>marker.Size.X/2,styleName.." rim must outline the committed circle")
   end
  end
  check(markers==1 and rims==1 and warning:GetAttribute("BossMarkerCount")==1,
   styleName.." needs one nested rim and one hazard marker")
 end
end
-- A late entrant cannot inherit a warning that no original participant can receive.
for _,id in ipairs({"aurelia","typhon"}) do
 local boss=byId[id];local spec=boss.spec
 Rules.Reset(boss,spec,2400);boss.motion=Motion.New();boss.turn=0;service.nextStep=0
 local original=player(701,boss)
 local nextPlayer=player(702,boss)
 local inRing=boss.center+Vector3.new(0,3,12)
 contexts[701].position=inRing;contexts[702].position=inRing
 service:Hit(boss,original,2,2402);service:Step(2402)
 local serial=boss.strike.serial
 check(Rules.WarningTargets(original.Character,id,serial) and not Rules.WarningTargets(nextPlayer.Character,id,serial),
  "Personal warning did not match committed participants")
 check(not Rules.WarningTargets(Instance.new("Model"),id,serial),"Replacement avatar inherited a personal warning")
 local warning=boss.warning
 local oldImpact=boss.model:GetAttribute("BossAttackImpactSerial")
 service:Hit(boss,nextPlayer,3,2402.1)
 contexts[701].position=boss.center+Vector3.new(spec.radius+2,3,0)
 service:Step(2402.2)
 check(not boss.strike and not boss.warning and warning.destroyed,"Late entrant kept an orphaned boss warning")
 check(boss.model:GetAttribute("BossState")=="Recovery" and boss.model:GetAttribute("BossAttackImpactSerial")==oldImpact,
  "Cancelled windup recorded a false impact")
 check(boss.credit[701].damage==2 and boss.credit[702].damage==3,"Cancelling the orphaned tell dropped contribution")
 service:Step(2403)
 check(not boss.warning,"Late entrant received a new warning before the handoff delay")
 service:Step(2404.3)
 check(boss.warning and boss.strike.serial>serial and boss.strike.participants[702]==contexts[702].identity
  and not boss.strike.participants[701],"Next warning did not commit a fresh participant set")
 check(Rules.WarningTargets(nextPlayer.Character,id,boss.strike.serial) and not Rules.WarningTargets(original.Character,id,boss.strike.serial),
  "Next warning kept the previous target")
 local shape=boss.strike.shapes[1]
 local firstHit=#damage
 contexts[702].position=boss.center+Vector3.new(shape.x,3,shape.z)
 service:Step(2404.4+spec.windup)
 check(#damage==firstHit+1 and damage[#damage].p==nextPlayer,"New participant could not receive damage after a full warning")
 contexts[702]=nil;contexts[701]=nil
 Rules.Reset(boss,spec,2405)
end
-- An eligible replacement body shares the same session and earned damage.
-- It was not present for the start of the telegraph.
for _,pair in ipairs({true,false}) do
 local boss=byId.metronome
 local spec=boss.spec
 Rules.Reset(boss,spec,2700);boss.motion=Motion.New();boss.turn=0;boss.recoverUntil=nil;service.nextStep=0
 local original=player(711,boss)
 local partner=player(712,boss)
 service:Hit(boss,original,3,2702)
 if pair then service:Hit(boss,partner,4,2702) end
 service:Step(2702)
 local warning=boss.warning
 local shape=boss.strike.shapes[1]
 local prior=#damage
 local oldImpact=boss.model:GetAttribute("BossAttackImpactSerial")
 original.Character=Instance.new("Model")
 contexts[711].position=boss.center+Vector3.new(shape.x,3,shape.z)
 contexts[712].position=contexts[711].position
 service:Step(2702+spec.windup+.1)
 if pair then
  check(#damage==prior+1 and damage[#damage].p==partner,"Replacement avatar took an unwarned party hit")
 else
  check(#damage==prior and boss.model:GetAttribute("BossAttackImpactSerial")==oldImpact,
   "Replacement avatar kept an unwarned solo strike")
 end
 check(warning.destroyed and boss.credit[711].damage==3,"Avatar replacement dropped earned credit or retained a hazard")
 contexts[711]=nil;contexts[712]=nil
 Rules.Reset(boss,spec,2705)
end
-- Point-blank directional attacks still commit a facing with their ground warning.
for _,id in ipairs({"aurelia","typhon"}) do
 local boss=byId[id]
 for _,offset in ipairs({.05,0}) do
  Rules.Reset(boss,boss.spec,3000);boss.turn=0;service.nextStep=0
  boss.motion=Motion.New();boss.motion.yaw=math.pi/2;boss.recoverUntil=3003
  local p=player(93,boss)
  contexts[93].position=boss.center+Vector3.new(offset,3,0)
  check(service:Hit(boss,p,1,3002)==1,"Point-blank challenger cannot engage "..id)
  service:Step(3002)
  local strike=boss.strike
  local yaw=boss.motion.yaw
  check(strike and strike.kind=="Ranged" and math.abs(-math.sin(yaw)-strike.aimX)<.00001
   and math.abs(-math.cos(yaw)-strike.aimZ)<.00001,"Point-blank facing disagrees with the tell: "..id)
  local warning=boss.warning
  contexts[93].position=boss.center+Vector3.new(0,3,8)
  service:Step(3002.15)
  check(boss.motion.yaw==yaw and boss.warning==warning and boss.strike==strike,"Point-blank tell tracked movement")
 end
end
-- Pure authoritative patrol: deterministic, bounded, speed-capped even after stalls.
for _,spec in ipairs(Catalog.Entries) do
 local a,c=Motion.New(),Motion.New()
 for i=1,500 do
  local x,z=a.x,a.z
  Motion.Step(a,spec,.1);Motion.Step(c,spec,.1)
  check(a.x==c.x and a.z==c.z and a.yaw==c.yaw,"deterministic patrol")
  check(a.x*a.x+a.z*a.z<=spec.moveLeash^2+.0001,"patrol never leaves inner leash")
  check(math.sqrt((a.x-x)^2+(a.z-z)^2)<=spec.moveSpeed*.1+.0001,"patrol speed bound")
 end
 local x,z=a.x,a.z;Motion.Step(a,spec,100)
 check(math.sqrt((a.x-x)^2+(a.z-z)^2)<=spec.moveSpeed*.25+.0001,"stall cannot teleport")
 for turn=1,3 do
  local pattern=Patterns.Build(spec.id,turn,22,0,spec.radius,spec.moveLeash)
  for _,shape in ipairs(pattern.shapes) do
   if shape.kind=="disk" then
    check(math.sqrt(shape.x^2+shape.z^2)+shape.radius+spec.moveLeash<=spec.radius,"translated disk bound")
   else
    for _,sx in ipairs({-1,1}) do for _,sz in ipairs({-1,1}) do
     local x,z=sx*shape.width/2,sz*shape.length/2
     local wx=shape.x+math.cos(shape.angle)*x+math.sin(shape.angle)*z
     local wz=shape.z-math.sin(shape.angle)*x+math.cos(shape.angle)*z
     check(math.sqrt(wx^2+wz^2)+spec.moveLeash<=spec.radius,"translated true corner bound")
    end end
   end
  end
 end
 local boss=byId[spec.id];Rules.Reset(boss,spec,3000);boss.recoverUntil=0;service.nextStep=0
 local attacker=player(100,boss);service:Hit(boss,attacker,1,3002);service:Step(3002)
 check(boss.model:GetAttribute("BossState")=="Windup","replicated windup state")
 local x,z,yaw=boss.motion.x,boss.motion.z,boss.motion.yaw
 local shape=boss.strike.shapes[1];local sx,sz=shape.x,shape.z
 service:Step(3002.2)
 check(boss.motion.x==x and boss.motion.z==z and boss.motion.yaw==yaw,"pose frozen during warning")
 check(shape.x==sx and shape.z==sz,"ground warning never follows core/player")
 service:Step(3002+spec.windup+.1)
 check(boss.model:GetAttribute("BossState")=="Recovery","replicated recovery state")
 service:Step(3002+spec.windup+.3)
 check(boss.motion.x==x and boss.motion.z==z,"recovery settles boss")
 service:Step(3002+spec.windup+.8)
 check(boss.model:GetAttribute("BossState")=="Moving","patrol resumes after recovery")
 local center=boss.center
 check(center.X==spec.x and center.Z==spec.z,"range home never follows moving root")
 contexts[100].position=center+Vector3.new(spec.radius+.01,3,0)
 check(service:Hit(boss,attacker,10,3006)==0,"moving toward player never extends admission")
 contexts[100].position=center+Vector3.new(0,3,0)
 service:Hit(boss,attacker,spec.health,3007)
 check(boss.model:GetAttribute("BossState")=="Defeated","KO state immediate")
 x,z=boss.motion.x,boss.motion.z;service:Step(3008)
 check(boss.motion.x==x and boss.motion.z==z,"no dead patrol")
 service:Step(3007+Catalog.Respawn)
 check(boss.motion.x==0 and boss.motion.z==0 and boss.model:GetAttribute("BossState")=="Idle","respawn clean home pose")
end
-- Ignis patrol offset from the native repro; the first/alternate ranged
-- casts still hit a stationary contributor and offer reachable escape gaps.
do
 local spec=byId.ignis.spec
 for _,turn in ipairs({1,3,7}) do
  for _,offset in ipairs({2.6,-2.6}) do
   local x,z=-offset,23
   local pattern=Patterns.Build("ignis",turn,x,z,spec.radius,spec.moveLeash)
   local center=pattern.shapes[2]
   check(#pattern.shapes==3 and center.x==0 and center.z==0,"Ignis lanes originate at the frozen patrol position")
   check(Patterns.Contains(center,x,z),"Ignis center lane aims at a stationary participant off the world axis")
   local stepX,stepZ=math.cos(center.angle)*4,-math.sin(center.angle)*4
   check(not Patterns.Hits(pattern,x+stepX,z+stepZ) and not Patterns.Hits(pattern,x-stepX,z-stepZ),"Ignis parallel lanes leave safe gaps on both sides")
  end
 end
end
-- Contrast edges outline committed bars without adding hazard markers.
local edgeCases={
 {"leviathan",2,{37,44,54},"Find the center gap"},
 {"ignis",3,{245,225,177},"Step between lanes"},
 {"aurelia",1,{72,49,33},"Step back or aside","TridentThrust",1,7},
 {"aurelia",3,{72,49,33},"Step between lanes","AnthemLanes",0,23},
 {"golem",2,{44,25,52},"Clear both lines"},
 {"metronome",1,{28,48,62},"Leave the sweep lane","PendulumSweep"},
}
for i,case in ipairs(edgeCases) do
 local id,lanes,color,hint,style,turn,range=table.unpack(case)
 local battle=service
 local boss=byId[id];local now=4000+i*100
 if id=="metronome" then
  battle=metroLaneService
  for _,candidate in ipairs(battle.bosses) do if candidate.spec.id==id then boss=candidate;break end end
 end
 Rules.Reset(boss,boss.spec,now)
 boss.turn=turn or 0;boss.nextAttack=0;battle.nextStep=0
 local tester=player(122+i,boss)
 contexts[122+i].position=boss.center+Vector3.new(0,3,range or 23)
 battle:Hit(boss,tester,1,now);battle:Step(now)
 check(boss.warning:GetAttribute("BossAttackHint")==hint,"Lane warning omitted its escape instruction")
 if style then check(boss.strike.style==style,"Committed lane warning missed "..style) end
 checkTopWarning(boss)
 local edgeCount,markerCount=0,0
 for _,p in ipairs(created) do
  local marker=p.Parent
  if marker==boss.warning then
   markerCount+=1
   if style=="PendulumSweep" then
    local shape=boss.strike.shapes[markerCount]
    check(p.Name=="Hazard" and p.Size.X==shape.width and p.Size.Y==.12 and p.Size.Z==shape.length
     and p.Position.X==boss.center.X+shape.x and p.Position.Z==boss.center.Z+shape.z
     and not p.CanCollide and not p.CanTouch and not p.CanQuery,"Pendulum Sweep footprint changed")
   end
   if style=="AnthemLanes" then
    local shape=boss.strike.shapes[markerCount]
    check(p.Size.X==3.5 and p.Size.Y==.12 and p.Size.Z==shape.length and shape.width==3.5
     and p.Position.X==boss.center.X+shape.x and p.Position.Z==boss.center.Z+shape.z,
     "Anthem lane footprint changed")
    check(p.Color[1]==245 and p.Color[2]==206 and p.Color[3]==118,"Anthem lane lost its gold fill")
   end
  end
  if p.Name=="LaneEdge" and marker and marker.Parent==boss.warning then
   edgeCount+=1
   local offset=p.CFrame.LocalOffset
   check(marker.Name=="Hazard" and not p.CanCollide and not p.CanTouch and not p.CanQuery and not p.CastShadow
    and p.Material==Enum.Material.SmoothPlastic,"Lane edge interferes with gameplay or casts a shadow")
   check(math.abs(offset.X)+p.Size.X/2<=marker.Size.X/2+1e-6
    and math.abs(offset.Z)+p.Size.Z/2<=marker.Size.Z/2+1e-6,"Lane edge extends outside committed damage geometry")
   check(offset.Y-p.Size.Y/2>marker.Size.Y/2,"Lane edge submerged in warning fill")
   check(p.Color[1]==color[1] and p.Color[2]==color[2] and p.Color[3]==color[3],"Wrong contrast palette for "..(style or id))
  end
 end
 check(edgeCount==4*lanes and markerCount==lanes and boss.warning:GetAttribute("BossMarkerCount")==lanes,
  "Lane borders missing or altered hazard roster for "..id)
end
do
 local boss=byId.conductor
 Rules.Reset(boss,boss.spec,4300);boss.turn=0;boss.nextAttack=0;service.nextStep=0
 local tester=player(127,boss)
 service:Hit(boss,tester,1,4300);service:Step(4300)
 local markers,rims=0,0
 for _,node in ipairs(created) do
  if node.Parent==boss.warning then
   markers+=1
   check(node.Name=="Hazard" and node.Shape==Enum.PartType.Cylinder and node.Size.Y==9
    and not node.CanCollide and not node.CanTouch and not node.CanQuery,"Bell warning footprint or physics changed")
  end
  local marker=node.Parent
  if node.Name=="BellRim" and marker and marker.Parent==boss.warning then
   rims+=1
   check(node.ClassName=="CylinderHandleAdornment" and node.Adornee==marker
    and not node.AlwaysOnTop,"Bell rim must stay depth-tested on its own marker")
   check(node.Radius==marker.Size.Y/2 and node.InnerRadius<node.Radius and node.InnerRadius>node.Radius-.5,
    "Bell rim must stay thin and inside the damage circle")
   check(node.Angle==360 and node.CFrame.Position.X-node.Height/2>marker.Size.X/2,
    "Bell rim must cover the whole top face")
  end
 end
 check(markers==6 and rims==6 and boss.warning:GetAttribute("BossMarkerCount")==6,
  "Bell Cascade lost its six nested rims or original marker count")
end
local captain=byId.leviathan.spec
check(captain.name=="Seagull Siren Captain" and captain.level==70,"captain public name and exact level")
check(captain.coins==95 and captain.xp==1200,"captain reward pool")
check(byId.conductor.spec.coins==110 and byId.conductor.spec.xp==1600,"conductor reward pool")
check(captain.x==420 and captain.y==0 and captain.z==420 and captain.radius==38,"captain existing pier arena")
for _,angle in ipairs({0,math.pi/4,math.pi/2,math.pi}) do
 local dx,dz=math.sin(angle),math.cos(angle)
 local cutlass=Patterns.Build("leviathan",2,dx*10,dz*10,captain.radius,captain.moveLeash)
 local sirens=Patterns.Build("leviathan",1,dx*10,dz*10,captain.radius,captain.moveLeash)
 check(#cutlass.shapes==1 and #sirens.shapes==2,"captain distinct bounded pattern counts")
 check(Patterns.Hits(cutlass,dx*8,dz*8),"cutlass forward broadside danger")
 check(not Patterns.Hits(cutlass,0,0),"cutlass retreat safe")
 check(not Patterns.Hits(cutlass,-dx*8,-dz*8),"cutlass behind safe")
 check(Patterns.Hits(sirens,dx*10,dz*10),"stationary target is in a committed shoulder lane")
 local sx,sz=sirens.aimX,sirens.aimZ
 check(not Patterns.Hits(sirens,sx*10,sz*10),"dual siren middle gap safe")
 check(Patterns.Hits(sirens,sz*6,-sx*6),"dual siren shoulder lane danger")
 check(Patterns.Hits(sirens,sx*30+sz*6,sz*30-sx*6),"dual siren longer reach")
 check(not Patterns.Hits(sirens,sx*34+sz*6,sz*34-sx*6),"dual siren outer escape safe")
end
nameplates()
for i,boss in ipairs(service.bosses) do
 local now=50000+i*(Catalog.Respawn+5)
 local finisher=player(601,boss)
 check(service:Hit(boss,finisher,13,now)==13 and boss.model:GetAttribute("BossHealth")==boss.spec.health-13,"hit replicated")
 local hitDirection=boss.model:GetAttribute("BossHitDirection")
 check(boss.model:GetAttribute("BossHitAt")==workspace:GetServerTimeNow() and (not hitDirection or math.abs(hitDirection.Magnitude-1)<.001),"authoritative reaction direction")
 check(service:Hit(boss,finisher,boss.spec.health+77,now+.1)==boss.spec.health-13,"lethal hit clamps overkill")
 check(boss.model:GetAttribute("BossHealth")==0 and boss.model:GetAttribute("BossMaxHealth")==boss.spec.health,"defeat replicated")
 service:Step(now+1+Catalog.Respawn)
 check(boss.model:GetAttribute("BossHealth")==boss.spec.health,"respawn refill replicated")
end
check(labelWrites==beforeIdle,"strike/defeat rewrote the identity label")
-- The Golem must challenge a player in a diagonal gap without chasing their sidestep.
for i,case in ipairs({{13,15,4,0},{-15,13,0,4},{-13,-15,-4,0},{15,-13,0,-4}}) do
 local x,z,mx,mz=table.unpack(case)
 for _,sidestep in ipairs({false,true}) do
  local fight=Service.new({},service.callbacks)
  local boss
  for _,candidate in ipairs(fight.bosses) do if candidate.spec.id=="golem" then boss=candidate;break end end
  boss.motion.x,boss.motion.z=mx,mz
  local now=3900
  local challenger=player(700+i,boss)
  local context=contexts[challenger.UserId]
  context.position=boss.center+Vector3.new(x,3,z)
  check(fight:Hit(boss,challenger,40,now)==40,"Golem rejected eligible diagonal challenger")
  fight:Step(now)
  local strike=boss.strike
  check(strike.style=="FaultLine" and #strike.shapes==2,"Golem lost its two Fault-line bars")
  check(Patterns.Hits(strike,x,z),"Golem Fault-line missed the stationary diagonal challenger")
  for _,shape in ipairs(strike.shapes) do
   check(shape.width==6 and math.abs(math.sin(2*shape.angle))<1e-6,"Golem lost its map-aligned lanes")
  end
  checkTopWarning(boss)
  local markerCount=0
  for _,marker in ipairs(created) do
   if marker.Parent==boss.warning then
    markerCount+=1
    local shape=strike.shapes[markerCount]
    check(marker.Name=="Hazard" and marker.Size.X==shape.width and marker.Size.Y==.12 and marker.Size.Z==shape.length
     and marker.Position.X==boss.center.X+shape.x and marker.Position.Z==boss.center.Z+shape.z
     and not marker.CanCollide and not marker.CanTouch and not marker.CanQuery,"Fault-line marker no longer represents its hazard")
   end
  end
  check(markerCount==2 and boss.warning:GetAttribute("BossMarkerCount")==2,"Fault-line changed marker roster")
  if sidestep then
   local stepX,stepZ=0,0
   if math.abs(x-mx)<=math.abs(z-mz) then stepX=4 else stepZ=4 end
   context.position+=Vector3.new(stepX,0,stepZ)
   fight:Step(now+.25)
   check(boss.strike==strike and not Patterns.Hits(strike,x+stepX,z+stepZ),"Golem tracked the sidestep or closed its gap")
  end
  local before=#damage
  fight:Step(now+boss.spec.windup)
  check(#damage==before+(sidestep and 0 or 1),"Golem damage disagreed with the committed hazard")
  if not sidestep then
   check(damage[#damage].amount==26 and damage[#damage].p==challenger,"Golem diagonal hit changed damage or target")
  end
 end
end
-- The warning's visible variant should advance on every committed ranged
-- attack, including melee fallback. Actual melee must not consume a variant.
for _,id in ipairs({"metronome","conductor"}) do
 local isolated=Service.new({},service.callbacks)
 local boss
 for _,candidate in ipairs(isolated.bosses) do if candidate.spec.id==id then boss=candidate;break end end
 local challenger=player(610,boss)
 for turn,variant in ipairs({0,1,2,-1,1}) do
  local now=960+(turn-1)*boss.spec.interval
  local ctx=contexts[610]
  local close=variant==-1
  if close then boss.motion=Motion.New() end
  ctx.position=boss.center+Vector3.new(0,3,close and 7 or 22)
  isolated:Hit(boss,challenger,1,now);isolated:Step(now)
  local strike=boss.strike
  check(strike and strike.serial==turn and boss.turn==turn,"Fallback changed the encounter cadence or serial: "..id)
  if close then
   check(strike.kind=="Melee","A reachable melee turn was skipped: "..id)
  elseif variant==2 then
   local style=id=="metronome" and "Syncopation" or "EclipseChord"
   check(strike.kind=="Ranged" and strike.style==style,"Ranged fallback repeated a warning variant: "..id.." turn "..turn)
  else
   local shape=strike.shapes[1]
   local offset=id=="metronome" and shape.angle-math.atan2(strike.aimX,strike.aimZ)
    or math.atan2(shape.x-strike.x,shape.z-strike.z)-math.pi/3
   local expected=variant*(id=="metronome" and math.pi/2 or math.pi/6)
   check(strike.kind=="Ranged" and math.abs(offset-expected)<.001,"Ranged fallback repeated a warning variant: "..id.." turn "..turn)
   if id=="metronome" then
    local position=ctx.position-boss.center
    check(Patterns.Hits(strike,position.X,position.Z),"Metronome sweep missed its stationary target on turn "..turn)
    local exit=Vector3.new(math.cos(shape.angle),0,-math.sin(shape.angle))*(shape.width/2+.2)
    ctx.position+=exit
    check(not Patterns.Hits(strike,position.X+exit.X,position.Z+exit.Z),"Metronome sweep lost its sidestep")
    if turn~=5 then ctx.position-=exit end
   end
  end
  local previousHits=#damage
  isolated:Step(now+boss.spec.windup+.11)
  if id=="metronome" and variant~=-1 then
   check(#damage==previousHits+(turn==5 and 0 or 1),"Metronome swing did not match its committed footprint")
  end
 end
end
-- Hits run more frequently than the ten-Hz AI pass. A new hit just beyond
-- the idle cutoff must not inherit a depleted bar or a prior warning.
for index,boss in ipairs(service.bosses) do
 local t=9000+index*100
 local hp=boss.spec.health
 Rules.Reset(boss,boss.spec,t);boss.readyAt=0;boss.recoverUntil=nil
 service.nextStep=0
 local prior=player(5000+index,boss)
 local newcomer=player(5100+index,boss)
 local rewarded=#rewards
 check(service:Hit(boss,prior,hp-1,t)==hp-1,"Could not stage idle boundary")
 service:Step(t+Catalog.ResetAfter)
 local warning=boss.warning
 check(boss.health==1 and warning and boss.strike,"Exact idle boundary expired early")
 local nextHit=t+Catalog.ResetAfter+.05
 service:Step(nextHit)
 check(service:Hit(boss,newcomer,2,nextHit)==2 and boss.health==hp-2,"Stale health survived the idle cutoff")
 check(boss.model:GetAttribute("BossHealth")==hp-2 and not boss.warning and warning.destroyed
  and not boss.strike and boss.phase~="Windup" and #boss.targets==0,"Old attack survived idle re-entry")
 check(not boss.credit[prior.UserId] and boss.credit[newcomer.UserId].damage==2 and #rewards==rewarded,
  "Old damage leaked through the idle cutoff")
 service:Step(nextHit+.2)
 check(not boss.strike and #boss.targets==1 and boss.targets[1].player==newcomer,"Fresh participant inherited a strike")
end
-- Third ranged turn. Commit one telegraph per shape and charge only once,
-- even when a stationary player is inside overlapping hazards.
do
 local variants={
  metronome={"Syncopation",2,"Step between beats"},aurelia={"GoldenFan",3,"Move between rays"},
  golem={"QuarryBreak",3,"Leave the slabs"},typhon={"DrumRoll",4,"Sidestep the drums"},
  ignis={"CinderTrail",5,"Leave the embers"},leviathan={"Riptide",2,"Clear the X"},
  conductor={"EclipseChord",3,"Slip between spokes"},
 }
 local n=0
 for _,spec in Catalog.Entries do
  local style,count,hint=table.unpack(variants[spec.id])
  local room=spec.radius-spec.moveLeash-.5
  check(Patterns.Build(spec.id,5,4,8,18,4).style~=style,"Unsuitable custom preview used oversized variant")
  for _,radius in {22,spec.radius} do
   local room=radius-spec.moveLeash-.5
   for _,distance in {0,3,10,room*.7,room-2,radius+spec.moveLeash} do
    for heading=1,12 do
     local a=heading*math.pi/6
     local x,z=math.sin(a)*distance,math.cos(a)*distance
     local attack=Patterns.Build(spec.id,5,x,z,radius,spec.moveLeash)
     check(attack.style==style and #attack.shapes==count,"Missing third ranged pattern: "..spec.id)
     check(attack.kind=="Ranged" and not attack.push,"Variant altered damage or push class")
     check(Patterns.Build(spec.id,11,x,z,radius,spec.moveLeash).style==style,"Variant did not recur")
     if distance<=room-2 then
      check(Patterns.Hits(attack,x,z),"Variant missed stationary player: "..style)
      -- At most eight studs (0.5s of unboosted walking). Require a full
      -- stud past the danger edge, with no need to exit the combat ring.
      local safe=false
      for index=0,32*8-1 do
       local t=index%32*math.pi/16
       local steps=math.floor(index/32)+1
       local tx,tz=x+math.sin(t)*steps,z+math.cos(t)*steps
       if tx^2+tz^2>room^2 then continue end
       local clear=true
       for _,shape in attack.shapes do
        local larger=table.clone(shape)
        if larger.kind=="disk" then larger.radius+=1 else larger.length+=2;larger.width+=2 end
        if Patterns.Contains(larger,tx,tz) then clear=false;break end
       end
       if clear then safe=true;break end
      end
      check(safe,"No walking escape for "..style.." at "..distance)
     end
     for _,shape in attack.shapes do
      if shape.kind=="disk" then
       check(shape.radius>0 and math.sqrt(shape.x^2+shape.z^2)+shape.radius<=room+.001,"Disk escaped: "..style)
      else
       check(shape.length>0 and shape.width>0,"Empty bar")
       for _,sx in {-1,1} do for _,sz in {-1,1} do
        local dx,dz=sx*shape.width*.5,sz*shape.length*.5
        local tx=shape.x+math.cos(shape.angle)*dx+math.sin(shape.angle)*dz
        local tz=shape.z-math.sin(shape.angle)*dx+math.cos(shape.angle)*dz
        check(tx*tx+tz*tz<=room*room+.001,"Corner escaped: "..style)
       end end
      end
     end
    end
   end
  end
  local battle=Service.new({},service.callbacks)
  local boss
  for _,candidate in battle.bosses do if candidate.spec.id==spec.id then boss=candidate end end
  local attacker=player(930,boss)
  for turn=1,3 do
   local now=100+spec.interval*(turn-1)
   contexts[930].position=boss.center+Vector3.new(0,3,math.min(18,room-3))
   battle:Hit(boss,attacker,1,now);battle:Step(now)
   local strike=boss.strike
   check(strike and strike.kind=="Ranged" and (strike.style==style)==(turn==3),"Wrong attack sequence: "..spec.id)
   if turn==3 then
    checkTopWarning(boss)
    check(boss.warning:GetAttribute("BossAttackHint")==hint and boss.warning:GetAttribute("BossMarkerCount")==count,"Variant lost escape cue")
    check(boss.model:GetAttribute("BossAttackStyle")==style and strike.at==now+spec.windup,"Variant desynced from tell")
   end
   local previous=#damage
   battle:Step(now+spec.windup+.05)
   if turn==3 then
    check(#damage==previous+1 and damage[#damage].amount==spec.damage and not boss.warning,"Variant impact must hit once and clean up")
   end
  end
  n+=1
 end
 check(n==7,"Missing boss variant")
end
print("Boss service: "..checks.." assertions passed (mocked)")
'''
def run_service(source, expected=None, pattern_source=patterns):
    code=setup+'\nlocal Layout=(function()\n'+layout+'\nend)()\nlocal script={Parent={CompactLayout="CompactLayout"}}\nlocal function require(name) assert(name=="CompactLayout");return Layout end\nlocal Catalog=(function()\n'+cat+'\nend)()\nlocal Rules=(function()\n'+rules+'\nend)()\nlocal Motion=(function()\n'+motion+'\nend)()\nlocal Patterns=(function()\n'+pattern_source+'\nend)()\nlocal Service=(function()\nlocal Service={}\nlocal os={clock=function()return testClock end}'+source+'\nend)()\n'+tests
    with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=root/'tests',delete=False) as f:
        f.write(code);name=f.name
    try:
        result=subprocess.run(['luau',name],capture_output=True,text=True,cwd=root)
    finally:
        Path(name).unlink()
    if expected:
        assert result.returncode and expected in result.stderr, result.stdout+result.stderr
        print('PASS negative control: '+expected)
    else:
        print(result.stdout+result.stderr,end='')
        assert result.returncode==0

run_service(service)
if '--negative-controls' in sys.argv:
    run_service(service.replace('math.min(1,entry.damage/b.spec.health)', '.5'),
                'XP must follow damage even when the smaller contributor finishes')
    run_service(service.replace('if committed and b.strike.characters[id]~=p.Character then committed[id]=nil end',''),
                'Replacement avatar took an unwarned party hit')
    run_service(service.replace('\n  resetIdle(b,now)\n  local actual=', '\n  local actual='),
                'Stale health survived the idle cutoff')
    run_service(service.replace('now-b.lastHit<=Catalog.ResetAfter','now-b.lastHit<Catalog.ResetAfter'),
                'Exact idle boundary expired early')
    run_service(service.replace('not Rules.ValidLevel(c.level)', 'c.level<b.spec.level'),
                'Starter hit blocked for aurelia')
    run_service(service.replace('damage,now,c.level)', 'damage,now,b.spec.level)'),
                'Under-level hit earned reward credit')
    run_service(service, 'Metronome sweep missed its stationary target on turn 2',
                patterns.replace('lane(offset,5,a+(across and math.pi/2 or 0))','lane(0,5,a+(across and math.pi/2 or 0))'))
    run_service(service, 'Variant missed stationary player: Riptide',
                patterns.replace('lane(-depth*math.sin(angle),4,a+angle)','lane(depth*math.sin(angle),4,a+angle)'))
    run_service(service.replace('QuarryBreak="Leave the slabs"', 'QuarryBreak="Wrong hint"'), 'Variant lost escape cue')
    golem_lane='lane(math.clamp(x,-maxOffset,maxOffset),6,0)'
    assert patterns.count(golem_lane)==1
    run_service(service, 'Golem Fault-line missed the stationary diagonal challenger',
                patterns.replace(golem_lane,'lane(0,6,0)'))
    golem_cross='lane(math.clamp(-z,-maxOffset,maxOffset),6,math.pi/2)'
    assert patterns.count(golem_cross)==1
    run_service(service, 'Golem Fault-line missed the stationary diagonal challenger',
                patterns.replace(golem_cross,'lane(math.clamp(z,-maxOffset,maxOffset),6,math.pi/2)'))
    run_service(service.replace('workspace:GetServerTimeNow()+(b.readyAt-os.clock())','workspace:GetServerTimeNow()+Catalog.Respawn'),
                'respawn deadline must use server epoch and remaining duration')
    run_service(service.replace('b.model:SetAttribute("BossRespawnAt",nil)',''),
                'respawn did not clear the completed deadline')
    run_service(service.replace('label.TextWrapped=true','label.TextWrapped=false',1),'long boss name spills past its nameplate')
    for old,new,expected in (
        ('self.callbacks.rewardCoolingDown(player,b.spec,remaining)', '',
         'repeat defeat explains the remaining reward cooldown'),
        ('self.callbacks.rewardCoolingDown(player,b.spec,remaining)',
         'self.callbacks.rewardCoolingDown(player,b.spec,remaining);cooldown.expiresAt=now+Catalog.RewardCooldown',
         'expired reward deadline retained'),
        ('if committed and not hasParticipant then', 'if #targets==0 and b.strike then',
         'Late entrant kept an orphaned boss warning'),
        ('m.yaw=math.atan2(-strike.aimX,-strike.aimZ)\n    pose(b)',
         'if x*x+z*z>.01 then m.yaw=math.atan2(-strike.aimX,-strike.aimZ);pose(b) end',
         'Point-blank facing disagrees with the tell: aurelia'),
        ('if strike.kind=="Ranged" then b.rangedAttacks=(b.rangedAttacks or 0)+1 end',
         'if strike.kind=="Ranged" and b.turn%2~=0 then b.rangedAttacks=(b.rangedAttacks or 0)+1 end',
         'Ranged fallback repeated a warning variant: metronome turn 3'),
        ('if strike.kind=="Ranged" then b.rangedAttacks=(b.rangedAttacks or 0)+1 end',
         'b.rangedAttacks=(b.rangedAttacks or 0)+1',
         'Ranged fallback repeated a warning variant: metronome turn 5'),
        ('or (c.inPvp and not b.spec.stadium)', '', 'Stadium-only admission for'),
        (' FaultLine=Color3.fromRGB(44,25,52),','',
         'Lane borders missing or altered hazard roster for golem'),
        (' TridentThrust=aureliaLaneEdge,','',
         'Lane borders missing or altered hazard roster for aurelia'),
        (' TridentThrust=aureliaLaneEdge,',' TridentThrust=Color3.fromRGB(245,206,118),',
         'Wrong contrast palette for TridentThrust'),
        (' AnthemLanes=aureliaLaneEdge,',' AnthemLanes=Color3.fromRGB(255,230,157),',
         'Wrong contrast palette for AnthemLanes'),
        ('if strike.style=="BellCascade" then markWarningRim(marker,"BellRim",.28) end','',
         'Bell Cascade lost its six nested rims or original marker count'),
        ('if strike.style=="TremorSlam" then markWarningRim(marker,"TremorRim",.4) end','',
         'Tremor Slam needs one nested rim and one hazard marker'),
        ('if strike.style=="WooferSlam" then markWarningRim(marker,"WooferRim",.4) end','',
         'Woofer Slam needs one nested rim and one hazard marker'),
        ('if strike.style=="Backdraft" then markWarningRim(marker,"BackdraftRim",.4) end','',
         'Backdraft needs one nested rim and one hazard marker'),
        ('rim.AlwaysOnTop=false','rim.AlwaysOnTop=true',
         'rim must stay depth-tested on its own marker'),
        ('BatonSweep="Step back or aside",','',
         'Melee warning omitted its escape instruction: BatonSweep'),
        (' PendulumSweep=Color3.fromRGB(28,48,62),','',
         'Lane borders missing or altered hazard roster for metronome'),
        ('marker.Transparency=1;marker.CastShadow=false',
         'marker.Transparency=strike.style=="TremorSlam" and .45 or 1;marker.CastShadow=false',
         'TremorSlam disk can wash the view from below'),
        ('marker.Transparency=1;marker.CastShadow=false',
         'marker.Transparency=strike.style=="TremorCross" and .45 or 1;marker.CastShadow=false',
         'TremorCross bar can wash the view from below'),
        ('disk and Enum.NormalId.Right or Enum.NormalId.Top','Enum.NormalId.Top',
         'WooferSlam disk fill is not confined to the depth-tested top'),
        ('disk and Enum.NormalId.Right or Enum.NormalId.Top','disk and Enum.NormalId.Right or Enum.NormalId.Bottom',
         'PendulumSweep bar fill is not confined to the depth-tested top'),
        ('AnthemLanes=true,TridentThrust=true,','TridentThrust=true,',
         'AnthemLanes bar wrong inset outline count'),
        ('BatonSweep=true}','BatonSweep=true,ResonanceKick=true}',
         'ResonanceKick bar wrong inset outline count'),
        ('Enum.BorderStrokePosition.Inner','Enum.BorderStrokePosition.Outer',
         'outline must stay inside its hazard footprint'),
        ('surface.PixelsPerStud=12','surface.PixelsPerStud=24',
         'outline thickness must track world size'),
        ('corner.CornerRadius=UDim.new(.5,0)','corner.CornerRadius=UDim.new(0,0)',
         'WooferSlam disk fill must be a true circle'),
        ('marker.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2)',
         'marker.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,-math.pi/2)',
         'WooferSlam disk requires its original footprint with local right pointing up'),
        ('surface.Brightness=2.5','surface.Brightness=1',
         'ResonanceKick bar changed warning contrast'),
        ('surface.AlwaysOnTop=false','surface.AlwaysOnTop=true',
         'PendulumSweep bar fill is not confined to the depth-tested top'),
        ('seam.Rotation=90','seam.Rotation=0','Fault Line seam must follow each lane'),
        ('seam.Parent=fill','seam.Parent=nil','Fault Line gradient count changed'),
        ('255,228,145','44,25,52','Fault Line lost its inner rim'),
        ('FaultLine="Clear both lines",','FaultLine="Step into a gap",',
         'Wrong escape instruction for the committed pattern'),
        ('TremorCross="Clear both lines",','TremorCross="Step into a gap",',
         'Wrong escape instruction for the committed pattern'),
        ('if committed and committed[id]==c.identity then hasParticipant=true end\n     end',
         'if committed and committed[id]==c.identity then hasParticipant=true end\n     else b.credit[id]=nil end',
         'escape loses attack targeting but keeps earned contribution'),
        ('local identity=player and self.callbacks.rewardIdentity(player)',
         'local ctx=player and self:Valid(b,player,now);local identity=ctx and ctx.identity',
         'incorrect contributor payout: outside'),
        ('self.callbacks.rewardIdentity(p)~=entry.identity or ', '',
         'session identity prevents stale hit'),
        ('or now-entry.at>Catalog.CreditExpiry', '',
         'incorrect contributor retention: expired'),
    ):
        assert service.count(old)==1,old
        run_service(service.replace(old,new),expected)

# Execute actual bootstrap adapter callbacks with service construction intercepted.
server=(root/'src/ServerScriptService/Bootstrap.server.luau').read_text()
block=server[server.index('-- Bosses are separate'):server.index('local function stepTraining(')]
pre=r'''
local checks=0;local function check(v,m)assert(v,m);checks+=1 end
local callbacks
local V=Vector3.new
Vector3.zero=V(0,0,0)
RaycastParams={new=function()return {}end};Enum.Material.Air=2;Enum.RaycastFilterType={Exclude=1}
local script={Parent={BossRooms="BossRooms",BossKnockback="BossKnockback"}}
local sessions={};local fixture=false
local function parts(p)return {},p.root,p.h end
local partyRemote={}
local function remote(name)check(name=="Party","Wrong boss room remote");return partyRemote end
local shoves,query,cover=0,nil,false
local require=function(name)
 if name=="BossKnockback" then return {Target=function(_,_,_,_,params,_,inWorld)
  assert(params.RespectCanCollide and #params.FilterDescendantsInstances==1)
  assert(inWorld(V(3,3,3)) and not inWorld(V(50,3,0)),"world guard")
  shoves+=1;return query
 end} end
 assert(name=="BossRooms","Bosses bypassed private rooms")
 return {new=function(channel,active,resolve,cb)
  check(channel==partyRemote and active==sessions and resolve==parts,"Boss room dependencies changed")
  callbacks=cb
  return {roster={}}
 end}
end
local function audible(c,origin,target,model)assert(c and origin and target and model);return not cover end
local Config={CompactCity=true,HealQuietSeconds=12,MapMin=V(-30,-10,-30),MapMax=V(30,30,30),InArena=function(p)return p.arena end}
local Players={GetPlayerByUserId=function(_,id)return id end}
local function canDamageBots(s)return s~=nil and not s.flight and s.testBaseline==nil end
local function privatePve(p,s)return s and not s.flight and not s.grouped and s.testBaseline and (fixture or p.tools) end
local rewards={coins=0,xp=0};local paid={}
local function coins(p,n)rewards.coins+=n;paid.coins=p;return n end
local function xp(p,n)rewards.xp+=n;paid.xp=p;return n end
local notices={};local function state(p,message,_,urgent,key)if message then table.insert(notices,{player=p,message=message,urgent=urgent,key=key}) end end
local ejected=0;local knockoutSource
local function eject(_,_,name)ejected+=1;knockoutSource=name end
local cues={};local effect={FireClient=function(_,player,kind,humanoid)cues[#cues+1]={player,kind,humanoid,humanoid.Health}end}
local numbers={}
local function publishDamageNumber(attacker,recipient,model,amount,position)
 check(not attacker and model and recipient and position==recipient.root.Position,"Wrong boss incoming damage scope or position")
 table.insert(numbers,{recipient,amount})
end
local bosses
'''
post=r'''
local p={root={Position=V(0,3,0),CFrame=CFrame.new(V(0,3,0))},h={Health=100}}
local boss={root={Position=V(0,14,0)},model={},spec={name="Aurelia, Dame of the Deadly Anthem"}}
local ranged,melee={}, {push=4}
sessions[p]={data={level=95},rewardIdentity={},micReady=false,protectedUntil=0,dodgingUntil=0}
local identity=sessions[p].rewardIdentity
check(callbacks.context(p,1)~=nil,"mic toggling must not undo participation")
check(callbacks.rewardIdentity(p)==identity,"live session cannot receive its own reward")
sessions[p].flight=true;check(callbacks.rewardIdentity(p)==nil,"flight mode can collect")
sessions[p].flight=nil
sessions[p].testBaseline={};check(callbacks.context(p,1)==nil,"live test-mode isolation")
check(callbacks.rewardIdentity(p)==nil,"test profile can collect live contribution")
p.tools=true
check(callbacks.context(p,1).practice==true and callbacks.rewardIdentity(p)==identity,"Authorized solo tester lost boss participation")
p.tools=nil
fixture=true;check(callbacks.context(p,1)~=nil,"guarded local fixture usable")
fixture=false;sessions[p].testBaseline=nil;sessions[p].protectedUntil=10
check(callbacks.context(p,1)==nil,"protected state admission")
check(callbacks.rewardIdentity(p)==identity,"protection erased the reward owner")
local root=p.root;p.root=nil
check(callbacks.context(p,1)==nil and callbacks.rewardIdentity(p)==identity,"missing character erased the reward owner")
p.root=root;sessions[p].knockedUntil=10
check(callbacks.rewardIdentity(p)==identity,"knockback erased the reward owner")
sessions[p].knockedUntil=nil
callbacks.damage(p,20,1,boss,melee);check(p.h.Health==100,"protected players unharmed")
check(#cues==0,"Spawn protection showed a boss result")
sessions[p].protectedUntil=0;sessions[p].dodgingUntil=10
local counters={}
sessions[p].records={Add=function(_,key)counters[key]=(counters[key] or 0)+1 end}
callbacks.damage(p,20,1,boss,melee);check(p.h.Health==100,"dodge avoids hazard")
check(#cues==1 and cues[1][1]==p and cues[1][2]=="BossDodged" and cues[1][3]==p.h
 and shoves==0 and not sessions[p].nextHeal,"Effective boss dodge missed its private cue or changed combat")
table.clear(cues)
cover=true;callbacks.damage(p,20,1,boss,melee)
check(#cues==0,"Taking cover during a roll showed a false boss dodge")
check(counters.dodges==1,"Cover counted as a successful evade")
sessions[p].dodgingUntil=0;cover=true
callbacks.damage(p,20,1,boss,melee);check(p.h.Health==100 and shoves==0,"cover blocks melee damage and shove")
check(#cues==0,"Blocked, protected or dodged attack showed a hit")
check(#numbers==0,"Blocked or dodged boss attack sent damage")
cover=false;callbacks.damage(p,20,1,boss,ranged)
check(p.h.Health==80 and sessions[p].nextHeal==13,"normal damage and healing delay")
check(shoves==0,"ranged hit never shoves")
check(#cues==1 and cues[1][1]==p and cues[1][2]=="BossHit" and cues[1][3]==p.h and cues[1][4]==80,
 "Landed boss hit missed its private current-humanoid cue")
p.h.FloorMaterial=Enum.Material.Air
callbacks.damage(p,20,1,boss,melee);check(p.h.Health==60 and shoves==0,"airborne player not shoved")
p.h.FloorMaterial=nil;query=V(4,3,0)
callbacks.damage(p,20,1,boss,melee)
check(p.h.Health==40 and shoves==1 and p.root.CFrame.Position==query and p.root.AssemblyLinearVelocity==Vector3.zero,"valid grounded melee shifts once")
callbacks.damage(p,90,1,boss,melee);check(ejected==1 and shoves==1 and #cues==3,"lethal damage only uses existing safe ejection")
check(#numbers==4 and numbers[1][1]==p and numbers[1][2]==20 and numbers[4][1]==p and numbers[4][2]==40,"Missing confirmed boss incoming hits or KO clamp")
check(knockoutSource==boss.spec.name,"Boss knockout omitted its authoritative source")
callbacks.reward(p,{name="Boss",coins=35,xp=100},.31)
check(rewards.coins==10 and rewards.xp==31,"fractional share rounded down")
check(#notices==1 and notices[1].key=="bossReceipt","paid defeat retains its receipt")
callbacks.rewardCoolingDown(p,{name="Boss"},1.25)
check(#notices==2 and notices[2].message=="Boss defeated · Reward cooldown 2s"
 and notices[2].key==nil and not notices[2].urgent,"cooldown notice states remaining time without reward priority")
check(rewards.coins==10 and rewards.xp==31,"cooldown notice cannot credit XP or coins")
sessions[p].testBaseline={}
callbacks.reward(p,{name="Boss",coins=35,xp=100},.31)
check(counters.bossWins==1,"Practice or ineligible boss recorded a win")
callbacks.rewardCoolingDown(p,{name="Boss"},1.25)
check(#notices==2,"test session must not show the ordinary reward cooldown")
sessions[p].testBaseline=nil
local helper={}
callbacks.resident(p,{player=helper,coins=2,xp=1})
check(rewards.coins==12 and rewards.xp==32 and paid.coins==helper and paid.xp==helper,"NPC share missed its recipient")
check(#notices==3 and notices[3].player==helper and notices[3].message=="Assist · +1 XP · +2 coins"
 and not notices[3].key,"NPC assist was not private to its recipient")
callbacks.resident(p,{player=p,coins=1,xp=2})
check(rewards.coins==13 and rewards.xp==34 and paid.coins==p and paid.xp==p and #notices==3,"Owner share duplicated an assist notice")
p.root.Position.arena=true;check(callbacks.context(p,1).inPvp==true,"Arena context did not reach encounter-specific admission")
check(callbacks.rewardIdentity(p)==identity,"arena entry erased a prior reward owner")
sessions[p]=nil;check(callbacks.rewardIdentity(p)==nil,"departed session can collect")
print("Boss bootstrap callbacks: "..checks.." assertions passed (mocked)")
'''
def run_adapter(adapter, expected=None):
    with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=root/'tests',delete=False) as f:
        f.write(setup+pre+adapter+post);name=f.name
    try:
        result=subprocess.run(['luau',name],capture_output=True,text=True,cwd=root)
    finally:
        Path(name).unlink()
    if expected:
        assert result.returncode and expected in result.stderr, result.stdout+result.stderr
        print('PASS control: '+expected)
    else:
        assert result.returncode==0,result.stdout+result.stderr
        print(result.stdout,end='')
run_adapter(block)
if '--negative-controls' in sys.argv:
    for original,mutated,reason in (
        ('remote("Party"),sessions,parts','remote("Party"),{},parts','Boss room dependencies changed'),
        ('local p=grant.player','local p=owner','NPC share missed its recipient'),
        ('if p~=owner then state','if true then state','Owner share duplicated an assist notice'),
    ):
        assert block.count(original)==1
        run_adapter(block.replace(original,mutated),reason)
    source_call='eject(p,h,boss.spec.name)'
    assert block.count(source_call)==1
    run_adapter(block.replace(source_call,'eject(p,h)'),'Boss knockout omitted its authoritative source')
    cue='   effect:FireClient(p,"BossHit",h)\n'
    assert block.count(cue)==1
    run_adapter(block.replace(cue,''),'Landed boss hit missed its private current-humanoid cue')
    dodge_cue='    effect:FireClient(p,"BossDodged",h)\n'
    assert block.count(dodge_cue)==1
    run_adapter(block.replace(dodge_cue,''),'Effective boss dodge missed its private cue or changed combat')
    cover_gate='   if not audible(c,boss.root.Position,r.Position,boss.model) then return end\n'
    dodge_gate='   if now<s.dodgingUntil then\n    if s.records then s.records:Add("dodges") end\n'+dodge_cue+'    return\n   end\n'
    assert block.count(cover_gate+dodge_gate)==1
    run_adapter(block.replace(cover_gate+dodge_gate,dodge_gate+cover_gate),'Taking cover during a roll showed a false boss dodge')
    early=block.replace(cue,'').replace('   if not audible(c,boss.root.Position',cue+'   if not audible(c,boss.root.Position')
    assert early!=block
    run_adapter(early,'Effective boss dodge missed its private cue or changed combat')
assert 'add("boss:"..boss.spec.id,{boss=boss,bossContact=sample})' in server
assert 'dealt+=bosses:Hit(target.boss,p,hit.damage,now)' in server
assert 'bosses:Hit(boss,p,sound.damage,now)' in server
assert 'if bosses then bosses:Step(now) end' in server
print('Boss sustained/legacy/heartbeat wiring source contracts passed')

dodge=(root/'src/ReplicatedStorage/Shared/DodgeMotion.luau').read_text()
shove=(root/'src/ServerScriptService/BossKnockback.luau').read_text()
motion_setup=r'''
local game={GetService=function(_,name)assert(name=="ReplicatedStorage");return {Shared={DodgeMotion="DodgeMotion"}}end}
local function require(name)assert(name=="DodgeMotion");return DodgeMotion end
'''
motion_tests=r'''
local checks=0
local function check(v,msg) assert(v,msg);checks+=1 end
local V=Vector3.new
local boss={center=V(0,0,0),spec={radius=38,engageHeight=12}}
local bossAttack={x=0,z=0,aimX=1,aimZ=0,push=6.5}
local opts={wall=math.huge,edge=math.huge,slope=0,base=0,groundNormal=1}
local sweep,scan=0,0
local world={}
local params={}
function world:Blockcast(frame,size,delta,passed)
 check(passed==params and size.X==2 and delta.Magnitude<=.83,"reuse bounded avatar sweep with the caller's collision exclusions")
 sweep+=1
 if frame.Position.X+delta.X+size.X/2>=opts.wall then return {Distance=0} end
end
function world:Raycast(origin,delta,passed)
 check(passed==params and delta.Y==-8,"reuse floor check with caller's collision exclusions")
 scan+=1
 if origin.X<opts.edge then return {Position=V(origin.X,opts.base+origin.X*opts.slope,origin.Z),Normal=V(0,opts.groundNormal,0)} end
end
local veto=math.huge
local function target(x,y)
 return Knockback.Target(world,CFrame.new(V(x,y,0)),boss,bossAttack,params,{MaxSlopeAngle=40},function(next)return next.X<veto end)
end
check(target(8,3).X==14.5 and sweep==13,"exact legal 6.5-stud displacement")
check(target(0,3).X==6.5,"center shove uses committed facing")
opts.wall=11;check(target(8,3).X==9.5,"sweep stops before wall with full avatar width")
opts.wall=math.huge;opts.edge=10;check(target(8,3).X==9.5,"never crosses missing support")
opts.edge=math.huge;opts.groundNormal=.2;check(target(8,3)==nil,"steep surface rejected")
opts.groundNormal=1;opts.slope=2;check(target(8,3)==nil,"vertical discontinuity rejected")
opts.slope=.5;check(target(8,11).X==10 and target(8,11).Y==12,"valid grades stop at vertical arena boundary")
opts.slope=0;check(target(35,3).X==36.5 and target(36.5,3)==nil,"arena edge retains avatar margin")
veto=9;check(target(8,3).X==8.5,"world and separate gameplay zones stop shove")
veto=8;check(target(8,3)==nil,"no forced change when no safe substep exists")
print("Boss knockback + real DodgeMotion: "..checks.." assertions passed (mocked ground/collision)")
'''
code=setup+'\nlocal DodgeMotion=(function()\n'+dodge+'\nend)()\n'+motion_setup+'\nlocal Knockback=(function()\n'+shove+'\nend)()\n'+motion_tests
with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=root/'tests',delete=False) as f:f.write(code);name=f.name
try:subprocess.run(['luau',name],check=True,cwd=root)
finally:Path(name).unlink()

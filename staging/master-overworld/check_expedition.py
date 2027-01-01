"""Run the staged survey and daily-claim callbacks with local Luau service doubles."""
import subprocess
import tempfile
from pathlib import Path
from shutil import copytree

from build import prepare_overworld

STAGE = Path(__file__).resolve().parent
SHARED = STAGE.parents[1] / "src/ReplicatedStorage/Shared"
AMOUNT = (SHARED / "DailySignalAmount.luau").read_text(encoding="utf-8")
AMOUNT_FIXTURE = "local dailyAmount=(function()\n" + AMOUNT + "\nend)()\n"
PRE = """
local mt={}
mt.__index=function(t,k) if k=="Magnitude" then return math.sqrt(t.X^2+t.Y^2+t.Z^2) end end
Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end}
mt.__add=function(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__sub=function(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
local cf={}
cf.__mul=function(a,b)return CFrame.new(a.Position+b.Position)end
CFrame={new=function(x,y,z)return setmetatable({Position=type(x)=="table" and x or Vector3.new(x or 0,y or 0,z or 0)},cf)end}
CFrame.Angles=function()return CFrame.new()end
Color3={fromRGB=function(...)return {...}end}
Enum={Material={SmoothPlastic="matte",Neon="neon"},Font={},SurfaceGuiSizingMode={},NormalId={Front="front",Back="back"},PartType={},ModelStreamingMode={Atomic="atomic"}}
Vector2=Vector3
UDim2={fromScale=function()return {}end}
local function signal()return {Connect=function(self,f)self.fire=f end}end
local bossGuides={}
local effect={FireClient=function(_,player,kind,_,id)
 assert(kind=="SurveyBossGuide","Unexpected survey client effect")
 table.insert(bossGuides,{player=player,id=id})
end}
local service={PlayerRemoving=signal(),Shared={SurveySites="SurveySites",BossCatalog="BossCatalog",DailySignalAmount="DailySignalAmount"},
 ScreamRemotes={Effect=effect}}
game={GetService=function()return service end}
local modules={DailySignalAmount=dailyAmount}
local function require(name)return assert(modules[name],name)end
local script={Parent={CompactLayout="CompactLayout",
 WaitForChild=function(_,name)return name end}}
workspace={Raycast=function(_,o)return {Position=Vector3.new(o.X,o.Y-8,o.Z)}end,
 GetServerTimeNow=function()return 86400*51+.1 end}
local prompts={}
local instances={}
Instance={new=function(kind)
 local p={ClassName=kind,Triggered=signal(),SetAttribute=function(self,k,v)self[k]=v end}
 table.insert(instances,p)
 if kind=="ProximityPrompt" then table.insert(prompts,p)end
 return setmetatable(p,{__index=function(self,k)if k=="Position" then return self.CFrame.Position end end})
end}
local function avatar()
 local root={Position=Vector3.new(0,0,0)}
 local hum={Health=100}
 local char={FindFirstChild=function()return root end,FindFirstChildOfClass=function()return hum end,
 PivotTo=function(self,c)self.last=c end}
 return {Character=char,SetAttribute=function(self,k,v)self[k]=v end,
  GetAttribute=function(self,k)return self[k]end},root,hum
end
"""
CHECK = """
local dailyCount=0
local notices={}
init({},function(_,day)assert(day==51,"Daily claim did not use the synchronized server day");dailyCount+=1 end,
 function(_,message)table.insert(notices,message)end)
local p,root,h=avatar()
local other,root2=avatar()
local header,console
for _,part in ipairs(instances) do
 if part.Name=="Station header" then header=part end
 if part.Name=="Enamel console" then console=part end
end
assert(math.abs(header.Position.Y-header.Size.Y/2-console.Position.Y-console.Size.Y/2)<.01,
 "Transit header must sit on its console")
local shards,dials={},{}
local keeperPrompt
for _,pr in ipairs(prompts)do
 if pr.ActionText=="Attune crystal" then table.insert(shards,pr)
 elseif pr.ActionText=="Travel" then table.insert(dials,pr)
 elseif pr.ObjectText=="Tidekeeper" then keeperPrompt=pr
 elseif pr.ActionText=="Receive daily signal" then
  assert(pr.Parent.DailySignal==true,"Daily receiver is missing its client status marker")
  pr.Triggered.fire(p); assert(dailyCount==0)
  root.Position=pr.Parent.Position; pr.Triggered.fire(p); assert(dailyCount==1)
 end
end
assert(keeperPrompt and keeperPrompt.ActionText=="Talk" and keeperPrompt.MaxActivationDistance==9
 and keeperPrompt.HoldDuration==.45,"Tidekeeper prompt changed")
local torso=keeperPrompt.Parent
local resident=torso.Parent
assert(resident.ClassName=="Model" and resident.ModelStreamingMode==Enum.ModelStreamingMode.Atomic,
 "Tidekeeper prompt and gear do not stream together")
assert(torso.Name=="Tidekeeper coat" and torso.Position.X==63.5 and torso.Position.Y==2 and torso.Position.Z==501,
 "Tidekeeper prompt moved")
local gear=0
for _,part in ipairs(instances) do
 if part.Parent==resident and part.ClassName=="Part" then
  gear+=1
  assert(part.Anchored and not part.CanTouch and part.CanCollide==(part==torso) and part.CanQuery==(part==torso))
  assert(part.Material~=Enum.Material.Neon)
 end
end
assert(gear==24,"Tidekeeper figure streamed separately from one or more pieces")
root.Position=Vector3.new(42,3.5,497);keeperPrompt.Triggered.fire(p);assert(#notices==0)
root.Position=Vector3.new(58,3.5,497);keeperPrompt.Triggered.fire(p)
assert(#notices==1 and string.find(notices[1],"My apprentice spars",1,true),"Tidekeeper approach prompt failed")
print("PASS Tidekeeper atomic wardrobe, sole solid torso and Talk approach")
assert(#shards==6 and #dials==6)
local nav=modules.NavigationCatalog
assert(nav.AvoidWater==true,"Every paired Overworld guide must avoid lethal water")
local sites=modules.SurveySites
local selected={}
for i,shard in ipairs(shards)do
 local dial=dials[i]
 local site=sites.Entries[i]
 local id=dial.Parent.GuidePlaceId
 assert(id==site.id and not selected[id],"Dial lost its unique crystal place ID")
 selected[id]=true
 local destination=assert(nav.Resolve("place",id,{}))
 if site.boss=="conductor" then
  local boss=assert(nav.Resolve("boss",site.boss,{}))
  local route=assert(destination.shrine,"Missing survey chain")
  assert(boss.shrine==route and route.start==modules.CompactLayout.ShrineStart and route.finish==modules.CompactLayout.ShrineEnd,
   "Conductor and survey guides disagree on the chain crossing")
  assert((route.center-Vector3.new(228,64,-440)).Magnitude<.01 and route.radius==68
   and (site.origin-Vector3.new(292,64,-440)).Magnitude<.01,"Astral guide missed the relocated shrine")
 else
  assert(not destination.shrine and (not site.boss or not nav.Resolve("boss",site.boss,{}).shrine),"Wrong district sent to chain")
 end
 assert(destination.label==site.name.." crystal","Map destination did not identify its survey crystal")
 assert((destination.position-shard.Parent.Position-sites.ApproachOffset).Magnitude<.001,
  "District guide missed its corresponding crystal approach")
 assert(destination.arrivalDistance and (destination.position-shard.Parent.Position).Magnitude
  +destination.arrivalDistance<shard.MaxActivationDistance,"Guide arrives beyond prompt range")
 if site.boss then
  local boss=assert(nav.Resolve("boss",site.boss,{}))
  assert(boss.minimumLevel and boss.label:find(site.name.." / ",1,true)==1
   and (boss.position-destination.position).Magnitude>39,"Crystal replaced the separate boss guide")
 end
 root.Position=dial.Parent.Position; dial.Triggered.fire(p); assert(not p.Character.last)
 shard.Triggered.fire(p); assert(not p["SurveyedRegion"..i])
 root.Position=shard.Parent.Position; h.Health=0; shard.Triggered.fire(p); assert(not p["SurveyedRegion"..i])
 local guidesBefore=#bossGuides
 h.Health=100; shard.Triggered.fire(p); assert(p["SurveyedRegion"..i])
 assert(#bossGuides==guidesBefore,"First attune activated a boss guide")
 if site.boss then
  local bossName=shard.Parent.SurveyBossName
  assert(type(bossName)=="string" and notices[#notices]:find(bossName,1,true)
   and notices[#notices]:find("Hold again",1,true),"Attune did not name its boss and opt-in")
  root.Position=Vector3.new(0,0,0);shard.Triggered.fire(p)
  assert(#bossGuides==guidesBefore,"Distant hold started a boss guide")
  root.Position=shard.Parent.Position;shard.Triggered.fire(p)
  local guide=bossGuides[#bossGuides]
  assert(#bossGuides==guidesBefore+1 and guide.player==p and guide.id==site.boss,
   "Second hold did not choose the correct boss for that player")
  p[shard.Parent.SurveyClearKey]=true;shard.Triggered.fire(p)
  assert(#bossGuides==guidesBefore+1,"Completed survey still directed the player to the boss")
 else
  shard.Triggered.fire(p)
  assert(#bossGuides==guidesBefore and not shard.Parent.SurveyBossName,"Tideglass gave a boss guide")
 end
 dial.Triggered.fire(p); assert(not p.Character.last)
 root2.Position=dial.Parent.Position; dial.Triggered.fire(other); assert(not other.Character.last)
 root.Position=dial.Parent.Position; dial.Triggered.fire(p); assert(p.Character.last)
 local crystal=shard.Parent
 local arrival=p.Character.last.Position
 -- Even the tilted crystal fits within its bounding sphere. Keep a 3-stud avatar width clear of it.
 local shardRadius=crystal.Size.Magnitude/2
 assert(arrival.Z-1.5>crystal.Position.Z+shardRadius,"Return arrival overlaps the survey shard")
 assert(arrival.X==crystal.Position.X and math.abs(arrival.Y-crystal.Position.Y-2)<.001
  and arrival.Z==crystal.Position.Z+5,"Return arrival drifted from the verified landing")
 p.Character.last=nil
end
local pier=assert(nav.Resolve("place","timber_spur",{}))
assert(pier.label=="Timber pier spur" and pier.position.X==58 and pier.position.Y==3 and pier.position.Z==477,
 "The Timber pier destination changed")
local expected={spawn=true,training=true,arena=true,gardens=true,market=true,coast=true,
 amphitheatre=true,pitch=true,volley=true,dash=true,timber_spur=true}
for id in pairs(selected) do expected[id]=true end
for _,place in ipairs(nav.Places) do
 assert(expected[place.id],"Duplicate or unrecognized place "..place.id)
 expected[place.id]=nil
 local info=place.survey
 if selected[place.id] then
  assert(info.site==sites.Entries[info.index] and info.site.id==place.id,"Wrong survey identity or attunement key")
 elseif place.id=="timber_spur" then
  assert(info.landmark and not info.index and not info.site,"Timber spur cannot unlock travel")
 else assert(not info,"Ordinary place counted as an attunement") end
end
assert(selected.tideglass_crystal and not next(expected),"A crystal or stock destination is missing")
print("PASS six map guide targets within prompt range, separate boss routes and relocated Timber pier")
print("PASS five named boss opt-ins, first-hold safety, range, cleared-state and no Tideglass boss")
service.PlayerRemoving.fire(p)
dials[6].Triggered.fire(p); assert(not p.Character.last)
print("PASS six survey routes, range, living character, locked/repeat access, player isolation, departure and daily proximity")
assert(dailyCount==1,"Local daily receiver is missing its claim prompt")

local function checkReceiverSign(text)
 local faces={}
 for _,label in ipairs(instances) do
  if label.ClassName=="TextLabel" and label.Parent.Parent.Name=="Daily signal nameplate" then
   assert(label.Text==text,"Receiver sign does not match the available interaction")
   faces[label.Parent.Face]=true
  end
 end
 assert(faces.front and faces.back,"Receiver sign must be readable on both sides")
end
checkReceiverSign("DAILY SIGNAL")

table.clear(prompts)
table.clear(instances)
table.clear(notices)
init({},nil,function(_,message)table.insert(notices,message)end)
checkReceiverSign("NEXUS RADIO")
local radio,chronos
for _,pr in ipairs(prompts) do
 assert(pr.ActionText~="Receive daily signal","Hosted receiver advertises an unavailable claim")
 if pr.ObjectText=="Nexus Radio" then radio=pr end
 if pr.Parent.GuidePlaceId=="district_metronome" then chronos=pr end
end
assert(radio and radio.ActionText=="Listen" and not radio.Parent.DailySignal,"Hosted receiver lacks a broadcast prompt")
assert(chronos and chronos.ObjectText=="Chronos District" and chronos.Parent.Position.X<radio.Parent.Position.X,
 "The named Chronos dial no longer has a guide west of the receiver")
root.Position=Vector3.new(0,0,0)
radio.Triggered.fire(p)
assert(#notices==0,"Hosted broadcast ignored proximity")
root.Position=radio.Parent.Position
radio.Triggered.fire(p)
assert(#notices==1 and string.find(notices[1],"Hold CHRONOS") and string.find(notices[1],"Meet at the crystal"),
 "Hosted broadcast does not explain how to find surveys")
print("PASS local daily signage and hosted Nexus Radio survey instructions")
"""
CLIENT_PRE = """
local function signal()
 local handlers={}
 return {
  Connect=function(_,callback)
   local connection={Disconnect=function(self)handlers[self]=nil end}
   handlers[connection]=callback
   return connection
  end,
  Fire=function(_,...)for _,callback in pairs(handlers)do callback(...)end end,
 }
end
local prompts={PromptShown=signal(),PromptHidden=signal()}
local now=86400*4-20
local workspace={GetServerTimeNow=function()return now end}
local changed=signal()
local otherChanged=signal()
local player={attrs={StagedDailySignalDay=2,DailySignalStreak=7},GetAttribute=function(self,name)return self.attrs[name]end,
 SetAttribute=function(self,name,value)
  assert(name:match("^SeenSurveyedRegion%d+$"),"Client tried to grant a survey")
  self.attrs[name]=value
 end,
 GetAttributeChangedSignal=function(_,key)
  return key=="StagedDailySignalDay" and changed or otherChanged
 end}
local game={GetService=function(_,service)
 if service=="ReplicatedStorage" then return {Shared={DailySignalAmount="DailySignalAmount"}} end
 return service=="Players" and {LocalPlayer=player} or prompts
end}
local function require(name)assert(name=="DailySignalAmount");return dailyAmount end
local scheduled={}
local task={delay=function(delay,callback)
 local handle={}
 scheduled[handle]={at=now+delay,callback=callback}
 return handle
end,cancel=function(handle) assert(scheduled[handle]);scheduled[handle]=nil end}
local function advance(seconds)
 now+=seconds
 for handle,event in pairs(scheduled)do
  if event.at<=now then scheduled[handle]=nil;event.callback() end
 end
end
local function prompt(attributes)
 return {Parent={GetAttribute=function(_,key)return attributes[key]end},
 ActionText="Receive daily signal",ObjectText="Daily rewards",Destroying=signal()}
end
"""
CLIENT_CHECK = """
local daily=prompt({DailySignal=true})
prompts.PromptShown:Fire(daily)
assert(daily.ActionText=="Receive daily signal" and daily.ObjectText=="T2 · Day 1 · +36 coins" and next(scheduled),"Available daily prompt lacks next tier or midnight refresh")
advance(21)
assert(daily.ActionText=="Receive daily signal" and daily.ObjectText=="T2 · Day 1 · +36 coins" and next(scheduled),"Missed day erased earned reward tier")
now=86400*4-20
player.attrs.StagedDailySignalDay=3
changed:Fire()
assert(daily.ActionText=="Collected today" and daily.ObjectText=="Resets at 00:00 UTC",
 "A normal claim leaves the daily prompt inviting a repeat")
assert(next(scheduled),"Daily prompt does not schedule UTC rollover")
advance(21)
assert(daily.ActionText=="Receive daily signal" and daily.ObjectText=="T2 · Day 1 · +36 coins" and next(scheduled),
 "Visible daily prompt stayed claimed through UTC rollover")
player.attrs.StagedDailySignalDay=4
player.attrs.DailySignalStreak=1
changed:Fire()
prompts.PromptHidden:Fire(daily)
assert(not next(scheduled),"Hidden daily prompt retained a scheduled wakeup")
local streamed=prompt({DailySignal=true})
prompts.PromptShown:Fire(streamed)
assert(streamed.ActionText=="Collected today","Daily status was lost on reapproach")
streamed.Destroying:Fire()
assert(not next(scheduled),"Destroyed daily prompt retained a scheduled wakeup")
player.attrs.StagedDailySignalDay=nil
changed:Fire()
assert(streamed.ActionText=="Collected today","Destroyed daily prompt subscribed to player changes")
local persistent=prompt({DailySignal=true,PersistentDailySignal=true})
player.attrs.StagedDailySignalDay=4
prompts.PromptShown:Fire(persistent)
assert(persistent.ActionText=="Collected today","QA prompt ignored the loaded claim")
prompts.PromptHidden:Fire(persistent)
advance(86400)
prompts.PromptShown:Fire(persistent)
assert(persistent.ActionText=="Receive daily signal" and persistent.ObjectText=="T1 · Day 2 · +60 XP",
 "QA prompt did not restore the correct reward text after midnight while away")
player.attrs.ScreamLevel=100;otherChanged:Fire()
assert(persistent.ObjectText=="T1 · Day 2 · +15 coins","Max level prompt did not exchange XP")
player.attrs.StagedDailySignalDay=99999
changed:Fire()
local _,wake=next(scheduled)
assert(persistent.ActionText=="Collected today" and wake and wake.at-now<86400,
 "QA prompt scheduled a multi-day refresh for a receipt ahead of the clock")
prompts.PromptHidden:Fire(persistent)
local dial=prompt({SurveyKey="SurveyedRegion1",SurveyDial=true,GuidePlaceId="district_metronome"})
prompts.PromptShown:Fire(dial)
assert(not player.attrs.SeenSurveyedRegion1,"Seeing the home dial counted as a discovery")
assert(dial.ActionText=="Guide to crystal","Existing survey status lost")
player.attrs.SurveyedRegion1=true
otherChanged:Fire()
assert(dial.ActionText=="Travel to crystal","Existing survey watch stopped updating")
local shard=prompt({SurveyKey="SurveyedRegion2",SurveyBossName="Decibel Golem",SurveyClearKey="ClearedSurvey2"})
shard.ObjectText="Titan Stadium"
prompts.PromptShown:Fire(shard)
assert(player.attrs.SeenSurveyedRegion2 and not player.attrs.SurveyedRegion2,"Seeing a shard must only mark discovery")
assert(shard.ActionText=="Attune crystal" and shard.ObjectText=="Titan Stadium","Unattuned crystal advertised a boss guide")
player.attrs.SurveyedRegion2=true;otherChanged:Fire()
assert(shard.ActionText=="Guide to boss" and shard.ObjectText=="Decibel Golem","Active crystal did not name its guide")
player.attrs.ClearedSurvey2=true;otherChanged:Fire()
assert(shard.ActionText=="Survey completed" and shard.ObjectText=="Decibel Golem","Cleared crystal still advertises a fight")
prompts.PromptHidden:Fire(shard)
player.attrs.ClearedSurvey2=nil;otherChanged:Fire()
assert(shard.ActionText=="Survey completed","Hidden crystal retained a status subscription")
local tideglass=prompt({SurveyKey="SurveyedRegion6"})
player.attrs.SurveyedRegion6=true
prompts.PromptShown:Fire(tideglass)
assert(tideglass.ActionText=="Return route unlocked","Tideglass advertised a boss guide")
print("PASS per-player daily claim, visible UTC rollover, reapproach and listener cleanup")
print("PASS crystal presentation of attune, named boss guide, completed survey and Tideglass")
"""
DAILY_SERVER = """
local p,other={attrs={}},{attrs={}}
local function setAttribute(self,key,value)self.attrs[key]=value end
p.SetAttribute,other.SetAttribute=setAttribute,setAttribute
local closing=false
local sessions={[p]={data={coins=0,xp=0,level=1}}}
local notices={}
local function state(_,message)table.insert(notices,message)end
local game={GetService=function()return {Shared={DailySignalAmount="DailySignalAmount"}}end}
local function require(name)assert(name=="DailySignalAmount");return dailyAmount end
local factory=(function()
__CALLBACK__
end)()
local function grantXP(player,value,fixed)assert(fixed);sessions[player].data.xp+=value;return value end
local claim=factory(sessions,function()return closing end,state,grantXP,false)
closing=true;claim(p,3);closing=false
claim(other,3)
assert(sessions[p].data.coins==0 and not next(p.attrs) and not next(other.attrs),"Daily reward bypassed live session")
claim(p,3)
assert(sessions[p].data.coins==30 and sessions[p].dailySignalDay==3 and p.attrs.StagedDailySignalDay==3 and p.attrs.DailySignalStreak==1,"Daily status did not follow paid session day")
claim(p,3)
assert(sessions[p].data.coins==30 and notices[#notices]=="Daily signal already collected today.","Duplicate daily claim paid")
claim(p,2)
assert(sessions[p].data.coins==30,"Backward clock paid again")
sessions[other]={data={coins=0,xp=0,level=1}};claim(other,3)
assert(sessions[other].data.coins==30 and other.attrs.StagedDailySignalDay==3 and sessions[p].data.coins==30,"Daily status crossed players")
claim(p,4)
assert(sessions[p].data.coins==30 and sessions[p].data.xp==60 and p.attrs.StagedDailySignalDay==4 and other.attrs.StagedDailySignalDay==3,"UTC rollover did not allow a new independent claim")
sessions[p].data.coins=1000000000
claim(p,5)
assert(sessions[p].dailySignalDay==4,"Full wallet consumed the local reward")
sessions[p].data.coins=999999997
claim(p,5)
assert(sessions[p].data.coins==1000000000 and p.attrs.StagedDailySignalDay==5 and notices[#notices]=="Tier 1 · Day 3 claimed · +3 coins · local session.","Partial local claim exceeded cap or misstated credit")
print("PASS authoritative daily callback: closed/missing session, first claim, duplicate, per-player isolation and next day")
"""
if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as temp:
        work = Path(temp)
        path = work / "survey.luau"
        copytree(STAGE.parents[1] / "src", work / "src")
        prepare_overworld(work, local_review=True)
        staged = work / "src/ReplicatedStorage/Shared"
        body = (work / "src/ServerScriptService/Expedition.luau").read_text(encoding="utf-8")
        def module(name, directory):
            return f'\nmodules.{name}=(function()\n' + (directory / f"{name}.luau").read_text(encoding="utf-8") + "\nend)()\n"
        setup = AMOUNT_FIXTURE + PRE + module("CompactLayout", staged) + module("BossCatalog", staged) + module("TrainingRules", staged)
        setup += "modules.Config={CompactCity=true,CityLayout=modules.CompactLayout}\n" + module("SurveySites", staged)
        location = module("NavigationCatalog", staged)
        def fixture(expedition, catalog=location):
            return setup + catalog + "\nlocal init=(function()\n" + expedition + "\nend)()\n" + CHECK
        path.write_text(fixture(body), encoding="utf-8")
        subprocess.run(["luau", str(path)], check=True)
        offset = "local arrival=pad.Position+surveys.ApproachOffset+Vector3.new(0,4,0)"
        assert body.count(offset) == 1
        centered = body.replace(offset, "local arrival=pad.Position+Vector3.new(0,4,0)")
        path.write_text(fixture(centered), encoding="utf-8")
        control = subprocess.run(["luau", str(path)], capture_output=True, text=True)
        assert control.returncode and "Return arrival overlaps the survey shard" in control.stderr, control.stderr
        print("PASS centered-return negative control")
        fallback = "position=site.origin+surveys.CrystalOffset+surveys.ApproachOffset,"
        assert location.count(fallback) == 1
        boss_approach = location.replace(fallback, """position=(function()
            for _,boss in ipairs(BossCatalog.Entries) do
                if boss.id == site.boss then return Vector3.new(boss.x,boss.y+3,boss.z) end
            end
            return site.origin+surveys.CrystalOffset+surveys.ApproachOffset
        end)(),""")
        path.write_text(fixture(body, boss_approach), encoding="utf-8")
        control = subprocess.run(["luau", str(path)], capture_output=True, text=True)
        assert control.returncode and "District guide missed its corresponding crystal approach" in control.stderr, control.stderr
        print("PASS boss-center destination negative control")
        boss_controls = (
            (body.replace("player:SetAttribute(key,true)", """player:SetAttribute(key,true)
            if boss then replicated.ScreamRemotes.Effect:FireClient(player,"SurveyBossGuide",nil,boss.id) end"""),
             "First attune activated a boss guide"),
            (body.replace("if boss and not player:GetAttribute(clearKey) then", "if boss then"),
             "Completed survey still directed the player to the boss"),
        )
        for mutation, expected in boss_controls:
            assert mutation != body
            path.write_text(fixture(mutation), encoding="utf-8")
            control = subprocess.run(["luau", str(path)], capture_output=True, text=True)
            assert control.returncode and expected in control.stderr, control.stderr
            print("PASS boss guide negative control:", expected)
        client = (STAGE / "Survey.client.luau").read_text(encoding="utf-8")
        path.write_text(AMOUNT_FIXTURE + CLIENT_PRE + client + CLIENT_CHECK, encoding="utf-8")
        subprocess.run(["luau", str(path)], check=True)
        # Exercise the emitted positions and survey metadata, including both
        # compaction passes. The plain source-only board has no crystal tab.
        subprocess.run(["lune", "run", "tests/lune/route_board.luau", (work / "src").as_posix()],
                       cwd=STAGE.parents[1], check=True)
        build = (work / "src/ServerScriptService/Bootstrap.server.luau").read_text(encoding="utf-8")
        assert "require(script.Parent.DailySignalClaim)(sessions, function() return closing end, state, xp, false)" in build
        hook = (work / "src/ServerScriptService/DailySignalClaim.luau").read_text(encoding="utf-8")
        server = AMOUNT_FIXTURE + DAILY_SERVER.replace("__CALLBACK__", hook)
        path.write_text(server, encoding="utf-8")
        subprocess.run(["luau", str(path)], check=True)
        cases = (
            (server, 'player:SetAttribute("StagedDailySignalDay",day)', "",
             "Daily status did not follow paid session day"),
            (server, "if claimed then", "if false then", "Duplicate daily claim paid"),
            (AMOUNT_FIXTURE + CLIENT_PRE + client + CLIENT_CHECK, "timer = task.delay(", "timer = (function() return nil end)(", "Available daily prompt lacks next tier or midnight refresh"),
        )
        for source, anchor, replacement, expected in cases:
            assert source.count(anchor) == 1, anchor
            path.write_text(source.replace(anchor, replacement), encoding="utf-8")
            control = subprocess.run(["luau", str(path)], capture_output=True, text=True)
            assert control.returncode and expected in control.stderr, control.stderr
            print("PASS daily negative control:", expected)

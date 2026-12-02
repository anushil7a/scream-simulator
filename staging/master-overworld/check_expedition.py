"""Run the staged survey and daily-claim callbacks with local Luau service doubles."""
import subprocess
import tempfile
from pathlib import Path
from shutil import copyfile

from atlas import apply as apply_atlas

STAGE = Path(__file__).resolve().parent
SHARED = STAGE.parents[1] / "src/ReplicatedStorage/Shared"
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
Enum={Material={SmoothPlastic="matte",Neon="neon"},Font={},SurfaceGuiSizingMode={},NormalId={},PartType={},ModelStreamingMode={Atomic="atomic"}}
Vector2=Vector3
UDim2={fromScale=function()return {}end}
local function signal()return {Connect=function(self,f)self.fire=f end}end
local service={PlayerRemoving=signal(),Shared={SurveySites="SurveySites"}}
game={GetService=function()return service end}
local modules={}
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
 return {Character=char,SetAttribute=function(self,k,v)self[k]=v end},root,hum
end
"""
CHECK = """
local dailyCount=0
local notices={}
init({},function(_,day)assert(day==51,"Daily claim did not use the synchronized server day");dailyCount+=1 end,
 function(_,message)table.insert(notices,message)end)
local p,root,h=avatar()
local other,root2=avatar()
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
assert(torso.Name=="Tidekeeper coat" and torso.Position.X==111.5 and torso.Position.Y==2 and torso.Position.Z==645,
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
root.Position=Vector3.new(90,3.5,641);keeperPrompt.Triggered.fire(p);assert(#notices==0)
root.Position=Vector3.new(106,3.5,641);keeperPrompt.Triggered.fire(p)
assert(#notices==1 and string.find(notices[1],"My apprentice spars",1,true),"Tidekeeper approach prompt failed")
print("PASS Tidekeeper atomic wardrobe, sole solid torso and Talk approach")
assert(#shards==6 and #dials==6)
local nav=modules.NavigationCatalog
local sites=modules.SurveySites
local selected={}
for i,shard in ipairs(shards)do
 local dial=dials[i]
 local site=sites.Entries[i]
 local id=dial.Parent.GuidePlaceId
 assert(id==site.id and not selected[id],"Dial lost its unique crystal place ID")
 selected[id]=true
 local destination=assert(nav.Resolve("place",id,{}))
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
 h.Health=100; shard.Triggered.fire(p); assert(p["SurveyedRegion"..i])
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
assert(pier.label=="Timber pier spur" and pier.position.X==106 and pier.position.Y==3 and pier.position.Z==621,
 "The Timber pier destination changed")
assert(selected.tideglass_crystal and #nav.Places==14,"Tideglass crystal is not discoverable beside the stock destinations")
print("PASS six map guide targets within prompt range, separate boss routes and unchanged Timber pier")
service.PlayerRemoving.fire(p)
dials[6].Triggered.fire(p); assert(not p.Character.last)
print("PASS six survey routes, range, living character, locked/repeat access, player isolation, departure and daily proximity")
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
local player={attrs={},GetAttribute=function(self,name)return self.attrs[name]end,
 GetAttributeChangedSignal=function(_,key)
  return key=="StagedDailySignalDay" and changed or otherChanged
 end}
local game={GetService=function(_,service)
 return service=="Players" and {LocalPlayer=player} or prompts
end}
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
 ActionText="Receive daily signal",ObjectText="10 coins · local session",Destroying=signal()}
end
"""
CLIENT_CHECK = """
local daily=prompt({DailySignal=true})
prompts.PromptShown:Fire(daily)
assert(daily.ActionText=="Receive daily signal" and not next(scheduled),"Available daily prompt writes or polls unnecessarily")
player.attrs.StagedDailySignalDay=3
changed:Fire()
assert(daily.ActionText=="Collected today" and daily.ObjectText=="Resets at 00:00 UTC",
 "A normal claim leaves the daily prompt inviting a repeat")
assert(next(scheduled),"Daily prompt does not schedule UTC rollover")
advance(21)
assert(daily.ActionText=="Receive daily signal" and daily.ObjectText=="10 coins · local session" and not next(scheduled),
 "Visible daily prompt stayed claimed through UTC rollover")
player.attrs.StagedDailySignalDay=4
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
local dial=prompt({SurveyKey="SurveyedRegion1",SurveyDial=true,GuidePlaceId="district_metronome"})
prompts.PromptShown:Fire(dial)
assert(dial.ActionText=="Guide to crystal","Existing survey status lost")
player.attrs.SurveyedRegion1=true
otherChanged:Fire()
assert(dial.ActionText=="Travel to crystal","Existing survey watch stopped updating")
print("PASS per-player daily claim, visible UTC rollover, reapproach and listener cleanup")
"""
DAILY_SERVER = """
local p,other={attrs={},balance=0},{attrs={},balance=0}
local function setAttribute(self,key,value)self.attrs[key]=value end
p.SetAttribute,other.SetAttribute=setAttribute,setAttribute
local closing=false
local sessions={[p]={}}
local notices={}
local function state(_,message)table.insert(notices,message)end
local function coins(player,amount)player.balance+=amount;return amount end
local claim=function(player,day)
__CALLBACK__
end
closing=true;claim(p,3);closing=false
claim(other,3)
assert(p.balance==0 and other.balance==0 and not next(p.attrs) and not next(other.attrs),"Daily reward bypassed live session")
claim(p,3)
assert(p.balance==10 and sessions[p].stageRewardDay==3 and p.attrs.StagedDailySignalDay==3,"Daily status did not follow paid session day")
claim(p,3)
assert(p.balance==10 and notices[#notices]=="Daily signal already collected this session.","Duplicate daily claim paid")
sessions[other]={};claim(other,3)
assert(other.balance==10 and other.attrs.StagedDailySignalDay==3 and p.balance==10,"Daily status crossed players")
claim(p,4)
assert(p.balance==20 and p.attrs.StagedDailySignalDay==4 and other.attrs.StagedDailySignalDay==3,"UTC rollover did not allow a new independent claim")
print("PASS authoritative daily callback: closed/missing session, first claim, duplicate, per-player isolation and next day")
"""
if __name__ == "__main__":
    body = (STAGE / "Expedition.luau").read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as temp:
        work = Path(temp)
        path = work / "survey.luau"
        copyfile(SHARED / "NavigationCatalog.luau", work / "NavigationCatalog.luau")
        apply_atlas(work)
        def module(name, directory):
            return f'\nmodules.{name}=(function()\n' + (directory / f"{name}.luau").read_text(encoding="utf-8") + "\nend)()\n"
        setup = PRE + module("CompactLayout", SHARED) + module("BossCatalog", SHARED) + module("TrainingRules", SHARED)
        setup += "modules.Config={CompactCity=true,CityLayout=modules.CompactLayout}\n" + module("SurveySites", work)
        location = module("NavigationCatalog", work)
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
        client = (STAGE / "Survey.client.luau").read_text(encoding="utf-8")
        path.write_text(CLIENT_PRE + client + CLIENT_CHECK, encoding="utf-8")
        subprocess.run(["luau", str(path)], check=True)
        build = (STAGE / "build.py").read_text(encoding="utf-8")
        hook = build.split("require(script.Parent.Expedition)(stage, function(player, day)\n", 1)[1].split("\nend, function(player, message)", 1)[0]
        server = DAILY_SERVER.replace("__CALLBACK__", hook)
        path.write_text(server, encoding="utf-8")
        subprocess.run(["luau", str(path)], check=True)
        cases = (
            (server, 'player:SetAttribute("StagedDailySignalDay", session.stageRewardDay)', "",
             "Daily status did not follow paid session day"),
            (server, "if session.stageRewardDay == day then", "if false then", "Duplicate daily claim paid"),
            (CLIENT_PRE + client + CLIENT_CHECK, "if collected then", "if false then", "does not schedule UTC rollover"),
        )
        for source, anchor, replacement, expected in cases:
            assert source.count(anchor) == 1, anchor
            path.write_text(source.replace(anchor, replacement), encoding="utf-8")
            control = subprocess.run(["luau", str(path)], capture_output=True, text=True)
            assert control.returncode and expected in control.stderr, control.stderr
            print("PASS daily negative control:", expected)

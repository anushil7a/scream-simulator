-- Server-only exhibition race. A valid visit best can improve a personal
-- time, with no quest, wallet or receipt changes.
local Run=game:GetService("RunService")
local Http=game:GetService("HttpService")
local Config=require(game:GetService("ReplicatedStorage").Shared.Config)
local Rules=require(game:GetService("ReplicatedStorage").Shared.CoastRules)
local Dash={}
local nextGun=0
local function moving(s,root,h,now)
 return not root or not h or root.Anchored or h.SeatPart or h.Sit or h.PlatformStand
  or s.flight or s.echoBoard or s.portalTransfer or s.testBaseline or s.testBeam
  or now<(s.dodgingUntil or 0) or now<(s.knockedUntil or 0)
end
local function boosted(player,s,entitlements)
 return not s.doubleSpeedOff and entitlements.HasDoubleSpeed(player)==true
end
function Dash.Join(player,sessions,parts,entitlements,notify)
 local s=sessions[player]
 local sprint=s and s.data and s.data.quests and s.data.quests.sprint
 if not s or s.dashRun or not (sprint and sprint.claimed) or Config.ResonanceLayout then return end
 local now=os.clock()
 if now<(s.dashNext or 0) then return end
 s.dashNext=now+1
 local start,finish=Rules.Course(Config.CityLayout)
 local avatar,root,h=parts(player)
 if moving(s,root,h,now) or s.activeQuest then
  notify(player,"Dash rematch · Finish your quest and return on foot outside Test mode.")
  return
 end
 if (root.Position-start).Magnitude>8 or root.Position.X>start.X+.25 then
  notify(player,"Stand just west of the starting post, facing east.")
  return
 end
 local clock=workspace:GetServerTimeNow()
 if nextGun<=clock then nextGun=clock+5 end
 if nextGun-clock<1 then notify(player,"Next heat · try again after GO.");return end
 local boost=boosted(player,s,entitlements)
 local category=boost and "Boosted" or "Standard"
 local race=Rules.Run(start,finish,nextGun,boost,Config.SprintSpeed)
 s.dashRun=race;s.dashBest=s.dashBest or {}
 local best=s.dashBest[category]
 player:SetAttribute("DashClass",category)
 player:SetAttribute("DashTrail",best and Http:JSONEncode(best) or nil)
 player:SetAttribute("DashGate",1)
 player:SetAttribute("DashSplit","")
 player:SetAttribute("DashStarts",race.at)
 local connection
 local function stop()
  connection:Disconnect()
  s.dashRun=nil
  player:SetAttribute("DashStarts",nil)
  player:SetAttribute("DashTrail",nil)
  player:SetAttribute("DashGate",nil)
  player:SetAttribute("DashSplit",nil)
  player:SetAttribute("DashClass",nil)
 end
 connection=Run.Heartbeat:Connect(function()
  if sessions[player]~=s or not player.Parent then stop();return end
  local character,r,hum=parts(player)
  if character~=avatar or moving(s,r,hum,os.clock()) or s.activeQuest then
   stop();notify(player,"Dash stopped · stay on foot, no dodging or travel.");return
  end
  local phase,value=Rules.Sample(race,r.Position,workspace:GetServerTimeNow(),boosted(player,s,entitlements),hum.WalkSpeed)
  if phase=="stop" then
   stop();notify(player,value.." · restart at the west post.")
  elseif phase=="split" or phase=="finish" then
   local split=#race.times
   local delta=best and string.format("  %+.2fs",value-best.times[split]) or ""
   if phase=="split" then
    player:SetAttribute("DashSplit",string.format("Split %d   %.2fs%s",split,value,delta))
    player:SetAttribute("DashGate",split+1)
   else
    stop()
    local record=not best or value<best.times[Rules.Splits]
    if record then
     s.dashBest[category]={times=race.times,line=race.line}
     if s.records then s.records:Time(category,value) end
    end
    local pb=record and "Visit best!" or string.format("Best %.2fs",best.times[Rules.Splits])
    notify(player,string.format("%s Dash · %.2fs%s\n%s · Rematch at west post",category,value,delta,pb))
   end
  end
 end)
end
return Dash

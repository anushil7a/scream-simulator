-- One bounded accent set per nearby encounter. Authoritative warnings always remain.
local Players=game:GetService("Players")
local states={};local stopped=false;local connection
local visibleHint,visibleArenaHint,visibleHintSource
local function clear(model)
 local s=states[model];if s and s.effect then s.effect:Destroy() end;states[model]=nil
end
script.Destroying:Connect(function()
 stopped=true;if connection then connection:Disconnect() end
 for model in pairs(states) do clear(model) end
 if visibleHint then Players.LocalPlayer:SetAttribute("BossCombatHint",nil)end
 if visibleArenaHint then Players.LocalPlayer:SetAttribute("ArenaBossCombatHint",nil)end
 if visibleHintSource then Players.LocalPlayer:SetAttribute("BossCombatHintSource",nil)end
end)
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared");if stopped then return end
local configModule=Shared:WaitForChild("Config");if stopped then return end
local Config=require(configModule);if stopped or Config.ResonanceLayout then return end
local effectsModule=script.Parent:WaitForChild("BossAttackEffects");if stopped then return end
local Effects=require(effectsModule);if stopped then return end
local rulesModule=Shared:WaitForChild("BossRules");if stopped then return end
local BossRules=require(rulesModule);if stopped then return end
local timingModule=Shared:WaitForChild("BossAudioConfig");if stopped then return end
local Timing=require(timingModule);if stopped then return end
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local function reduced()
 local ok,value=pcall(function()return Gui.ReducedMotionEnabled end)
 return not ok or value==true or Players.LocalPlayer:GetAttribute("BossReducedEffects")~=false
end
local function updateHint(player,root,models,now)
 local message,arenaHint,source
 if root and models then
  local nearest=math.huge
  for _,model in ipairs(models) do
   local warning=model:FindFirstChild("DodgeWarning")
   local hint=warning and warning:GetAttribute("BossAttackHint")
   if type(hint)~="string" or model:GetAttribute("BossState")~="Windup" then continue end
   local serial=model:GetAttribute("BossAttackSerial")
   local deadline=model:GetAttribute("BossAttackAt")
   local center=warning:GetAttribute("BossHintCenter")
   local range=warning:GetAttribute("BossHintRange")
   local height=warning:GetAttribute("BossHintHeight")
   if typeof(center)~="Vector3" or type(range)~="number" or type(height)~="number" then continue end
   local delta=root.Position-center
   local distance=delta.X^2+delta.Z^2
   local expected=warning:GetAttribute("BossMarkerCount")
   local children=warning:GetChildren()
   if BossRules.WarningTargets(player.Character,model.Name,serial) and warning:GetAttribute("BossAttackSerial")==serial
    and model:GetAttribute("BossAttackImpactSerial")~=serial and BossRules.WarningTimeOpen(deadline,now)
    and math.abs(delta.Y)<=height and distance<=range^2 and distance<nearest
    and type(expected)=="number" and expected>=1 and expected<=16 and #children==expected then
    message=BossRules.DodgeHint(hint,children,root.Position)
    source=model.Name
    arenaHint=model:GetAttribute("BossStadium")==true and message or nil;nearest=distance
   end
  end
 end
 if message~=visibleHint then player:SetAttribute("BossCombatHint",message);visibleHint=message end
 if arenaHint~=visibleArenaHint then player:SetAttribute("ArenaBossCombatHint",arenaHint);visibleArenaHint=arenaHint end
 if source~=visibleHintSource then player:SetAttribute("BossCombatHintSource",source);visibleHintSource=source end
end
local elapsed=0
connection=Run.Heartbeat:Connect(function(dt)
 if stopped then return end
 elapsed+=dt;if elapsed<.05 then return end;elapsed=0
 local player=Players.LocalPlayer;local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 local world=workspace:FindFirstChild("ScreamSimulatorWorld");local bosses=world and world:FindFirstChild("BossEncounters")
 local now=workspace:GetServerTimeNow();local seen={};local count=0
 local models=root and bosses and bosses:GetChildren()
 updateHint(player,root,models,now)
 local moving=not reduced()
 if models then
  for _,model in ipairs(models) do
   local core=model:FindFirstChild("Core")
   local style=model:GetAttribute("BossAttackStyle")
   local rhythm=Timing.Rhythm(model.Name,style)
   local serial=model:GetAttribute("BossAttackSerial")
   local personal=rhythm and BossRules.WarningTargets(player.Character,model.Name,serial)
   if (moving or personal) and core and (core.Position-root.Position).Magnitude<=Effects.Distance and count<5 then
    count+=1;seen[model]=true
    local warning=model:FindFirstChild("DodgeWarning")
    local s=states[model]
    local sweepTarget=warning and model.Name=="metronome" and model:GetAttribute("BossAttackStyle")=="PendulumSweep"
     and BossRules.WarningTargets(player.Character,model.Name,serial) and player.Character or nil
    if s and (s.serial~=serial or s.rhythm~=rhythm or s.moving~=moving) then clear(model);s=nil end
    local deadline=model:GetAttribute("BossAttackAt")
    if not s and type(serial)=="number" and warning and model:GetAttribute("BossState")=="Windup"
     and BossRules.WarningTimeOpen(deadline,now) and deadline-now<=4
     and model:GetAttribute("BossAttackImpactSerial")~=serial then
     -- Replication can expose the folder before all of its committed parts.
     local expected=warning:GetAttribute("BossMarkerCount")
     if warning:GetAttribute("BossAttackSerial")==serial and type(expected)=="number" and expected>=1 and expected<=16 then
      local children=warning:GetChildren()
      if #children==expected then
       local markers=table.create(expected)
       local received=0
       for _,p in ipairs(children) do
        -- A style attribute may still belong to the previous attack. Do not
        -- draw its glyph on a newly replicated, differently shaped marker.
        if not p:IsA("Part") or p.Name~="Hazard" then continue end
        local surface=rhythm and p:FindFirstChild(style.."Top")
        if not rhythm or surface then
         -- Cinder Trail and Drum Roll travel in authored beat order.
         -- GetChildren() can return a different order on every viewer.
         local ordinal=p:GetAttribute("BossMarkerIndex")
         if type(ordinal)=="number" and ordinal%1==0 and ordinal>=1 and ordinal<=expected and not markers[ordinal] then
          markers[ordinal]={position=p.Position,frame=p.CFrame,size=p.Size,disk=p.Shape==Enum.PartType.Cylinder,surface=surface}
          received+=1
         end
        end
       end
       if received==expected then
        s={serial=serial,markers=markers,mode="warning",sweepTarget=sweepTarget,rhythm=rhythm,moving=moving,
         effect=Effects.Build(workspace,model.Name,markers,false,sweepTarget and root.Position,rhythm and style)};states[model]=s
       end
      end
     end
    end
    if s then
     local impact=model:GetAttribute("BossAttackImpactSerial");local at=model:GetAttribute("BossAttackImpactAt")
     if moving and (s.mode=="warning" or s.mode=="awaiting" and now<=s.untilAt)
      and impact==serial and type(at)=="number" and now>=at and now-at<=Effects.Lifetime then
      if s.effect then s.effect:Destroy() end;s.effect=Effects.Build(workspace,model.Name,s.markers,true);s.mode="impact";s.at=at
     elseif s.mode=="warning" and (not warning or warning:GetAttribute("BossAttackSerial")~=serial
      or model:GetAttribute("BossState")~="Windup" or impact==serial or not BossRules.WarningTimeOpen(deadline,now)) then
      -- Stop drawing even if the old folder has not replicated away. Near the
      -- deadline, keep the footprint briefly for a matching impact confirmation.
      if type(deadline)=="number" and math.abs(now-deadline)<=.25 and model:GetAttribute("BossState")~="Defeated" then
       s.effect:Destroy();s.effect=nil;s.mode="awaiting";s.untilAt=now+.2
      else clear(model);s=nil end
     elseif s.mode=="warning" and s.sweepTarget~=sweepTarget then
      -- Character and target can arrive after the marker. Keep the committed
      -- footprint and always resolve impact or cancellation before refreshing.
      s.effect:Destroy()
      s.sweepTarget=sweepTarget
      s.effect=Effects.Build(workspace,model.Name,s.markers,false,sweepTarget and root.Position,rhythm and style)
     end
     if s then
      if (s.mode=="impact" and now-s.at>Effects.Lifetime) or (s.mode=="awaiting" and now>s.untilAt) then clear(model)
      elseif s.mode=="impact" then s.effect:Step(now-s.at)
      elseif moving and s.mode=="warning" and rhythm then
       s.effect:Warn(Timing.Beat(rhythm,deadline-now),deadline-now,rhythm)
      end
     end
    end
   end
  end
 end
 for model in pairs(states) do if not seen[model] then clear(model) end end
end)

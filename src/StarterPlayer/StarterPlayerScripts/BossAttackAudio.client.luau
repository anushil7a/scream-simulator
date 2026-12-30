-- Server attack metadata only. Independent of reduced visual effects; no remotes/voice capture.
local stopped=false;local heartbeat;local audio;local events
script.Destroying:Connect(function()
 stopped=true;if heartbeat then heartbeat:Disconnect() end
 if events then events:Clear() end;if audio then audio:Destroy() end
end)
-- The Hall has no boss encounters. Skip both preload and heartbeat work there.
local shared=game:GetService('ReplicatedStorage'):WaitForChild('Shared');if stopped then return end
local configModule=shared:WaitForChild('Config');if stopped then return end
local Config=require(configModule);if stopped or Config.ResonanceLayout then return end
local Adapter=require(script.Parent:WaitForChild('BossAudio'));if stopped then return end
local Gates=require(script.Parent:WaitForChild('BossAudioEvents'));if stopped then return end
local Settings=require(shared:WaitForChild('BossAudioConfig'));if stopped then return end
local player=game:GetService('Players').LocalPlayer
local Run=game:GetService('RunService')
audio=Adapter.new(player);if stopped then audio:Destroy();return end
local function play(id,stage,serial,position,now,rhythm,index)
 local key=Settings.Key(id,stage,serial);if key then audio:Play(key,now,position,rhythm,index)end
end
events=Gates.new(play,function(id,all)audio:CancelTell(id,all)end)
local elapsed=0
local personalHold=0
heartbeat=Run.Heartbeat:Connect(function(dt)
 local enabled=player:GetAttribute('BossAudioEnabled')==true
 local suppressed=player:GetAttribute('BossAudioSuppressed')~=false
 -- A guest with no mic normally gets a quiet spectator mix. When the
 -- boss targets them, leave the taps up unless speech is actually present.
 local targeted=player:GetAttribute('BossCombatHint') or player:GetAttribute('ArenaBossCombatHint')
 personalHold=targeted and .42 or math.max(0,personalHold-dt)
 local quiet=player:GetAttribute('BossAudioVoiceActive')==true
 if personalHold>0 and player:GetAttribute('MusicVoiceActive')==false then quiet=false end
 audio:SetEnabled(enabled);audio:SetContext(quiet,suppressed)
 local now=workspace:GetServerTimeNow();audio:Step(now,dt)
 elapsed+=dt;if elapsed<.05 then return end;elapsed=0
 local character=player.Character;local root=character and character:FindFirstChild('HumanoidRootPart')
 if not root then audio:Clear() end
 local world=workspace:FindFirstChild('ScreamSimulatorWorld');local folder=world and world:FindFirstChild('BossEncounters')
 local present={}
 if folder then
  for _,model in ipairs(folder:GetChildren())do
   local id=model.Name
   if Settings.Themes[id] then
    present[id]=true
    local core=model:FindFirstChild('Core')
    local eligible=enabled and not suppressed and root~=nil and core~=nil and core:IsA('BasePart') and (core.Position-root.Position).Magnitude<=Settings.Range
    local serial=model:GetAttribute('BossAttackSerial')
    local rhythm=Settings.TellRhythm(id,model:GetAttribute('BossAttackStyle'),serial)
    events:Step(model,id,serial,model:GetAttribute('BossAttackAt'),model:GetAttribute('BossAttackImpactSerial'),model:GetAttribute('BossAttackImpactAt'),model:GetAttribute('BossState'),now,core and core:IsA('BasePart') and core.Position or nil,eligible,rhythm)
   end
  end
 end
 events:RemoveAbsent(present)
end)

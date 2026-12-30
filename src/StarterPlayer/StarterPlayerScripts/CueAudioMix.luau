-- Bounded presentation-only one-shots. Never records voice or sends remotes.
local Mix={};Mix.__index=Mix
local receiptKeys={questReceipt=true,trainingReceipt=true,bossReceipt=true,gearReceipt=true}
local function finite(n)return type(n)=="number" and n==n and math.abs(n)<math.huge end
function Mix.new(settings,create,update,destroy)
 return setmetatable({settings=settings,create=create,update=update,destroy=destroy,
  entries={},lastPlayed={},receipts={},enabled=true,duck=1,voiceActive=false,suppressed=false},Mix)
end
function Mix:Clear()
 for _,entry in ipairs(self.entries) do self.destroy(entry.handle) end
 table.clear(self.entries)
 self.motion=nil;self.headroom=1
end
function Mix:SetEnabled(enabled)
 if self.destroyed then return end
 self.enabled=enabled==true
 if not self.enabled then self:Clear() end
end
local function audible(self,cue)
 return not self.micUnavailable or cue.MicOptional or (cue.Hold and self.holdSelected)
end
function Mix:SetContext(voiceActive,suppressed,micUnavailable,warning,holdSelected)
 if self.destroyed then return end
 local lostInput=micUnavailable==true and (not self.micUnavailable or (self.holdSelected and holdSelected~=true))
 self.holdSelected=holdSelected==true
 self.voiceActive=voiceActive==true;self.suppressed=suppressed==true
 self.micUnavailable=micUnavailable==true
 -- Only the local gameplay bus passes this flag. Boss tells and the
 -- listener's own dodge keep their relative priority during a windup.
 self.warning=warning==true
 if self.warning then self.warningHold=.32 end
 if self.voiceActive then self.duck=self.settings.VoiceDuck end
 if self.suppressed then
  self:Clear()
 elseif lostInput then
  for i=#self.entries,1,-1 do
   local entry=self.entries[i]
   if not audible(self,entry.cue) then self.destroy(entry.handle);table.remove(self.entries,i) end
  end
 end
end
local function expire(self,now)
 for i=#self.entries,1,-1 do
  local entry=self.entries[i]
  if now>=entry.expires then self.destroy(entry.handle);table.remove(self.entries,i) end
 end
end
function Mix:Play(kind,now,position)
 if self.destroyed or not self.enabled or self.suppressed or not finite(now) then return false end
 local cue=self.settings.Cues[kind]
 if not cue or not audible(self,cue) or not self.settings.Asset(kind) or (cue.Spatial and not position) then return false end
 local cooldownKey=cue.CooldownKey or kind
 local last=self.lastPlayed[cooldownKey]
 -- A subsequent confirmed hit supersedes the dodge flourish. Never let
 -- another confirmation displace a fresh damage cue in the opposite order.
 local override=kind=="Hurt" and self.lastDefender=="EvadeConfirm"
 if last and now-last<cue.Cooldown and not override then return false end
 -- Remote and input events can precede the next render step. Expired
 -- entries must not deny a cue or displace a still-playing voice.
 -- Even one expired event can still occupy the shared accent.
 if #self.entries>0 then expire(self,now) end
 local replace
 if override then
  for i,entry in ipairs(self.entries) do
   if entry.cue==self.settings.Cues.EvadeConfirm then replace=i;break end
  end
 end
 if not replace and #self.entries>=self.settings.Limit then
  if cue.Priority then
   for i,entry in ipairs(self.entries) do
    if not entry.cue.Priority then replace=i;break end
   end
  end
  if not replace then return false end
 end
 local handle=self.create(kind,position)
 if not handle then return false end
 if replace then self.destroy(table.remove(self.entries,replace).handle) end
 self.lastPlayed[cooldownKey]=now
 if cooldownKey=="Defender" then self.lastDefender=kind end
 table.insert(self.entries,{handle=handle,cue=cue,started=now,expires=now+cue.Lifetime})
 -- Rebudget older voices before the new handle starts. The original WAVs
 -- have baked onset fades; a frame-driven fade would erase short transients.
 self:Step(now,0)
 return true
end
function Mix:ObserveHall(character,combat,apron,now)
 local previous=self.hallState
 local state=character and (combat and "HallEnter" or apron and "HallSafe" or nil)
 local crossed=character==self.hallCharacter and previous~=nil and state~=nil and previous~=state
 self.hallCharacter=character;self.hallState=state
 return crossed and self:Play(state,now)
end

-- Observe physical transitions only. The native jump owns the initial attack.
-- An airy lift comes later, while actual downward velocity selects the landing.
function Mix:ObserveMotion(character,h,root,board,flight,now)
 if not character or not h or not root or flight or h.Sit or h.SeatPart or h.PlatformStand
  or root.Anchored or self.destroyed or self.suppressed or not self.enabled then
  self.motion=nil;return
 end
 local floor=h.FloorMaterial
 local air=floor==Enum.Material.Air
 local bonus=root:GetAttribute("ExtraJumpAt")
 local v=root.AssemblyLinearVelocity
 local m=self.motion
 if not m or m.root~=root or m.character~=character or m.board~=board or now-m.time>.25 then
  self.motion={character=character,root=root,board=board,air=air,time=now,bonus=bonus,
   fast=board and v.X*v.X+v.Z*v.Z>=65*65}
  return
 end
 m.time=now
 if not air then m.bonus=bonus end
 if board then
  local speed2=v.X*v.X+v.Z*v.Z
  if not m.fast and speed2>=65*65 then m.fast=true;self:Play("BoardCruise",now)
  elseif speed2<48*48 then m.fast=false end
  return
 end
 if air then
  m.landAt=nil
  if not m.air then
   m.air=true;m.start=now;m.fall=0;m.rise=v.Y>12
  end
  if bonus~=m.bonus then
   m.bonus=bonus;m.rise=false
   if bonus then self:Play("DoubleJump",now) end
  end
  if m.start then
   m.fall=math.max(m.fall,-v.Y)
   if m.rise and now-m.start>=.07 then
    m.rise=false
    if v.Y>2 and now-m.start<=.17 then self:Play("Rise",now) end
   end
  end
 elseif m.air then
  m.air=false
  if m.start and now-m.start>=.16 and m.fall>=27 then
   m.landAt=now;m.floor=floor
  end
  m.start=nil
 elseif m.landAt then
  -- Give native landing audio one frame to start. Never echo it or replay
  -- the impact on a stalled frame, after a respawn or after a teleport.
  local since=now-m.landAt;m.landAt=nil
  local native=root:FindFirstChild("Landing")
  if since>.095 or native and (native:IsA("Sound") or native:IsA("AudioPlayer")) and native.IsPlaying then return end
  local soft=m.floor==Enum.Material.Grass or m.floor==Enum.Material.Sand or m.floor==Enum.Material.Ground
  self:Play(soft and "LandSoft" or m.fall>=62 and "LandHard" or "Land",now)
 end
end
function Mix:ObserveReceipt(key,message,now,levelCuePlayed)
 if not receiptKeys[key] or type(message)~="string" or message=="" or not finite(now) then return false end
 local receipt=self.receipts[key]
 if receipt and receipt.message==message and now-receipt.time<1.5 then return false end
 self.receipts[key]={message=message,time=now}
 if levelCuePlayed then return false end
 return self:Play(key=="gearReceipt" and "GearReceipt" or "Receipt",now)
end
function Mix:ObserveLevel(level,temporary,now)
 if not finite(level) or level%1~=0 or level<1 or level>100 then return false end
 local previous,wasTemporary=self.level,self.temporary
 self.level=level;self.temporary=temporary==true
 if not previous or level<=previous or self.temporary or wasTemporary then return false end
 if math.floor(level/10)>math.floor(previous/10) then return self:Play("BeamUnlock",now) end
 return self:Play("LevelUp",now)
end
function Mix:Step(now,dt)
 if self.destroyed or not finite(now) or not finite(dt) then return end
 if self.suppressed then self:Clear();return end
 if not self.voiceActive then self.duck+=(1-self.duck)*(1-math.exp(-math.clamp(dt,0,.25)*5)) end
 expire(self,now)
 if not self.warning and self.warningHold then
  self.warningHold-=math.clamp(dt,0,.25)
  if self.warningHold<=0 then self.warningHold=nil end
 end
 -- Budget actual cue weights, not the number of sources. A fading tail
 -- cannot cut a fresh impact in half. Recover headroom gradually.
 local weight=0
 for _,entry in ipairs(self.entries) do
  local envelope=math.clamp((entry.expires-now)/self.settings.FadeOut,0,1)
  -- Don't swell a receipt or jump tail when the warning ends mid-cue.
  if self.warningHold and not entry.cue.Priority then entry.underTell=true end
  entry.weight=envelope*(entry.cue.Gain or 1)*(entry.underTell and .28 or 1)
  weight+=entry.weight
 end
 local target=1/math.max(1,weight)
 local prior=self.headroom or 1
 self.headroom=#self.entries==0 and 1 or target<prior and target or prior+(target-prior)*(1-math.exp(-math.clamp(dt,0,.25)*12))
 local gain=self.settings.TotalVolume*self.headroom*self.duck
 for _,entry in ipairs(self.entries) do
  self.update(entry.handle,gain*entry.weight,now-entry.started)
 end
end
function Mix:Destroy()
 if self.destroyed then return end
 self.destroyed=true;self:Clear();table.clear(self.lastPlayed)
end
return Mix

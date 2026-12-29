-- Local prototype input. Roblox transports voice independently; only power and
-- aim are sent here. Server acceptance, damage and cooldown stay authoritative.
local Controls={}
Controls.__index=Controls
local PULSE_INTERVAL=.125
local ACK_TIMEOUT=.9
local MIN_PULSE_POWER=.08

function Controls.new(gate,send,getAim,onArmedChanged)
 return setmetatable({gate=gate,send=send,getAim=getAim,onArmedChanged=onArmedChanged,armed=false,sequence=0},Controls)
end
function Controls:Cancel()
 self.gate:Cancel()
 local attack=self.attack
 self.attack=nil
 if attack then self.send("SustainedStop",attack.sequence) end
end
function Controls:SetArmed(armed)
 if self.destroyed or (armed and self.holdSelected) then return end
 if self.armed==armed then return end
 self.armed=armed
 self:Cancel()
 if self.onArmedChanged then self.onArmedChanged(armed) end
end
-- A hold is an edge-triggered alternative, never a fake microphone sample.
-- It shares sequence IDs with speech so delayed packets cannot revive a cast.
function Controls:SelectHold(selected)
 if self.destroyed or self.holdSelected==selected then return end
 self:SetArmed(false)
 self:Cancel()
 self.holdSelected=selected
 self.unconfirmedUntil=0
end
function Controls:PressHold(source,now,allowed)
 if not self.holdSelected or self.destroyed or self.attack or not source or not allowed then return false end
 local aim=self.getAim()
 if not aim then return false end
 self.sequence+=1
 self.unconfirmedUntil=0
 self.attack={sequence=self.sequence,sample=0,nextPulse=now+PULSE_INTERVAL,ackDeadline=now+ACK_TIMEOUT,
  holdSource=source,started=now}
 self.send("HoldBegin",{sequence=self.sequence,aim=aim})
 return true
end
function Controls:ReleaseHold(source)
 if source and self.attack and self.attack.holdSource==source then self:Cancel() end
end
-- Auto-arm only on the first valid calibration. A mute, death or explicit pause
-- requires a deliberate resume; returning focus must never silently re-arm.
function Controls:ObserveAvailability(available,autoArmAllowed)
 if self.destroyed or self.holdSelected then return end
 if not available then self:SetArmed(false);return end
 if not self.initialized then self.initialized=true;self:SetArmed(autoArmAllowed~=false) end
end
function Controls:Step(dt,now,power,allowed,ready,active,serverSequence,coolingDown,canStart)
 if self.destroyed then return end
 local attack=self.attack
 if self.holdSelected then
  if not attack then return end
  if not allowed or not attack.holdSource or coolingDown or canStart==false then self:Cancel();return end
 elseif not self.armed or not allowed or not ready then self:Cancel();return end
 if coolingDown then
  if attack or active then self:Cancel();return end
  self.gate:Step(dt,power,true,true,true,true)
  return
 end
 if attack then
  if active and serverSequence==attack.sequence then
   attack.acknowledged=true;self.unconfirmedUntil=0
  elseif attack.acknowledged then
   self.attack=nil;self.gate:Cancel();return
  elseif now>=attack.ackDeadline then
   self.unconfirmedUntil=now+2;self:Cancel();return
  end
 elseif active then
  self.gate:Cancel();return
 elseif canStart==false then
  -- The apron can satisfy quiet, but speech there cannot carry onto the floor.
  self.gate:Step(dt,power,true,true,true,true);return
 end
 if self.holdSelected then
  if now>=attack.nextPulse then
   local aim=self.getAim()
   if not aim then self:Cancel();return end
   attack.sample+=1;attack.nextPulse=now+PULSE_INTERVAL
   self.send("HoldPulse",{sequence=attack.sequence,sample=attack.sample,aim=aim})
  end
  return
 end
 local transition=self.gate:Step(dt,power,self.armed,allowed,ready)
 if transition=="stop" then self:Cancel();return end
 if transition=="start" then
  local aim=self.getAim()
  if not aim then self:Cancel();return end
  self.unconfirmedUntil=0;self.sequence+=1
  self.attack={sequence=self.sequence,sample=0,nextPulse=now+PULSE_INTERVAL,ackDeadline=now+ACK_TIMEOUT}
  self.send("SustainedBegin",{sequence=self.sequence,power=power,aim=aim})
 -- Begin and pulses use the same ordered remote. A pending pulse can keep an
 -- accepted cast alive while replication catches up. The server still checks
 -- the active sequence and rejects every pulse for a declined begin.
 elseif attack and (attack.acknowledged or not active) and now>=attack.nextPulse and power>=MIN_PULSE_POWER then
  local aim=self.getAim()
  if not aim then self:Cancel();return end
  attack.sample+=1;attack.nextPulse=now+PULSE_INTERVAL
  self.send("SustainedPulse",{sequence=attack.sequence,sample=attack.sample,power=power,aim=aim})
 end
end
function Controls:Destroy()
 if self.destroyed then return end
 self.destroyed=true;self.armed=false
 self:Cancel()
end
return Controls

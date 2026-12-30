-- Cosmetic timing/mixing only. No voice recording, damage or server requests.
local Mix={};Mix.__index=Mix
function Mix.new(settings,create,update,destroy,canMix,canCreate,hasStarted)
 return setmetatable({settings=settings,create=create,update=update,destroy=destroy,canMix=canMix,canCreate=canCreate,
  hasStarted=hasStarted,entries={},retired={},casts={},count=0,enabled=true,level="NORMAL",duck=1},Mix)
end
-- The server numbers casts per player session. Sounds may be muted, evicted,
-- or already faded out when another update for that sequence reaches us.
function Mix:Accepts(id,now,sequence)
 if sequence==nil then return self.casts[id]==nil end -- unsequenced legacy sounds
 if type(sequence)~="number" or sequence%1~=0 or sequence<0 then return false end
 local cast=self.casts[id]
 return not cast or sequence>cast.sequence or (sequence==cast.sequence and not cast.closed and now<cast.deadline)
end
local function drop(self,id,entry)
 self.entries[id]=nil;self.count-=1;self.destroy(entry.sound)
end
function Mix:Remove(id,retireAt)
 if not retireAt then self.retired[id]=nil;self.casts[id]=nil end
 local entry=self.entries[id];if not entry then return end
 local expires=entry.deadline
 -- A transient emitter loss must not replay a recording that already started.
 if retireAt and retireAt<expires and entry.sequence and not entry.ended
  and self.hasStarted and self.hasStarted(entry.sound) then
  self.retired[id]={sequence=entry.sequence,expires=expires}
 end
 drop(self,id,entry)
end
function Mix:Clear(reason,owner,sequence)
 for id,entry in pairs(self.entries) do drop(self,id,entry) end
 table.clear(self.retired)
 if reason=="respawn" then
  -- A departing avatar cannot resume its own attack or local test preview.
  -- Nearby players keep their original deadlines across our respawn.
  for _,cast in pairs(self.casts) do
   if cast.isLocal then cast.closed=true end
  end
  local current=owner and self.casts[owner]
  if owner and sequence and (not current or sequence>current.sequence) then
   self.casts[owner]={sequence=sequence,closed=true}
  end
 elseif reason~="mute" then
  table.clear(self.casts)
 end
 self.voiceHeld=false
end
function Mix:SetLevel(level)
 if self.destroyed or (level~="NORMAL" and level~="LOW" and level~="OFF") then return false end
 self.level=level;self.enabled=level~="OFF"
 if not self.enabled then self:Clear("mute") end
 return true
end
function Mix:SetEnabled(enabled)
 return self:SetLevel(enabled==true and "NORMAL" or "OFF")
end
function Mix:Pulse(id,now,position,isLocal,tier,distance,sequence)
 if self.destroyed or not self:Accepts(id,now,sequence) then return false end
 local cast=self.casts[id]
 if sequence and (not cast or sequence>cast.sequence) then
  cast={sequence=sequence,deadline=now+self.settings.MaxLifetime,isLocal=isLocal}
  self.casts[id]=cast
 end
 if not self.enabled then return false end
 local retired=self.retired[id]
 if retired then
  if retired.sequence==sequence and now<retired.expires then return false end
  self.retired[id]=nil
 end
 local entry=self.entries[id]
 if entry and entry.sequence~=sequence then drop(self,id,entry);entry=nil end
 if entry and entry.stopped then return false end -- never revive a fading attack
 if not entry then
  if distance and distance>self.settings.Range then return false end
  if self.count>=self.settings.Limit then
   -- A local cast can replace the farthest remote. Remote casts can only reclaim distant remote slots.
   local farId,farthest=nil,isLocal and -math.huge or self.settings.Range
   for otherId,other in pairs(self.entries) do
    local otherDistance=other.distance or 0
    if not other.isLocal and otherDistance>farthest then farId,farthest=otherId,otherDistance end
   end
   if not farId or not self.canCreate or not self.canCreate(tier) then return false end
   self:Remove(farId,now)
  end
  local sound=self.create(position,tier);if not sound then return false end
  local deadline=sequence and cast.deadline or now+self.settings.MaxLifetime
  entry={sound=sound,started=now,isLocal=isLocal,sequence=sequence,deadline=deadline};self.entries[id]=entry;self.count+=1
 end
 entry.position=position;entry.lastPulse=now;entry.distance=distance
 return true
end
function Mix:Stop(id,now,sequence)
 if self.destroyed then return end
 if sequence and self:Accepts(id,now,sequence) then
  self.casts[id]={sequence=sequence,closed=true}
 end
 local retired=self.retired[id]
 if retired and retired.sequence==sequence then self.retired[id]=nil end
 local entry=self.entries[id]
 if entry and entry.sequence==sequence then
  entry.ended=true
  entry.stopped=entry.stopped or math.min(now,entry.deadline,entry.lastPulse+self.settings.Timeout)
 end
end
function Mix:Step(now,dt,voiceActive,calibrating,threat,holdActive)
 if self.destroyed then return end
 dt=math.clamp(dt,0,.25)
 for id,retired in pairs(self.retired) do
  if now>=retired.expires then self.retired[id]=nil end
 end
 self.voiceHeld=false
 for id,entry in pairs(self.entries) do
  if not entry.stopped and (now-entry.lastPulse>=self.settings.Timeout or now>=entry.deadline) then
   entry.stopped=math.min(entry.lastPulse+self.settings.Timeout,entry.deadline)
  end
  if entry.stopped and now-entry.stopped>=self.settings.FadeOut then self:Remove(id,now) end
  -- Quiet input arrives before the server ends the beam. Returning to the
  -- loud budget in that gap would accent the last few frames of the cast.
  -- Only a sequenced cast has an unambiguous end. Legacy one-shots
  -- continue to follow the instantaneous voice setting.
  if entry.isLocal and entry.sequence~=nil and self.entries[id] then
   -- Speech during Hold ducks the mix while audible. It cannot end that
   -- attack, so it does not need the voice cast's end-of-utterance latch.
   if holdActive then entry.spoken=nil
   elseif voiceActive then entry.spoken=true end
   if entry.spoken then self.voiceHeld=true end
  end
 end
 voiceActive=voiceActive or self.voiceHeld
 local target=voiceActive and self.settings.VoiceDuck or 1
 self.duck+=(target-self.duck)*(1-math.exp(-dt*(voiceActive and 30 or 5)))
 local budget=self.level=="LOW" and self.settings.LowVolume or self.settings.TotalVolume
 -- Louder listening must not raise the old voice-active feedback ceiling.
 if voiceActive then budget=math.min(budget,self.settings.LowVolume) end
 -- Only a live warning for the listener opens this space. Hold through the
 -- impact and recover between attacks, independently of microphone ducking.
 if threat or self.warningGain then
  self.warningHold=threat and .30 or math.max(0,(self.warningHold or 0)-dt)
  local warning=self.warningHold>0
  local targetGain=warning and .39 or 1
  local gain=self.warningGain or 1
  gain+=(targetGain-gain)*(1-math.exp(-dt*(warning and 33 or 4)))
  self.warningGain=if not warning and gain>.999 then nil else gain
  budget*=gain
 end
 local own=false
 for _,entry in pairs(self.entries) do
  entry.audible=(not entry.distance or entry.distance<=self.settings.Range)
   and (not self.canMix or self.canMix(entry.sound,entry.stopped~=nil,math.max(0,now-entry.started),
    entry.lastPulse,now-entry.lastPulse))
  if entry.audible and entry.isLocal then own=true end
 end
 -- Roblox still handles spatial attenuation. Share the scarce mix budget
 -- by proximity so a distant cast won't halve a nearby attacker's sound.
 local audible=0
 for _,entry in pairs(self.entries) do
  local weight=entry.audible and 1 or 0
  if entry.audible and entry.sequence~=nil and not entry.isLocal then
   local knee=self.settings.RemoteKnee
   local t=math.clamp(((entry.distance or 0)-knee)/(self.settings.Range-knee),0,1)
   weight=(1-(1-self.settings.RemoteFloor)*t*t*(3-2*t))*(own and self.settings.RemoteWithLocal or 1)
  end
  entry.weight=weight
  audible+=weight
 end
 local gain=calibrating and 0 or budget/math.max(1,audible)*self.duck
 local restore=1-math.exp(-dt/self.settings.ShareRecovery)
 for _,entry in pairs(self.entries) do
  local age=math.max(0,now-entry.started)
  local envelope=math.clamp(age/self.settings.FadeIn,0,1)
  local pitch=1 -- preserve the supplied recording's pitch and timing
  local share=gain*entry.weight
  if entry.sequence~=nil and entry.share and entry.share>0 and share>entry.share then
   share=entry.share+(share-entry.share)*restore
  end
  entry.share=share
  local volume=share*envelope*(entry.isLocal and self.settings.LocalMultiplier or 1)
  if entry.stopped then
   local release=math.clamp((now-entry.stopped)/self.settings.FadeOut,0,1)
   -- An early stop must not keep charging or rebound after a nearby cast
   -- ends. Fade from the last submitted level, even during a budget change.
   if entry.sequence~=nil then
    entry.release=entry.release or entry.lastVolume or 0
    volume=math.min(volume,entry.release*(1-release),entry.lastVolume or 0)
   else volume*=1-release end
  end
  entry.lastVolume=volume
  self.update(entry.sound,entry.position,volume,pitch,entry.stopped~=nil,age,entry.distance,voiceActive)
 end
end
function Mix:Destroy()
 if self.destroyed then return end
 self.destroyed=true;self:Clear()
end
return Mix

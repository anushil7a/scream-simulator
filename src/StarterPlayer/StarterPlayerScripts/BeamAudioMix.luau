-- Cosmetic timing/mixing only. No voice recording, damage or server requests.
local Mix={};Mix.__index=Mix
function Mix.new(settings,create,update,destroy,canMix,canCreate,hasStarted)
 return setmetatable({settings=settings,create=create,update=update,destroy=destroy,canMix=canMix,canCreate=canCreate,
  hasStarted=hasStarted,entries={},retired={},count=0,enabled=true,level="NORMAL",duck=1},Mix)
end
function Mix:Remove(id,retireAt)
 if not retireAt then self.retired[id]=nil end
 local entry=self.entries[id];if not entry then return end
 local expires=entry.started+self.settings.MaxLifetime
 -- A transient emitter loss must not replay a recording that already started.
 if retireAt and retireAt<expires and entry.sequence and not entry.ended
  and self.hasStarted and self.hasStarted(entry.sound) then
  self.retired[id]={sequence=entry.sequence,expires=expires}
 end
 self.entries[id]=nil;self.count-=1;self.destroy(entry.sound)
end
function Mix:Clear()
 for id in pairs(self.entries) do self:Remove(id) end
 table.clear(self.retired)
end
function Mix:SetLevel(level)
 if self.destroyed or (level~="NORMAL" and level~="LOW" and level~="OFF") then return false end
 self.level=level;self.enabled=level~="OFF"
 if not self.enabled then self:Clear() end
 return true
end
function Mix:SetEnabled(enabled)
 return self:SetLevel(enabled==true and "NORMAL" or "OFF")
end
function Mix:Pulse(id,now,position,isLocal,tier,distance,sequence)
 if self.destroyed or not self.enabled then return false end
 local retired=self.retired[id]
 if retired then
  if retired.sequence==sequence and now<retired.expires then return false end
  self.retired[id]=nil
 end
 local entry=self.entries[id]
 if entry and entry.sequence~=sequence then self:Remove(id);entry=nil end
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
  entry={sound=sound,started=now,isLocal=isLocal,sequence=sequence};self.entries[id]=entry;self.count+=1
 end
 entry.position=position;entry.lastPulse=now;entry.distance=distance
 return true
end
function Mix:Stop(id,now,sequence)
 local retired=self.retired[id]
 if retired and retired.sequence==sequence then self.retired[id]=nil end
 local entry=self.entries[id]
 if entry and entry.sequence==sequence then
  entry.ended=true
  entry.stopped=entry.stopped or now
 end
end
function Mix:Step(now,dt,voiceActive,calibrating)
 if self.destroyed then return end
 dt=math.clamp(dt,0,.25)
 for id,retired in pairs(self.retired) do
  if now>=retired.expires then self.retired[id]=nil end
 end
 local target=voiceActive and self.settings.VoiceDuck or 1
 self.duck+=(target-self.duck)*(1-math.exp(-dt*(voiceActive and 30 or 5)))
 for id,entry in pairs(self.entries) do
  if not entry.stopped and (now-entry.lastPulse>=self.settings.Timeout or now-entry.started>=self.settings.MaxLifetime) then
   entry.stopped=math.min(entry.lastPulse+self.settings.Timeout,entry.started+self.settings.MaxLifetime)
  end
  if entry.stopped and now-entry.stopped>=self.settings.FadeOut then self:Remove(id,now) end
 end
 local budget=self.level=="LOW" and self.settings.LowVolume or self.settings.TotalVolume
 -- Louder listening must not raise the old voice-active feedback ceiling.
 if voiceActive then budget=math.min(budget,self.settings.LowVolume) end
 local audible=0
 for _,entry in pairs(self.entries) do
  entry.audible=(not entry.distance or entry.distance<=self.settings.Range)
   and (not self.canMix or self.canMix(entry.sound,entry.stopped~=nil,math.max(0,now-entry.started),
    entry.lastPulse,now-entry.lastPulse))
  if entry.audible then audible+=1 end
 end
 local gain=calibrating and 0 or budget/math.max(1,audible)*self.duck
 for _,entry in pairs(self.entries) do
  local age=math.max(0,now-entry.started)
  local envelope=math.clamp(age/self.settings.FadeIn,0,1)
  local pitch=1 -- preserve the supplied recording's pitch and timing
  if entry.stopped then
   local release=math.clamp((now-entry.stopped)/self.settings.FadeOut,0,1)
   envelope*=1-release
  end
  self.update(entry.sound,entry.position,(entry.audible and gain or 0)*envelope*(entry.isLocal and self.settings.LocalMultiplier or 1),pitch,entry.stopped~=nil,age,entry.distance)
 end
end
function Mix:Destroy()
 if self.destroyed then return end
 self.destroyed=true;self:Clear()
end
return Mix

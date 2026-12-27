local SoundService=game:GetService("SoundService")
local Content=game:GetService("ContentProvider")
local Settings=require(game:GetService("ReplicatedStorage").Shared.BossAudioConfig)
local Mix=require(script.Parent:WaitForChild("CueAudioMix"))
local audioPosition=require(script.Parent:WaitForChild("CombatAudioPosition"))
local Audio={}
local function finite(n)return type(n)=="number" and n==n and math.abs(n)<math.huge end
function Audio.new(player)
 local destroyed=false;local emitters={}
 local group=Instance.new("SoundGroup");group.Name="QuietBossAttacks";group.Volume=Settings.GroupVolume;group.Parent=SoundService
 local eq=Instance.new("EqualizerSoundEffect");eq.LowGain=-3;eq.MidGain=-2;eq.HighGain=-3;eq.Parent=group
 local function available(kind)
  local emitter=emitters[Settings.Asset(kind)]
  if emitter and not emitter.busy and emitter.sound.IsLoaded then return emitter end
 end
 local pulse
 local function create(kind,position)
  local emitter=available(kind)
  if not emitter then return nil end
  emitter.busy=true
  local sound=emitter.sound
  sound.Name="Boss"..kind;sound.PlaybackSpeed=Settings.Speed(kind)
  if pulse then sound.PlaybackSpeed*=pulse.rate or 1 end
  sound.TimePosition=0
  return {emitter=emitter,anchor=emitter.anchor,position=position,sound=sound,kind=kind,interval=not pulse and Settings.BeatInterval(kind),beat=-1,
   trim=Settings.Trim(kind),impact=kind:find("_impact_",1,true)~=nil}
 end
 local function release(handle)
  local sound=handle.sound
  sound.Volume=0;sound:Stop();sound.TimePosition=0
  sound.Name="BossCuePreload"
  handle.emitter.busy=false
 end
 local function dispose(emitter)
  emitter.sound:Destroy()
  if emitter.anchor then emitter.anchor:Destroy() end
 end
 local function playCue(handle,age)
  local sound=handle.sound
  local volume=sound.Volume
  if handle.interval then
   if handle.beatEnds and age>=handle.beatEnds then sound:Stop();handle.beatEnds=nil end
   local beat=math.min(2,math.floor((age+.000001)/handle.interval))
   local timely=age-beat*handle.interval<=.08 and (not handle.lastAge or age-handle.lastAge<=.12)
   handle.lastAge=age
   if beat>handle.beat and (not timely or sound.IsLoaded) then
    handle.beat=beat
    if timely and volume>0 then
     if handle.beatEnds then sound:Stop() end
     sound.TimePosition=0;sound:Play();handle.beatEnds=age+.18
    end
   end
  elseif not handle.started and volume>0 and age<=.08 and sound.IsLoaded then
   handle.started=true;sound:Play()
  end
 end
 local mix=Mix.new(Settings,create,function(handle,volume,age)
  -- A tail must never swell when speech ends or another voice expires.
  if handle.impact then
   handle.ceiling=math.min(handle.ceiling or volume,volume)
   volume=handle.ceiling
  end
  local trim=handle.trim
  if trim then
   volume*=trim.gain
   if trim.fade then volume*=math.clamp((trim.hold-age)/trim.fade,0,1) end
  end
  handle.sound.Volume=volume
 end,release)
 local baseStep=mix.Step
 function mix:Step(now,dt)
  baseStep(self,now,dt)
  if self.destroyed or not finite(now) or not finite(dt) then return end
  if #self.entries==0 then return end
  local character=player and player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  for _,entry in ipairs(self.entries)do
   local handle=entry.handle
   if handle.anchor then
    local distance=root and vector.magnitude(handle.position-root.Position)
    handle.anchor.Position=audioPosition(workspace.CurrentCamera,handle.position,distance,Settings.Range)
   end
   playCue(handle,now-entry.started)
  end
 end
 local basePlay=mix.Play
 function mix:Play(kind,now,position,rhythm)
  local cue=Settings.Cues[kind]
  if not self.destroyed and self.enabled and not self.suppressed and cue and position and available(kind)
   and finite(now)
   and (not self.lastPlayed[kind] or now-self.lastPlayed[kind]>=cue.Cooldown)
   and kind:find("_tell_",1,true) and #self.entries>=Settings.Limit then
   -- Preserve warning intelligibility: replace one decorative impact, never another tell.
   for i,entry in ipairs(self.entries)do
    if entry.handle.kind:find("_impact_",1,true) then self.destroy(entry.handle);table.remove(self.entries,i);break end
   end
  end
  -- Mix creates and starts one handle synchronously. A deadline-driven tap
  -- takes a short lease with the normal fade and cannot start a second clock.
  pulse=rhythm
  local accepted=basePlay(self,kind,now,position)
  pulse=nil
  if accepted then
   local entry=self.entries[#self.entries]
   local trim=entry.handle.trim
   if rhythm then entry.expires=now+(rhythm.hold or .16)
   elseif trim and trim.hold then entry.expires=now+trim.hold end
  end
  return accepted
 end
 function mix:CancelTell(id,all)
  for i=#self.entries,1,-1 do
   local entry=self.entries[i]
   local prefix=id..(all and "_" or "_tell_")
   if entry.handle.kind:sub(1,#prefix)==prefix then self.destroy(entry.handle);table.remove(self.entries,i) end
  end
 end
 local destroy=mix.Destroy
 function mix:Destroy()
  if self.destroyed then return end
  destroyed=true
  destroy(self)
  for _,emitter in pairs(emitters) do dispose(emitter) end
  table.clear(emitters);group:Destroy()
 end
 -- One preloaded voice per asset. If two cues need it simultaneously, keep
 -- the active lease and drop the new cue. Never queue a missed cue for later.
 local assets={}
 for kind,cue in pairs(Settings.Cues)do
  local asset=Settings.Asset(kind)
  if asset then assets[asset]=cue end
 end
 for asset,cue in pairs(assets)do task.spawn(function()
  if destroyed then return end
  local parent=SoundService;local anchor
  if cue.Spatial then
   anchor=Instance.new("Part");anchor.Name="LocalBossAudio"
   anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false
   anchor.CastShadow=false;anchor.Transparency=1;anchor.Size=Vector3.one;anchor.Parent=workspace
   parent=anchor
  end
  local sound=Instance.new("Sound");sound.Name="BossCuePreload";sound.SoundId=asset
  sound.Looped=false;sound.Volume=0;sound.PlayOnRemove=false
  sound.RollOffMode=Enum.RollOffMode.InverseTapered
  sound.RollOffMinDistance=Settings.NearDistance;sound.RollOffMaxDistance=Settings.Range
  sound.SoundGroup=group;sound.Parent=parent
  local emitter={sound=sound,anchor=anchor,busy=true}
  emitters[asset]=emitter
  for attempt=1,3 do
   if destroyed then return end
   if not sound.IsLoaded then pcall(function() Content:PreloadAsync({sound}) end) end
   if destroyed then return end
   if sound.IsLoaded then emitter.busy=false;return end
   if attempt<3 then task.wait(attempt)end
  end
  emitters[asset]=nil;dispose(emitter)
 end)end
 return mix
end
return Audio

local SoundService=game:GetService("SoundService")
local Content=game:GetService("ContentProvider")
local Settings=require(game:GetService("ReplicatedStorage").Shared.BossAudioConfig)
local hasBank,bank=pcall(function()return require(game:GetService("ReplicatedStorage").Shared.SoundBank)end)
local Mix=require(script.Parent:WaitForChild("CueAudioMix"))
local audioPosition=require(script.Parent:WaitForChild("CombatAudioPosition"))
local Audio={}
local function finite(n)return type(n)=="number" and n==n and math.abs(n)<math.huge end
function Audio.new(player)
 local destroyed=false;local emitters={}
 local bankAssets={}
 local group=Instance.new("SoundGroup");group.Name="QuietBossAttacks";group.Volume=Settings.GroupVolume;group.Parent=SoundService
 local eq=Instance.new("EqualizerSoundEffect");eq.LowGain=-3;eq.MidGain=-2;eq.HighGain=-3;eq.Parent=group
 local function available(kind)
  local emitter=emitters[Settings.Asset(kind)]
  local preferred=emitters[bankAssets[kind]]
  -- Preload both independently. A late load may only affect the next
  -- attack, and neither source may overlap a lease on its counterpart.
  if preferred then
   if preferred.leased or (emitter and emitter.leased) then return end
   if not preferred.busy and preferred.sound.IsLoaded and preferred.sound.TimeLength>0 then return preferred,true end
  end
  if emitter and not emitter.busy and emitter.sound.IsLoaded then return emitter end
 end
 local pulse,ordinal
 local function create(kind,position)
  local emitter,authored=available(kind)
  if not emitter then return nil end
  emitter.busy=true;emitter.leased=true
  local sound=emitter.sound
  sound.Name="Boss"..kind
  sound.PlaybackSpeed=if authored then (if kind:sub(-1)=="2" then 1.04 else 1) else Settings.Speed(kind)
  if pulse then sound.PlaybackSpeed*=pulse.rate or 1 end
  local trim=if authored then Settings.BankTrim else Settings.Trim(kind)
  local filter=emitter.filter
  if trim then
   filter.LowGain=trim.eq[1];filter.MidGain=trim.eq[2];filter.HighGain=trim.eq[3]
   filter.Enabled=true
  end
  sound.TimePosition=if trim and trim.skip and sound.TimeLength>trim.skip+.14 then trim.skip else 0
  local strength=pulse and pulse.accents and pulse.accents[ordinal] or 1
  return {emitter=emitter,anchor=emitter.anchor,position=position,sound=sound,kind=kind,interval=not authored and not pulse and Settings.BeatInterval(kind),beat=-1,
   trim=trim,strength=strength,impact=kind:find("_impact_",1,true)~=nil,baseSpeed=sound.PlaybackSpeed}
 end
 local function release(handle)
  local sound=handle.sound
  sound.Volume=0;sound:Stop();sound.TimePosition=0
  sound.Name="BossCuePreload"
  handle.emitter.filter.Enabled=false
  handle.emitter.busy=false;handle.emitter.leased=false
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
   volume*=trim.gain*handle.strength
   -- Preserve the attack, then pitch the body down into a shorter tail.
   -- No extra voices or inferred hits. Reused emitters reset in create().
   if trim.drop and age>.06 then
    local t=math.clamp((age-.06)/.18,0,1)
    local fall=t*(2-t)
    if handle.fall~=fall then
     handle.fall=fall
     handle.sound.PlaybackSpeed=handle.baseSpeed*(1-trim.drop*fall)
     handle.emitter.filter.HighGain=trim.eq[3]-trim.damp*fall
    end
    volume*=1-.24*t
   end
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
 function mix:Play(kind,now,position,rhythm,index)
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
  pulse,ordinal=rhythm,index
  local accepted=basePlay(self,kind,now,position)
  pulse,ordinal=nil,nil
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
  local preferred=hasBank and Settings.BankImpact(kind,bank)
  if preferred then bankAssets[kind]=preferred;assets[preferred]=cue end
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
  local filter=Instance.new("EqualizerSoundEffect")
  filter.Enabled=false;filter.Parent=sound
  local emitter={sound=sound,anchor=anchor,busy=true,filter=filter}
  emitters[asset]=emitter
  if sound.IsLoaded and sound.TimeLength>0 then emitter.busy=false;return end
  for attempt=1,3 do
   if destroyed then return end
   local success=false
   local ok=pcall(function()
    Content:PreloadAsync({sound},function(_,status) success=status==Enum.AssetFetchStatus.Success end)
   end)
   if destroyed then return end
   if ok and success and sound.IsLoaded and sound.TimeLength>0 then emitter.busy=false;return end
   if attempt<3 then task.wait(attempt)end
  end
  emitters[asset]=nil;dispose(emitter)
 end)end
 return mix
end
return Audio

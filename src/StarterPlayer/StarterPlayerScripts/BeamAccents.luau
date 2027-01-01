-- An air sweep at launch, using a zero-crossing region in the same bundled
-- noise tail as the starter. No button sample or initial impact transient.
local SoundService=game:GetService("SoundService")
local bank
if typeof(game)=="Instance" then
 local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
 local module=shared:WaitForChild("SoundBank",5)
 if module then bank=require(module) end
end
local project=require(script.Parent:WaitForChild("CombatAudioPosition"))
local Accents={}
Accents.__index=Accents
local RANGE=48
local GRAIN=NumberRange.new(.5090930,.6034921)
local function arc(peak,settle,rise,fall,flutter,windows)
 return {first=peak*.62,peak=peak,last=settle,rise=rise,fall=fall,flutter=flutter,
  low=settle>.85 and -5 or -1,mid=-3,high=peak>2.7 and -12 or -8,
  offset=GRAIN.Min,windows=windows,life=windows[#windows][2]}
end
local profiles={
 [1]=arc(2.35,.84,.056,4.75,12,{{0,.24,.22}}),
 [10]=arc(2.60,.78,.080,6.5,9,{{0,.26,.31}}),
 [20]=arc(2.62,1.28,.145,5,7,{{0,.164,.71},{.14,.28,.46,.56}}),
 [30]=arc(2.97,.72,.045,9,17,{{0,.10,.34},{.112,.238,.20}}),
 [40]=arc(1.74,.54,.052,9,6,{{0,.245,.21},{.184,.28,.46,.23}}),
 [50]=arc(3.22,1.25,.055,4.5,14,{{0,.14,.28},{.08,.27,.30,.7}}),
 [60]=arc(1.94,.67,.093,6.8,8,{{0,.182,.56,.74},{.178,.277,.32,.45}}),
 [70]=arc(2.64,.64,.040,7.2,19,{{0,.075,.31},{.085,.16,.31},{.17,.27,.19}}),
 [80]=arc(2.35,.44,.185,9,6,{{0,.284,.77}}),
 [90]=arc(3.46,1.12,.048,6,18,{{0,.165,.22},{.096,.28,.38,.66}}),
 [100]=arc(2.88,.52,.082,4.6,13,{{0,.29,.3}}),
}
local counter=arc(1.96,.87,.216,8,7,{{.035,.29,.68,.7}})
-- One dry, silent source per mapped tier. Only a live slot may borrow it.
-- Never queue Play on a pending asset or start from an asynchronous callback.
local function prepare()
 local slots={}
 if not bank then return slots end
 for level in profiles do
  local uri=bank.asset(string.format("beam%03d",level))
  if uri then
   local sound=Instance.new("Sound")
   sound.Name="PreparedBeamAccent";sound.Volume=0;sound.Looped=false;sound.PlayOnRemove=false
   sound.RollOffMode=Enum.RollOffMode.InverseTapered
   sound.RollOffMinDistance=7;sound.RollOffMaxDistance=RANGE
   sound.SoundId=uri;sound.Parent=SoundService
   slots[level]=sound
  end
 end
 return slots
end
-- Cover and dodge are short, separate gameplay confirmations.
local function tap(offset,first,last,low,mid,high,window)
 return {offset=offset,first=first,last=last,low=low,mid=mid,high=high,windows={window},life=window[2]}
end
local interruptions={
 SustainedCover=tap(.039,.79,.56,0,-9,-24,{0,.126,.07}),
 SustainedEvaded=tap(.175,1.12,2.55,-25,-8,0,{0,.165,.65}),
}
local function voice(feedback)
 local sound=Instance.new("Sound")
 sound.Name="BeamAccent";sound.Volume=0
 if feedback then
  sound.SoundId="rbxasset://sounds/impact_explosion_03.mp3"
 else
  sound.SoundId="rbxasset://sounds/impact_explosion_03.mp3"
  sound.PlaybackRegionsEnabled=true
  sound.PlaybackRegion=GRAIN;sound.LoopRegion=GRAIN;sound.Looped=true
  local grit=Instance.new("DistortionSoundEffect")
  grit.Level=.055;grit.Parent=sound
  local phase=Instance.new("FlangeSoundEffect")
  phase.Depth=.47;phase.Mix=.32;phase.Rate=2.3;phase.Parent=sound
 end
 sound.RollOffMode=Enum.RollOffMode.InverseTapered
 sound.RollOffMinDistance=7
 sound.RollOffMaxDistance=RANGE
 sound.Parent=SoundService
 local eq=Instance.new("EqualizerSoundEffect")
 eq.Parent=sound
 return {sound=sound,eq=eq}
end
local function silence(v)
 if v.profile then
  if v.onset then v.onset.envelope=0;v.onset=nil end
  v.sound.Volume=0
  v.sound:Stop()
  if v.fallback then
   v.sound.Parent=SoundService
   v.sound=v.fallback;v.fallback=nil
  end
  v.held=nil
  v.release=nil
  v.profile=nil
  v.id=nil
 end
end
local function start(v,id,sequence,now,profile,position,localCast,sample)
 silence(v)
 if position and not v.anchor then
  local anchor=Instance.new("Part")
  anchor.Name="LocalAccent"
  anchor.Anchored=true
  anchor.CanCollide=false
  anchor.CanQuery=false
  anchor.CanTouch=false
  anchor.CastShadow=false
  anchor.Transparency=1
  anchor.Size=Vector3.one
  anchor.Position=position
  anchor.Parent=workspace
  v.anchor=anchor
  v.sound.Parent=anchor
 end
 if position then v.anchor.Position=position end
 if sample and sample.Parent==SoundService and sample.IsLoaded and sample.TimeLength>0 then
  sample.Parent=v.anchor
  if sample.IsLoaded then
   v.fallback=v.sound;v.sound=sample
  else sample.Parent=SoundService end
 end
 if not v.sound.IsLoaded then return end
 v.id,v.sequence,v.started,v.profile,v.localCast=id,sequence,now,profile,localCast
 if not v.fallback then v.eq.LowGain,v.eq.MidGain,v.eq.HighGain=profile.low,profile.mid,profile.high end
 v.sound.PlaybackSpeed=v.fallback and 1 or profile.first
 v.sound.Volume=0
 v.sound.TimePosition=v.fallback and 0 or profile.offset
 v.sound:Play()
end
local function render(v,now,gain)
 local p=v.profile
 if not p then return end
 local age=now-v.started
 if v.fallback then
  local remaining=v.sound.TimeLength-age
  if age<0 or remaining<=0 or gain<=0 or not v.sound.IsPlaying then silence(v);return end
  local envelope=math.clamp(math.min(age/.012,remaining/.05),0,1)
  v.sound.Volume=gain*envelope
  if v.onset then v.onset.envelope=envelope*math.max(0,1-age/.18) end
  return
 end
 if v.release then
  local left=1-(now-v.release)/.065
  if left<=0 or gain<=0 then silence(v);return end
  v.sound.PlaybackSpeed=v.releaseSpeed*(.69+.31*left)
  v.sound.Volume=math.min(v.sound.Volume,math.min(v.releaseGain,gain)*left)
  return
 end
 local held=v.held
 if held and (held.stopped or not held.audible or not held.sound.usingFallback or not held.sound.sound.IsPlaying) then
  held=nil
 end
 if age<0 or age>=p.life and not held or gain<=0 then silence(v);return end
 local envelope=0
 for _,window in p.windows do
  local t=(age-window[1])/(window[2]-window[1])
  if t>=0 and t<1 then
   local peak=window[3]
   local amp=t<peak and t/peak or (1-t)/(1-peak)
   if p.peak then amp=amp*amp*(3-2*amp) end
   envelope=math.max(envelope,amp*(window[4] or 1))
  end
 end
 if v.onset then v.onset.envelope=envelope end
 if p.peak then
  local rise=math.min(1,age/p.rise)
  local drop=math.exp(-math.max(0,age-p.rise)*p.fall)
  local ripple=math.sin(2*math.pi*(p.flutter*age+.12*math.sin(11*age)))
  local drift=math.sin(2*math.pi*(3.4*age+.3*math.sin(6*age)))
  v.sound.PlaybackSpeed=(p.last+(p.peak-p.last)*drop)*(.62+.38*rise)
   *(1+.014*ripple-.016*drift-.019*math.sin(13*age))
  if held then
   local air=.34+.38*math.exp(-age*2.4)
   envelope=math.max(envelope,air*math.min(1,age/.067)*(.94+.06*ripple))
  end
 else
  v.sound.PlaybackSpeed=p.first+(p.last-p.first)*(age/p.life)
 end
 v.sound.Volume=gain*envelope
end
function Accents.new(beam,gameplay)
 -- Three positional voices shared by all casts and one reserved feedback cue.
 local self=setmetatable({beam=beam,gameplay=gameplay,voices={voice(),voice(),voice()},
  feedback=voice(true),seen={},interruptions={},samples=prepare()},Accents)
 if next(self.samples) then
  local ok,content=pcall(function() return game:GetService("ContentProvider") end)
  if ok and content and type(content.PreloadAsync)=="function"
   and type(task)=="table" and type(task.spawn)=="function" then
   local preload={}
   for _,sound in self.samples do table.insert(preload,sound) end
   task.spawn(function()
    if self.destroyed then return end
    pcall(function() content:PreloadAsync(preload) end)
   end)
  end
 end
 return self
end
function Accents:Pulse(id,now,pos,localCast,level,distance,sequence)
 if self.destroyed or not id or type(sequence)~="number" or type(level)~="number"
  or not (level>=1 and level<=100) or not pos or type(distance)~="number" then return end
 if self.beam.Accepts and not self.beam:Accepts(id,now,sequence) then return end
 local old=self.seen[id]
 if old and old.sequence==sequence then
  old.expires=now+5
  -- The held mixer can admit a voice after unmuting or entering its range.
  -- Reapply the original tier idempotently, never a late transient.
  if self.beam.SetBeamTier then self.beam:SetBeamTier(id,sequence,old.tier) end
  for _,v in self.voices do
   if v.id==id then
    if distance>RANGE then silence(v)
    else v.anchor.Position=project(workspace.CurrentCamera,pos,distance,RANGE) end
   end
  end
  return
 end
 self:Stop(id,now,old and old.sequence)
 local tier=math.max(1,math.floor(level/10)*10)
 self.seen[id]={sequence=sequence,expires=now+5,tier=tier}
 if not self.beam.enabled or self.gameplay.suppressed or not (distance>=0 and distance<=RANGE) then
  if self.beam.SetBeamTier then self.beam:SetBeamTier(id,sequence,tier) end
  return
 end
 local count=tier==100 and distance<=24 and 2 or 1
 local origin=project(workspace.CurrentCamera,pos,distance,RANGE)
 local onset
 for layer=1,count do
  local slot
  for _,v in self.voices do
   if not v.profile or v.release or (v.fallback and now-v.started>=v.sound.TimeLength)
    or not v.fallback and (not v.held or not v.held.sound.usingFallback) and now-v.started>=v.profile.life then slot=v;break end
   if localCast and not v.localCast then slot=v end
  end
  if not slot then break end
  start(slot,id,sequence,now,layer==1 and profiles[tier] or counter,origin,localCast,layer==1 and self.samples[tier])
  if layer==1 and slot.profile then
   -- One signal per cast. Reusing a pooled voice must never duck an old beam.
   onset={sound=slot.sound,envelope=0}
   slot.onset=onset
   local entry=self.beam.entries and self.beam.entries[id]
   if entry and entry.sequence==sequence then slot.held=entry end
   if slot.fallback then break end -- the authored launch already contains its full stack
  end
 end
 if self.beam.SetBeamTier then self.beam:SetBeamTier(id,sequence,tier,onset) end
end
function Accents:Interrupt(kind,sequence,now)
 local profile=interruptions[kind]
 if self.destroyed or not profile or type(sequence)~="number" or self.interruptions[kind]==sequence then return end
 self.interruptions[kind]=sequence
 if not self.gameplay.enabled or self.gameplay.suppressed then return end
 start(self.feedback,kind,sequence,now,profile)
end
function Accents:Step(now)
 if self.destroyed then return end
 for id,cast in pairs(self.seen) do if now>=cast.expires then self.seen[id]=nil end end
 local active=0
 for _,v in self.voices do if v.profile then active+=1 end end
 local quiet=self.gameplay.voiceActive or self.beam.voiceHeld
 local gain=(quiet or self.beam.level=="LOW") and .026 or .044
 gain*=self.beam.warningGain or 1
 if quiet then gain*=.4 end
 if not self.beam.enabled or self.gameplay.suppressed then gain=0 end
 for _,v in self.voices do
  if v.held and self.beam.entries[v.id]~=v.held then silence(v) end
  render(v,now,gain/math.max(1,active))
 end
 local feedback=self.gameplay.enabled and not self.gameplay.suppressed
 render(self.feedback,now,feedback and (quiet and .012 or .035) or 0)
end
function Accents:Stop(id,now,sequence)
 for _,v in self.voices do
  if v.id==id and v.sequence==sequence and not v.release then
   if not v.fallback and v.held and v.held.sound.usingFallback and v.sound.Volume>0 then
    v.release=now;v.releaseSpeed=v.sound.PlaybackSpeed;v.releaseGain=v.sound.Volume
   else silence(v) end
  end
 end
end
function Accents:Remove(id,now)
 if not now then self.seen[id]=nil end
 for _,v in self.voices do if v.id==id then silence(v) end end
end
function Accents:Clear(keepCasts)
 for _,v in self.voices do silence(v) end
 silence(self.feedback)
 if not keepCasts then table.clear(self.seen) end
 table.clear(self.interruptions)
end
function Accents:Destroy()
 if self.destroyed then return end
 self.destroyed=true
 self:Clear()
 for _,v in self.voices do
  v.sound:Destroy()
  if v.anchor then v.anchor:Destroy() end
 end
 self.feedback.sound:Destroy()
 for _,sample in self.samples do sample:Destroy() end
 table.clear(self.samples)
end
return Accents

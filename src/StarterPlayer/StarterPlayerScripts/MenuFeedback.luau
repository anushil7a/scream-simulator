-- One local UI voice. UI inputs and confirmed outcomes have distinct envelopes.
-- Overrides are full content URIs for verified short one-shots only.
local overrides={Navigate="",Action="",Back=""}
local bank=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("SoundBank"))
local fallback="rbxasset://sounds/action_footsteps_plastic.mp3"
-- Two isolated transients in the bundled plastic recording. Stop in the
-- quiet tail, well before the next step. Back has the softer heel sound.
local clips={
 Navigate={.035,.125,1.36,.108,1},
 Action={.035,.125,1.68,.126,1.07},
 Back={.129,.265,1.13,.202,1},
}
local quiet={Cast=true,Dodge=true,Sprint=true,FlightUp=true,FlightDown=true,
 TestBeam=true,Talk=true,GameplayAudio=true,MenuClicks=true,WorldMusic=true,
 AttackAudio=true,Volume=true,ClaimDailySignal=true}
local navigation={ShopToggle=true,PassesToggle=true,QuestsToggle=true,DailyGift=true,
 MiniMap=true,TestToggle=true,Rewards=true,OpenBeamGear=true,OpenParty=true}
local back={Close=true,BackstageHome=true,CancelTester=true,ClearGuide=true,ActiveQuestAction=true}
local soft={HudSize=true,CompactHUDMode=true}
-- The dashboard tile and the resulting tab represent one destination.
local destinations={}
for _,tab in {"Style","Quests","Screams","Map","Shop","Settings"} do
 destinations[tab]=tab;destinations["Open"..tab]=tab
end
local Menu={}
Menu.__index=Menu

function Menu.new(gameplay,mic,gui)
 local service=game:GetService("SoundService")
 local group=Instance.new("SoundGroup")
 group.Name="MenuFeedback";group.Volume=1;group.Parent=service
 local filter=Instance.new("EqualizerSoundEffect")
 filter.LowGain=-3;filter.MidGain=-1;filter.HighGain=-6;filter.Parent=group
 local self=setmetatable({enabled=true,group=group,gameplay=gameplay,mic=mic,
  gui=gui,voices={},originals={},sources={},lastAt=-math.huge},Menu)
 local function voice(name,asset,clip)
  local sound=Instance.new("Sound")
  sound.Name="Menu"..name;sound.SoundGroup=group
  sound.Looped=false;sound.PlayOnRemove=false;sound.Volume=0
  if clip then
   sound.PlaybackRegionsEnabled=true
   sound.PlaybackRegion=NumberRange.new(clip[1],clip[2])
   sound.PlaybackSpeed=clip[3]
  end
  sound.SoundId=asset
  sound.Parent=service
  return sound
 end
 -- Retain each stock slice while the original resolves. The two forward
 -- actions use one pooled choose sample at different playback speeds.
 local choose,backAsset=bank.asset("choose"),bank.asset("back")
 local fit=bank.asset("gear")
 if type(fit)=="string" and fit~="" then
  self.sources[fit]=voice("Fit",fit)
  self.originals.Equip=self.sources[fit]
 end
 for kind,clip in clips do
  self.voices[kind]=voice(kind,fallback,clip)
  local asset=if kind=="Back" then backAsset else choose
  if overrides[kind]~="" then asset=overrides[kind] end
  if type(asset)=="string" and asset~="" then
   self.sources[asset]=self.sources[asset] or voice(kind=="Back" and "Return" or "Choose",asset)
   self.originals[kind]=self.sources[asset]
  end
 end
 if next(self.sources) then
  local ok,content=pcall(function() return game:GetService("ContentProvider") end)
  if ok and content and type(content.PreloadAsync)=="function"
   and type(task)=="table" and type(task.spawn)=="function" then
   local preload={}
   for _,sound in self.sources do table.insert(preload,sound) end
   task.spawn(function()
    if self.destroyed then return end
    pcall(function() content:PreloadAsync(preload) end)
   end)
  end
 end
 return self
end

function Menu:Clear()
 if self.current then self.current:Stop();self.current=nil end
 self.focusing=false
end
function Menu:SetEnabled(on)
 self.enabled=on==true
 if not self.enabled then self:Clear() end
end
local function muted(self)
 return self.destroyed or not self.enabled or not self.gameplay.enabled or self.gameplay.suppressed
  or self.gui.MenuIsOpen or self.mic.phase~=nil or self.gameplay.warningHold
end
-- A downward rejection, a light ready tick and a brighter gear answer.
-- All three share the same single playback slot. No deferred playback.
local answers={
 Equip={"Equip",1.22,.048,.32},
 Error={"Back",.67,.034,.75},
 Ready={"Navigate",1.73,.023,.7},
}
function Menu:Respond(kind,now)
 local recipe=answers[kind]
 if not recipe or muted(self) or self.gameplay.voiceActive or self.mic.ready and self.mic.power>.12 then return end
 if self.lastAnswer==kind and now-self.answerAt<recipe[4] then return end
 if kind=="Ready" and (now-self.lastAt<.48 or self.gameplay.entries and #self.gameplay.entries>0) then return end
 local sound=self.originals[recipe[1]]
 if not sound or not sound.IsLoaded or sound.TimeLength<=0 or sound.TimeLength>.32 then return end
 self:Clear()
 self.lastAnswer=kind;self.answerAt=now;self.lastInput=now;self.lastAt=now
 self.current=sound
 sound.TimePosition=0;sound.PlaybackSpeed=recipe[2];sound.Volume=recipe[3]
 sound:Play()
end
function Menu:Focus(name,now)
 local target=destinations[name]
 if not target or muted(self) or self.gameplay.voiceActive or self.mic.ready and self.mic.power>.12 then return end
 -- Leading edge only. Sweeping through several tiles extends the quiet
 -- window without queuing a sound, starting a timer or debouncing Play.
 local gap=now-(self.lastHover or -math.huge)
 self.lastHover=now
 if gap<.28 or now-(self.lastInput or -math.huge)<.28
  or self.focusTarget==target and now-self.focusAt<.75 then return end
 local cues=self.gameplay.settings and self.gameplay.settings.Cues
 if cues and self.gameplay.entries then
  for _,entry in self.gameplay.entries do
   if entry.cue==cues.DailyClaim or entry.cue==cues.Receipt or entry.cue==cues.GearReceipt
    or entry.cue==cues.BeamUnlock or entry.cue==cues.LevelUp then return end
  end
 end
 -- A shorter, lighter ceramic touch from the pooled recording. Skip
 -- missing/late samples rather than using a footstep as a hover sound.
 local sound=self.originals.Navigate
 if not sound or not sound.IsLoaded or sound.TimeLength<=0 or sound.TimeLength>.18 then return end
 self:Clear()
 self.focusTarget=target;self.focusAt=now;self.focusing=true
 sound.PlaybackSpeed=1.24;sound.TimePosition=0;sound.Volume=.012
 self.current=sound;sound:Play()
end
function Menu:Play(name,closing,now,pending)
 if self.destroyed then return end
 self.lastInput=now
 if self.focusing then self:Clear() end
 name=name or "ShopToggle"
 if muted(self) or quiet[name] or name:sub(1,9)=="QuickSlot" then return end
 local kind=(closing or back[name]) and "Back" or (navigation[name] or destinations[name]) and "Navigate" or "Action"
 -- No deferred playback. A late load must never sound like a later input.
 local original=self.originals[kind]
 local custom=original and original.IsLoaded
 local sound=custom and original or self.voices[kind]
 if not sound.IsLoaded or now-self.lastAt<.135 or self.lastName==name and now-self.lastAt<.32 then return end
 self:Clear()
 local clip=clips[kind]
 local gentle=kind=="Action" and soft[name]
 if custom then sound.PlaybackSpeed=gentle and .94 or clip[5] end
 sound.TimePosition=custom and 0 or clip[1]
 local speech=self.mic.ready and self.mic.power>.12
 local gain=pending and .024 or kind=="Navigate" and .029 or kind=="Back" and .030 or .044
 sound.Volume=(custom and gain or clip[4]*.69)*(speech and .32 or 1)*(gentle and .64 or 1)
 self.current=sound
 self.lastName=name;self.lastAt=now
 sound:Play()
end
function Menu:Destroy()
 if self.destroyed then return end
 self.destroyed=true;self:Clear()
 for _,sound in self.voices do sound:Destroy() end
 for _,sound in self.sources do sound:Destroy() end
 self.group:Destroy()
end
return Menu

-- Private, nonspatial UI voice. No purchase, claim or gameplay acknowledgement.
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
 MiniMap=true,TestToggle=true,Style=true,Quests=true,Screams=true,Shop=true,Map=true,
 Settings=true,Rewards=true,OpenBeamGear=true,OpenParty=true}
local back={Close=true,CancelTester=true,ClearGuide=true,ActiveQuestAction=true}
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
 for kind,clip in clips do
  self.voices[kind]=voice(kind,fallback,clip)
  local asset=if kind=="Back" then backAsset else choose
  if overrides[kind]~="" then asset=overrides[kind] end
  if type(asset)=="string" and asset~="" then
   self.sources[asset]=self.sources[asset] or voice(kind=="Back" and "Return" or "Choose",asset)
   self.originals[kind]=self.sources[asset]
  end
 end
 return self
end

function Menu:Clear()
 if self.current then self.current:Stop();self.current=nil end
end
function Menu:SetEnabled(on)
 self.enabled=on==true
 if not self.enabled then self:Clear() end
end
function Menu:Play(name,closing,now)
 name=name or "ShopToggle"
 if self.destroyed or not self.enabled or not self.gameplay.enabled
  or self.gui.MenuIsOpen or self.mic.phase~=nil or quiet[name] or name:sub(1,9)=="QuickSlot" then return end
 local kind=(closing or back[name]) and "Back" or navigation[name] and "Navigate" or "Action"
 -- No deferred playback. A late load must never sound like a later input.
 local original=self.originals[kind]
 local custom=original and original.IsLoaded
 local sound=custom and original or self.voices[kind]
 if not sound.IsLoaded or now-self.lastAt<.135 or self.lastName==name and now-self.lastAt<.32 then return end
 self:Clear()
 local clip=clips[kind]
 if custom then sound.PlaybackSpeed=clip[5] end
 sound.TimePosition=custom and 0 or clip[1]
 local speech=self.mic.ready and self.mic.power>.12
 sound.Volume=(custom and .052 or clip[4])*(speech and .32 or 1)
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

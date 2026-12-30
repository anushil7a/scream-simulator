-- Arcade gameplay only. The chart owns the rhythm. Nothing schedules
-- playback, and a missing sound can never delay an input or replay later.
local bank=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("SoundBank"))
local service=game:GetService("SoundService")
local content=game:GetService("ContentProvider")
local player=game:GetService("Players").LocalPlayer
local Audio={}
Audio.__index=Audio

-- Each lane has its own texture, even on a mono speaker. The bank attacks
-- and tails are already faded. Short bundled regions cover cold/denied IDs.
local fallback={
    thump={"action_jump_land.mp3",.041,.192},
    brush={"impact_water.mp3",.64,.81},
    latch={"action_get_up.mp3",.159,.315},
    lift={"action_jump.mp3",.02,.19},
}
local lanes={
    {source="landing",backup="thump",rate=1.34},
    {source="sprint",backup="brush",rate=1.02},
    {source="gear",backup="latch",rate=1.28},
    {source="jump",backup="lift",rate=1.17},
}
local responses={
    go={source="dodge",backup="brush",rate=1.08},
    perfect={source="gear",backup="latch",rate=1.56},
    good={source="landing",backup="thump",rate=1.62},
    miss={source="board_off",backup="thump",rate=.93,soft=true},
    finish={source="board",backup="lift",rate=1.2},
    record={source="daily",backup="latch",rate=1.06},
}
-- Vary the force of successive answers, keeping the lane identities fixed.
local strength={.48,.435,.46,.42}

function Audio:Clear()
    for _,sound in self.active do sound:Stop() end
    table.clear(self.active)
    self.strike=0
end

local function mix(self)
    if self.destroyed then return false end
    -- These attributes mirror Game sounds and both microphone calibration
    -- phases. An uninitialized preference must never produce a startup cue.
    if player:GetAttribute("BossAudioEnabled")~=true or player:GetAttribute("BossAudioSuppressed")~=false then
        self.group.Volume=0
        self:Clear()
        return false
    end
    local quiet=player:GetAttribute("MusicVoiceActive")==true
        or player:GetAttribute("BossCombatHint")~=nil or player:GetAttribute("TrainingAudioWarning")==true
    self.group.Volume=quiet and .014 or .05
    return true
end

function Audio.new()
    local group=Instance.new("SoundGroup")
    group.Name,group.Volume,group.Parent="BeamArcade",0,service
    local self=setmetatable({group=group,voices={},active={},connections={},strike=0},Audio)
    local preload={}
    local function prepare(key,asset,region)
        if not asset or self.voices[key] then return end
        local sound=Instance.new("Sound")
        sound.Name="Arcade_"..key
        sound.SoundGroup,sound.Volume,sound.Looped,sound.PlayOnRemove=group,0,false,false
        if region then
            sound.PlaybackRegionsEnabled=true
            sound.PlaybackRegion=NumberRange.new(region[2],region[3])
        end
        sound.SoundId,sound.Parent=asset,service
        self.voices[key]=sound
        table.insert(preload,sound)
    end
    for key,region in fallback do prepare(key,"rbxasset://sounds/"..region[1],region) end
    for _,set in {lanes,responses} do
        for _,cue in set do prepare(cue.source,bank.asset(cue.source)) end
    end
    for _,attribute in {"BossAudioEnabled","BossAudioSuppressed","MusicVoiceActive","BossCombatHint","TrainingAudioWarning"} do
        table.insert(self.connections,player:GetAttributeChangedSignal(attribute):Connect(function() mix(self) end))
    end
    mix(self)
    task.spawn(function()
        if not self.destroyed then pcall(function() content:PreloadAsync(preload) end) end
    end)
    return self
end

function Audio:Cue(kind,lane)
    local cue=kind=="show" and lanes[lane] or responses[kind]
    if not cue or not mix(self) then return false end
    local sound=self.voices[cue.source]
    local offset=0
    if not sound or not sound.IsLoaded or sound.TimeLength<=0 then
        sound=self.voices[cue.backup]
        offset=sound.PlaybackRegion.Min
        if not sound.IsLoaded or sound.TimeLength<=offset then return false end
    end
    -- Reuse a matching emitter. Allow one overlapping tail for rapid
    -- chain answers, with combined gain strictly under .05 before ducking.
    for i=#self.active,1,-1 do
        local prior=self.active[i]
        if prior==sound or not prior.IsPlaying then
            if prior==sound then prior:Stop() end
            table.remove(self.active,i)
        end
    end
    if #self.active>=2 then table.remove(self.active,1):Stop() end
    self.strike=self.strike%#strength+1
    sound.PlaybackSpeed=cue.rate
    sound.Volume=kind=="show" and .46 or cue.soft and .31 or strength[self.strike]
    sound.TimePosition=offset
    sound:Play()
    table.insert(self.active,sound)
    return true
end

function Audio:Destroy()
    if self.destroyed then return end
    self.destroyed=true
    for _,connection in self.connections do connection:Disconnect() end
    self:Clear()
    for _,sound in self.voices do sound:Destroy() end
    table.clear(self.connections)
    table.clear(self.voices)
    self.group:Destroy()
end

return Audio

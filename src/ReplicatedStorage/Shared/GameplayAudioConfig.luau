-- Original gameplay cues. Fill AssetId only after approved Roblox upload and
-- destination-experience permission checks. Empty IDs intentionally stay silent.
local Config = {
 GroupVolume = .5,
 TotalVolume = .12, -- separate quiet budget; at most .06 after the group
 VoiceDuck = .35,
 Limit = 6,
 Range = 50,
 NearDistance = 5,
 FadeOut = .035,
 Cues = {
  Launch = {Cooldown = .16, Lifetime = .35, Spatial = false},
  Hit = {AssetId = "", Cooldown = .16, Lifetime = .20, Spatial = false},
  -- A local action should never disappear because the camera is zoomed out,
  -- another player just rolled, or the wearer has no microphone.
  Dodge = {AssetId = "", Cooldown = .15, Lifetime = .26, Spatial = true, MicOptional = true, Gain = .34},
  SelfDodge = {Cooldown = .15, Lifetime = .27, MicOptional = true, Gain = .56, Priority = true},
  Sprint = {Cooldown = .95, Lifetime = .17, MicOptional = true, Gain = .26},
  Takeoff = {Cooldown = .5, Lifetime = .30, MicOptional = true, Gain = .36},
  Touchdown = {Cooldown = .5, Lifetime = .21, MicOptional = true, Gain = .62},
  Break = {AssetId = "", Cooldown = .12, Lifetime = .55, Spatial = true, MicOptional = true},
  BeamUnlock = {Cooldown = 1, Lifetime = 1.47, MicOptional = true},
  LevelUp = {AssetId = "", Cooldown = 1, Lifetime = .35, Spatial = false, MicOptional = true, Gain = .45},
  MenuClick = {Cooldown = .09, Lifetime = .09, MicOptional = true, Gain = .17},
  MenuOpen = {Cooldown = .12, CooldownKey = "MenuClick", Lifetime = .18, MicOptional = true, Gain = .21},
  MenuClose = {Cooldown = .12, CooldownKey = "MenuClick", Lifetime = .14, MicOptional = true, Gain = .18},
  MenuTab = {Cooldown = .09, CooldownKey = "MenuClick", Lifetime = .08, MicOptional = true, Gain = .16},
  DailyOpen = {Cooldown = .15, Lifetime = .27, MicOptional = true, Gain = .26},
  DailyClaim = {Cooldown = 1, Lifetime = .32, MicOptional = true, Gain = .35},
  HallEnter = {Cooldown = 1.25, Lifetime = .38, MicOptional = true, Gain = .85},
  HallSafe = {Cooldown = 1.25, CooldownKey = "HallEnter", Lifetime = .45, MicOptional = true, Gain = .48},
  Receipt = {Cooldown = .45, Lifetime = .40, MicOptional = true, Gain = .38},
 },
 Fallbacks = {
  Launch = {Asset = "rbxasset://sounds/action_jump.mp3", Speed = 1.28},
  Hit = {Asset = "rbxasset://sounds/action_jump_land.mp3", Speed = 1.22},
  -- Only the diffuse tail of the bundled impact. Cutting the original
  -- transient leaves a sweep of air that falls away as the roll ends.
  Dodge = {Asset = "rbxasset://sounds/impact_water.mp3", Offset = .55, Speed = 1.64, Finish = .63, Sweep = .25, Attack = .035, Release = .15},
  SelfDodge = {Asset = "rbxasset://sounds/impact_water.mp3", Offset = .55, Speed = 1.77, Finish = .57, Sweep = .27, Attack = .04, Release = .16},
  Sprint = {Asset = "rbxasset://sounds/impact_water.mp3", Offset = .76, Speed = 1.6, Finish = 2.1, Sweep = .13, Attack = .03, Release = .11},
  Takeoff = {Asset = "rbxasset://sounds/impact_water.mp3", Offset = .53, Speed = .65, Finish = 1.8, Sweep = .24, Attack = .05, Release = .15},
  Touchdown = {Asset = "rbxasset://sounds/action_jump_land.mp3", Speed = .97},
  Break = {Asset = "rbxasset://sounds/impact_explosion_03.mp3", Speed = 0.96},
  BeamUnlock = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = .9},
  LevelUp = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.24},
  -- Shape one consistent tactile pulse instead of mimicking character motion.
  MenuClick = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.46, Finish = 1.31, Sweep = .052, Release = .05},
  MenuOpen = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.20, Finish = 1.46, Sweep = .06, Release = .09},
  MenuClose = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.16, Finish = .87, Sweep = .062, Release = .08},
  MenuTab = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.75, Finish = 1.58, Sweep = .03, Release = .05},
  DailyOpen = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.23, Finish = 1.79, Sweep = .086, Release = .16},
  DailyClaim = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.57, Finish = 2.28, Sweep = .054, Release = .18},
  HallEnter = {Asset = "rbxasset://sounds/action_jump_land.mp3", Speed = .72},
  HallSafe = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.48},
  Receipt = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = .88},
 },
}
function Config.Asset(kind)
 local cue=Config.Cues[kind]
 local id=cue and cue.AssetId
 if type(id)=="string" and id:match("^[1-9]%d*$") then return "rbxassetid://"..id end
 local fb=typeof(game)=="Instance" and Config.Fallbacks[kind]
 return fb and fb.Asset or nil
end
function Config.Ready()
 for kind in pairs(Config.Cues) do if Config.Asset(kind) then return true end end
 return false
end
return Config

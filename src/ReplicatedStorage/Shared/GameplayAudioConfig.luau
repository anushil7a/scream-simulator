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
  Dodge = {AssetId = "", Cooldown = .15, Lifetime = .40, Spatial = true},
  Break = {AssetId = "", Cooldown = .12, Lifetime = .55, Spatial = true},
  BeamUnlock = {Cooldown = 1, Lifetime = 1.47, MicOptional = true},
  LevelUp = {AssetId = "", Cooldown = 1, Lifetime = .80, Spatial = false},
  MenuClick = {Cooldown = .22, Lifetime = .16, MicOptional = true, Gain = .75},
  MenuOpen = {Cooldown = .22, CooldownKey = "MenuClick", Lifetime = .21, MicOptional = true, Gain = .32},
  MenuClose = {Cooldown = .22, CooldownKey = "MenuClick", Lifetime = .19, MicOptional = true, Gain = .85},
  MenuTab = {Cooldown = .22, CooldownKey = "MenuClick", Lifetime = .14, MicOptional = true, Gain = .95},
  HallEnter = {Cooldown = 1.25, Lifetime = .38, MicOptional = true, Gain = .85},
  HallSafe = {Cooldown = 1.25, CooldownKey = "HallEnter", Lifetime = .45, MicOptional = true, Gain = .48},
  Receipt = {Cooldown = .45, Lifetime = .40, MicOptional = true},
 },
 Fallbacks = {
  Launch = {Asset = "rbxasset://sounds/action_jump.mp3", Speed = 1.28},
  Hit = {Asset = "rbxasset://sounds/action_jump_land.mp3", Speed = 1.22},
  Dodge = {Asset = "rbxasset://sounds/action_get_up.mp3", Speed = 1.16},
  Break = {Asset = "rbxasset://sounds/impact_explosion_03.mp3", Speed = 0.96},
  BeamUnlock = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = .9},
  LevelUp = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.24},
  MenuClick = {Asset = "rbxasset://sounds/action_footsteps_plastic.mp3", Speed = 1.85},
  MenuOpen = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.12},
  MenuClose = {Asset = "rbxasset://sounds/action_jump_land.mp3", Speed = 1.45},
  MenuTab = {Asset = "rbxasset://sounds/action_jump.mp3", Speed = 1.95},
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

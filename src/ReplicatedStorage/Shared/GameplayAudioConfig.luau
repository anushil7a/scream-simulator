-- Use the bundled source cuts until approved uploaded files are available.
-- Explicit IDs replace the entire recipe, including sweeps and optional accents.
local Config = {
 GroupVolume = .5,
 TotalVolume = .12, -- separate quiet budget; at most .06 after the group
 VoiceDuck = .35,
 Limit = 6,
 Range = 50,
 NearDistance = 5,
 FadeOut = .035,
 BankKeys = {SelfDodge="dodge", Sprint="sprint", Rise="jump", Land="landing",
  BoardMount="board", BoardStow="board_off", DailyClaim="daily", GearReceipt="gear"},
 Cues = {
  -- Keep the ignition behind the tier-specific onset. Hold and Mic use
  -- the same accepted sequence and the same mix ceiling.
  Launch = {Cooldown = .16, Lifetime = .22, Spatial = false, Hold = true, Gain = .25},
  Hit = {AssetId = "", Cooldown = .30, Lifetime = .165, Spatial = false, Hold = true, Gain = .44},
  TrainingWarning = {Cooldown=.65, Lifetime=.15, MicOptional=true, Priority=true, Gain=.65},
  EvadeConfirm = {Cooldown=.32, CooldownKey="Defender", Lifetime=.18, MicOptional=true, Priority=true, Gain=.72},
  Hurt = {Cooldown=.32, CooldownKey="Defender", Lifetime=.24, MicOptional=true, Priority=true, Gain=.48},
  -- A local action should never disappear because the camera is zoomed out,
  -- another player just dodged, or the wearer has no microphone.
  Dodge = {AssetId = "", Cooldown = .15, Lifetime = .26, Spatial = true, MicOptional = true, Gain = .34},
  SelfDodge = {Cooldown = .15, Lifetime = .27, MicOptional = true, Gain = .56, Priority = true},
  Sprint = {Cooldown = .95, Lifetime = .17, MicOptional = true, Gain = .26},
  Takeoff = {Cooldown = .5, Lifetime = .30, MicOptional = true, Gain = .36},
  Touchdown = {Cooldown = .5, Lifetime = .21, MicOptional = true, Gain = .62},
  Rise = {AssetId="", Cooldown=.33, Lifetime=.21, MicOptional=true, Gain=.32},
  DoubleJump = {AssetId="", Cooldown=.32, Lifetime=.24, MicOptional=true, Gain=.47},
  Land = {AssetId="", Cooldown=.22, Lifetime=.25, MicOptional=true, Gain=.63},
  LandSoft = {Cooldown=.22, CooldownKey="Land", Lifetime=.21, MicOptional=true, Gain=.46},
  LandHard = {Cooldown=.22, CooldownKey="Land", Lifetime=.28, MicOptional=true, Gain=.70},
  BoardMount = {AssetId="", Cooldown=.44, Lifetime=.41, MicOptional=true, Gain=.43},
  BoardStow = {AssetId="", Cooldown=.44, Lifetime=.29, MicOptional=true, Gain=.36},
  BoardCruise = {Cooldown=2.5, Lifetime=.37, MicOptional=true, Gain=.26},
  Break = {AssetId = "", Cooldown = .12, Lifetime = .55, Spatial = true, MicOptional = true},
  BeamUnlock = {Cooldown = 1, Lifetime = 1.47, MicOptional = true},
  SoundCheck = {Cooldown = 1, Lifetime = .34, MicOptional = true, Gain = .73},
  LevelUp = {AssetId = "", Cooldown = 1, Lifetime = .35, Spatial = false, MicOptional = true, Gain = .45},
  DailyClaim = {Cooldown = 1, Lifetime = .32, MicOptional = true, Gain = .35},
  HallEnter = {Cooldown = 1.25, Lifetime = .38, MicOptional = true, Gain = .85},
  HallSafe = {Cooldown = 1.25, CooldownKey = "HallEnter", Lifetime = .45, MicOptional = true, Gain = .48},
  Receipt = {Cooldown = .45, Lifetime = .40, MicOptional = true, Gain = .38},
 },
 Fallbacks = {
  Launch = {Asset="rbxasset://sounds/impact_water.mp3", Offset=.58, Speed=1.28, Finish=2.08, Sweep=.084, Attack=.014, Release=.12},
  TrainingWarning = {Asset="rbxasset://sounds/action_get_up.mp3", Offset=.159, Speed=1.65, Finish=1.02, Sweep=.066, Attack=.009, Release=.072},
  EvadeConfirm = {Asset="rbxasset://sounds/impact_water.mp3", Offset=.62, Speed=1.26, Finish=2.48, Sweep=.11, Attack=.012, Release=.094},
  Hurt = {Asset="rbxasset://sounds/action_jump_land.mp3", Offset=.033, Speed=.91, Finish=.60, Sweep=.1, Attack=.008, Release=.146, Vary=true},
  Hit = {Asset="rbxasset://sounds/action_jump_land.mp3", Offset=.041, Speed=1.22, Finish=.87, Sweep=.078, Release=.09, Vary=true},
  -- Skip the splash. Use only the airy tail, with an independent low accent.
  Dodge = {Asset = "rbxasset://sounds/impact_water.mp3", Offset = .55, Speed = 1.64, Finish = .63, Sweep = .25, Attack = .035, Release = .15},
  SelfDodge = {Asset = "rbxasset://sounds/impact_water.mp3", Offset = .55, Speed = 1.77, Finish = .57, Sweep = .27, Attack = .022, Release = .14, Vary=true},
  Sprint = {Asset = "rbxasset://sounds/impact_water.mp3", Offset = .64, Speed = .95, Finish = 1.96, Sweep = .14, Attack = .019, Release = .094, Vary=true},
  Rise = {Asset="rbxasset://sounds/impact_water.mp3", Offset=.72, Speed=1.13, Finish=1.88, Sweep=.19, Attack=.04, Release=.11, Vary=true},
  DoubleJump = {Asset="rbxasset://sounds/impact_water.mp3", Offset=.56, Speed=.86, Finish=2.36, Sweep=.15, Attack=.024, Release=.13, Vary=true},
  Land = {Asset="rbxasset://sounds/action_jump_land.mp3", Offset=.032, Speed=1.06, Finish=.81, Sweep=.12, Release=.10, Vary=true},
  LandSoft = {Asset="rbxasset://sounds/action_get_up.mp3", Offset=.167, Speed=1.31, Finish=.99, Sweep=.14, Attack=.014, Release=.12, Vary=true},
  LandHard = {Asset="rbxasset://sounds/action_jump_land.mp3", Offset=.035, Speed=.86, Finish=.63, Sweep=.15, Release=.12, Vary=true},
  BoardMount = {Asset="rbxasset://sounds/impact_explosion_03.mp3", Offset=1.23, Speed=.58, Finish=1.73, Sweep=.36, Attack=.046, Release=.19},
  BoardStow = {Asset="rbxasset://sounds/impact_explosion_03.mp3", Offset=1.35, Speed=1.69, Finish=.54, Sweep=.24, Attack=.012, Release=.16},
  BoardCruise = {Asset="rbxasset://sounds/impact_water.mp3", Offset=.6, Speed=.78, Finish=1.43, Sweep=.31, Attack=.08, Release=.22},
  Takeoff = {Asset = "rbxasset://sounds/impact_water.mp3", Offset = .53, Speed = .65, Finish = 1.8, Sweep = .24, Attack = .05, Release = .15},
  Touchdown = {Asset = "rbxasset://sounds/action_jump_land.mp3", Speed = .97},
  Break = {Asset = "rbxasset://sounds/impact_explosion_03.mp3", Speed = 0.96},
  BeamUnlock = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = .9},
  SoundCheck = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed=.83, Finish=1.26, Sweep=.11, Attack=.009, Release=.16},
  LevelUp = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.08, Finish=1.61, Sweep=.117, Attack=.01, Release=.16},
  DailyClaim = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.06, Finish = 1.38, Sweep = .095, Attack=.014, Release = .18},
  HallEnter = {Asset = "rbxasset://sounds/action_jump_land.mp3", Speed = .72},
  HallSafe = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = 1.48},
  Receipt = {Asset = "rbxasset://sounds/volume_slider.ogg", Speed = .88, Finish=1.21, Sweep=.13, Attack=.014, Release=.19, Vary=true},
 },
 -- Reserve at most one accent inside the existing six-source cap. Each
 -- accent takes part of its own primary's gain, never an extra channel budget.
 Accents = {
  Hit={Asset="rbxasset://sounds/impact_explosion_03.mp3", Offset=1.19, Speed=1.5, Finish=.76, Sweep=.10, Delay=.012, Attack=.015, Release=.09, Share=.27},
  SelfDodge={Asset="rbxasset://sounds/action_jump_land.mp3", Offset=.047, Speed=.87, Finish=.55, Sweep=.15, Delay=0, Attack=.009, Release=.15, Share=.32},
  DoubleJump={Asset="rbxasset://sounds/action_get_up.mp3", Offset=.165, Speed=1.1, Finish=2, Sweep=.16, Delay=0, Attack=.011, Release=.12, Share=.23},
  LandHard={Asset="rbxasset://sounds/impact_explosion_03.mp3", Offset=1.22, Speed=.84, Finish=.53, Sweep=.18, Delay=.012, Attack=.016, Release=.14, Share=.25},
  BoardMount={Asset="rbxasset://sounds/volume_slider.ogg", Offset=.018, Speed=.64, Finish=1.52, Sweep=.16, Delay=.072, Attack=.018, Release=.22, Share=.29},
  BoardStow={Asset="rbxasset://sounds/action_jump_land.mp3", Offset=.031, Speed=1.12, Finish=.88, Sweep=.14, Delay=.086, Attack=.008, Release=.13, Share=.43},
  Receipt={Asset="rbxasset://sounds/volume_slider.ogg", Offset=.023, Speed=1.34, Finish=1.52, Sweep=.12, Delay=.078, Attack=.012, Release=.16, Share=.39},
  SoundCheck={Asset="rbxasset://sounds/volume_slider.ogg", Offset=.022, Speed=1.52, Finish=1.71, Sweep=.085, Delay=.108, Attack=.009, Release=.14, Share=.41},
  DailyClaim={Asset="rbxasset://sounds/volume_slider.ogg", Offset=.016, Speed=1.52, Finish=1.82, Sweep=.13, Delay=.086, Attack=.013, Release=.14, Share=.40},
 },
}
Config.Cues.GearReceipt=table.clone(Config.Cues.Receipt)
Config.Cues.GearReceipt.CooldownKey="Receipt"
Config.Fallbacks.GearReceipt=Config.Fallbacks.Receipt
Config.Accents.GearReceipt=Config.Accents.Receipt
function Config.Asset(kind)
 local cue=Config.Cues[kind]
 local id=cue and cue.AssetId
 if type(id)=="string" and id:match("^[1-9]%d*$") then return "rbxassetid://"..id end
 if kind=="GearReceipt" then return Config.Asset("Receipt") end
 local fb=typeof(game)=="Instance" and Config.Fallbacks[kind]
 return fb and fb.Asset or nil
end
function Config.Ready()
 for kind in pairs(Config.Cues) do if Config.Asset(kind) then return true end end
 return false
end
return Config

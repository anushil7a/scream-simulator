-- Owner-selected Roblox audio, keyed by equipped scream unlock level.
local Settings = {
 AssetsByLevel = {
  [10] = "112589551277234", [20] = "71125574109613",
  [30] = "72820033812084", [40] = "116444869617367",
  [50] = "110531388862916", [60] = "72657289722275",
  [70] = "8899285496", [80] = "102380291908556",
  [90] = "80523108386394", [100] = "79853512837585",
 },
 GroupVolume = .65,
 TotalVolume = .40, -- NORMAL budget shared across all active/fading sounds
 LowVolume = .24, -- original quiet mix; also the ceiling while local voice is detected
 LocalMultiplier = .7,
 VoiceDuck = .4,
 Limit = 4,
 Range = 70,
 NearDistance = 6,
 Timeout = .5,
 FadeIn = .12,
 FadeOut = .16,
 OwnerLoadGrace = .22,
 MaxLifetime = 4.5, -- independent cleanup if an end packet is lost
}
-- The shared stock sample supplies a loud body after its impact transient.
local fallbackAsset="rbxasset://sounds/impact_explosion_03.mp3"
local function cue(startSpeed,endSpeed,sweepTime,flangeRate,pulseRate,pulseDepth)
 return {Asset=fallbackAsset,StartSpeed=startSpeed,EndSpeed=endSpeed,SweepTime=sweepTime,
  FlangeRate=flangeRate,PulseRate=pulseRate,PulseDepth=pulseDepth}
end
local fallbackByLevel = {
 [1] = cue(1.65, 1.30, .14, 1.1, 2, .11),
 [10] = cue(1.72, .96, .27, 3, 4, .36),
 [20] = cue(1.10, 1.42, .34, 6, 6, .24),
 [30] = cue(1.50, 1.15, .65, .65, 2.8, .28),
 [40] = cue(.82, 1.19, .46, 8, 8, .18),
 [50] = cue(1.30, .81, .29, 2, 3.4, .26),
 [60] = cue(.69, 1.16, .71, 10, 6.8, .34),
 [70] = cue(.78, .94, .42, 4.2, 5.4, .40),
 [80] = cue(.94, .56, .89, .52, 1.8, .25),
 [90] = cue(.59, .87, .34, 6.7, 7.4, .43),
 [100] = cue(.46, .62, 1.15, .28, 2.4, .29),
}
function Settings.AssetForLevel(level)
 if type(level)~="number" or level%1~=0 then return nil end
 local id=Settings.AssetsByLevel[level]
 if id~=nil then return "rbxassetid://"..id end
 return nil
end
function Settings.FallbackForLevel(level)
 if type(level)~="number" or level%1~=0 then return nil end
 if level>=1 and level<=9 then return fallbackByLevel[1] end
 return fallbackByLevel[level]
end
return Settings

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
 RemoteKnee = 16, -- distance where other players start taking less of the shared headroom
 RemoteFloor = .20,
 RemoteWithLocal = .54,
 ShareRecovery = .11, -- seconds, gain reductions always take effect immediately
 Timeout = .5,
 FadeIn = .12,
 FadeOut = .16,
 OwnerLoadGrace = .22,
 MaxLifetime = 4.5, -- independent cleanup if an end packet is lost
}
-- Short loop windows chosen for similar phase at both ends. They provide
-- pitched, rough carriers without replaying the original impact.
local grain={
 {.4198186,.4457370}, -- tight, bright edge
 {.5261224,.5814059}, -- buzzing mid-band
 {.5090930,.6034921}, -- wide, low rush
}
local function cue(index,peak,settle,fall,flange,rate,depth)
 local span=grain[index]
 return {Asset="rbxasset://sounds/impact_explosion_03.mp3",LoopStart=span[1],LoopEnd=span[2],
  StartSpeed=peak*.48,PeakSpeed=peak,EndSpeed=settle,SweepTime=fall,
  FlangeRate=flange,PulseRate=rate,PulseDepth=depth}
end
local fallbackByLevel = {
 [1]  =cue(1,2.98,1.52,.30,2.3,3.4,.17),
 [10] =cue(1,3.15,1.85,.24,3.6,4.5,.22),
 [20] =cue(2,2.88,1.72,.36,1.3,2.6,.28),
 [30] =cue(1,3.72,2.32,.19,4.4,6.5,.26),
 [40] =cue(2,3.28,1.40,.38,3.1,3.8,.20),
 [50] =cue(1,3.86,1.98,.46,1.5,5.3,.22),
 [60] =cue(2,3.60,2.20,.24,2.7,3.1,.32),
 [70] =cue(3,3.20,2.35,.16,5.1,7.5,.36),
 [80] =cue(2,2.75,1.32,.56,.7,1.7,.26),
 [90] =cue(2,3.55,2.27,.28,3.7,4.1,.20),
 [100]=cue(3,3.70,2.45,.48,1.8,2.9,.21),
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

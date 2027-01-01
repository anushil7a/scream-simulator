-- Cosmetic complexity only; never used to calculate damage or hitboxes.
local Style={MaxParts=512,FarDistance=110,DrawDistance=180,Step=1/30}
function Style.IsLowQuality(level)
 if typeof(level)=="EnumItem" or type(level)=="table" then
  if type(level.Name)~="string" or level.Name=="Automatic" then return false end
  level=level.Value
 end
 return level==1 or level==2 or level==3
end

-- Settings are client-only and may be unavailable in offline fixtures.
function Style.WatchQuality(changed)
 local ok,settings=pcall(function() return UserSettings():GetService("UserGameSettings") end)
 if not ok or not settings then changed(false);return nil end
 local function refresh()
  local read,level=pcall(function() return settings.SavedQualityLevel end)
  changed(read and Style.IsLowQuality(level))
 end
 local connected,connection=pcall(function()
  return settings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(refresh)
 end)
 refresh()
 return connected and connection or nil
end

-- A short launch expansion keeps the hit visible immediately and settles smoothly.
function Style.LaunchScale(age, reduced)
 if reduced then return 1 end
 local progress=math.clamp(age/.12,0,1)
 return .55+.45*(1-(1-progress)^3)
end
function Style.Tier(level)
 if type(level)~="number" or level~=level then return 0 end
 return math.floor(math.clamp(level,1,100)/10)
end
-- Authored silhouettes, not damage tiers. Counts stay within the existing budget.
-- Every ten levels gains visible width and a stronger lightning/corona recipe.
-- Cosmetic only: never feed these widths back to combat or contact placement.
local profiles={
 [0]={rings=1,strands=0,sparks=0},
 [1]={rings=1,waveSegments=10,strands=0,sparks=0},
 [2]={rings=2,waveSegments=10,strands=0,sparks=2},
 [3]={rings=0,forkSegments=12,strands=0,sparks=0},
 [4]={rings=1,strands=2,sparks=4},
 [5]={rings=1,strands=2,sparks=6},
 [6]={rings=1,strands=2,sparks=8},
 [7]={rings=2,strands=3,sparks=8},
 [8]={rings=2,strands=3,sparks=10},
 [9]={rings=2,strands=3,sparks=12},
 [10]={rings=2,strands=3,sparks=16},
}
-- One visual step per unlock. Combat width still grows between unlocks.
local widths={}
for tier in pairs(profiles) do widths[tier]=1.25*1.3^tier end
function Style.VisualWidth(level)
 return widths[Style.Tier(level)]
end
Style.Styles={
 starter={
  id="starter",
  minLevel=1,
  maxLevel=39,
  primary={255,220,90},
  secondary={245,252,255},
 },
 firebeam={
  id="firebeam",
  sourceAsset="FIREBEAM.rbxm",
  minLevel=40,
  maxLevel=79,
  primary={93,171,255},
  secondary={130,195,255},
  sheath={59,163,255},
  ember={78,134,255},
 },
 hollow_purple={
  id="hollow_purple",
  sourceAsset="hollow purple beam ig.rbxm",
  minLevel=80,
  maxLevel=100,
  primary={164,6,255},
  secondary={70,46,255},
  amplified={33,102,185},
  reversal={255,38,42},
  arc={156,75,255},
 },
}
Style.SpecialBeams={
 ChargingBeam={
  id="charging_beam",
  name="Charging Beam",
  status="reserved",
  sourceAsset="Charging Beam.rbxm",
  primaryColor={82,143,255},
  emitterCount=48,
 },
}
local function styleForTier(tier)
 if tier>=8 then
  return Style.Styles.hollow_purple
 elseif tier>=4 then
  return Style.Styles.firebeam
 end
 return Style.Styles.starter
end
function Style.StyleForLevel(level)
 return styleForTier(Style.Tier(level))
end
-- Shape cues from the approved concept sheets, independent of tint and hit width.
local motifs={
 [0]={radial=.72,sweep=0,drift=.2},
 {radial=1.04,sweep=.75,drift=.35},
 {radial=1.36,sweep=.48,drift=.8},
 {radial=1.13,sweep=1.20,drift=.32},
 {radial=.83,sweep=.40,drift=.2},
 {radial=1.28,sweep=.90,drift=.44},
 {radial=1.42,sweep=1.10,drift=.6},
 {radial=1.23,sweep=.62,drift=.3},
 {radial=1.06,sweep=.52,drift=.38},
 {radial=1.52,sweep=1.25,drift=.5},
 {radial=1.68,sweep=1.40,drift=.55},
}
-- Detail is read every animation step. Reuse immutable descriptions across rigs.
local fullDetail,quietDetail={},{}
for tier,profile in pairs(profiles) do
 local styleId=styleForTier(tier).id
 fullDetail[tier]=table.freeze({tier=tier,rings=profile.rings,strands=profile.strands,sparks=profile.sparks,
  collar=profile.forkSegments and "fork" or profile.waveSegments and "sonic" or tier>=8 and "star" or tier>=1 and "diamond" or "round",
  waveSegments=profile.waveSegments,forkSegments=profile.forkSegments,
  ribbon="lightning",turns=1.5+tier*.2,style=styleId,motif=table.freeze(motifs[tier])})
 quietDetail[tier]=table.freeze({tier=tier,rings=0,strands=0,sparks=0,style=styleId})
end
function Style.Detail(level,reduced,distance)
 local tier=Style.Tier(level)
 if reduced or distance>Style.FarDistance then return quietDetail[tier] end
 return fullDetail[tier]
end
return Style

-- Original sources: assets/audio/bosses. Empty original IDs require approved upload.
-- Creator Store cues are the defaults. Uploaded original cues retain their authored rhythms.
-- Keep warnings and impacts at the capped mix through a typical third-person fight.
-- The largest ring radius is 38 studs. More distant listeners still fade to 70.
local Settings={GroupVolume=3,TotalVolume=.08,VoiceDuck=.25,Limit=4,Range=70,NearDistance=38,FadeOut=.06,Cues={}}
Settings.Themes={
 metronome={tell=9114125864,impact=9114126496,tellSpeed=1.30,impactSpeed=.55},
 aurelia={tell=1840525342,impact=9119072660,tellSpeed=.94,impactSpeed=.92},
 golem={tell=9125869504,impact=9118617342,tellSpeed=.87,impactSpeed=.82},
 typhon={tell=9125514674,impact=9113343286,tellSpeed=1.15,impactSpeed=.70},
 ignis={tell=9114446852,impact=9117985933,tellSpeed=1.05,impactSpeed=1.1},
 leviathan={tell=9113467357,impact=9119742466,tellSpeed=.91,impactSpeed=1.04},
 conductor={tell=9116394545,impact=9114630316,tellSpeed=.69,impactSpeed=.72},
}
for id,theme in pairs(Settings.Themes) do
 for _,stage in ipairs({'tell','impact'}) do
  for variant=1,2 do
   Settings.Cues[id..'_'..stage..'_'..variant]={AssetId='',Fallback='rbxassetid://'..theme[stage],
    -- A 310 ms pair can be heard 210 ms apart after an eligible late poll.
    Speed=theme[stage..'Speed']*(variant==2 and 1.06 or 1),Cooldown=stage=='tell' and .20 or .25,Lifetime=stage=='tell' and 1.1 or 1.15,
    Spatial=true,BeatInterval=id=='metronome' and stage=='tell' and .34 or nil}
  end
 end
end
function Settings.Key(id,stage,serial)
 if not Settings.Themes[id] or (stage~='tell' and stage~='impact') or type(serial)~='number' or serial%1~=0 or serial<1 or serial>1e9 then return nil end
 return id..'_'..stage..'_'..(serial%2==0 and 2 or 1)
end
local function original(cue)
 return type(cue.AssetId)=='string' and cue.AssetId:match('^[1-9]%d*$')
end
-- Per-emitter cuts (low, mid, high in dB). Trim silent introductions in
-- source seconds and darken the body of each confirmed hit after onset.
-- No additional voices. The owner's replacement recordings bypass this.
local trims={
 metronome_tell={gain=.46,eq={-11,-3,0}},
 metronome_impact={gain=1,eq={0,0,-2},drop=.17,hold=.39,fade=.14,damp=9},
 aurelia_tell={gain=.42,eq={-7,0,0},skip=.37},
 aurelia_impact={gain=.29,eq={0,-1,-4},hold=.49,fade=.20,drop=.08,damp=8},
 golem_tell={gain=.73,eq={-4,0,-1}},
 golem_impact={gain=.235,eq={0,-1,-2},skip=.045,hold=.65,fade=.19,drop=.15,damp=5},
 -- Keep the hit weight in the bank impact. Narrow the setup to the
 -- beater attack so the drum body cannot mask the end of the roll.
 typhon_tell={gain=.075,eq={-14,-1,-2}},
 typhon_impact={gain=.44,eq={0,0,-4},skip=.032,hold=.34,fade=.14,drop=.17,damp=7},
 ignis_tell={gain=1,eq={-8,-1,0},skip=.075},
 ignis_impact={gain=.52,eq={0,-1,0},skip=.211,hold=.56,fade=.18,drop=.09,damp=6},
 leviathan_tell={gain=.26,eq={-2,0,-3},skip=.53},
 leviathan_impact={gain=1,eq={-5,0,0},skip=.088,hold=.46,fade=.16,drop=.10,damp=9},
 conductor_tell={gain=1,eq={0,-1,-6},skip=.042},
 conductor_impact={gain=.33,eq={0,-2,-6},hold=.33,fade=.21,drop=.21,damp=12},
}
function Settings.Trim(key)
 local cue=Settings.Cues[key]
 if cue and not original(cue) then return trims[key:sub(1,-3)] end
end
function Settings.Speed(key)
 local cue=Settings.Cues[key];if not cue then return 1 end
 if original(cue) then return key:sub(-1)=='2' and 1.06 or 1 end
 return cue.Speed
end
function Settings.Asset(key)
 local cue=Settings.Cues[key];if not cue then return nil end
 if original(cue) then return 'rbxassetid://'..cue.AssetId end
 return cue.Fallback
end
-- Optional authored impacts only. Keep the stock profile available while
-- loading and never replace an owner override or a temporary Studio preview.
Settings.BankTrim={gain=.87,eq={0,0,0}}
function Settings.BankImpact(key,bank)
 local cue=Settings.Cues[key]
 if not cue or Settings.Asset(key)~=cue.Fallback or original(cue) then return nil end
 local id=key:match('^([a-z]+)_impact_[12]$')
 if not id or type(bank)~='table' or type(bank.asset)~='function' then return nil end
 local ok,asset=pcall(bank.asset,id)
 if ok and type(asset)=='string' and asset:match('^rbxassetid://[1-9]%d*$') and asset~=cue.Fallback then
  return asset
 end
end
function Settings.BeatInterval(key)
 local cue=Settings.Cues[key]
 return cue and not original(cue) and cue.BeatInterval or nil
end
-- Seconds BEFORE the committed strike, in order. These are short excerpts of
-- each encounter's existing tell. Countdowns also drive silent floor marks.
local rhythms={
 metronome={PendulumSweep={1.08,.74,.40}, ResonanceKick={.81,.48}, Syncopation={1.20,.42,rate=1.10}},
 aurelia={AnthemLanes={1.36,.94,.52}, TridentThrust={.92,.61}, GoldenFan={1.49,.86,.48,rate=.92}},
 golem={FaultLine={1.05,.62}, WooferSlam={.86,rate=.81,hold=.32}, QuarryBreak={1.69,1.18,.51,hold=.24}},
 typhon={TremorCross={1.57,1.21,.85,.49}, TremorSlam={1.12,.55,hold=.22}, DrumRoll={1.72,1.19,.76,.39,hold=.14}},
 ignis={OrganFlames={1.37,.82,.46}, Backdraft={.98,hold=.3}, CinderTrail={1.55,1.24,.93,.62,.31,hold=.13}},
 leviathan={TwinSirens={1.63,.76,hold=.26}, CutlassBroadside={1.02,.68}, Riptide={1.79,.56,rate=.9,hold=.28}},
 conductor={BellCascade={1.21,.79,.45}, BatonSweep={.72,hold=.23}, EclipseChord={1.26,.91,.34,rate=.92}},
}
-- Dynamics per committed glyph, not a pitched sequence. Preserve the
-- final warning for reaction time while leaving room for the downbeat.
local accents={
 PendulumSweep={.74,.64,1}, ResonanceKick={.64,1}, Syncopation={.60,1},
 AnthemLanes={.83,.70,1}, TridentThrust={.76,1}, GoldenFan={.72,.87,1},
 FaultLine={.78,1}, WooferSlam={1}, QuarryBreak={.84,.61,1},
 TremorCross={.83,.59,.68,1}, TremorSlam={.70,1}, DrumRoll={.55,.68,.81,1},
 OrganFlames={.61,.80,1}, Backdraft={1}, CinderTrail={.68,.55,.80,.66,1},
 TwinSirens={.74,1}, CutlassBroadside={.87,1}, Riptide={.66,1},
 BellCascade={.84,.63,1}, BatonSweep={1}, EclipseChord={.58,.75,1},
}
for _,family in rhythms do
 for style,rhythm in family do rhythm.accents=accents[style] end
end
function Settings.Rhythm(id,style)
 return rhythms[id] and rhythms[id][style]
end
function Settings.Beat(rhythm,remaining)
 for i=#rhythm,1,-1 do
  if remaining<=rhythm[i]+.000001 then return i end
 end
 return 0
end
function Settings.TellRhythm(id,style,serial)
 local cue=Settings.Cues[Settings.Key(id,'tell',serial)]
 if cue and not original(cue) then return Settings.Rhythm(id,style) end
end
return Settings

-- Original sources: assets/audio/bosses. Empty original IDs require approved upload.
-- Creator Store cues are the defaults. Uploaded original cues retain their authored rhythms.
-- Keep warnings and impacts at the capped mix through a typical third-person fight.
-- The largest ring radius is 38 studs. More distant listeners still fade to 70.
local Settings={GroupVolume=3,TotalVolume=.08,VoiceDuck=.25,Limit=4,Range=70,NearDistance=38,FadeOut=.06,Cues={}}
Settings.Themes={
 metronome={tell=9114125864,impact=9114126496,tellSpeed=1.28,impactSpeed=.83},
 aurelia={tell=1840525342,impact=9119072660,tellSpeed=1.12,impactSpeed=1.04},
 golem={tell=9125869504,impact=9118617342,tellSpeed=.87,impactSpeed=.82},
 typhon={tell=9125514674,impact=9113343286,tellSpeed=1.06,impactSpeed=.84},
 ignis={tell=9114446852,impact=9117985933,tellSpeed=1.05,impactSpeed=1.1},
 leviathan={tell=9113467357,impact=9119742466,tellSpeed=1.15,impactSpeed=.96},
 conductor={tell=9116394545,impact=9114630316,tellSpeed=1.04,impactSpeed=.89},
}
for id,theme in pairs(Settings.Themes) do
 for _,stage in ipairs({'tell','impact'}) do
  for variant=1,2 do
   Settings.Cues[id..'_'..stage..'_'..variant]={AssetId='',Fallback='rbxassetid://'..theme[stage],
    Speed=theme[stage..'Speed']*(variant==2 and 1.06 or 1),Cooldown=.25,Lifetime=stage=='tell' and 1.1 or 1.15,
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
-- Trim only the existing store recordings. A confirmed strike gets one
-- transient, never the second drum hit or the resonating gong sequence.
local trims={
 typhon_tell={gain=.16}, typhon_impact={gain=.27,hold=.33,fade=.15},
 conductor_impact={gain=.22,hold=.30,fade=.18},
 golem_impact={gain=.21,hold=.68,fade=.14},
 aurelia_impact={gain=.24,hold=.53,fade=.16},
 ignis_impact={gain=.48,hold=.62,fade=.17},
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
function Settings.BeatInterval(key)
 local cue=Settings.Cues[key]
 return cue and not original(cue) and cue.BeatInterval or nil
end
-- Seconds BEFORE the committed strike, in order. These are short excerpts of
-- each encounter's existing tell. Countdowns also drive silent floor marks.
local rhythms={
 metronome={PendulumSweep={1.08,.74,.40}, ResonanceKick={.81,.48}},
 aurelia={AnthemLanes={1.36,.94,.52}, TridentThrust={.92,.61}},
 golem={FaultLine={1.05,.62}, WooferSlam={.86,rate=.81,hold=.32}},
 typhon={TremorCross={1.57,1.21,.85,.49}, TremorSlam={1.12,.55,hold=.22}},
 ignis={OrganFlames={1.37,.82,.46}, Backdraft={.98,hold=.3}},
 leviathan={TwinSirens={1.63,.76,hold=.26}, CutlassBroadside={1.02,.68}},
 conductor={BellCascade={1.21,.79,.45}, BatonSweep={.72,hold=.23}},
}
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

-- Original sources: assets/audio/bosses. Empty original IDs require approved upload.
-- Creator Store cues are the defaults. Uploaded original cues retain their authored rhythms.
-- Keep warnings and impacts at the capped mix through a typical third-person fight.
-- The largest ring radius is 38 studs. More distant listeners still fade to 70.
local Settings={GroupVolume=.5,TotalVolume=.08,VoiceDuck=.25,Limit=4,Range=70,NearDistance=38,FadeOut=.06,Cues={}}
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
return Settings

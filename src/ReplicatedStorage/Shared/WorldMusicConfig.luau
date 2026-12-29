-- Reduced playback of the project's Hall.wav when the full mix cannot load.
-- Measured from the local 48 kHz master. Each four-second phrase has a
-- low string bed, two short brass replies and a dry offbeat. Keep one
-- gain envelope per looped voice, no scheduled notes to replay after lag.
local function pulse(age,rise,decay)
 return math.min(age/rise,1)*math.exp(-age*decay)
end
local function hallFrame(seconds)
 local phrase=math.floor(seconds/4)%14
 local turn=phrase==4 or phrase==5 or phrase>=12
 local bar=seconds%4
 local beat=bar%2
 local bass=turn and 58.3 or 65.5
 local low=(.29+1.12*math.exp(-bar*3.8)+.35*pulse(beat,.04,5))*math.min(1,bar*28,(4-bar)*10)
 local note=beat<.25 and bass*2 or beat<.50 and 174.5 or 196
 local body=beat<.25 and .68 or beat<.50 and .59 or .69
 local brass=body*pulse(beat%.25,.04,6.5)*math.min(1,(.25-beat%.25)*27)
 -- Let the upper partials from the answering strings come through.
 local backing=(phrase%2==0 and bar>=2) or (phrase%4==1 and bar<2)
 -- The closing reply must die away before the downbeat. Reuse the brass
 -- voice for the bowed response rather than stacking another oscillator.
 if bar>=3.5 then
  note=turn and 116 or 98
  brass=.52*pulse(bar-3.5,.07,5)*math.min(1,(4-bar)*12)
 elseif beat>=.75 then
  local length=bar>=2 and .75 or 1.25
  local swell=math.sin((beat-.75)*math.pi/length)
  note=turn and 174.5 or backing and 131 or 196
  brass=swell*(backing and .54 or .39)+.085*brass
 end
 if beat<.25 and phrase%4==2 and bar>=2 then note=261.6; brass*=.61 end
 local offbeat=(bar+.125)%.5
 local accent=bar<.25 and .20*pulse(bar,.019,15) or .019*pulse(offbeat,.024,14)
 return bass,low,note,brass*1.16,accent,bar<.25 and 1 or 3.6
end

-- Original masters and upload IDs are paired in assets/audio/world-scores.json.
-- If access or loading fails, each world retains its own fallback.
return {
 Overworld = 104478664675299,
 Hall = 111367284002036,
 -- Overworld only. The Hall can play a reduced version offline.
 Fallback = 15675051846,
 HallFallback = {
  tone="rbxasset://sounds/volume_slider.ogg",
  room="rbxasset://sounds/impact_explosion_03.mp3",
  frame=hallFrame,
 },
}

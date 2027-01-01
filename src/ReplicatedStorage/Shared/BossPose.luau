-- Shared assembly animation. The client renderer and server contact checks
-- sample the same clock, pivots and authored contact frames.
local Motion={}
local left,right="armL","armR"
local legs={
 Boot=true,Greave=true,Knee=true,Trouser=true,Shoe=true,CaptainBoot=true,CaptainLeg=true,CaptainPeg=true,CaptainToe=true,
 BootTrim=true,GreaveTrim=true,ShinPlate=true,
}
local arms={
 CuffTrim=true,DrumLug=true,ArmInlay=true,KnuckleTrim=true,
 Arm=true,ArmBrassBand=true,ArmWave=true,Gauntlet=true,Finger=true,RoundPauldron=true,TealShoulderEnamel=true,ShoulderWave=true,
 ArmCone=true,ArmDriver=true,ArmPiston=true,Fist=true,ForearmSpeaker=true,Knuckle=true,KnuckleEtch=true,
 ShoulderCabinet=true,ShoulderGrille=true,ShoulderGrilleSlat=true,
 ShoulderArmor=true,ShoulderInset=true,ShoulderMusicStaff=true,StaffLine=true,ShoulderNote=true,OrganPipe=true,PipeMouth=true,
 UpperArm=true,CuffBand=true,ForkBridge=true,ForkGrip=true,TuningForkTine=true,MicHandle=true,MicHead=true,
 Sleeve=true,Glove=true,GloveCuff=true,GloveFinger=true,Epaulette=true,EpauletteFringe=true,
 GoldPauldron=true,IvoryPauldron=true,GildedBracer=true,TremorGauntlet=true,ShoulderDrum=true,DrumGoldRim=true,DrumSkin=true,
 MaceShaft=true,MaceHead=true,MaceSpikes=true,
 CaptainArm=true,CaptainCuff=true,CaptainHand=true,CaptainHook=true,CaptainEpaulette=true,CaptainFringe=true,
}
local bells={BellGoldLip=true,BellDarkInterior=true,Clapper=true,BellCrown=true,BellRune=true}
function Motion.Group(id,name,x,y)
 if name=="StageLeft" then return "mantleL" end
 if name=="StageRight" then return "mantleR" end
 if legs[name] then return x<0 and "legL" or "legR" end
 -- Every sickle component follows the same hand pose as the bronze blade.
 if string.sub(name,1,6)=="Sickle" or name=="CrescentBlade" or string.sub(name,1,7)=="Cutlass" then return left end
 if id=="aurelia" then
  if string.sub(name,1,7)=="Trident" then return "trident" end
  if string.find(name,"Shield") then return right end
  if name=="IvoryCape" or name=="CapePiping" then return "cape" end
  if name=="IvoryTabard" or name=="TabardBraid" or name=="TabardFlame" then return "tabard" end
 end
 if id=="golem" and (string.sub(name,1,3)=="Ear" or name=="SpeakerRail") then
  return x<0 and "earL" or "earR"
 end
 if id=="ignis" and (name=="SkirtArmor" or name=="SkirtTrim" or name=="SkirtLine") then return "skirt" end
 if id=="typhon" and name=="ArmoredFringe" then return "fringe" end
 if id=="conductor" and string.sub(name,1,5)=="Baton" then return right end
 if arms[name] then return x<0 and left or right end
 if id=="metronome" and (name=="Pendulum" or name=="PendulumTip") then return "pendulum" end
 if id=="metronome" and name=="TimeHand" then return "dial" end
 if id=="golem" and name=="ChestSubwoofer" then return "woofer" end
 if id=="ignis" then
  if name=="FlameCore" or (name=="AzureFlame" and math.abs(x)>1) then return x<0 and left or right end
  if name=="AzureFlame" or name=="HelmFlameCore" then return "flame" end
 end
 if id=="leviathan" and string.sub(name,1,5)=="Siren" then return "sirens" end
 if id=="conductor" and (bells[name] or string.sub(name,1,9)=="OrbitBell") then
  -- Each bell's shell, lip, crown, rune and clapper travel together.
  y=y or 7.8
  local tier=y>=7.08 and 1 or y>=5.62 and 2 or 3
  return "bell"..(2*tier-(x<0 and 1 or 0))
 end
 return "body"
end
-- Pivots, stride period, travel and swing lift, in original unscaled anatomy units.
local actors={
 metronome={shoulderX=2.12,shoulderY=6.35,hip=3.5,beat=.79,stride=.28,lift=.22,swing=.13,sway=.045,default="PendulumSweep"},
 aurelia={shoulderX=1.39,shoulderY=5.8,hip=3.1,beat=.82,stride=.25,lift=.17,swing=.1,sway=.037,default="AnthemLanes"},
 typhon={shoulderX=1.82,shoulderY=5.95,hip=3.1,beat=1.12,stride=.29,lift=.14,swing=.105,sway=.047,default="TremorCross"},
 golem={shoulderX=2.1,shoulderY=6.05,hip=3.45,beat=1.06,stride=.34,lift=.17,swing=.11,sway=.055,default="FaultLine"},
 ignis={shoulderX=1.55,shoulderY=5.9,hip=3.1,beat=.73,stride=.27,lift=.20,swing=.16,sway=.038,default="OrganFlames"},
 leviathan={shoulderX=1.8,shoulderY=5.9,hip=2.7,beat=.93,stride=.33,lift=.27,swing=.17,sway=.060,default="TwinSirens"},
 conductor={shoulderX=.90,shoulderY=5.9,hip=3.3,beat=.84,stride=.29,lift=.20,swing=.17,sway=.048,default="BellCascade"},
}
-- Period, left/right lift in degrees, roll, hip compression, ankle and final draw.
-- The shield braces, the baton counts time and the broad fists hang low.
local gestures={
 metronome={period=1.58,l=3,r=6,roll=2,load=.085,ankle=1,draw=6},
 aurelia={period=2.65,l=2,r=7,roll=3,load=.075,ankle=0.83,draw=5},
 typhon={period=2.8,l=5,r=5,roll=2,load=.145,ankle=1.04,draw=9},
 golem={period=3.1,l=4,r=4,roll=3,load=.16,ankle=1.05,draw=5},
 ignis={period=1.84,l=6,r=5,roll=3,load=.105,ankle=0.73,draw=7},
 leviathan={period=2.25,l=4,r=7,roll=2,load=.09,ankle=0.72,draw=6},
 conductor={period=1.34,l=5,r=12,roll=4,load=.07,ankle=0.43,draw=10},
}
-- Keyframes are assemblies, not cosmetic hitboxes. Rotations in degrees, followed by optional
-- xyz offsets. Each attack has a clear held anticipation and its own contact/settle silhouette.
local actions={
 -- The third ranged commitment has its own lead limb and weight transfer.
 -- Keep all movement on the shared rig so body hits follow the visible pose.
 Syncopation={id="metronome",
  tell={body={7,-16,4},armL={28,10,-22},armR={78,-15,22},pendulum={0,0,36}},
  hit={body={-13,12,-4},armL={34,22,-15},armR={18,10,17},pendulum={0,0,-39}}},
 GoldenFan={id="aurelia",
  tell={body={4,-5,-4},armL={46,-34,-16},armR={58,16,29}},
  hit={body={-11,13,4},armL={74,24,-24},armR={23,-12,39}}},
 QuarryBreak={id="golem",
  tell={body={8,12,0,0,-.28,0},armL={42,0,-25},armR={86,0,24},woofer={0,0,0,0,0,.11}},
  hit={body={-20,-13,0,0,-.38,0},armL={20,6,-23},armR={33,-7,13}}},
 DrumRoll={id="typhon",
  tell={body={8,-12,-3},armL={103,0,-17},armR={29,16,23}},
  hit={body={-17,9,4,0,-.4,0},armL={28,8,-13},armR={62,-12,30}}},
 CinderTrail={id="ignis",
  tell={body={8,14,2},armL={78,11,-22},armR={16,-14,19},flame={0,0,-8,0,.13,0}},
  hit={body={-12,-18,-3},armL={35,18,-15},armR={62,21,18},flame={0,0,10,0,.2,-.08}}},
 Riptide={id="leviathan",
  -- Draw the entire cutlass up outside the tricorn before the crossing cut.
  tell={body={8,-14,3},armL={109,-8,-28},armR={68,18,21},sirens={9,0,0}},
  hit={body={-9,14,-3},armL={37,31,-17},armR={30,-27,12},sirens={-7,0,0,0,0,.08}}},
 EclipseChord={id="conductor",
  tell={body={11,15,4,0,.064,0},armL={74,12,-17},armR={94,-14,24}},
  hit={body={-15,-14,-4},armL={17,-12,-31},armR={45,18,23}}},
 PendulumSweep={id="metronome",
  tell={body={5,15,-5},armL={-24,-35,-15},armR={23,0,11},pendulum={0,0,-38}},
  hit={body={-9,-18,3},armL={54,38,-9},armR={-19,0,15},pendulum={0,0,38}}},
 ResonanceKick={id="metronome",
  tell={body={8,-12,5},legL={-12,0,0,0,.22,0},armL={16,-15,-13},armR={21,0,12},pendulum={0,0,26}},
  hit={body={-9,7,-7},legL={32,0,0},armL={-17,-12,-18},armR={-24,8,15},pendulum={0,0,-28}}},
 AnthemLanes={id="aurelia",
  tell={body={7,16,2},armL={53,-34,-12},armR={26,-9,15}},
  hit={body={-9,-14,-2},armL={80,24,-12},armR={15,10,9}}},
 TridentThrust={id="aurelia",
  tell={body={8,-17,3},armL={-26,-15,-12},armR={42,9,17}},
  hit={body={-17,18,-3},armL={89,3,-5,0,0,-.38},armR={21,0,8}}},
 TremorCross={id="typhon",
  tell={body={9,0,0},armL={57,-25,-19},armR={57,25,19}},
  hit={body={-12,0,0},armL={23,12,-29},armR={23,-12,29}}},
 TremorSlam={id="typhon",
  tell={body={11,0,0},armL={126,0,-10},armR={126,0,10}},
  hit={body={-22,0,0,0,-.85,0},armL={10,0,11},armR={10,0,-11}}},
 -- The speaker retracts during the tell and springs back to its seated position.
 FaultLine={id="golem",
  tell={body={11,0,0,0,-.09,0},armL={57,0,-27},armR={57,0,27},woofer={0,0,0,0,0,.12}},
  hit={body={-10,0,0,0,-.12,0},armL={19,5,-30},armR={19,-5,30}}},
 WooferSlam={id="golem",
  tell={body={13,0,0},armL={118,-4,-9},armR={118,4,9},woofer={0,0,0,0,0,.1}},
  -- Keep the legs planted while the torso folds and both fists meet the warning disk.
  hit={body={-60,0,0,0,-1.10,.33},armL={47,5,-12},armR={47,-5,12}}},
 OrganFlames={id="ignis",
  tell={body={8,-10,-3},armL={18,-18,-21},armR={86,-15,8},flame={0,0,4,0,.13,0}},
  hit={body={-10,8,3},armL={23,-7,-23},armR={64,-13,7},flame={0,0,-7,0,.24,-.10}}},
 Backdraft={id="ignis",
  tell={body={7,21,5},armL={-25,-22,-17},armR={51,-18,18},legR={-22,0,0,0,.42,0},flame={0,0,-8,0,.11,0}},
  hit={body={-16,-19,-4},armL={63,32,-9},armR={-20,-11,17},flame={0,0,12,0,.22,-.10}}},
 TwinSirens={id="leviathan",
  -- Keep the shoulder-mounted horns centered over their narrow ground lanes.
  tell={body={9,0,-1.5},armL={17,-5,-22},armR={62,-34,13},sirens={11,0,0}},
  hit={body={5,0,2,0,0,.07},armL={16,0,-12},armR={39,-14,12},sirens={-4,0,0,0,0,.14}}},
 CutlassBroadside={id="leviathan",
  tell={body={7,22,-6},armL={28,-52,-25},armR={28,6,22}},
  hit={body={-11,-20,5},armL={34,49,-20},armR={-16,-8,19}}},
 BellCascade={id="conductor",
  tell={body={4,0,0},armL={105,10,-27},armR={105,-10,27}},
  hit={body={-12,0,0},armL={38,2,-16},armR={38,-2,16}}},
 BatonSweep={id="conductor",
  tell={body={5,-22,6},armL={26,5,-19},armR={62,-49,33}},
  -- Lean over the committed lane and sweep at avatar height with the feet planted.
  hit={body={-46,21,-5},armL={-14,0,-19},armR={-14,34,8}}},
}
-- Countermovement before the tell and a trailing gesture after impact.
-- Each row describes the *additional* swing at the shoulder/hip, in degrees.
-- A windup never plays a hit key, even if its deadline passes over the network.
-- Keep the lead and counterweight opposite so the silhouette reads from behind.
local phrasing={
 [actions.Syncopation]={
  load={armL={37,0,-6},armR={-15,0,9},pendulum={0,0,-38}},
  settle={armR={-9,0,9},pendulum={0,0,24}}},
 [actions.PendulumSweep]={load={armR={25,0,10},armL={8,20,-14}},settle={armR={14,0,2}}},
 [actions.ResonanceKick]={load={armL={18,-8,-20},armR={14,6,12}},settle={armL={12,0,-7}}},
 [actions.GoldenFan]={
  load={armL={-12,10,-19},armR={31,-8,-5}},
  settle={armR={15,8,-4},armL={-6,4,-4}}},
 [actions.AnthemLanes]={load={armR={21,-11,9}},settle={armR={13,0,0}}},
 [actions.TridentThrust]={load={armR={18,7,17}},settle={armR={-7,9,2}}},
 [actions.QuarryBreak]={
  load={armL={26,0,-13},armR={-21,0,0},body={0,-12,0}},
  settle={armL={14,0,-5},armR={-8,0,7}}},
 [actions.FaultLine]={load={armL={-12,0,-10},armR={-12,0,10}},settle={armL={14,0,4},armR={14,0,-4}}},
 [actions.WooferSlam]={load={armL={17,0,-7},armR={17,0,7}},settle={armL={4,0,-2},armR={4,0,2}}},
 -- A right-hand pickup, then raise the opposite mallet for the marching roll.
 [actions.DrumRoll]={
  load={armR={68,0,9},armL={-29,0,-4},body={0,11,6}},
  settle={armL={20,0,-7},armR={-19,0,6}}},
 [actions.TremorCross]={load={armL={18,10,-11},armR={18,-10,11}},settle={armL={8,0,-7},armR={8,0,7}}},
 [actions.TremorSlam]={load={armL={-20,0,-19},armR={-20,0,19}},settle={armL={8,0,-4},armR={8,0,4}}},
 [actions.CinderTrail]={
  load={armR={47,15,13},armL={-16,0,-10},body={0,-17,-5}},
  settle={armR={-14,-9,12},armL={13,0,-3}}},
 [actions.OrganFlames]={load={armL={31,-18,-9},armR={-15,0,0}},settle={armL={9,0,-8}}},
 [actions.Backdraft]={load={armL={26,10,-11},armR={14,0,11}},settle={armR={19,0,7}}},
 [actions.Riptide]={
  load={armL={-17,-14,-21},armR={31,0,14},body={0,13,3}},
  settle={armL={8,13,-12},armR={17,0,4}}},
 [actions.CutlassBroadside]={load={armR={38,0,17}},settle={armR={12,0,10}}},
 [actions.TwinSirens]={load={armL={29,0,-16},armR={-16,0,14}},settle={armL={12,0,-6}}},
 -- Turn the baton with the glove, sweeping out before the raised downbeat.
 [actions.EclipseChord]={
  load={body={-5,-14,-4},armL={-26,0,-13},armR={16,-31,22}},
  settle={armR={14,18,7},armL={15,-7,-4}}},
 [actions.BatonSweep]={load={armL={41,0,-8},armR={-12,13,3}},settle={armL={18,0,-6}}},
 [actions.BellCascade]={load={armL={-25,0,-9},armR={30,0,11}},settle={armL={19,0,-8},armR={-9,0,7}}},
}
local radians=math.pi/180
local zero={0,0,0}
local function ease(x)
 x=math.clamp(x,0,1);return x*x*(3-2*x)
end
local function around(x,y,z,rx,ry,rz)
 return CFrame.new(x,y,z)*CFrame.Angles(rx,ry,rz)*CFrame.new(-x,-y,-z)
end
local function finite(x)
 return type(x)=="number" and x==x and math.abs(x)<math.huge
end
-- A final draw preserves the held silhouette and resolves to the original
-- keyed pose with zero velocity at the committed deadline.
local function gather(fraction)
 if fraction<=.72 or fraction>=1 then return 0 end
 local phase=(fraction-.72)/.28
 return 16*phase*phase*(1-phase)*(1-phase)
end
local function pickup(fraction)
 if fraction<=0 or fraction>=.68 then return 0 end
 return ease(1-math.abs(fraction-.34)/.34)
end
local function attackTimes(state,now,stateAt,attack,recovery)
 local age=finite(stateAt) and math.max(0,now-stateAt) or 1
 if state=="Windup" then
  -- BossState can stream in before BossStateAt. Without its epoch a stale
  -- attack descriptor must not jump a fresh rig to the fully cocked pose.
  if not finite(stateAt) then return 0,0,0 end
  local progress=ease(age/.65)
  if attack and finite(attack.startAt) and finite(attack.attackAt) and attack.attackAt>attack.startAt then
   -- A new state may arrive before all of its attributes replicate. Don't apply an old cast.
   if math.abs(stateAt-attack.startAt)>.15 then return age,0,0 end
   local fraction=(now-attack.startAt)/(attack.attackAt-attack.startAt)
   return age,ease(fraction/.72),0,gather(fraction),pickup(fraction)
  end
  return age,progress,0
 end
 if state=="Recovery" then
  local duration=attack and attack.recovery or .6
  if not finite(duration) or duration<=0 then duration=.6 end
  local timed=attack and finite(attack.startAt) and finite(attack.attackAt) and attack.attackAt>attack.startAt
  local pendingEpoch=timed and stateAt==attack.startAt
  local impact=attack and finite(attack.serial) and attack.serial>0 and attack.serial==attack.impactSerial
   and finite(attack.impactAt) and attack.impactAt<=now and (not timed or attack.impactAt>=attack.attackAt-.05)
   and finite(stateAt) and (pendingEpoch or math.abs(attack.impactAt-stateAt)<.15)
  if impact then
   -- Match confirmed impact serial. A canceled cast relaxes instead of striking.
   local elapsed=math.max(0,now-attack.impactAt)
   local drive=math.min(.105,duration*.23)
   local follow=ease(elapsed/drive)
   local settle=1-ease((elapsed-drive)/(duration-drive))
   return age,(1-follow)*settle,follow*settle
  end
  local prepared,draw,lead=1,0,0
  if timed and finite(stateAt) then
   -- When Recovery arrives alone, hold the pose observed at the transition
   -- briefly, then relax from that pose even if the new epoch never arrives.
   local pending=pendingEpoch and recovery
   local preparedAt=pending and recovery.preparedAt or stateAt
   local releaseAt=pending and recovery.observedAt+.08 or stateAt
   age=math.max(0,now-releaseAt)
   local fraction=(preparedAt-attack.startAt)/(attack.attackAt-attack.startAt)
   prepared=ease(fraction/.72)
   draw=gather(fraction)
   lead=pickup(fraction)
  end
  local relax=1-ease(age/math.min(duration,.32))
  return age,prepared*relax,0,draw*relax,lead*relax
 end
 return age,0,0
end
-- Lead with the side that will swing. A high pair signals a slam, a
-- horizontal spread warns of lanes, and a tilted pair reads as a sweep.
-- Degrees of outward roll per hinge, followed by a common pitch. The
-- outer silhouette remains legible when the player disables motion.
local signals={
 [actions.PendulumSweep]={-22,16,4},[actions.ResonanceKick]={19,-15,9},[actions.Syncopation]={-13,23,-7},
 [actions.AnthemLanes]={-15,-15,-8},[actions.TridentThrust]={15,-24,12},[actions.GoldenFan]={13,13,-3},
 [actions.TremorCross]={-17,-17,6},[actions.TremorSlam]={18,18,-6},[actions.DrumRoll]={12,-19,9},
 [actions.FaultLine]={-14,-14,8},[actions.WooferSlam]={17,17,0},[actions.QuarryBreak]={-16,22,-4},
 [actions.OrganFlames]={-14,16,-4},[actions.Backdraft]={13,13,11},[actions.CinderTrail]={17,-13,6},
 [actions.TwinSirens]={-17,-17,4},[actions.CutlassBroadside]={-24,14,-4},[actions.Riptide]={16,-11,10},
 [actions.BellCascade]={16,16,6},[actions.BatonSweep]={-19,14,-8},[actions.EclipseChord]={-17,-17,12},
}
local function signal(action,side,scale,weight)
 local mark=signals[action]
 local roll=mark[side<0 and 1 or 2]*radians*side
 return around(side*.82*scale,5.7*scale,1.6*scale,mark[3]*radians*weight,0,roll*weight)
end
-- The costume has two rear hinges on the shoulders. These parts exist
-- only in BossAppearance, never in the server's authored contact boxes.
-- Canceled windups relax without the recoil of a committed strike.
local function mantle(id,side,now,gait,tell,hit,draw,idle,scale)
 local phase=now*math.pi*2/gestures[id].period
 local sway=math.sin(phase+side*.53)
 local pulse=sway*idle
 local load=tell+.42*draw
 local follow=4*hit*(1-hit)*(1-tell)
 local pitch,yaw,roll=0,0,0
 if id=="metronome" then
  -- Opposed mechanical ticks, then let the counterweights drop.
  local tick=now%2
  local swing=ease((tick%1)/.22)*2-1
  roll=side*(tick<1 and swing or -swing)*idle*.052+.045*tell-.196*hit+.076*follow
  yaw=.10*draw+.08*hit
 elseif id=="aurelia" then
  -- Unfurl at the last draw and trail the shield during the thrust.
  roll=-.08+.04*pulse+.123*load-.19*hit+.044*follow
  yaw=.14*(1-tell)+.17*hit+.064*follow
 elseif id=="golem" then
  -- The cabinet has a short mechanical travel and heavy return.
  roll=-.025+.017*pulse-.132*load+.067*hit-.072*follow
  yaw=.086*load+.13*hit
 elseif id=="typhon" then
  pitch=.07*pulse+.14*load-.09*hit+.18*follow
  roll=-.09+.04*pulse+.093*tell-.195*hit+.05*follow
  yaw=.08+.065*gait+.12*hit
 elseif id=="ignis" then
  roll=-.12+.052*pulse+.126*load-.24*hit+.087*follow
  yaw=.08+.06*math.sin(phase*2+side)*idle+.16*draw+.19*hit
 elseif id=="leviathan" then
  -- Broader wingbeats during patrol. Spread to balance a committed cut.
  roll=.08+(.11+.042*gait)*math.sin(phase)*idle+.19*load-.32*hit+.145*follow
  yaw=.17+.075*pulse-.12*tell+.14*hit
 elseif id=="conductor" then
  -- The two halves wind against each other and recoil past neutral.
  roll=.08*side*math.sin(phase*.5)*idle+.13*side*load-.28*side*hit+.13*side*follow
  yaw=.08+.056*pulse+.14*tell
 end
 return around(side*.82*scale,5.7*scale,1.6*scale,pitch,-side*yaw,side*roll)
end
local function sample(id,actor,group,now,state,age,tell,hit,scale,action,draw,lead)
 draw=draw or 0
 local trident=group=="trident"
 if trident then group=left end
 local a=action.tell[group] or zero
 local b=action.hit[group] or zero
 local rx,ry,rz=(a[1]*tell+b[1]*hit)*radians,(a[2]*tell+b[2]*hit)*radians,(a[3]*tell+b[3]*hit)*radians
 local phrase=phrasing[action]
 if phrase then
  local offset,weight
  if lead and lead>0 then
   offset=phrase.load[group];weight=lead
  elseif tell==0 and hit>0 and hit<1 then
   offset=phrase.settle[group];weight=16*hit*hit*(1-hit)*(1-hit)
  end
  if offset then
   rx+=offset[1]*weight*radians;ry+=offset[2]*weight*radians;rz+=offset[3]*weight*radians
  end
 end
 local x=((a[4] or 0)*tell+(b[4] or 0)*hit)*scale
 local y=((a[5] or 0)*tell+(b[5] or 0)*hit)*scale
 local z=((a[6] or 0)*tell+(b[6] or 0)*hit)*scale
 local gait=state=="Moving" and ease(age/.26) or 0
 local side=(group=="armL" or group=="legL") and -1 or 1
 local idle=1-math.min(1,tell+hit)
 local gesture=gestures[id]
 if group=="mantleL" or group=="mantleR" then
  local hand=group=="mantleL" and -1 or 1
  local hinge=mantle(id,hand,now,gait,tell,hit,draw,idle,scale)
  if tell>0 then return hinge*signal(action,hand,scale,tell) end
  return hinge
 elseif group=="legL" or group=="legR" then
  if gait==0 and rx==0 and x==0 and y==0 and z==0 then return CFrame.identity end
  local cycle=(age/actor.beat+(side<0 and .5 or 0))%1
  local step=math.sin(cycle*2*math.pi)
  local lift=actor.lift
  if id=="leviathan" and side==1 then lift*=.58 end -- the peg follows a lower swing arc
  -- Counter 2 studs/s of patrol travel during the planted half. The cubic
  -- swing returns heel to toe with matching velocity at both ends.
  local travel=math.min(actor.stride*scale,actor.beat*.5)
  local offset=cycle<.5 and 1+4*cycle-4*ease(cycle*2) or 4*cycle-3
  local rise=math.max(0,step)*lift*math.abs(step)*scale*gait
  local stride=CFrame.new(x,y+rise,z+offset*travel*gait)
  -- Turn a free toe around its own ankle and back to parallel before
  -- contact. The Captain's peg has a smaller arc than the boot.
  if rise>0 then
   return stride*around(side*gesture.ankle*scale,0,0,0,-side*rise/scale*.52,0)
  end
  -- An authored kick pitches the boot and greave together around the hip.
  if rx~=0 then return stride*around(side*scale,actor.hip*scale,0,rx,0,0) end
  return stride
 elseif group=="body" then
  y-=draw*gesture.load*.54*scale
  -- Carry a characteristic rhythm in the torso as well as in the hands.
  -- Both the visible assembly and the server anatomy sample this same sway.
  -- Never move the feet or add root travel to communicate weight.
  if state=="Idle" or state=="Moving" then
   local phase=age*math.pi*2/gesture.period
   local amount=ease(age/.45)
   local beat=math.sin(phase)*amount
   local lift=(1-math.cos(phase))*.5*amount
   if id=="metronome" then
    -- Measured escapement with two short holds.
    rz+=.053*math.clamp(beat*2,-amount,amount)
   elseif id=="aurelia" then
    -- Set the shield before turning the spear toward the opponent.
    ry+=.105*lift;rx-=.04*lift*gait
   elseif id=="typhon" then
    -- Double drum pickup. The second accent is heavier.
    local accent=(.45+.55*lift)*beat
    rz+=.058*accent;rx-=.071*accent*accent
   elseif id=="golem" then
    -- The cabinet settles into each footfall like a piston.
    y-=.082*scale*lift*lift;rx-=.067*(lift+.28*gait)
   elseif id=="ignis" then
    ry-=.091*beat;rz+=.034*lift
   elseif id=="leviathan" then
    -- List toward the peg. The two halves of the stride feel unequal.
    rz-=.064*lift;ry+=.062*beat
   elseif id=="conductor" then
    -- A breath and a held upbeat before the baton opens.
    rx+=.043*beat;ry-=.126*lift*lift
   end
  end
  if gait>0 then
   local swing=math.sin(age/actor.beat*2*math.pi)
   local weight=1-swing*swing
   -- Dip over each planted foot. Weight transfers toward the planted
   -- side while the shoulders turn in opposition to the advancing leg.
   y-=weight*gesture.load*.38*scale*gait
   rx+=(weight-.75)*.055*gait
   ry+=swing*.07*gait
   rz+=swing*actor.sway*gait
  elseif hit==0 and tell>0 and tell<1 then
   -- A short compression before the held tell. Derive from the tell
   -- weight itself so interrupted casts unwind from the observed pose.
   local load=4*tell*(1-tell)
   y-=load*gesture.load*scale
   rx-=load*.044
  elseif tell==0 and hit>0 and hit<.58 then
   -- Lift through neutral only on the way out of a confirmed impact.
   local release=ease((.58-hit)/.37)
   y=y*(1-release)+.24*scale*release*hit
   rx+=release*hit*.12
  end
  return CFrame.new(x,y,z)*around(0,actor.hip*scale,0,rx,ry,rz)
 elseif group=="skirt" or group=="tabard" or group=="cape" or group=="fringe" then
  -- Swing cloth away from planted knees as the upper body folds about
  -- its hip. Keep the embroidery on the same hinge as the cloth panel.
  local step=math.abs(math.sin(age/actor.beat*2*math.pi-.32))*gait
  local drag=hit*(1-hit)*.17+draw*.036
  if group=="skirt" then return around(0,4.1*scale,-.45*scale,.22*tell+.35*hit+.08*step+drag,0,0) end
  if group=="fringe" then return around(0,3.6*scale,-.76*scale,.32*hit+.19*step+drag,0,0) end
  if group=="tabard" then return around(0,4.18*scale,-.76*scale,.11+.13*tell+.24*hit+.07*step+drag,0,0) end
  return around(0,5.65*scale,.82*scale,-.12-.19*tell-.12*hit-.05*step-drag,0,0)
 elseif group==left or group==right then
  if state=="Idle" or state=="Moving" then
   -- Patrol starts just after spawn, so carry a quieter version of the
   -- gesture over the stride. At rest the torso and feet need no writes.
   local phase=age/gesture.period*2*math.pi+side*.65
   local weight=ease(age/.35)*(1-.4*gait)
   rx+=(side<0 and gesture.l or gesture.r)*radians*(.6+.65*math.sin(phase))*weight
   rz+=side*gesture.roll*radians*(.5+.5*math.sin(phase-.8))*weight
   -- Distinct guard cycles, with tools rigid in each hand.
   local beat=.5-.5*math.cos(phase)
   local sweep=math.sin(phase-.42)
   ry+=side*(.044+.076*sweep)*weight
   if id=="metronome" then
    rx+=(side<0 and .074 or .24)*ease((beat-.52)/.42)*weight
    rz+=side*.064*weight
   elseif id=="aurelia" then
    if side>0 then
     rx+=(.11+.24*beat*beat)*weight
     ry-=.22*beat*weight
    else rz-=.055*weight end
   elseif id=="typhon" then
    -- Alternate the two maces, letting each hang low between beats.
    local accent=(.5+.5*math.sin(phase+side*.96))^3
    rx+=.34*accent*weight;rz+=side*(.035+.095*accent)*weight
   elseif id=="golem" then
    rx+=.15*beat*beat*weight;rz+=side*.041*beat*weight
   elseif id=="ignis" then
    -- Draw the mic inward while the instrument arm opens.
    if side>0 then rx+=(.12+.44*beat)*weight;ry+=.24*beat*weight
    else rz-=.132*beat*weight end
   elseif id=="leviathan" then
    if side<0 then
     rx+=(.12+.23*beat)*weight;ry-=.22*beat*weight;rz-=.11*weight
    else rx+=.19*(1-beat)*weight end
   elseif id=="conductor" then
    -- Mark the downbeat, then sweep the baton outward.
    rx+=(side>0 and .29 or .12)*beat*weight
    rz+=side*(.07+.115*sweep)*weight
   end
   if gait>0 then rx+=math.cos(age/actor.beat*2*math.pi-.22)*side*actor.swing*gait end
   if id=="leviathan" and group==left then rz-=.09*gait end
  elseif hit==0 and tell>0 and tell<1 then
   -- The body gathers first, the lead arm follows and both reach the
   -- original contact key without changing server timing or grip.
   rx-=rx*.32*(1-tell)
  elseif tell==0 and hit>0 and hit<1 then
   local lag=hit*(1-hit)*(.54+side*.09)
   rx+=b[1]*radians*lag
   rz+=b[3]*radians*lag
  end
  -- The spear already rides a second hinge. Brace the shield without
  -- pulling the tines behind the helmet during the last warning beat.
  if id~="aurelia" or side>0 then
   rx+=draw*gesture.draw*radians*(side>0 and 1 or .68)
   rz+=side*draw*.032
  end
  local arm=around(side*actor.shoulderX*scale,actor.shoulderY*scale,0,rx,ry,rz)
  if x~=0 or y~=0 or z~=0 then arm=CFrame.new(x,y,z)*arm end
  if trident and action==actions.TridentThrust and hit>0 then
   -- The upright shaft would swing backward as the hand comes forward.
   -- Pitch around the grip so the blade drives into the committed lane.
   return arm*around(-2.17*scale,4.13*scale,-.55*scale,-150*hit*radians,0,-54*hit*radians)
  elseif trident and (action==actions.AnthemLanes or action==actions.GoldenFan) and tell+hit>0 then
   -- Raise the tines outside the helmet, then conduct forward over the three lanes.
   return arm*around(-2.17*scale,4.13*scale,-.55*scale,(-85*tell-130*hit)*radians,0,42*tell*radians)
  end
  return arm
 elseif group=="dial" then
  -- Tick once per second on the shared clock, including late joins.
  local t=now%12
  local tick=math.floor(t)+ease((t%1)/.18)
  return around(0,5.58*scale,1.05*scale,0,0,-tick*math.pi/6)
 elseif group=="pendulum" then
  return around(0,4.35*scale,-1.49*scale,rx,ry,rz+math.sin(now*3.6)*.23*idle)
 elseif group=="earL" or group=="earR" then
  -- The rack slides up its mount before the shoulder rolls overhead.
  local raised=math.min(1,2.55*(tell+hit))
  local inward=group=="earL" and 1 or -1
  return CFrame.new(inward*scale*(.15+.24*raised),(.24+.31*raised)*scale,0)
 elseif group=="flame" then
  -- Rotate around the bases so the crests don't float off the body.
  return CFrame.new(x,y,z)*around(0,7.55*scale,0,rx,ry,rz+math.sin(now*3)*.045*idle)
 elseif group=="woofer" then
  if state=="Idle" or state=="Moving" then
   local beat=.5-.5*math.cos(age*math.pi*4/gesture.period)
   z+=.085*beat*beat*scale
  end
  return CFrame.new(x,y,z)
 elseif group=="sirens" then
  if state=="Idle" or state=="Moving" then
   rx+=math.sin(age*math.pi*2/gesture.period)*.061
  end
  return CFrame.new(x,y,z)*around(0,6.25*scale,.05*scale,rx,ry,rz)
 elseif string.sub(group,1,4)=="bell" then
  local index=tonumber(string.sub(group,5));local row=math.ceil(index/2)
  local s=index%2==1 and -1 or 1
  local bellX=row==1 and 2.05 or row==2 and 2.65 or 2.8
  local bellY=7.8-(row-1)*1.45
  local chord=action==actions.BellCascade or action==actions.EclipseChord
  local clearance=not chord and row==3 and hit*.5 or 0
  -- Pull the orbit behind the raised baton, then let the brass drift
  -- forward again after the stroke. Never animate the clapper separately.
  local retreat=.38*tell+.22*(lead or 0)+.16*hit
  return CFrame.new(s*(tell*(chord and .44 or .09)+hit*.12+clearance)*scale,
   (.11*math.sin(now*2.2+index*.85)*idle+tell*(chord and .44+(3-row)*.11 or .15)-hit*.17)*scale,retreat*scale)
   *around(s*bellX*scale,bellY*scale,.3*scale,0,0,
    .11*math.sin(now*2.2+index*.85)*idle+s*(tell*.24-hit*.33))
 end
 return CFrame.identity
end
-- Preserve the outgoing gait in rig space. Both renderer and contact tests
-- reconstruct this from replicated clocks, including for a late observer.
-- Never interpolate the committed root heading or postpone the warning.
local function approach(id,actor,group,now,state,stateAt,age,tell,hit,scale,action,draw,attack,lead)
 local pose=sample(id,actor,group,now,state,age,tell,hit,scale,action,draw,lead)
 if not attack or (state~="Windup" and state~="Recovery") then return pose end
 local from,start=attack.approachAt,attack.startAt
 if not finite(from) or not finite(start) or from>start or not finite(stateAt)
  or state=="Windup" and math.abs(start-stateAt)>.15 or stateAt<start-.15 then return pose end
 local elapsed=now-start
 if elapsed<0 or elapsed>=.22 then return pose end
 local previous=sample(id,actor,group,start,"Moving",start-from,0,0,scale,action)
 return previous:Lerp(pose,ease(elapsed/.22))
end
local function choose(id,actor,style)
 local action=actions[style]
 return action and action.id==id and action or actions[actor.default]
end
local function stillSignal(id,state,stateAt,attack)
 if state~="Windup" or not attack or not finite(stateAt) or not finite(attack.startAt)
  or math.abs(attack.startAt-stateAt)>.15 or not finite(attack.attackAt) or attack.attackAt<=attack.startAt then return end
 local action=actions[attack.style]
 if action and action.id==id then return action end
end
-- Add a guarded slump and a short shoulder recoil above planted hips.
-- The server samples this same offset once per ray, before its per-part tests.
function Motion.Posture(id,frame,now,state,scale,hp,hitAt,direction)
 local actor=actors[id]
 if not actor or (state~="Idle" and state~="Moving") then return CFrame.identity end
 local fatigue=finite(hp) and ease((.38-hp)/.32) or 0
 local since=finite(hitAt) and now-hitAt
 local pitch,yaw,roll=0,0,0
 if fatigue>0 then
  local breath=math.sin(now*3*math.pi/gestures[id].period)
  pitch=-(.107+.036*breath)*fatigue
  roll=.036*fatigue
 end
 if since and since>=0 and since<.29 and typeof(direction)=="Vector3" then
  local away=frame:VectorToObjectSpace(-direction)
  local pulse=ease(since/.065)*(1-ease((since-.065)/.225))
  pitch+=away.Z*pulse*.103
  yaw+=away.X*pulse*.072
  roll-=away.X*pulse*.095
 end
 if pitch==0 and roll==0 and yaw==0 then return CFrame.identity end
 return around(0,actor.hip*scale,0,pitch,yaw,roll)
end
function Motion.Pose(id,group,now,state,age,scale,reduced,attack)
 local actor=actors[id]
 if reduced and (group=="mantleL" or group=="mantleR") then
  local mark=stillSignal(id,state,now-age,attack)
  if mark then return signal(mark,group=="mantleL" and -1 or 1,scale,1) end
 end
 if reduced or state=="Defeated" or not actor then return CFrame.identity end
 local sAt=now-age
 local _,tell,hit,draw,lead=attackTimes(state,now,sAt,attack)
 local action=choose(id,actor,attack and attack.style)
 local pose=approach(id,actor,group,now,state,sAt,age,tell,hit,scale,action,draw,attack,lead)
 if group=="legL" or group=="legR" then return pose end
 local posture=attack and attack.posture or CFrame.identity
 if group=="body" then return posture*pose end
 return posture*approach(id,actor,"body",now,state,sAt,age,tell,hit,scale,action,draw,attack,lead)*pose
end

-- Follow through on the client-side stage ornaments. A
-- confirmed attack tell overrides a flinch, even during sustained fire.
local function conditionPose(side,frame,now,scale,condition,id)
 local hp=condition.healthFraction
 local fatigue=finite(hp) and ease((.38-hp)/.32) or 0
 local pitch,yaw,roll=0,0,0
 if fatigue>0 then
  local breath=.5+.5*math.sin(now*math.pi*3/gestures[id].period)
  roll=-side*fatigue*(.19+.08*breath)
  pitch=-(.08+.08*breath)*fatigue
 end
 local since=finite(condition.hitAt) and now-condition.hitAt
 if since and since>=0 and since<.29 and typeof(condition.direction)=="Vector3" then
  local localSource=frame:VectorToObjectSpace(condition.direction)
  local horizontal=math.sqrt(localSource.X^2+localSource.Z^2)
  if finite(horizontal) and horizontal>.05 then
   local x,z=localSource.X/horizontal,localSource.Z/horizontal
   local recoil=ease(since/.065)*(1-ease((since-.065)/.225))
   local push=recoil*(.7+.3*side*x)
   pitch-=z*push*.23
   yaw-=x*push*.29
   roll+=x*push*.19
  end
 end
 if pitch==0 and yaw==0 and roll==0 then return CFrame.identity end
 return around(side*.82*scale,5.7*scale,1.6*scale,pitch,yaw,roll)
end

-- Each defeat settles from the last displayed pose. The fight is already
-- over; never advance an attack, play a contact or move the gameplay root.
-- Hip pitch, yaw, roll, shoulder drop L/R and mantle fold in degrees.
local exits={
 metronome={-15,-13,17,22,-8,-32}, -- mechanism winds down off balance
 aurelia={-19,12,-7,5,52,-22}, -- shield comes to rest across the chest
 typhon={-28,0,0,22,22,-18}, -- sink into a symmetrical bow
 golem={-18,-4,3,8,9,-31}, -- cabinet folds shut
 ignis={-11,21,-12,33,6,-19}, -- turn away from the microphone
 leviathan={-16,-18,11,7,42,-29}, -- lower the cutlass, brace with the hook
 conductor={-26,7,-6,42,14,-16}, -- a final bow with the baton lowered
}
local function curtain(self,actor,now,stateAt)
 if not self.exitFrames and not self.lastGroupFrames.body then return end
 local previous=self.exitFrames
 if not previous then
  previous=table.clone(self.lastGroupFrames);self.exitFrames=previous
 end
 local duration=.28
 local t=math.clamp((now-stateAt)/duration,0,1)
 if t==0 or self.exitAt and self.exitAt>=t then return end
 local scale=self.scale
 local key=exits[self.id]
 local fall=ease(t/.86)
 local armBlend=ease((t-.08)/.92)
 local chest=self.frame*around(0,actor.hip*scale,0,key[1]*radians,key[2]*radians,key[3]*radians)
 local torso=previous.body:Lerp(chest,fall)
 local parts,frames=self.parts,self.frames
 table.clear(parts);table.clear(frames)
 for group,entries in pairs(self.groups) do
  local start=previous[group] or previous.body
  local pose=torso
  if group=="legL" or group=="legR" then
   pose=start:Lerp(self.frame,fall)
  elseif group~="body" then
   local localStart=previous.body:ToObjectSpace(start)
   local rest=CFrame.identity
   if group==left or group==right or group=="trident" then
    local side=group==right and 1 or -1
    rest=around(side*actor.shoulderX*scale,actor.shoulderY*scale,0,
     key[side<0 and 4 or 5]*radians,0,side*.22)
   elseif group=="mantleL" or group=="mantleR" then
    local side=group=="mantleL" and -1 or 1
    rest=around(side*.82*scale,5.7*scale,1.6*scale,-.16,0,side*key[6]*radians)
   end
   pose=torso*localStart:Lerp(rest,armBlend)
  end
  self.lastGroupFrames[group]=nil
  for _,entry in ipairs(entries) do
   if entry.part.Parent then
    if self.move then table.insert(parts,entry.part);table.insert(frames,pose*entry.base)
    else entry.part.CFrame=pose*entry.base end
   end
  end
 end
 if self.move and #parts>0 then self.move(parts,frames) end
 self.exitAt=t
end
function Motion.new(model,id,center,scale,bulkMove)
 local anchor=CFrame.new(center)
 local motion={model=model,id=id,scale=scale or 1,frame=anchor,defeatFade=0,groups={},lastGroupFrames={},pendingGroupFrames={},stopped=false,parts={},frames={}}
 model.WorldPivot=anchor
 motion.move=bulkMove
 for _,part in ipairs(model:GetDescendants()) do
  if part:IsA("BasePart") then
   local base=anchor:ToObjectSpace(part.CFrame)
   local p=base.Position
   local key=Motion.Group(id,part.Name,p.X/motion.scale,p.Y/motion.scale)
   local group=motion.groups[key];if not group then group={};motion.groups[key]=group end
   table.insert(group,{part=part,base=base})
  end
 end
 function motion:Step(target,state,now,dt,reduced,stateAt,attack,condition)
  if self.stopped or not self.model.Parent then return false end
  local actor=actors[self.id]
  if not actor then return false end
  local defeated=state=="Defeated"
  local fade=0
  if defeated then
   fade=(reduced or not finite(stateAt)) and 1 or math.max(self.defeatFade,ease((now-stateAt)/.45))
  end
  if fade~=self.defeatFade then
   self.defeatFade=fade
   for _,entries in pairs(self.groups) do
    for _,entry in ipairs(entries) do
     if entry.part.Parent then entry.part.LocalTransparencyModifier=fade end
    end
   end
  end
  if defeated and fade<1 then curtain(self,actor,now,stateAt) end
  if defeated then self.quietTarget=nil;return true,fade==1 end
  self.exitFrames=nil;self.exitAt=nil
  -- A reduced, stationary rig only needs a pose when the root or effects mode changes.
  local mark=reduced and stillSignal(self.id,state,stateAt,attack) or nil
  if self.quietMark~=mark then self.quietTarget=nil;self.quietMark=mark end
  local quietTarget=reduced and state~="Moving" and target or nil
  if quietTarget and self.quietTarget==quietTarget then return true end
  self.quietTarget=nil
  -- No root offset or extrapolation. Windup and recovery follow the committed server facing.
  local alpha=state=="Moving" and (1-math.exp(-math.clamp(dt,0,.1)*16)) or 1
  self.frame=self.frame:Lerp(target,alpha)
  local quiet=reduced
  local poseState=state
  local startAt=attack and attack.startAt
  if state=="Windup" and finite(startAt) and finite(stateAt) then
   if stateAt==startAt then self.windupStart,self.windupAt=startAt,now
   elseif self.windupStart==startAt and stateAt>startAt and finite(attack.attackAt)
    and stateAt<=attack.attackAt+.25 then
    -- StateAt can describe recovery before BossState changes. Only reuse a
    -- windup observed for this same cast; contact still needs confirmation.
    poseState="Recovery"
   end
  end
  if poseState=="Recovery" then
   if not self.recovery or self.recovery.startAt~=startAt then
    local preparedAt=self.windupStart==startAt and self.windupAt or startAt or now
    self.recovery={startAt=startAt,observedAt=now,preparedAt=preparedAt}
   end
  else
   self.recovery=nil
  end
  if state~="Windup" then self.windupStart,self.windupAt=nil,nil end
  local age,tell,hit,draw,lead=attackTimes(poseState,now,stateAt,attack,self.recovery)
  local action=choose(self.id,actor,attack and attack.style)
  local body=quiet and CFrame.identity or approach(self.id,actor,"body",now,poseState,stateAt,age,tell,hit,self.scale,action,draw,attack,lead)
  if not quiet and condition and (poseState=="Idle" or poseState=="Moving") then
   body=Motion.Posture(self.id,self.frame,now,poseState,self.scale,condition.healthFraction,condition.hitAt,condition.direction)*body
  end
  local parts,frames=self.parts,self.frames
  local lastGroupFrames,pendingGroupFrames=self.lastGroupFrames,self.pendingGroupFrames
  table.clear(parts);table.clear(frames)
  table.clear(pendingGroupFrames)
  for key,entries in pairs(self.groups) do
   local pose=key=="body" and body or quiet and CFrame.identity or approach(self.id,actor,key,now,poseState,stateAt,age,tell,hit,self.scale,action,draw,attack,lead)
   if key=="mantleL" or key=="mantleR" then
    local side=key=="mantleL" and -1 or 1
    if mark then pose=signal(mark,side,self.scale,1)
    elseif not quiet and condition and (poseState=="Idle" or poseState=="Moving") then
     pose=pose*conditionPose(side,self.frame,now,self.scale,condition,self.id)
    end
   end
   if not quiet and key~="body" and key~="legL" and key~="legR" then pose=body*pose end
   local world=self.frame*pose
   -- Skip exact repeats without reducing the sampling rate or blending time.
   if lastGroupFrames[key]~=world then
    -- A failed submission may have moved some parts, so retry the entire group.
    lastGroupFrames[key]=nil
    pendingGroupFrames[key]=world
    for _,entry in ipairs(entries) do
     if entry.part.Parent then
      if bulkMove then
       table.insert(parts,entry.part);table.insert(frames,world*entry.base)
      else
       entry.part.CFrame=world*entry.base
      end
     end
    end
   end
  end
  if bulkMove and #parts>0 then bulkMove(parts,frames) end
  for key,world in pairs(pendingGroupFrames) do lastGroupFrames[key]=world end
  self.quietTarget=quietTarget
  return true
 end
 function motion:Destroy()
  self.exitFrames=nil;self.move=nil
  self.stopped=true;table.clear(self.groups);table.clear(self.lastGroupFrames);table.clear(self.pendingGroupFrames)
  table.clear(self.parts);table.clear(self.frames)
 end
 return motion
end
return Motion

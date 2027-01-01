"""Guard free aim and keep the aim readout backed by the camera ray."""
import re
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

client = Path(__file__).resolve().parents[1] / 'src/StarterPlayer/StarterPlayerScripts/Client.client.luau'
source = client.read_text(encoding='utf-8')
# R is now scoped to the on-court retry. Keep rejecting every other R binding,
# including one that tries to acquire a combat target outside that branch.
retry = ' if k==Enum.KeyCode.R and academy.idleOffer=="retry" then academy.retryNick();return end'
def has_lock(text):
    other = '\n'.join(line for line in text.splitlines() if line != retry)
    return re.search(r'\b(?:LockOn|LockTarget|LockedTarget|lockContext|lockController|toggleLock|resolveLock|ButtonR3|KeyCode\.R)\b', other)
assert source.splitlines().count(retry) == 1
assert not has_lock(source), 'Target lock returned'
assert has_lock(source + '\nif k==Enum.KeyCode.R then acquire() end')
assert has_lock(source.replace(retry, retry.replace('retryNick()', 'acquire()')))
assert has_lock(source + '\ntoggleLock()')
reticle_visibility = next(line.strip().split('reticle.Visible=',1)[1] for line in source.splitlines() if 'reticle.Visible=' in line and 'usesCenterAim() and aimVisible' in line)
target_visibility = next(line.strip().split('=',1)[1] for line in source.splitlines() if line.strip().startswith('aimInfo.Visible=aimShown'))
aim_gate = next(line.strip() for line in source.splitlines() if line.strip().startswith('local aimVisible='))
card_gate = next(line.strip() for line in source.splitlines() if line.strip().startswith('local hasAimCard='))
shown_gate = next(line.strip() for line in source.splitlines() if line.strip().startswith('local aimShown='))
assert 'local ray,hit,trainer,aimPoint,bossHit=aimRay(data.testBeamActive and academy.testAimPoint or nil);local object=trainer or hit and hit.Instance' in source
assert 'academy.bossAt(bossHit,bossRoot,aimPoint,beamStats)' in source
assert re.search(r'local function releaseCapture\(source\).*?local _,_,_,point=aimRay\(\).*?aim=point', source, re.S)
assert 'local _,_,_,point=aimRay()\n   return point' in source, 'Voice cast no longer uses the same aim point as the HUD'
head_start = 'function academy.trainingHeadAt('
head_end = 'local function usesCenterAim()'
assert head_start in source, 'Training heads are invisible to the aim HUD'
head_helper = source[source.index(head_start):source.index(head_end,source.index(head_start))]
aim = source[source.index("local function usesCenterAim()"):source.index('if remotes:GetAttribute("AutomaticVoice")')]
setup = """
local cast, projected, hit, ray
local traceModel,traceDistance,checkedLimit
local traceBoss,bossEntry,bossDepth,bossLimit
local academy={
 trainingHeadAt=function(_,limit)checkedLimit=limit;if traceModel and traceDistance<limit then return traceModel,traceDistance end end,
 bossIntersection=function(_,limit)
  bossLimit=limit
  if traceBoss and bossEntry<limit then return traceBoss,bossDepth end
 end,
}
local p={Character={}}
local Players={list={p}}
function Players:GetPlayers()return self.list end
function p:GetAttribute(k)return self[k] end
local mouse={X=125,Y=61}
local UIS={PreferredInput='mouse',GetMouseLocation=function()return mouse end}
local half={X=320,Y=180}
local viewport=setmetatable({X=640,Y=360},{__div=function(_,divisor)
 assert(divisor==2)
 return half
end})
local camera={ViewportSize=viewport,ViewportPointToRay=function(_,x,y)
 projected={x,y}
 ray={Origin=setmetatable({},{__add=function(_,distance)return distance+1000 end}),Direction=setmetatable({},{__mul=function(_,distance)return distance end})}
 return ray
end}
local workspace={Raycast=function(_,origin,distance,params)
 cast={origin=origin,distance=distance,params=params}
 return hit
end}
local RaycastParams={new=function()return {}end}
local Enum={RaycastFilterType={Exclude='exclude'},PreferredInput={Touch='touch',Gamepad='gamepad',KeyboardAndMouse='mouse'}}
"""
checks = """
assert(aimRay()==nil and cast==nil,'Missing camera cast a ray')
workspace.CurrentCamera=camera
camera.ViewportSize={X=1,Y=360}
assert(aimRay()==nil and cast==nil,'Unusable viewport cast a ray')
camera.ViewportSize=viewport
hit={Instance={Name='Wall'},Position={}}
local sampled, result=aimRay()
assert(sampled==ray and result==hit,'Free aim did not preserve first hit')
assert(projected[1]==125 and projected[2]==61,'Mouse aim moved off the cursor')
assert(cast.origin==ray.Origin and cast.distance==1000,'Camera ray range changed')
assert(cast.params.FilterType=='exclude' and cast.params.FilterDescendantsInstances[1]==p.Character
 and cast.params.RespectCanCollide==true,'Free aim stopped respecting avatar exclusion or cover')
traceModel={};traceDistance=7
hit.Distance=9
local aimedRay,solid,headModel,point=aimRay()
assert(aimedRay==ray and solid==hit and headModel==traceModel and point==1007 and checkedLimit==9,
 'Visible training head did not use the exact camera ray entry')
traceBoss={};bossEntry=5;bossDepth=6
local _,behindBoss,trainerBehind,bodyPoint,bossModel=aimRay()
assert(bossModel==traceBoss and bodyPoint==1006 and behindBoss==nil and trainerBehind==nil and bossLimit==7,
 'Visible boss body did not set the shared free aim point')
bossEntry=8;bossDepth=8.5
local _,cover,nearestTrainer,nearestPoint,farBoss=aimRay()
assert(farBoss==nil and nearestTrainer==traceModel and nearestPoint==1007,'Boss farther than the trainer intercepted the ray')
traceModel=nil;bossEntry=10;bossDepth=10
local _,worldHit,_,wallPoint,occludedBoss=aimRay()
assert(occludedBoss==nil and worldHit==hit and wallPoint==hit.Position and bossLimit==9,
 'Boss behind the first solid hit intercepted the ray')
hit=nil;bossEntry=5;bossDepth=8
local _,miss,_,openPoint,openBoss=aimRay()
assert(openBoss==traceBoss and openPoint==1008 and miss==nil,'Sky behind the boss pulled the cast past its body')
traceBoss=nil
traceModel=nil
local first=sampled
mouse.X=430
hit=nil
sampled, result=aimRay()
assert(projected[1]==430 and sampled==ray and sampled~=first and result==nil,'Off-target sample kept old aim')
UIS.PreferredInput=Enum.PreferredInput.Gamepad
aimRay()
assert(usesCenterAim() and projected[1]==320 and projected[2]==180,'Gamepad aim reused a parked mouse')
UIS.PreferredInput=Enum.PreferredInput.Touch
aimRay()
assert(usesCenterAim() and projected[1]==320 and projected[2]==180,'Touch aim moved off the crosshair')
UIS.PreferredInput=Enum.PreferredInput.KeyboardAndMouse
aimRay()
assert(not usesCenterAim() and projected[1]==430 and projected[2]==61,'Hybrid device did not return to mouse aim')
academy.partyWorld=true
local solo={Character={},GetAttribute=p.GetAttribute,PartySize=1}
local grouped={Character={},GetAttribute=p.GetAttribute,PartySize=3}
local locked={Character={},GetAttribute=p.GetAttribute,PartyExitLock=true}
Players.list={p,solo,grouped,locked}
aimRay()
local excluded=cast.params.FilterDescendantsInstances
assert(#excluded==3 and table.find(excluded,p.Character) and table.find(excluded,grouped.Character)
 and table.find(excluded,locked.Character),'Protected player bodies blocked aim or solo opponents disappeared')
p.PartySize=2;aimRay()
assert(#cast.params.FilterDescendantsInstances==4,'Party aim stopped on a solo player')
p.PartySize=1;p.PartyExitLock=true;aimRay()
assert(#cast.params.FilterDescendantsInstances==4,'Exit lock aim stopped on a solo player')
academy.partyWorld=false;aimRay()
assert(#cast.params.FilterDescendantsInstances==1,'Hall inherited party filters')
academy.hallWorld=true;grouped.DuelRing=77;locked.DuelRing=77
aimRay()
assert(#cast.params.FilterDescendantsInstances==3 and not table.find(cast.params.FilterDescendantsInstances,solo.Character),'Duel screened normal play')
p.DuelRing=77;locked.DuelRing=78;aimRay()
assert(#cast.params.FilterDescendantsInstances==3 and not table.find(cast.params.FilterDescendantsInstances,grouped.Character),'Duel screened by other ring')
print('PASS free aim across mouse, touch and gamepad with camera guards, cover, hit and miss')
"""
def run(implementation, expected=None, preamble=setup, verify=checks):
    with TemporaryDirectory() as folder:
        fixture = Path(folder) / 'FreeAim.luau'
        fixture.write_text(preamble + implementation + verify, encoding='utf-8')
        result = subprocess.run(['luau', str(fixture)], capture_output=True, text=True)
    if expected:
        assert result.returncode and expected in result.stderr, result.stdout + result.stderr
        print('PASS control: ' + expected)
    else:
        assert result.returncode == 0, result.stderr
        print(result.stdout, end='')


run(aim)
visibility = """
local function visibility(gameplayVisible,windowFocused,alive,root,text,overlayEnabled,hostEnabled,testAim)
 local academy={testAimPoint=testAim}
 local aimGui={Enabled=overlayEnabled~=false}
 local aimInfo={Text=text or 'Target',Parent={Enabled=hostEnabled~=false}}
 AIM_GATE
 CARD_GATE
 SHOWN_GATE
 return RETICLE,TARGET
end
UIS.PreferredInput=Enum.PreferredInput.Gamepad
local shown,target=visibility(true,true,true,{})
assert(shown and target,'Gamepad lost its aim UI in gameplay')
shown,target=visibility(true,true,true,{},'Boss',true,true,{})
assert(not shown and target,'Live reticle duplicated Test Aim')
for _,state in ipairs({{true,true,false,{}},{true,true,true,nil},{true,false,true,{}},{false,true,true,{}}}) do
 shown,target=visibility(table.unpack(state,1,4))
 assert(not shown and not target,'Aim UI survived an unavailable avatar or gameplay view')
end
UIS.PreferredInput=Enum.PreferredInput.KeyboardAndMouse
shown,target=visibility(true,true,true,{})
assert(not shown and target,'Mouse lost its target card or gained a reticle')
UIS.PreferredInput=Enum.PreferredInput.Gamepad
shown,target=visibility(true,true,true,{},'')
assert(shown and not target,'Empty target card resurfaced without a new aim sample')
shown,target=visibility(true,true,true,{},'Boss',true,false)
assert(shown and not target,'Disabled host left its aim card eligible to suppress the world plate')
shown,target=visibility(true,true,true,{},'Boss',false,true)
assert(not shown and target,'Disabled overlay hid a card on the enabled main GUI')
print('PASS aim UI visibility across menu, focus, respawn and input modes')
""".replace('AIM_GATE',aim_gate).replace('CARD_GATE',card_gate).replace('SHOWN_GATE',shown_gate).replace('RETICLE',reticle_visibility).replace('TARGET',target_visibility)
run(aim,verify=visibility)
run(aim,'Aim UI survived an unavailable avatar or gameplay view',verify=visibility.replace(aim_gate,'local aimVisible=gameplayVisible'))
run(aim,'Empty target card resurfaced without a new aim sample',verify=visibility.replace(card_gate,'local hasAimCard=aimVisible'))
run(aim,'Disabled host left its aim card eligible to suppress the world plate',
    verify=visibility.replace(shown_gate,'local aimShown=hasAimCard'))
early_start = source.index(' if aimVisible and (layoutChanged or academy.actionAimDirty)')
early = source[early_start:source.index(' if sustainedBeams then',early_start)]
assert early_start < source.index('elapsed+=dt;if elapsed<.15')
damage_placement = source[source.index('function academy.shortAimInset('):source.index('function academy.bossCardHitsProfile(')]
plate_start = source.index('function academy.updateAimedBossPlate(')
plate_placement = source[plate_start:source.index('\nownClient(',plate_start)]
early_setup = """
local viewport={X=750,Y=381}
local touch,topDamageLane=true,true
local oldHost,disabledHost={Enabled=true},{Enabled=false}
local aimInfo={Text='Boss',Visible=true,Parent=oldHost}
local board={Enabled=false}
local core={FindFirstChild=function(_,name)if name=='BossNameplate' then return board end end}
board.Parent=core
local academy={hiddenBossPlate=board}
local aimGui={AbsolutePosition={X=0,Y=-58}}
local hitText={Visible=true}
local Config={}
local UDim2={fromOffset=function(x,y)return {X=x,Y=y}end,
 new=function(_,x,_,y)return {X=x,Y=y}end}
local inset={Min={X=164,Y=-58},Max={X=568,Y=0},Width=404,Height=58}
local function armPreviousCard()
 aimInfo.Parent=oldHost;aimInfo.Visible=true;board.Enabled=false
 academy.hiddenBossPlate=board;academy.desktopBossAimInset=inset
 academy.layoutDamageBadge(viewport,touch,topDamageLane)
end
function academy.layoutAimCard() aimInfo.Parent=disabledHost end
""" + damage_placement + plate_placement + "\nlocal function step(aimVisible,layoutChanged)\n"
early_checks = """
end
armPreviousCard()
step(true,true)
assert(aimInfo.Parent==disabledHost and not aimInfo.Visible and board.Enabled,
 'Changing to a disabled host did not restore the plate before the next aim sample')
assert(not academy.desktopBossAimInset and hitText.Visible and hitText.Position.Y==10 and hitText.Size.Y==26,
 'Changing to a disabled host did not clear the desktop damage inset immediately')
armPreviousCard()
step(false,false)
assert(not aimInfo.Visible and board.Enabled and not academy.desktopBossAimInset and hitText.Position.Y==10,
 'Closing the early aim gate did not restore the plate and damage lane')
print('PASS early aim visibility restores the boss plate and damage lane (mock GUI)')
"""
run(early, preamble=early_setup, verify=early_checks)
run(early.replace('or not (aimInfo.Parent and aimInfo.Parent.Enabled)',''),
    'Changing to a disabled host did not restore the plate before the next aim sample',early_setup,early_checks)
run(early.replace('academy.setDesktopBossAimInset(nil,viewport,touch,topDamageLane);',''),
    'Changing to a disabled host did not clear the desktop damage inset immediately',early_setup,early_checks)
# Run the real throttled target-selection block against counted UI properties.
sample_start = source.index('elapsed+=dt;if elapsed<.15')
sample_start = source.index('\n', sample_start)
sample_end = source.index('\n local miniVisible=',sample_start)
sample = source[sample_start:sample_end]
sample_setup = """
local Config={ObjectDestruction=false}
local original={Text='',TextColor3='gold',Visible=false,BackgroundTransparency=1}
local writes={Text=0,TextColor3=0}
local aimEdge={Transparency=1}
local aimInfo=setmetatable({Parent={Enabled=true},FindFirstChild=function()return aimEdge end},{
 __index=function(_,key)return original[key] end,
 __newindex=function(_,key,value)
  if writes[key] then writes[key]+=1 end
  original[key]=value
 end,
})
local focus={word='Rookie',ready=true,active=true}
local lastBossLayout,lastPlateCore,lastTrainerLayout
local recapReflows={}
local stats,aimPoint={},{}
local academy={
 damageReadout={phase='recap'},
 beamPreviewStats=function()return stats end,trainingPreviewStats=function()return {} end,
 compactBossReadout=function()return false end,
 updateAimedBossPlate=function(core)lastPlateCore=core end,trainerAimClear=function()return true end,
 bossAt=function(hit,root,point,preview)
  if hit then assert(point==aimPoint and preview==stats,'Boss edge did not share the current aim and range') end
  return hit,not focus.direct
 end,
 bossBeamStatus=function(_,point,target,preview)
  assert(point==aimPoint and target.Name=='test-boss' and preview==stats,'Direct hit used a different aim or stale range')
  return 'BEHIND COVER'
 end,
 bossInsideRing=function()return true end,bossDisplayPhase=function()return 'Idle' end,
 BossCatalog={Entries={{id='test-boss',name='Test Conductor',shortName='Conductor',level=95}}},
}
academy.layoutAimCard=function(_,_,_,boss,trainer)
 lastBossLayout=boss;lastTrainerLayout=trainer
 academy.bossAimOnRail=boss==true
end
academy.stepDamageReadout=function(_,dt,available)
 table.insert(recapReflows,{dt=dt,available=available,boss=academy.bossAimOnRail and original.Visible})
end
local boss={Name='test-boss',FindFirstChild=function()return {}end,GetAttribute=function()end}
local body={GetAttribute=function(_,key)
 if key=='NpcId' then return 'rookie' elseif key=='TrainingTier' and focus.trainer then return 'rookie' end
end,IsA=function()return true end,FindFirstChild=function()return {}end,FindFirstChildOfClass=function()return {}end}
local p={Character={FindFirstChild=function()return {Position={}}end},GetAttribute=function()end}
local Players={GetPlayerFromCharacter=function()end}
local gold,white='gold','white'
local data={level=1,micReady=true}
local workspace={}
local power,voiceActive,protectionRemaining=1,false,0
local gameplayVisible,windowFocused,alive=true,true,true
local noticeNow,devPanel=1,{Visible=false}
local viewport,touch,topDamageLane={X=750,Y=381},true,false
local hitText={Visible=false}
local cd=0
local sampledPixel,opening
local sustainedRules={MinimumPower=.08}
local function aimRay(pixel)
 sampledPixel=pixel
 if not focus.active then return end
 if focus.boss then return {},nil,nil,aimPoint,boss end
 return {},nil,body,{}
end
local function beamTargetRange()end
local function targetCovered()return false end
local function residentTargetInfo()return focus.word,focus.ready end
local localFlightTools=false
local function previewAttackOrigin()return {} end
local function bossTargetInfo(...)
 focus.label,focus.reward=...
 focus.beamStatus,focus.blocked,opening=select(8,...)
 return focus.word,focus.ready,focus.replaces
end
""" + damage_placement + "\nlocal function step(aimVisible)\n"
sample_checks = """
end
step(true)
assert(original.Text=='Rookie' and original.Visible and original.TextColor3=='gold','Target was not shown')
writes.Text,writes.TextColor3=0,0
for _=1,120 do step(true) end
assert(writes.Text==0 and writes.TextColor3==0, string.format('Stationary aim rewrote %d texts and %d colors',writes.Text,writes.TextColor3))
focus.word='Rookie · cooldown';focus.ready=false
step(true)
assert(original.Text==focus.word and original.TextColor3=='white' and writes.Text==1 and writes.TextColor3==1,'Aim feedback failed to update')
academy.desktopBossAimInset={}
focus.active=false;step(true)
assert(original.Text=='' and not original.Visible,'Aim miss left stale text')
assert(not academy.desktopBossAimInset,'Aim miss retained the desktop damage inset')
writes.Text,writes.TextColor3=0,0
step(false);step(false)
assert(writes.Text==0 and writes.TextColor3==0,'Hidden aim card rewrote text')
focus.active=true;step(true)
assert(original.Text==focus.word and original.Visible,'Aim card did not recover after a miss')
focus.boss=true;focus.word='Boss · waiting';step(true)
assert(original.Visible and original.Text==focus.word and lastBossLayout==true,
 'Boss card without a health fraction did not use the boss layout')
assert(#recapReflows==1 and recapReflows[1].boss and recapReflows[1].dt==0 and recapReflows[1].available,
 'Fight recap did not move in the same frame as boss aim')
assert(lastPlateCore==nil,'Nonreplacement boss card hid the world plate')
focus.direct=true
for _,level in ipairs({1,10,20,30,40,50,60,70,80,90,100}) do
 data.level=level;step(true)
 assert(focus.beamStatus=='BEHIND COVER','Boss cover check skipped below reward level')
 assert(focus.reward==95 and focus.label==(level<95 and 'Conductor' or 'Test Conductor · LV 95'),'Wrong reward threshold or title')
end
data.level=1;data.testSession=true;step(true)
assert(focus.blocked=='REJOIN TO FIGHT' and not focus.reward,'Hosted tester was offered a boss fight or reward')
data.testBeamDamageAvailable=true;step(true)
assert(not focus.blocked and not focus.reward and focus.beamStatus=='BEHIND COVER','Authorized hosted practice lost cover checks or saw a reward')
data.testBeamDamageAvailable=nil
localFlightTools=true;step(true)
assert(not focus.blocked and not focus.reward and focus.beamStatus=='BEHIND COVER','Local tester lost cover checks or saw a reward')
focus.direct=false
academy.testAimPoint={X=44,Y=55};data.testBeamActive=true;data.testBeamEffectivePower=.5;step(true)
assert(sampledPixel==academy.testAimPoint and opening=="TEST BEAM","Active test ignored the panel aim or prompted for voice")
data.testBeamEffectivePower=.07;step(true)
assert(opening=="LOW POWER","Below-gate test displayed a damaging cast")
data.testBeamActive=false;step(true)
assert(sampledPixel==nil and opening==nil,"Stopped test displaced normal aim")
focus.replaces=true;step(true)
assert(lastPlateCore~=nil,'Replacement boss card did not hide the world plate')
focus.boss=false;focus.word='Rookie';step(true)
assert(lastPlateCore==nil,'Trainer card left the world boss plate hidden')
assert(original.Visible and original.Text==focus.word and lastBossLayout==false,
 'Boss-to-trainer transition retained the boss layout')
assert(#recapReflows==2 and not recapReflows[2].boss and recapReflows[2].dt==0 and recapReflows[2].available,
 'Fight recap did not restore in the same frame as boss aim cleared')
focus.trainer=true;step(true)
assert(lastTrainerLayout==true and lastBossLayout==false,'Aimed trainer did not request its tablet rail')
focus.trainer=false;step(true)
assert(lastTrainerLayout==false,'Ordinary aim inherited the trainer rail')
local disabledHost={Enabled=false}
academy.layoutAimCard=function() aimInfo.Parent=disabledHost end
focus.boss=true;focus.word='Boss · locked';focus.replaces=true;step(true)
assert(aimInfo.Parent==disabledHost and not original.Visible and lastPlateCore==nil,
 'Sample suppressed the plate using the old host instead of the host selected by layout')
print('PASS native-source aim card block with 120 unchanged samples and transition checks (mock GUI)')
"""
run(sample, preamble=sample_setup, verify=sample_checks)
head_setup = '''
local academy={}
local tagged={}
local game={GetService=function(_,name)
 assert(name=='CollectionService')
 return {GetTagged=function(_,tag)assert(tag=='TrainingAimHead');return tagged end}
end}
local size=setmetatable({},{__div=function(_,d)return {X=2/d,Y=1/d,Z=1/d} end})
local function head(name,x,y,z,rotated,active)
 local parent={name=name,GetAttribute=function(_,key) assert(key=='ResidentActive');return active end}
 local function rotate(a,b,c)if rotated then return {X=c,Y=b,Z=-a} end;return {X=a,Y=b,Z=c} end
 local cf={PointToObjectSpace=function(_,v)return rotate(v.X-x,v.Y-y,v.Z-z) end,VectorToObjectSpace=function(_,v)return rotate(v.X,v.Y,v.Z) end}
 return {Parent=parent,CFrame=cf,Size=size}
end
'''
head_checks = '''
local ray={Origin={X=0,Y=0,Z=0},Direction={X=0,Y=0,Z=-1}}
local near=head('near',0,0,-8,true,true)
local far=head('far',0,0,-20,false,true)
local inactive=head('inactive',0,0,-4,false,false)
local offAxis=head('off axis',2,0,-5,false,true)
local behind=head('behind camera',0,0,5,false,true)
tagged={far,inactive,offAxis,behind,near,{Parent=nil}}
assert(academy.trainingHeadAt(ray,1000)==near.Parent,'Nearest active intersected head was not selected')
assert(academy.trainingHeadAt(ray,6)==nil,'Solid cover was ignored')
assert(academy.trainingHeadAt(ray,7)==nil,'Head tied with solid geometry won')
local model,distance=academy.trainingHeadAt(ray,7.25)
assert(model==near.Parent and distance==7,'Turned head used the wrong local axis')
local cameraOverlap=head('camera overlap',0,0,0,false,true)
tagged={cameraOverlap,near}
assert(academy.trainingHeadAt(ray,1000)==near.Parent,'Camera inside a head produced a zero-distance aim point')
tagged={inactive,offAxis,behind}
assert(academy.trainingHeadAt(ray,1000)==nil,'Inactive or missed head selected')
tagged={}
assert(academy.trainingHeadAt(ray,1000)==nil,'Unstreamed head selected')
print('PASS fighter head selection, nearest geometry, cover and inactive targets (vector doubles)')
'''
run(head_helper, preamble=head_setup, verify=head_checks)
if '--negative-controls' in sys.argv:
    run(sample.replace('and not outsideRing then','and not outsideRing and data.level>=spec.level then'),
        'Boss cover check skipped below reward level',sample_setup,sample_checks)
    run(sample.replace('data.testSession==true and not localFlightTools and data.testBeamDamageAvailable~=true and "REJOIN TO FIGHT"','false'),
        'Hosted tester was offered a boss fight or reward',sample_setup,sample_checks)
    run(sample.replace(' local aimText,aimColor=""', ' aimInfo.Text=""\n local aimText,aimColor=""'),
        'Stationary aim rewrote 240 texts and 0 colors', sample_setup, sample_checks)
    run(sample.replace('aimColor and aimInfo.TextColor3~=aimColor', 'aimColor'),
        'Stationary aim rewrote 0 texts and 120 colors', sample_setup, sample_checks)
    run(sample.replace('bossCard=text~=nil','bossCard=replacesPlate'),
        'Boss card without a health fraction did not use the boss layout', sample_setup, sample_checks)
    run(sample.replace('trainerCard=training and text~=nil','trainerCard=false'),
        'Aimed trainer did not request its tablet rail', sample_setup, sample_checks)
    run(sample.replace('if replacesPlate then aimedBossCore=bossCore end',''),
        'Replacement boss card did not hide the world plate', sample_setup, sample_checks)
    layout_call=(' if hasAimCard then academy.layoutAimCard(viewport,touch,topDamageLane,academy.bossAimCard,academy.trainerAimCard,academy.pvpAimCard)\n'
                 ' else academy.setDesktopBossAimInset(nil,viewport,touch,topDamageLane) end')
    show_call=' aimInfo.Visible=aimShown==true and (not academy.trainerAimCard or academy.trainerAimClear())'
    assert sample.count(layout_call)==1
    run(sample.replace(' else academy.setDesktopBossAimInset(nil,viewport,touch,topDamageLane) end',' end'),
        'Aim miss retained the desktop damage inset', sample_setup, sample_checks)
    run(sample.replace(layout_call+'\n','').replace(show_call,layout_call+'\n'+show_call),
        'Sample suppressed the plate using the old host instead of the host selected by layout', sample_setup, sample_checks)
    run(sample.replace('hasAimCard and bossCard==true','hasAimCard and (bossCard==true or academy.bossAimCard)'),
        'Boss-to-trainer transition retained the boss layout', sample_setup, sample_checks)
    run(sample.replace('if academy.damageReadout.phase and hadBossRail~=','if false and hadBossRail~='),
        'Fight recap did not move in the same frame as boss aim', sample_setup, sample_checks)
    run(head_helper, 'Turned head used the wrong local axis', head_setup.replace('if rotated then','if false then'), head_checks)
    run(head_helper.replace(' local picked',' distance=1000\n local picked',1),
        'Solid cover was ignored', head_setup, head_checks)
    run(head_helper.replace('enter>.01 and ', ''),
        'Camera inside a head produced a zero-distance aim point', head_setup, head_checks)
    run(head_helper.replace('if not model or model:GetAttribute("ResidentActive")==false then','if not model then'),
        'Nearest active intersected head was not selected', head_setup, head_checks)
    run(aim.replace('local point=trainer and (ray.Origin+ray.Direction*distance) or','local point='),
        'Visible training head did not use the exact camera ray entry')
    run(aim.replace('if boss then return ray,nil,nil,ray.Origin+ray.Direction*bossDepth,boss end',''),
        'Visible boss body did not set the shared free aim point')
    run(aim.replace(' or input==Enum.PreferredInput.Gamepad', ''), 'Gamepad aim reused a parked mouse')
    run(aim.replace('pve or academy.partyProtected(other)','academy.partyProtected(other)'), 'Party aim stopped on a solo player')
    run(aim.replace(' or player:GetAttribute("PartyExitLock")==true',''), 'Protected player bodies blocked aim or solo opponents disappeared')
    run(aim.replace('usesCenterAim() and camera.ViewportSize/2 or UIS:GetMouseLocation()', 'camera.ViewportSize/2'),
        'Mouse aim moved off the cursor')

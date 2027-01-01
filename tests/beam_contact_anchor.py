"""Compare legacy solo damage and rewards, then exercise room dispatch with doubles. No native hitbox proof."""
from pathlib import Path
import subprocess,tempfile,sys
R=Path(__file__).resolve().parents[1];P='src/ServerScriptService/Bootstrap.server.luau'
source=(R/P).read_text(encoding='utf8')
try:baseline=subprocess.check_output(['git','show','5622daa54424e639e7d3f671b2e453ff377b2cb6:'+P],cwd=R,text=True,encoding='utf8',stderr=subprocess.PIPE)
except subprocess.CalledProcessError as exc:raise SystemExit('Required local 5622daa54424e639e7d3f671b2e453ff377b2cb6 baseline unavailable; no fetch attempted.') from exc
def step(s):return s[s.index('local function stepSustained('):s.index('local function cast(')]
def bearing(s):return s[s.index('local function defenderBearing('):s.index('local function stepSustained(')]

PRE=r'''
local checks=0;local function check(v,msg)assert(v,msg);checks+=1 end
local function vector(x,y,z)return {_type='Vector3',X=x,Y=y,Z=z}end
local function typeof(o)return type(o)=='table' and o._type or type(o)end
local function serial(v)
 if type(v)~='table'then return tostring(v)end
 local keys={};for k in pairs(v)do table.insert(keys,k)end;table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
 local out={};for _,k in ipairs(keys)do table.insert(out,tostring(k)..'='..serial(v[k]))end;return '{'..table.concat(out,';')..'}'
end
'''
ENV=r'''
local calls,contacts,defenderCues,flashModels,numbers={},{},{},{},{}
local Vector3={new=vector}
local function recordDamage()end
local VoiceCombat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local Config={HealQuietSeconds=12,PlayerKOXP=function(level)return level*2 end}
local function log(...)table.insert(calls,{...})end
local function root(position,class)
 local r={_type='Instance',Parent=true,Position=position or vector(1,3,10)}
 function r:IsA(name)return name==(class or 'BasePart')end;return r
end
local playerRoot=root(vector(1,3,10));local botRoot=root(vector(5,3,12))
local character={_type='Instance'}
function character:IsA(name)return name=='Model'end
function character:FindFirstChild()return playerRoot end
local victim={Parent=true,UserId=2,Character=character};local h={Health=100,MaxHealth=100}
local defender={data={level=20},nextHeal=2}
local bot={id=3,root=botRoot,model={id="exact trainer"},health=100,maxHealth=100,alive=true,training={level=10,xp=5},credit={}}
local object={health=50,GetAttribute=function(self)return self.health end}
local queuedDetails={player={player=victim,session=defender,humanoid=h},bot={bot=bot},object={object=object}}
local queuedHits={{id='player',damage=3,firstHit=true}}
local bosses={Hit=function(_,boss,player,damage)return boss.accepted and damage or 0 end}
if case=='limb' or case=='rejected-limb' then
 local boss={model={id='boss'},root=root(vector(0,7,12)),accepted=case=='limb'}
 queuedDetails.limb={boss=boss,bossContact=vector(6,10,11)}
 queuedHits={{id='limb',damage=3,firstHit=true}}
end
local p={Parent=true,Character={},UserId=1,GetAttribute=function(_,key)log('attribute',key);return 7 end}
local s={sustained={intent={level=10,damageTotal=7,audioStyleId='TinyAah'}},data={level=10},botRewards={},nextHeal=1}
local ended=nil
local beam
local Soccer={Hit=function()end};local BeachVolley=Soccer
local Players={GetPlayers=function()return {}end}
local function sustainedContext()log('context');return {position=vector(0,0,0)}end
local function resolveSustained()end
local sustained={Step=function()log('step');return queuedHits,ended,queuedDetails,beam end}
local function sustainedEnd(_,value,now)log('end',value or false,now)end
local function recordCredit(credit,_,actual,maximum,now)credit.amount=(credit.amount or 0)+actual;log('credit',actual,maximum,now)end
local function awardCombatKO(credit,_,level,maximum,xp,now,player,training)log('award',credit.amount or 0,level,maximum,xp,now,player and player.UserId or 0,training and training.level or 0)end
local function eject(_,humanoid)log('eject');humanoid.Health=100;playerRoot.Position=vector(999,4,999)end
local function knockOutBot(b)log('bot-ko');b.alive=false;b.root.Position=vector(-999,4,-999)end
local function questProgress(_,kind)log('quest',kind)end
local function coins(_,amount)log('coins',amount)end;local function xp(_,amount)log('xp',amount)end
local function state(_,hint)log('state',hint)end
local function destructionHint(_,result)return result and result.reason end
local function beamColor()return 'Gold'end
local World={ReactToScream=function(b)log('react',b.id)end,UpdateBot=function(b)log('bot-update',b.health,b.alive)end}
local SustainedRewards={Hit=function(intent,rewards,id,now,first,ko)log('reward',id,now,first,ko);rewards.hit=(rewards.hit or 0)+1;return 2,3 end}
local shares={}
if case=='shared-resident' or case=='shared-ko' or case=='shared-blocked' or case=='shared-trainer' then
 bosses.roster={}
 SustainedRewards=require('../src/ReplicatedStorage/Shared/SustainedRewards')
 if case~='shared-trainer' then bot.training=nil end
 if case=='shared-ko' then bot.health=2 end
 if case=='shared-blocked' then s.botRewards[bot.id]=20 end
 -- A preceding hit makes the accumulated beam damage differ from this target's share.
 table.insert(queuedHits,{id='bot',damage=4,firstHit=true})
 function bosses:ResidentHit(target,owner,amount,now,ko,eligible,baseCoins,baseXP)
  check(target==bot and owner==p and now==10,'Wrong resident share identity or time')
  table.insert(shares,{amount,ko,eligible,baseCoins,baseXP})
 end
elseif case=='private-limb' then
 local boss={model={id='server-model'},views={[p]={id='my-view'}},root=root(vector(0,7,12)),accepted=true}
 queuedDetails.limb={boss=boss,bossContact=vector(6,10,11)}
 queuedHits={{id='limb',damage=3,firstHit=true}}
elseif case=='pve-source' then s.pveOnly=true
elseif case=='pve-defender' then defender.pveOnly=true end
local Destruction={Damage=function(o,level,damage)
 log('object-damage',level,damage)
 if o.locked then return {reason='level'}end
 o.health=math.max(0,o.health-damage);return {health=o.health}
end}
local effect={FireClient=function(_,who,kind,position,...)
 if kind=='BeamVictory' then
  local level,tint,life=...
  check(who==p and life==p.Character and level==10 and tint=='Gold','Finisher not private to attacking life and tier')
  table.insert(contacts.victories,position)
  return
 end
 if kind=='DamageNumber' then
  local amount,anchor,life=...
  check(life==who.Character,'Damage number wrong viewer life')
  table.insert(numbers,{who=who,model=position,amount=amount,anchor=anchor})
  return
 end
 if kind=='SustainedDamageTaken' then
  table.insert(defenderCues,{who=who,humanoid=position,health=h.Health,payload=table.pack(...)})
  return
 end
 if kind=='SustainedHit'then
  table.insert(contacts,position or false)
  local sequence,total,model=...
  table.insert(flashModels,model or false)
  log('effect',who.UserId,kind,'advisory omitted',table.pack(sequence,total))
  return
 end
 log('effect',who.UserId,kind,position,table.pack(...))
end,FireAllClients=function(_,...)log('all-effect',...)end}
DAMAGE_HELPER
contacts.victories={}
if case=='fatal-player'then h.Health=2
elseif case=='duel-fatal' or case=='duel-contact' then
 s.hallDuel={Point=function(_,who)check(who==p,'Duel point assigned to wrong attacker');log('point')end}
 defender.hallDuel=s.hallDuel
 if case=='duel-fatal' then h.Health=2 end
elseif case=='bot'then queuedHits={{id='bot',damage=4,firstHit=true}}
elseif case=='fatal-bot'then bot.health=2;queuedHits={{id='bot',damage=4,firstHit=true}}
elseif case=='resident'then bot.training=nil;s.sustained.intent.crowdHits=2;queuedHits={{id='bot',damage=4,firstHit=true}}
elseif case=='multi'then queuedHits={{id='player',damage=3,firstHit=true},{id='bot',damage=4,firstHit=true}}
elseif case=='reversed'then queuedHits={{id='bot',damage=4,firstHit=true},{id='player',damage=3,firstHit=true}}
elseif case=='zero-first'then h.Health=0;queuedHits={{id='player',damage=0,firstHit=true},{id='bot',damage=4,firstHit=true}}
elseif case=='no-hurt'then h.Health=0;queuedHits={{id='player',damage=0,firstHit=true}}
elseif case=='miss'then queuedHits={}
elseif case=='missing-root'then playerRoot=nil
elseif case=='bad-root'then playerRoot='not-an-instance'
elseif case=='wrong-class'then playerRoot=root(nil,'Folder')
elseif case=='detached-root'then playerRoot.Parent=nil
elseif case=='bad-character'then victim.Character='not-an-instance'
elseif case=='bad-position'then playerRoot.Position={X=1,Y=3,Z=10}
elseif case=='nan-position'then playerRoot.Position=vector(0/0,3,10)
elseif case=='infinite-position'then playerRoot.Position=vector(1,math.huge,10)
elseif case=='invalid-first'then playerRoot.Position=vector(1,3,-math.huge);queuedHits={{id='player',damage=3,firstHit=true},{id='bot',damage=4,firstHit=true}}
elseif case=='object'then queuedHits={{id='object',damage=4,firstHit=true}}
elseif case=='object-rejected'then object.locked=true;queuedHits={{id='object',damage=4,firstHit=true}}
elseif case=='fractional'then s.sustained.intent.damageTotal=.2;queuedHits={{id='player',damage=.25,firstHit=true}}
elseif case=='ended'then ended={reason='duration'}
elseif case=='crowd'then
 queuedHits={}
 for i=1,11 do
  local id='crowd'..i
  queuedDetails[id]={bot={id=i+10,root=botRoot,model={id=id},health=100,maxHealth=100,alive=true}}
  table.insert(queuedHits,{id=id,damage=i==1 and 0 or 3,firstHit=true})
 end
 table.insert(queuedHits,{id='player',damage=3,firstHit=true})
end
if case=='bearing' or case=='near-bearing' or case=='invalid-bearing' or case=='miss-bearing' then
 beam={origin=vector(13,40,26),dodged={}}
 if case=='near-bearing'then beam.origin=vector(1,40,16) end
 if case=='invalid-bearing'then beam.origin=vector(1/0,40,26) end
 if case=='miss-bearing'then queuedHits={} end
end
'''
FINISH=r'''
stepSustained(p,s,10)
if case=='repeat'then queuedHits[1].firstHit=false;stepSustained(p,s,10.2)end
if case=='reentry'then
 queuedHits={}
 stepSustained(p,s,11.4)
 queuedHits={{id='player',damage=3,firstHit=false}}
 stepSustained(p,s,12)
end
if case=='other-attacker'then
 local partner={UserId=4,GetAttribute=p.GetAttribute}
 local otherSession={sustained={intent={level=10,damageTotal=0,audioStyleId='TinyAah'}},data={level=10},botRewards={},nextHeal=1}
 stepSustained(partner,otherSession,10.2)
end
-- These separate presentation/travel fields are not part of damage or rewards.
defender.nextBeamCueAt=nil
defender.lastTravelCombatAt=nil
return {calls=calls,intent=s.sustained.intent,nextHeal=s.nextHeal,health=h.Health,defender=defender,botHealth=bot.health,botAlive=bot.alive,botCredit=bot.credit,trainingTarget=bot.trainingTarget and bot.trainingTarget.UserId,lastTrainingHit=bot.lastTrainingHit,objectHealth=object.health,rewards=s.botRewards,playerRoot=type(playerRoot)=='table' and playerRoot.Position or playerRoot,botRoot=botRoot.Position},contacts,defenderCues,victim,h,flashModels,bot.model,numbers,p,shares
end
'''
CASES=r'''
local nilCue={['missing-root']=true,['bad-root']=true,['wrong-class']=true,['detached-root']=true,['bad-character']=true,['bad-position']=true,['nan-position']=true,['infinite-position']=true,['invalid-first']=true,object=true}
local absent={miss=true,['miss-bearing']=true,['no-hurt']=true,['object-rejected']=true}
for _,case in ipairs({'player','fatal-player','bot','fatal-bot','resident','multi','reversed','zero-first','no-hurt','miss','missing-root','bad-root','wrong-class','detached-root','bad-character','bad-position','nan-position','infinite-position','invalid-first','object','object-rejected','fractional','ended','repeat','reentry','other-attacker','bearing','near-bearing','invalid-bearing','miss-bearing'})do
 local a,old,oldCues=oldStep(case);local b,new,cues,victim,h,flashModels,botModel,numbers,attacker=newStep(case)
 local fatal=case=='fatal-player' or case=='fatal-bot'
 check(#new.victories==(fatal and 1 or 0),'Unconfirmed or missing finisher: '..case)
 if fatal then check(serial(new.victories[1])==serial(case=='fatal-player' and vector(1,3,10) or vector(5,3,12)),'Finisher missed defeated target') end
 local shouldCue=case~='fatal-player' and case~='bot' and case~='fatal-bot' and case~='resident' and not absent[case]
  and case~='object' and case~='zero-first'
 local count=case=='reentry' and 2 or shouldCue and 1 or 0
 check(#oldCues==0 and #cues==count,'Incorrect defender cue count: '..case)
 if shouldCue then
  local cue=cues[1]
  check(cue.who==victim and cue.humanoid==h,'Defender cue sent to wrong player or life: '..case)
  check(cue.health==(case=='fractional' and 99.75 or 97),'Defender cue sent before actual health loss: '..case)
  check(cue.payload.n==1,'Defender cue exposed extra payload')
  check(serial(cue.payload[1])==serial(case=='bearing' and vector(.6,0,.8) or nil),'Defender cue did not send only the valid sampled bearing: '..case)
 end
 if case=='reentry' then check(cues[2].who==victim and cues[2].humanoid==h and cues[2].health==94,'Returning damage did not refresh the private cue after health loss') end
 check(serial(a)==serial(b),'Damage/state/call order differs: '..case)
 check(#old==#new,'Effect count differs: '..case)
 for _,v in ipairs(old)do check(v==false,'Baseline had a world anchor')end
 if absent[case]then check(#new==0,'No-hurt/miss produced feedback: '..case)
 elseif nilCue[case]then check(new[1]==false,'Malformed/object first contact was not quiet: '..case)
 else
  local expected=(case=='bot' or case=='fatal-bot' or case=='resident' or case=='reversed' or case=='zero-first') and vector(5,3,12) or vector(1,3,10)
  check(serial(new[1])==serial(expected),'Wrong/pre-eject contact snapshot: '..case)
 end
 if case=='player' or case=='fatal-player' or case=='fractional' then
  local expected=case=='fatal-player' and 2 or case=='fractional' and .25 or 3
  check(#numbers==2 and numbers[1].who==attacker and numbers[2].who==victim and numbers[1].model==victim.Character and numbers[2].model==victim.Character,'Sustained damage recipients: '..case)
  for _,packet in ipairs(numbers) do check(packet.amount==expected and serial(packet.anchor)==serial(vector(1,3,10)),'Sustained damage amount or pre-eject anchor: '..case) end
 elseif case=='bot' or case=='fatal-bot' or case=='resident' then
  check(#numbers==1 and numbers[1].who==attacker and numbers[1].model==botModel and numbers[1].amount==(case=='fatal-bot' and 2 or 4) and serial(numbers[1].anchor)==serial(vector(5,3,12)),'Sustained NPC amount/anchor: '..case)
 elseif absent[case] or case=='object' then check(#numbers==0,'No damage number for miss/props: '..case)
 elseif case=='multi' then check(#numbers==3 and numbers[3].model==botModel and numbers[3].amount==4,'Missing per-target packets') end
 local hasBotContact=case=='bot'  or case=='fatal-bot' or case=='resident' or case=='reversed' or case=='zero-first'
 if hasBotContact then check(flashModels[1]==botModel,'Hit flash lost its exact trainer: '..case)
 else for _,model in ipairs(flashModels) do check(model==false,'Non-NPC hit identified a bystander: '..case) end end
end
do
 local a=oldStep('crowd');local b,_,_,victim,_,_,_,numbers,attacker=newStep('crowd')
 check(serial(a)==serial(b),'Crowd damage and reward calculations changed')
 check(#numbers==9 and b.intent.damageTotal==40,'Crowd shooter limit or aggregate damage changed')
 for i=1,8 do check(numbers[i].who==attacker and numbers[i].amount==3 and numbers[i].model.id=='crowd'..(i+1),'Crowd cap counted zero or wrong target') end
 check(numbers[9].who==victim and numbers[9].amount==3,'Crowd cap suppressed the last defender self event')
end
do
 local state,contacts,_,_,_,models,_,numbers=newStep('limb')
 check(#contacts==1 and serial(contacts[1])==serial(vector(6,10,11)),'Spark lost the accepted limb position')
 check(#numbers==1 and serial(numbers[1].anchor)==serial(vector(0,7,12)) and numbers[1].model==models[1] and state.intent.damageTotal==10,'Boss number or damage changed')
 local rejected,miss=newStep('rejected-limb')
 check(#miss==0 and rejected.intent.damageTotal==7,'Rejected boss damage emitted a spark')
end
do
 local _,contacts,_,_,_,models,_,numbers=newStep('private-limb')
 check(#numbers==1 and numbers[1].model.id=='my-view' and models[1]==numbers[1].model
  and serial(contacts[1])==serial(vector(6,10,11)),'Private boss view lost or server model exposed')
end
for _,case in ipairs({'duel-fatal','duel-contact'}) do
 local state,contacts,cues,_,_,_,_,numbers=newStep(case)
 local points=0
 for _,call in ipairs(state.calls) do
  if call[1]=='point' then points+=1 end
  check(not ({award=true,eject=true,credit=true,xp=true,coins=true})[call[1]],'Duel leaked normal KO or rewards')
 end
 local fatal=case=='duel-fatal'
 check(points==(fatal and 1 or 0) and state.health==(fatal and 2 or 97),'Duel damage did not resolve once')
 check(not state.defender.credit and #contacts==1 and #numbers==2,'Duel feedback or ledger changed')
end
for _,case in ipairs({'pve-source','pve-defender'}) do
 local state,contacts,cues,_,_,_,_,numbers=newStep(case)
 check(state.health==100 and state.intent.damageTotal==7 and not state.defender.credit
  and #contacts==0 and #cues==0 and #numbers==0,'PvE-only session took part in PvP')
end
for case,expected in pairs({
 ['shared-resident']={{4,false,true,2,1}},
 ['shared-ko']={{2,true,true,5,3}},
 ['shared-blocked']={{4,false,false,0,0}},
 ['shared-trainer']={},
}) do
 local state,_,_,_,_,_,_,_,_,shares=newStep(case)
 check(serial(shares)==serial(expected),'Incorrect per-resident damage, eligibility or reward budget: '..case)
 for _,call in ipairs(state.calls) do
  check(call[1]~='coins' and call[1]~='xp','Resident paid directly as well as through rooms')
 end
end
print('PASS '..checks..' actual server anchor/damage differential assertions; crowd included, no native collision proof')
'''

def run(s):
 helper=s[s.index('local function publishDamageNumber('):s.index('local damageSummary=remote(')]
 helper+=s[s.index('local function beamVictory('):s.index('local function state(p,message,')]
 code=PRE+'\nlocal function oldStep(case)\n'+ENV.replace('DAMAGE_HELPER','')+step(baseline)+FINISH+'\nlocal function newStep(case)\n'+ENV.replace('DAMAGE_HELPER',helper)+bearing(s)+step(s)+FINISH+CASES
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False,encoding='utf8')as f:f.write(code);p=Path(f.name)
 try:r=subprocess.run(['luau',str(p)],cwd=R,text=True,capture_output=True,timeout=20)
 finally:p.unlink()
 return r

if __name__=='__main__':
 # Normalize only explicitly exercised changes for the legacy source comparison.
 old=step(baseline);new=step(source)
 # Boss-only dispatch is tested by boss_service; preserve exact legacy branches.
 boss_branch='  elseif target.boss then\n   dealt+=bosses:Hit(target.boss,p,hit.damage,now)\n'
 assert new.count(boss_branch)==1
 new=new.replace(boss_branch,'',1)
 # test_beam_damage.py exercises this separate branch with both hosted and local fixtures.
 practice_branch='''  elseif target.practice then
   local actual,ko=practiceHit(p,s,target.bot,hit.damage,now)
   dealt+=actual
   if ko then beamVictory(p,s,position,intent.level) end
'''
 assert new.count(practice_branch)==1
 new=new.replace(practice_branch,'',1)
 # Keep the direct fallback byte-for-byte. Exercise room dispatch on the unmodified step.
 room_dispatch='''    if bosses and bosses.roster then
     bosses:ResidentHit(bot,p,dealt-dealtBefore,now,ko,intent.rewardedBots and intent.rewardedBots[bot.id]~=nil,rewardCoins,rewardXP)
    elseif rewardCoins>0 or rewardXP>0 then coins(p,rewardCoins);xp(p,rewardXP) end'''
 fallback='    if rewardCoins>0 or rewardXP>0 then coins(p,rewardCoins);xp(p,rewardXP) end'
 assert new.count(room_dispatch)==1 and old.count(fallback)==1
 new=new.replace(room_dispatch,fallback,1)
 # Separate private damage telemetry is exercised by its own tests, not part of old feedback comparison.
 new=new.replace('''  if not target.object then
   local actual=dealt-dealtBefore
   summaryDamage+=actual
   if publishDamageNumber(numberCount<8 and p or nil,target.player,targetModel,actual,position) then numberCount+=1 end
  end
''','',1)
 # The travel guard records incoming combat without altering damage or rewards.
 stamp='   if actual>0 then ts.lastTravelCombatAt=now end\n'
 assert new.count(stamp)==1
 new=new.replace(stamp,'')
 # Counter eligibility for a hold-input trainer is exercised by movement tests.
 hold_stamp='    if intent.holdPvE then s.holdTrainerUntil=now+TrainingRules.ResetAfter end\n'
 assert new.count(hold_stamp)==1
 new=new.replace(hold_stamp,'',1)
 # The two unmodified duel cases above exercise both sides of the reward guard.
 duel_dispatch='''   if not s.hallDuel then
    ts.credit=ts.credit or {};recordCredit(ts.credit,p,actual,h.MaxHealth,now)
   end
   ts.nextHeal=now+Config.HealQuietSeconds
   if s.hallDuel and h.Health<=hit.damage then
    s.hallDuel:Point(p)
   elseif h.Health<=hit.damage then'''
 ordinary_dispatch='''   ts.credit=ts.credit or {};recordCredit(ts.credit,p,actual,h.MaxHealth,now)
   ts.nextHeal=now+Config.HealQuietSeconds
   if h.Health<=hit.damage then'''
 assert new.count(duel_dispatch)==1 and old.count(ordinary_dispatch)==1
 new=new.replace(duel_dispatch,ordinary_dispatch,1)
 # PvP payout tests cover the new presentation-only finisher argument.
 assert new.count('eject(target.player,h,p.DisplayName)')==1
 new=new.replace('eject(target.player,h,p.DisplayName)','eject(target.player,h)',1)
 new=new.replace('''   else
    local previous=h.Health
    h.Health-=hit.damage
    if h.Health<previous and now>=(ts.nextBeamCueAt or 0) then
     -- Refresh the 1.4-second defender cue at most once per second across all beams.
     ts.nextBeamCueAt=now+1
     effect:FireClient(target.player,"SustainedDamageTaken",h,defenderBearing(position,beam and beam.origin))
    end
   end''','   else h.Health-=hit.damage end',1)
 a='  if target.player then';b='\n  end\n end\n if dealt>0 then'
 assert old[old.index(a):old.index(b)+len('\n  end')]==new[new.index(a,new.index('local position=')):new.index('\n  if dealt>dealtBefore')],'Damage/reward branch text changed'
 print('PASS unchanged damage/reward branch source contract')
 result=run(source);print(result.stdout,end='');assert result.returncode==0,result.stderr
 if '--negative-controls' in sys.argv:
  mutations=[('"SustainedHit",contactPosition,','"SustainedHit",nil,','Wrong/pre-eject contact'),('dealt>dealtBefore and not contactChosen','true','Wrong/pre-eject contact'),('not contactChosen','true','Wrong/pre-eject contact'),('contactPosition=target.bossContact or position','contactPosition=targetRoot and targetRoot.Position','Wrong/pre-eject contact'),(' or not VoiceCombat.IsFinite(position.Y) or not VoiceCombat.IsFinite(position.Z) then position=nil end',' or not VoiceCombat.IsFinite(position.Z) then position=nil end', 'Malformed/object first contact'),('effect:FireClient(p,"SustainedHit",contactPosition,p:GetAttribute("SustainedSequence"),math.floor(intent.damageTotal+.5),contactModel)','effect:FireClient(p,"SustainedHit",contactPosition,p:GetAttribute("SustainedSequence"),math.floor(intent.damageTotal+1.5),contactModel)','Damage/state/call order differs')]
  mutations.append(('contactModel=(target.bot or target.boss) and targetModel or nil', 'contactModel=nil', 'Hit flash lost its exact trainer'))
  mutations.extend([
   ('if not s.hallDuel then\n    ts.credit=', 'if true then\n    ts.credit=', 'Duel leaked normal KO or rewards'),
   ('s.hallDuel:Point(p)','s.hallDuel:Point(p);s.hallDuel:Point(p)','Duel damage did not resolve once'),
   ('if target.boss and target.boss.views then targetModel=target.boss.views[p] end','','Private boss view lost'),
   ('if target.player and ((intent.holdPvE and not intent.voiceMastery) or s.pveOnly or target.session.pveOnly) then continue end','','PvE-only session took part in PvP'),
   ('bosses:ResidentHit(bot,p,dealt-dealtBefore,','bosses:ResidentHit(bot,p,dealt,','Incorrect per-resident damage'),
   ('bosses:ResidentHit(bot,p,dealt-dealtBefore,','coins(p,rewardCoins);bosses:ResidentHit(bot,p,dealt-dealtBefore,','Resident paid directly as well as through rooms'),
   ('intent.rewardedBots and intent.rewardedBots[bot.id]~=nil,rewardCoins,rewardXP)','true,rewardCoins,rewardXP)','Incorrect per-resident damage'),
   ('lethalPlayer or target.boss','false or target.boss','Unconfirmed or missing finisher'),
   ('target.bossContact or position','position','Spark lost the accepted limb position'),
   ('h.Health<previous and now>=(ts.nextBeamCueAt or 0)','hit.firstHit and h.Health<previous','Incorrect defender cue count: reentry'),
   ('h.Health<previous and now>=(ts.nextBeamCueAt or 0)','h.Health<previous','Incorrect defender cue count: repeat'),
   ('FireClient(target.player,"SustainedDamageTaken",h,','FireClient(p,"SustainedDamageTaken",h,','Defender cue sent to wrong player or life'),
   ('defenderBearing(position,beam and beam.origin)','nil','Defender cue did not send only the valid sampled bearing'),
   ('not VoiceCombat.IsFinite(distance) or distance<=6','not VoiceCombat.IsFinite(distance)','Defender cue did not send only the valid sampled bearing: near-bearing'),
   ('not VoiceCombat.IsFinite(distance) or distance<=6','distance<=6','Defender cue did not send only the valid sampled bearing: invalid-bearing'),
   ('h,defenderBearing(position,beam and beam.origin))','h,defenderBearing(position,beam and beam.origin),p.UserId)','Defender cue exposed extra payload'),
   ('   else\n    local previous=h.Health\n    h.Health-=hit.damage','   else\n    local previous=h.Health', 'Incorrect defender cue count'),
  ])
  for old,new,reason in mutations:
   assert source.count(old)==1,old
   result=run(source.replace(old,new,1));assert result.returncode and reason in result.stderr,(old,result.stdout,result.stderr)
  print(f'PASS {len(mutations)} server contact negative controls')

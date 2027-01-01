"""Actual payout helpers and sustained PvP handler, mocked players/health."""
from pathlib import Path
import subprocess,sys,tempfile
root=Path(__file__).resolve().parents[1]
s=(root/'src/ServerScriptService/Bootstrap.server.luau').read_text()
helpers=s[s.index('local function combatChallenge('):s.index('local function stopQuest(')]
bearing=s[s.index('local function defenderBearing('):s.index('local function stepSustained(')]
a=s.index('  if target.player then',s.index('local dealt=0'))
b=s.index('  elseif target.object then',a)
setup="""
local Credit=require('../src/ReplicatedStorage/Shared/CombatCredit')
local Progression=require('../src/ReplicatedStorage/Shared/Progression')
local TrainingRules=require('../src/ReplicatedStorage/Shared/TrainingRules')
local Config={Progression=Progression,HealQuietSeconds=12,PlayerKOXP=function()return 100 end}
local rewardHistory={pairs={}}
local one={UserId=1,DisplayName='First Challenger'};local two={UserId=2,DisplayName='Finishing Challenger'};local victim={UserId=3,DisplayName='Opponent'}
local players={[1]=one,[2]=two,[3]=victim}
local Players={GetPlayerByUserId=function(_,id)return players[id]end}
local localFixture=false
local sessions={}
for _,p in pairs(players) do sessions[p]={rewardIdentity={},data={level=20,xp=0,coins=0,combatChallenges={}},credit={}} end
local Records=require('../src/ServerScriptService/PlayerRecords')
for _,s in sessions do s.records=Records.new(s) end
local notices={};local urgent={};local updates={};local quests={};local ejections=0;local knockoutSource
local effect={FireClient=function(_,player,kind)assert(player==victim and kind=="SustainedDamageTaken")end}
local function state(p,message,_,priority)notices[p]=message;urgent[p]=priority;updates[p]=(updates[p] or 0)+1 end
local Commerce={Multiplier=function()return 1 end}
local function coins(p,amount)sessions[p].data.coins+=amount;return amount end
local function xp(p,amount)sessions[p].data.xp+=amount;return amount end
local function questProgress(_,event)quests[event]=(quests[event] or 0)+1 end
local function eject(_,h,name)ejections+=1;knockoutSource=name;h.Health=h.MaxHealth end
"""
wrapper="""
local function hitPlayer(p,target,damage,now)
 local s=sessions[p];local dealt=0;local hit={damage=damage};local intent={level=s.data.level}
 -- This fixture calls the damage branch without resolving spatial geometry.
 local position,beam
"""
checks="""
 end
 return dealt
end
local checks=0;local function check(v,msg)assert(v,msg);checks+=1 end
local h={Health=100,MaxHealth=100}
local target={player=victim,humanoid=h,session=sessions[victim]}
check(hitPlayer(one,target,70,100)==70 and h.Health==30,'Nonlethal damage wrong')
check(sessions[one].data.xp==0 and sessions[victim].nextHeal==112,'Per-hit XP or missing heal delay')
check(hitPlayer(two,target,50,101)==30 and h.Health==100 and ejections==1,'Overkill credit or ejection wrong')
check(knockoutSource==two.DisplayName,'PvP knockout omitted the player who landed the final hit')
check(sessions[one].data.xp==70 and sessions[two].data.xp==30,'Assist pool not damage-proportional')
check(sessions[one].data.records.assists==1 and not sessions[one].data.records.pvpWins,'Assistant got a finish')
check(sessions[two].records:Snapshot().visit.pvpWins==1 and not sessions[two].data.records.assists,'Finisher lost visit credit')
check(sessions[one].data.coins==14 and sessions[two].data.coins==6 and quests.Underdog==1 and quests.ArenaAssist==1,'Coins/underdog/assist events wrong')
check(notices[one]=='Assist · +70 XP · +14 coins' and notices[two]=='KO · +30 XP · +6 coins','Assist/KO feedback missing')
check(not urgent[one] and not urgent[two],'City reward notice became urgent')
hitPlayer(two,target,100,102)
check(ejections==2 and sessions[two].data.xp==30,'Repeat victim paid')
check(sessions[two].data.records.pvpWins==1,'Repeated unpaid finish inflated career')
hitPlayer(two,target,100,161)
check(sessions[two].data.xp==80,'Second eligible victim must pay half')
sessions[one].data.level=100;hitPlayer(one,target,100,162)
check(sessions[one].data.xp==72,'Weak victim and repeat factors not combined')
sessions[one].data.level=20;hitPlayer(one,target,80,800);players[1]=nil;hitPlayer(two,target,20,801)
check(sessions[two].data.xp==100,'Offline credit redistributed into last-hit bonus')
players[1]=one
local ledger={};local tier=TrainingRules.Tiers[3]
sessions[one].data.level=100;local before=sessions[one].data.xp
recordCredit(ledger,one,378,420,900);recordCredit(ledger,two,42,420,900)
awardCombatKO(ledger,two,60,420,420,900,nil,tier)
check(sessions[two].data.records.trainerWins==1 and sessions[one].data.records.assists==2,'Trainer credit crossed categories')
check(sessions[one].data.xp==before+378 and sessions[one].data.combatChallenges.fighters==1 and sessions[one].data.combatChallenges.elite==nil,'Elite assist advanced duplicate retired challenge')
check(notices[one]=='Elite assist · +378 XP · +4 coins','Training assist misreported credit')
sessions[one].data.level=60;sessions[one].data.combatChallenges={fighters=2,elite=1}
ledger={};recordCredit(ledger,one,420,420,901);local sent=updates[one];before=sessions[one].data.xp
awardCombatKO(ledger,one,60,420,420,901,nil,tier)
check(sessions[one].data.xp==before+570,'KO must award exactly one training challenge')
check(updates[one]==sent+1 and notices[one]=='Elite defeated · +570 XP · +5 coins\\nChallenge renewed · +150 XP included','Challenge feedback overwritten or emitted redundant state updates')
check(sessions[one].data.combatChallenges.fighters==0 and sessions[one].data.combatChallenges.elite==1,'Retired elite counter changed or active challenge did not reset')
-- No lower-level exclusion: difficult fighters still count for meaningful credit.
sessions[one].data.level=1;sessions[one].data.combatChallenges.fighters=0
ledger={};recordCredit(ledger,one,420,420,910);before=sessions[one].data.xp
awardCombatKO(ledger,one,60,420,420,910,nil,tier)
check(sessions[one].data.xp==before+525 and sessions[one].data.combatChallenges.fighters==1,'Underleveled eligible fighter credit denied')
local rookie=TrainingRules.Tiers[1]
for _,level in ipairs({44,45})do
 sessions[one].data.level=level;sessions[one].data.combatChallenges.fighters=0
 ledger={};recordCredit(ledger,one,80,80,920+level)
 awardCombatKO(ledger,one,1,80,48,920+level,nil,rookie)
 check(sessions[one].data.combatChallenges.fighters==(level==44 and 1 or 0),'Upper reward-band challenge boundary incorrect')
end
local d=sessions[one].data;d.combatChallenges.cover=4;before=d.xp
check(combatChallenge(one,'cover')==0 and d.xp==before and d.combatChallenges.cover==4,'Retired destruction challenge still progresses or pays')
check(combatChallenge(one,'elite')==0 and d.xp==before and d.combatChallenges.elite==1,'Retired elite challenge still progresses or pays')
Config.ResonanceLayout={}
sessions[one].data.level=20
hitPlayer(one,target,70,2000)
hitPlayer(two,target,30,2001)
check(urgent[two] and not urgent[one],'Hall KO reward did not take priority over arrival guidance')
hitPlayer(two,target,100,2002)
check(urgent[two] and notices[two]=='KO · no reward awarded','Hall repeat KO feedback lost priority')
print('PASS '..checks..' actual combat payouts and PvP damage checks (mocked services)')
"""
def run(adapter, failure=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False,encoding='utf-8') as f:
  path=Path(f.name);f.write(setup+helpers+bearing+wrapper+adapter+checks)
 try:
  result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True,encoding='utf-8')
  if failure:
   assert result.returncode and failure in result.stderr,result.stdout+result.stderr
   print('PASS negative control: '+failure)
  else:
   assert result.returncode==0,result.stderr
   print(result.stdout,end='')
 finally: path.unlink()

run(s[a:b])
assert 'eject(target,th,p.DisplayName);knockoutMessage=' in s, 'Legacy PvP knockout omitted the finisher'
if '--negative-controls' in sys.argv:
 assert s[a:b].count('eject(target.player,h,p.DisplayName)')==1
 run(s[a:b].replace('eject(target.player,h,p.DisplayName)','eject(target.player,h)'),
     'PvP knockout omitted the player who landed the final hit')

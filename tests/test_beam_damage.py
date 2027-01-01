"""Actual isolated damage resolver/application, not native Roblox or real persistence."""
from pathlib import Path
import subprocess
import tempfile
import sys

root=Path(__file__).resolve().parents[1]
server=(root/'src/ServerScriptService/Bootstrap.server.luau').read_text()
path=root/'src/ServerScriptService/CombatRules.luau'
rules=path.read_text().split('\n',1)[1]
block=server[server.index('local function actorHit('):server.index('local function bossInBeam(')] + server[server.index('local function privatePve('):server.index('local function sustainedContext(')]
helper=server[server.index('local function publishDamageNumber('):server.index('local damageSummary=remote(')]
for denied in ('awardCombatKO','recordCredit','questProgress','BossService','World.UpdateBot','knockOutBot','Commerce','coin','xp','Destruction','Soccer','BeachVolley','FireAllClients'):
    assert denied not in block,denied
assert 'applyTestBeam(p,s,now,hits,details)' in server
assert 'pcall(Profiles.Save,p.UserId,s.testBaseline or s.data' in server
mic=server[server.index('local function canDamageBots('):server.index('-- Ledger ownership')]+server[server.index('local function resolveSustained('):server.index('local function clearTrainingStrike(')]+server[server.index('local function stepSustained('):server.index('local function cast(')]
setup=r'''
local count=0;local function check(v,msg)assert(v,msg);count+=1 end
local V;local mt={}
V=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
mt.__sub=function(a,b)return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
mt.__mul=function(a,n)return V(a.X*n,a.Y*n,a.Z*n)end
mt.__index=function(a,k)
 if k=="Dot" then return function(x,y)return x.X*y.X+x.Y*y.Y+x.Z*y.Z end end
 if k=="Magnitude" then return (a.X*a.X+a.Y*a.Y+a.Z*a.Z)^.5 end
end
local function typeof(v)return getmetatable(v)==mt and "Vector3" or type(v) end
local VoiceCombat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local numbers,private={},{}
local wins=0
local function beamVictory(p,s,position,level)
 check(level==70 and s.testBeam==nil and p.UserId==10 and position~=nil,"Wrong final tick presentation")
 wins+=1
end
local effect={FireClient=function(_,viewer,kind,model,amount,position,life)
 if kind=="SustainedHit" then return end
 if kind=="PracticeHealth" then
  check(viewer.UserId==10 and life==viewer.Character,"Private health leaked")
  table.insert(private,{model,amount,position})
  return
 end
 check(kind=="DamageNumber" and life==viewer.Character,"Wrong damage event/life")
 table.insert(numbers,{viewer,model,amount,position})
end}
local Config={VoiceCombat=VoiceCombat,HealQuietSeconds=12,InArena=function(p)
 return p.X>=0 and p.X<=100 and p.Y>=0 and p.Y<=12 and p.Z>=0
end}
local sessions,players={},{}
local TrainingRules={Radius=32}
local World={Bots={}}
Config.BotRespawnSeconds=7
local Players={GetPlayers=function()return players end}
local function player(id,x,y,z)
 local p={Parent=true,UserId=id,allowed=true,root={Position=V(x,y,z)},health={Health=100}}
 p.Character={key=id}
 local s={testBaseline={},protectedUntil=0,dodgingUntil=0,credit={},data={level=1,coins=15}}
 sessions[p]=s;table.insert(players,p)
 return p,s
end
local function parts(p)
 if p.health.Health>0 then return p.Character,p.root,p.health end
end
local function toolAuthorized(p)return p.allowed==true end
local cover,sight=nil,true
local localFixture=false
local TestBeamRules={LocalFixture=function(fixture)return fixture==true end}
local boss={model={},root={Position=V(1,2,3)},spec={id="typhon"},health=100,eligible=false}
local bosses={bosses={boss},List=function(self)return self.bosses end,CanHit=function(_,b,p)return b==boss and p.UserId==10 and b.eligible end,
 Hit=function(_,b,p,amount)check(b==boss and p.UserId==10,"boss attacker mismatch");b.health-=amount;return amount end}
local function bossInBeam(_,_,_,_,length)return sight and length>=12 end
local function beamObstruction(_,_,_,_,seen)
 check(seen==players,"preview obstructed differently from real aiming")
 return cover and {Distance=cover}
end
local function audible(_,_,_,_)return sight end
local dealt,ejections,recordAt=0,0,nil
local function recordDamage(p,s,now,n)
 check(p.UserId==10 and s==sessions[p],"damage readout leaked across accounts")
 dealt+=n;recordAt=now
end
local function eject(p,h)
 check(p==players[2] and h==p.health,"ejected non-target/no normal ejection")
 ejections+=1;h.Health=100
end
local Rules=(function()
'''
adapter=r'''
local sustained={}
local function sustainedEnd()end
local function sustainedContext(p,s)
 return {position=p.root.Position,origin=p.root.Position,character=p.Character,player=p}
end
function sustained.Step(_,now,ctx,resolve)
 local ids,details=resolve(ctx,V(1,0,0),{range=30,width=4},now)
 local hits={}
 for _,id in ids do
  check(details[id].practice==true,"Live test microphone selected a shared NPC")
  table.insert(hits,{id=id,damage=5})
 end
 return hits,true,details,nil
end
'''
checks=r'''
local p,s=player(10,10,3,10)
local paired,pairedSession=player(11,20,3,10)
local ordinary,ordinarySession=player(12,24,3,10);ordinarySession.testBaseline=nil
local other,otherSession=player(13,18,3,10);other.allowed=false
local direction=V(1,0,0);local stats={range=30,width=4}
local ctx={character=p.Character,root=p.root,origin=p.root.Position}
local function sample(now)
 local ids,data=resolveTestBeam(p,s,ctx,direction,stats,now or 5)
 return ids or {},data or {}
end
local ids,data=sample()
check(#ids==1 and ids[1]=="player:11" and data.length==30,"Only the legitimate paired test opponent should resolve")
check(data[ids[1]].player==paired,"Wrong target bound")
local before=pairedSession.credit
s.testBeam={level=70};ids,data=sample();s.testBeam=nil
applyTestBeam(p,s,5,{{id=ids[1],damage=17}},data)
check(wins==0,"Nonfatal hit triggered victory")
check(#numbers==2 and numbers[1][1]==p and numbers[2][1]==paired and numbers[1][2]==paired.Character and numbers[2][2]==paired.Character and numbers[1][3]==17 and numbers[2][3]==17,"Private confirmed test damage recipients")
check(paired.health.Health==83 and pairedSession.nextHeal==17 and s.nextHeal==17,"actual isolated target HP not applied")
check(ordinary.health.Health==100 and other.health.Health==100,"Isolation bypass")
check(dealt==17 and recordAt==5 and pairedSession.credit==before and next(before)==nil,"private damage changed combat credit")
check(s.data.coins==15 and pairedSession.data.coins==15,"damage rewarded saved/session coins")
paired.health.Health=2
applyTestBeam(p,s,6,{{id=ids[1],damage=100}},data)
check(#numbers==4 and numbers[3][3]==2 and numbers[4][3]==2 and numbers[3][4]==paired.root.Position,"Test KO overkill or position wrong")
check(ejections==1 and dealt==19 and paired.health.Health==100,"KO did not eject once or overkill included")
check(wins==1,"Last tick lost its finisher after Stop")
applyTestBeam(p,s,6,{{id="object:x",damage=100},{id="player:12",damage=100}},data)
check(#numbers==4,"Unresolved target produced damage numbers")
check(dealt==19 and ejections==1 and ordinary.health.Health==100,"Non-resolved target should never apply damage")
paired.health.Health=100
for _,case in ipairs({"coverLength","coverSight","targetRange","aligned","targetArena","originArena","targetDodge","targetProtected","originProtected","targetFlight","originFlight","noBaseline","revoked","dead"}) do
 cover=nil;sight=true;s.protectedUntil=0;pairedSession.protectedUntil=0;pairedSession.dodgingUntil=0
 s.flight=nil;pairedSession.flight=nil;paired.allowed=true;paired.health.Health=100;s.testBaseline={}
 p.root.Position=V(10,3,10);ctx.origin=p.root.Position;paired.root.Position=V(20,3,10)
 if case=="coverLength" then cover=6 elseif case=="coverSight" then sight=false
 elseif case=="targetRange" then paired.root.Position=V(50,3,10) elseif case=="aligned" then paired.root.Position=V(20,3,18)
 elseif case=="targetArena" then paired.root.Position=V(20,13,10) elseif case=="originArena" then p.root.Position=V(10,13,10)
 elseif case=="targetDodge" then pairedSession.dodgingUntil=8 elseif case=="targetProtected" then pairedSession.protectedUntil=8
 elseif case=="originProtected" then s.protectedUntil=8 elseif case=="targetFlight" then pairedSession.flight={}
 elseif case=="originFlight" then s.flight={} elseif case=="noBaseline" then s.testBaseline=nil
 elseif case=="revoked" then paired.allowed=false else paired.health.Health=0 end
 check(#sample()==0,"Illegal test damage target allowed: "..case)
end
-- Silent beam in an isolated overworld fixture can hit a boss at a valid angle.
p.root.Position=V(-10,3,10);ctx.origin=p.root.Position
localFixture=true;s.testBaseline={};boss.eligible=true
ids,data=sample()
check(#ids==1 and ids[1]=="boss:typhon","Isolated fixture boss did not resolve")
applyTestBeam(p,s,8,{{id=ids[1],damage=17}},data)
check(#numbers==5 and numbers[5][1]==p and numbers[5][2]==boss.model and numbers[5][3]==17 and numbers[5][4]==boss.root.Position,"Confirmed test boss damage not private")
check(boss.health==83,"Isolated fixture boss health did not change")
localFixture=false
p.allowed=false
applyTestBeam(p,s,8,{{id=ids[1],damage=17}},data)
check(boss.health==83 and #sample()==0,"Revoked test accepted stale boss hit")
p.allowed=true
check(#sample()==1,"Hosted solo test could not engage personal boss")
s.grouped=true;check(#sample()==0,"Party test shared a boss");s.grouped=nil
localFixture=true;cover=8
check(#sample()==0,"Boss damage bypassed obstructions")
cover=nil;boss.eligible=false
check(#sample()==0,"Boss damage bypassed admission")
boss.eligible=true;s.testBeam={level=70}
ids,data=sample();s.testBeam=nil
applyTestBeam(p,s,9,{{id=ids[1],damage=83}},data)
check(wins==2 and boss.health==0,"Last tick lost boss victory after Stop")
localFixture=false;boss.eligible=false
local trainer={id=6,training={},root={Parent=true,Position=V(8,3,10)},start=V(8,3,10),maxHealth=35,health=11,alive=true,model={},credit={}}
local resident={id=7,root={Parent=true,Position=V(10,3,10)},alive=true,maxHealth=30,health=22,model={},credit={}}
World.Bots={trainer,resident}
ids,data=sample(12)
check(#ids==2,"Hosted practice missed trainer or resident")
applyTestBeam(p,s,12,{{id=ids[1],damage=20},{id=ids[2],damage=19}},data)
check(#private==2 and private[1][2]==15 and private[2][2]==11,"Practice HP did not start at full")
applyTestBeam(p,s,13,{{id=ids[1],damage=99}},data)
check(#private==3 and private[3][2]==0 and #sample(14)==1 and #sample(20)==2,"Practice KO respawn")
check(trainer.health==11 and resident.health==22 and trainer.alive and not next(trainer.credit) and not trainer.trainingTarget,"Sandbox mutated shared HP or credit")
s.grouped=true;check(#sample(21)==0,"Grouped practice reached NPC");s.grouped=nil
cover=3;check(#sample(21)==0,"Practice NPC ignored cover");cover=nil
trainer.start=V(90,3,0);check(#sample(21)==1,"Trainer leash bypassed")
trainer.start=trainer.root.Position
s.sustained={intent={level=70}}
p.GetAttribute=function()return 1 end
stepSustained(p,s,22)
check(#private==5 and private[4][2]==30 and private[5][2]==6 and s.sustained.intent.damageTotal==10,"Test mic failed to continue the private fight")
p.allowed=false;stepSustained(p,s,23);p.allowed=true
check(#private==5 and trainer.health==11 and resident.health==22,"Revoked mic altered test or shared targets")
localFixture=true;stepSustained(p,s,24);localFixture=false
check(#private==7 and private[6][2]==25 and private[7][2]==1 and trainer.health==11 and resident.health==22,"Local mic switched to shared NPC health")
World.Bots={}
table.clear(numbers)
local crowdHits,crowdDetails={},{}
local zero=player(20,20,3,10)
crowdDetails.zero={player=zero,session=sessions[zero],humanoid=zero.health}
table.insert(crowdHits,{id="zero",damage=0})
local victims={}
for i=1,10 do
 local who,session=player(i+20,20,3,10)
 local id="crowd"..i;victims[i]=who
 crowdDetails[id]={player=who,session=session,humanoid=who.health}
 table.insert(crowdHits,{id=id,damage=5})
end
local beforeCrowd=dealt
applyTestBeam(p,s,9,crowdHits,crowdDetails)
check(#numbers==18 and dealt==beforeCrowd+50 and zero.health.Health==100,"Test beam crowd cap/aggregate or zero handling")
local shooter,selfCount=0,{}
for _,packet in ipairs(numbers) do
 if packet[1]==p then shooter+=1;check(packet[2]==victims[shooter].Character,"Test crowd order/skipped zero")
 else selfCount[packet[1]]=(selfCount[packet[1]] or 0)+1 end
end
check(shooter==8,"Test beam shooter sent more than 8 numbers")
for _,who in ipairs(victims) do check(selfCount[who]==1 and who.health.Health==95,"Test crowd victim lost damage/self notification") end
print("PASS "..count.." real test beam targeting, HP and isolation assertions; synthetic only")
'''
def run(source, expected=None):
    with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False) as f:
        name=Path(f.name);f.write(setup+rules+'\nend)()\n'+helper+source+adapter+mic+checks)
    try:
        result=subprocess.run(['luau',str(name)],cwd=root,capture_output=True,text=True)
    finally:
        name.unlink()
    output=result.stdout+result.stderr
    if expected:
        assert result.returncode and expected in output,output
        print('PASS negative control:',expected)
    else:
        assert result.returncode==0,output
        print(output.strip())

run(block)
if '--negative-controls' in sys.argv:
    for old,new,message in [
        ('details.castLevel=s.testBeam and s.testBeam.level','details.castLevel=nil','Last tick lost its finisher after Stop'),
        ('if isolated and bosses then','if false and bosses then','Isolated fixture boss did not resolve'),
        ('if privatePve(p,s) then\n    local boss=target.boss','if true then\n    local boss=target.boss','Revoked test accepted stale boss hit'),
        ('not s.grouped and toolAuthorized(p)','toolAuthorized(p)','Party test shared a boss'),
        ('record={health=maximum,readyAt=0}','record={health=bot.health,readyAt=0}','Practice HP did not start at full'),
    ]:
        assert block.count(old)==1,old
        run(block.replace(old,new),message)

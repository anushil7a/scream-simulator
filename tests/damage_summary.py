"""Actual private telemetry module/Bootstrap adapter and legacy cast with engine doubles."""
from pathlib import Path
import subprocess
import sys
import tempfile

root=Path(__file__).resolve().parents[1]
server=(root/'src/ServerScriptService/Bootstrap.server.luau').read_text()
helper=server[server.index('local function publishDamageNumber('):server.index('local damageSummary=remote(')]
wire=server[server.index('local damageSummary=remote('):server.index('local sessions={}',server.index('local damageSummary=remote('))]
evade=server[server.index('local function confirmBeamDodge('):server.index('local function combatChallenge(')]
legacy=server[server.index('local function cast('):server.index('local function finishDodge(')]
bearing=server[server.index('local function defenderBearing('):server.index('local function stepSustained(')]
# None of the summary entry points reads client arguments or publishes health/state attributes.
assert 'damageSummary.OnServerEvent' not in server
assert 'damageSummary:FireAllClients' not in server
assert 's.damageSummary=nil' in server[server.index('local function leaving('):server.index('Players.PlayerRemoving:Connect(leaving)')]
character=server[server.index('s.characterRemovingConnection=p.CharacterRemoving'):server.index('s.characterAddedConnection=p.CharacterAdded')]
assert 'if s.damageSummary then clearDamageSummary(p,s) end' in character

setup=r'''
local DamageSummary=require("../src/ServerScriptService/DamageSummary")
local owner,other={Parent=true},{Parent=true}
local s,otherSession={},{ }
local wire=nil;local calls={}
local function remote(name)
 assert(name=="DamageSummary")
 wire={FireClient=function(_,p,stage,dps,total)
  assert((p==owner or p==other) and type(dps)=="number" and type(total)=="number")
  table.insert(calls,{p,stage,dps,total})
 end}
 return wire
end
local n=0;local function check(v,msg)assert(v,msg);n+=1 end
local function amount(i,p,stage,dps,total)
 local r=calls[i]
 check(r and r[1]==p and r[2]==stage and math.abs(r[3]-dps)<1e-6 and r[4]==total,"wrong packet/recipient: "..tostring(stage))
end
'''
timecases=r'''
stepDamageSummary(owner,s,0)
check(#calls==0 and not s.damageSummary,"idle clients create no summary state or packets")
for _,bad in ipairs({0,-1,math.huge,0/0,"3"}) do recordDamage(owner,s,0,bad) end
check(not s.damageSummary and #calls==0,"invalid records never create telemetry")
recordDamage(owner,s,0,30.5)
stepDamageSummary(owner,s,0)
amount(1,owner,"active",30.5/3,30.5)
recordDamage(owner,s,.1,11)
stepDamageSummary(owner,s,.1);stepDamageSummary(owner,s,.2499)
check(#calls==1,"did not enforce 4Hz cap")
stepDamageSummary(owner,s,.25)
amount(2,owner,"active",41.5/3,41.5)
stepDamageSummary(owner,s,2.9);check(#calls==2,"unchanged summary emitted")
stepDamageSummary(owner,s,3.16)
amount(3,owner,"active",0,41.5)
stepDamageSummary(owner,s,5.1)
recordDamage(owner,s,8.9,12) -- same fight, beyond one beam's cooldown
stepDamageSummary(owner,s,8.9)
amount(4,owner,"active",4,53.5)
recordDamage(other,otherSession,11,9)
stepDamageSummary(other,otherSession,11)
amount(5,other,"active",3,9)
stepDamageSummary(owner,s,20.9)
amount(6,owner,"recap",0,53.5)
stepDamageSummary(owner,s,21.1)
check(not s.damageSummary and #calls==6,"quiet recap emitted repeatedly or remained live")
clearDamageSummary(other,otherSession);amount(7,other,"clear",0,0)
clearDamageSummary(other,otherSession);check(#calls==7,"clear emitted for inactive combat")
recordDamage(owner,s,30,3);stepDamageSummary(owner,s,30)
amount(8,owner,"active",1,3)
recordDamage(owner,s,42,6) -- a legacy cast could arrive before that loop's expiry sample
amount(9,owner,"recap",0,3)
stepDamageSummary(owner,s,42);amount(10,owner,"active",2,6)
owner.Parent=false
clearDamageSummary(owner,s)
check(#calls==10 and not s.damageSummary,"disconnection tried to send or retained state")
owner.Parent=true
local sample
for i=1,1000 do sample=DamageSummary.Record(sample,i/1000,1) end
check(sample.total==1000 and #sample.samples==DamageSummary.MaxSamples,"pathological rate failed storage bound")
local _,phase,dps,total=DamageSummary.Step(sample,1)
check(phase=="active" and math.abs(dps-1000/3)<1e-6 and total==1000,"bounded storage lost damage")
'''
legacy_setup=r'''
local oldTime=50
local os={clock=function()return oldTime end}
local Config={HealQuietSeconds=12,ObjectDestruction=true,GetSound=function()return {id=1,level=1} end,Gear={Multiplier=function()return 1 end},InArena=function()return true end,PlayerKOXP=function() return 1 end}
local vector={X=1,Y=0,Z=0,Magnitude=1,Unit=1}
setmetatable(vector,{__sub=function(a,b)return a end})
local origin={X=-7,Y=9,Z=0}
local function typeof(v) return type(v)=='table' and v.X~=nil and "Vector3" or type(v) end
local Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
local VoiceCombat={IsFinite=function()return true end,Cancel=function()end,Release=function()return true end,Stats=function()return {range=30,width=3,damage=40,power=1} end,Cooldown=4}
local defended={Parent=true,Character={}};owner.Character={}
local h={Health=5,MaxHealth=100}
local defense={credit={},data={level=2},protectedUntil=0,dodgingUntil=0}
s.data={level=100,sound=1};s.voice={nextCast=55};s.botRewards={}
local sessions={[owner]=s,[defended]=defense}
function owner:SetAttribute()end
local function parts(p)return p.Character,{Position=vector},p==defended and h or nil end
local function attackOrigin()return origin end
local function canCapture()return true end
local function beamColor()end
local object={health=100}
local function beamObstruction()return object and {Instance=object,Distance=12}end
local defenderCues={};local numbers={}
local effect={FireAllClients=function()end,FireClient=function(_,player,kind,humanoid,...)
 if kind=="DamageNumber" then
  local amount,position,life=...
  check(life==player.Character,"Wrong avatar identity")
  table.insert(numbers,{player,humanoid,amount,position})
  return
 end
 table.insert(defenderCues,{player,kind,humanoid,payload=table.pack(...)})
end}
local Soccer={Hit=function()end};local BeachVolley={Hit=function()end}
local Destruction={Damage=function(o,_,d)o.health-=d;return {health=o.health,model={GetAttribute=function()return "fixture"end}}end}
local resident={model={},id=1,alive=true,health=2,root={Parent=true,Position=vector}}
local trainer={model={},id=2,alive=true,health=4,root={Parent=true,Position=vector},start=vector,training={level=1,xp=1}}
local World={Bots={resident,trainer},ReactToScream=function()end,UpdateBot=function()end}
local TrainingRules={Radius=32}
local Rules={InBeam=function()return true end,CanTarget=function()return true end}
local function audible()return true end
local function actorHit()return true end
local function bossInBeam()return true end
local function canDamageBots()return true end
local function recordCredit()end
local function awardCombatKO()end
local function knockOutBot(o)o.alive=false end
local function coins()end;local function xp()end
local attackMessage
local function state(player,message)if player==owner then attackMessage=message end end
local function questProgress()end
local workspace={GetServerTimeNow=function()return oldTime end}
local bosses={bosses={{model={},root={Position=vector}},{model={},root={Position=vector}}},CanHit=function()return true end,Hit=function(_,b)return b.accepted or 0 end}
function bosses:List() return self.bosses end
bosses.bosses[1].accepted=3
local Players={GetPlayers=function()return {owner,defended}end}
local function sameCombatMode()return true end
local function eject(_,a)a.Health=a.MaxHealth end
local SustainedRewards={KOXP=1,HitXP=1}
'''
legacy_checks=r'''
cast(owner,{aim=vector,power=1,sequence=1})
check(#numbers==5 and numbers[1][2]==resident.model and numbers[1][3]==2 and numbers[2][2]==trainer.model and numbers[2][3]==4 and numbers[3][2]==bosses.bosses[1].model and numbers[3][3]==3,"NPC and boss accepted damage mismatch")
check(numbers[4][1]==owner and numbers[5][1]==defended and numbers[4][2]==defended.Character and numbers[5][2]==defended.Character and numbers[4][3]==5 and numbers[5][3]==5 and numbers[5][4]==vector,"Legacy player KO overkill or recipients")
check(not defense.damageSummary and h.Health==100,"received damage counted for defense")
check(resident.health==0 and trainer.health==0 and object.health==60,"legacy damage fixture didn't run")
stepDamageSummary(owner,s,oldTime)
amount(11,owner,"active",14/3,14) -- 2 + 4 + 3 + 5, not object or declined boss
oldTime+=5
defense.dodgingUntil=oldTime+1
bosses.bosses[1].accepted=0
cast(owner,{aim=vector,power=1,sequence=2})
check(#numbers==5,"Dodged or rejected damage produced numbers")
check(#defenderCues==1 and defenderCues[1][1]==defended and defenderCues[1][2]=='BeamDodged' and defenderCues[1][3]==h,
 "Confirmed legacy beam evade failed private defender cue")
stepDamageSummary(owner,s,oldTime)
amount(12,owner,"active",0,14)
check(s.damageSummary.lastHit==50 and object.health==20,"legacy dodge, rejection or destruction wrongly extended telemetry")
check(#defenderCues==1,"Lethal legacy hit sent a nonlethal cue")
oldTime+=5;defense.dodgingUntil=0
cast(owner,{aim=vector,power=1,sequence=3})
check(h.Health==60 and #defenderCues==2 and defenderCues[2][1]==defended and defenderCues[2][2]=='SustainedDamageTaken' and defenderCues[2][3]==h,
 "Nonlethal legacy hit did not send a private current-avatar cue")
local payload=defenderCues[2].payload
check(payload.n==1 and payload[1] and payload[1].X==-1 and payload[1].Y==0 and payload[1].Z==0,
 "Legacy hit did not send only the sampled horizontal bearing")
oldTime+=.5
cast(owner,{aim=vector,power=1,sequence=4})
check(h.Health==20 and #defenderCues==2,"Legacy defender cue was not throttled independently of damage")
oldTime+=5
h.Health=100;origin=vector
cast(owner,{aim=vector,power=1,sequence=5})
check(h.Health==60 and #defenderCues==3 and defenderCues[3].payload.n==1 and defenderCues[3].payload[1]==nil,
 "Near legacy hit did not keep a directionless cue")
oldTime+=5
object=nil
Players.GetPlayers=function()return {owner}end
bosses.bosses[1].accepted=3
bosses.bosses[2].accepted=2
cast(owner,{aim=vector,power=1,sequence=5})
check(attackMessage=="Boss hit · 5 damage","Boss-only legacy cast did not report applied damage: "..tostring(attackMessage))
oldTime+=5
bosses.bosses[1].accepted=0;bosses.bosses[2].accepted=0
cast(owner,{aim=vector,power=1,sequence=6})
check(attackMessage=="Beam missed","Rejected legacy boss damage was reported as a hit")
oldTime+=5
object={health=100}
bosses.bosses[1].accepted=3
cast(owner,{aim=vector,power=1,sequence=7})
check(attackMessage=="fixture hit · 60 durability left","Boss confirm replaced an explicit prop result")
-- A crowd cannot consume the eight-number budget with zero applied damage.
oldTime+=5;object=nil;table.clear(numbers)
World.Bots={{id=90,alive=true,health=0,root={Parent=true,Position=vector},model={id=0}}}
for i=1,10 do table.insert(World.Bots,{id=100+i,alive=true,health=2,root={Parent=true,Position=vector},model={id=i}}) end
bosses.bosses[1].accepted=0;bosses.bosses[2].accepted=0
h.Health=5;Players.GetPlayers=function()return {owner,defended}end
local beforeCrowd=s.damageSummary.total
cast(owner,{aim=vector,power=1,sequence=8})
check(#numbers==9 and h.Health==100,"Legacy crowd cap failed or late defender KO vanished")
for i=1,8 do check(numbers[i][1]==owner and numbers[i][2].id==i and numbers[i][3]==2,"Legacy crowd counted zero or wrong target") end
check(numbers[9][1]==defended and numbers[9][3]==5,"Legacy shooter limit suppressed defender KO")
for _,bot in ipairs(World.Bots) do check(bot.health==0,"Crowd cap changed bot health") end
check(s.damageSummary.total==beforeCrowd+25,"Crowd limit changed summary damage")
print("PASS "..n.." actual private damage summary/legacy cast assertions")
'''
code=setup+wire+timecases+legacy_setup+helper+evade+bearing+legacy+legacy_checks
def run(payload, expected=None):
    with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=root/'tests',delete=False) as f:
        f.write(payload)
        path=Path(f.name)
    try:
        result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True)
        if expected:
            assert result.returncode and expected in result.stderr,result.stdout+result.stderr
            print('PASS control: '+expected)
        else:
            assert result.returncode==0,result.stdout+result.stderr
            print(result.stdout,end='')
    finally:
        path.unlink()

run(code)
if '--negative-controls' in sys.argv:
    cue='effect:FireClient(target,"SustainedDamageTaken",th,defenderBearing(tr.Position,origin))'
    assert code.count(cue)==1
    for replaced in ('','effect:FireClient(p,"SustainedDamageTaken",th)'):
        run(code.replace(cue,replaced),'Nonlethal legacy hit did not send a private current-avatar cue')
    run(code.replace('defenderBearing(tr.Position,origin)','nil'),'Legacy hit did not send only the sampled horizontal bearing')
    throttle='if sound.damage>0 and now>=(ts.nextBeamCueAt or 0) then'
    assert code.count(throttle)==1
    run(code.replace(throttle,'if true then'),'Legacy defender cue was not throttled independently of damage')
    boss_confirm='elseif bossDamage>0 and not castMessage then castMessage=string.format("Boss hit · %g damage",bossDamage)'
    assert code.count(boss_confirm)==1
    run(code.replace(boss_confirm,''),'Boss-only legacy cast did not report applied damage')
    run(code.replace('bossDamage>0 and not castMessage then castMessage','bossDamage>=0 and not castMessage then castMessage'),'Rejected legacy boss damage was reported as a hit')
    run(code.replace("bossDamage>0 and not castMessage", "bossDamage>0"), "Boss confirm replaced an explicit prop result")

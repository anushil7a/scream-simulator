"""Run the server's training strike against a fake clock and geometry."""
import argparse
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE_PATH = 'src/ServerScriptService/Bootstrap.server.luau'
setup = r'''
local player={}
local session={micReady=true,protectedUntil=0,dodgingUntil=0}
local other={}
local otherSession={micReady=true,protectedUntil=0,dodgingUntil=0}
local sessions={[player]=session,[other]=otherSession}
local vector={}
vector.__index=function(v,k)
 if k=="Magnitude" then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
end
vector.__sub=function(a,b) return setmetatable({X=a.X-b.X,Y=a.Y-b.Y,Z=a.Z-b.Z},vector) end
local Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},vector)end}
local pos=Vector3.new(8,35,12)
local root={Position=pos}
local health={Health=100}
local otherRoot={Position=pos}
local otherHealth={Health=100}
local function character()
 local attributes={}
 return {SetAttribute=function(_,key,value)attributes[key]=value end,GetAttribute=function(_,key)return attributes[key]end}
end
local playerCharacter,otherCharacter=character(),character()
local function parts(who)
 if who==other then return otherCharacter,otherRoot,otherHealth end
 return playerCharacter,root,health
end
local clearSight=true
local losChecks=0
local function audible()losChecks+=1;return clearSight end
local Config={HealQuietSeconds=4,InArena=function()return false end}
local partsCreated={}
local Instance={new=function()
 local p={Destroy=function(self)self.destroyed=true end}
 table.insert(partsCreated,p)
 return p
end}
local game={GetService=function()return {AddItem=function()end}end}
local transform={__mul=function(a)return a end}
local CFrame={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z},transform)end,Angles=function()return {}end}
local Enum={PartType={Cylinder=1},Material={Neon=1}}
local Color3={fromRGB=function(...)return {...}end}
local UDim2={fromScale=function(x,y)return {x,y} end}
local serverClock=50
local workspace={GetServerTimeNow=function()return serverClock end}
local TrainingRules=require("../src/ReplicatedStorage/Shared/TrainingRules")
local bot={training={name='Rookie',y=32,damage=8},trainingSurfaceY=32.26,alive=true,start=pos,root={Position=pos},health=80,maxHealth=80,trainingTarget=player,model=character()}
local World={Bots={bot}}
local function state()end
local cues={}
local effect={FireClient=function(_,recipient,kind,humanoid)
 table.insert(cues,{recipient,kind,humanoid,humanoid.Health})
end}
local ejections=0;local knockoutSource
local numbers={}
local function publishDamageNumber(attacker,recipient,model,amount,position)
 local c,r=parts(recipient)
 assert(not attacker and model==c and position==r.Position,"Invalid incoming trainer damage target")
 table.insert(numbers,{recipient,amount})
end
local function eject(_,_,name)ejections+=1;knockoutSource=name end
'''
checks = r'''
stepTraining(10)
local mark=assert(partsCreated[1],"Windup did not show")
assert(mark.Size.Y==8 and not mark.CanQuery,"Warning footprint changed")
local initial=mark.Transparency
local strikeTime=bot.strike.at
session.flight=true
stepTraining(10.2)
assert(mark.destroyed and not bot.strike,"Cancelled strike leaves a visible warning")
assert(health.Health==100,"Cancelled strike damaged player")
session.flight=false
bot.trainingTarget=player
stepTraining(14)
mark=assert(partsCreated[2])
stepTraining(14.5)
assert(mark.Transparency<initial and mark.Size.Y==8,"Windup progress missing or changed footprint")
assert(health.Health==100,"Strike hit before windup")
stepTraining(14+TrainingRules.Windup)
assert(mark.destroyed and health.Health==92 and not bot.strike,"Resolved strike did not clear exactly once")
assert(strikeTime==10+TrainingRules.Windup,"Windup changed")
local firstFeedback=cues[1];local firstFeedbackCount=#cues

-- Both players initially overlap. A later hit changes the next target,
-- but must not transfer damage for a strike already telegraphed at player.
stepTraining(18)
mark=assert(partsCreated[3])
bot.trainingTarget=other
stepTraining(18+TrainingRules.Windup)
assert(health.Health==84 and otherHealth.Health==100,"Strike retargeted during windup")
assert(mark.destroyed and bot.trainingTarget==other,"Resolution lost the next target")
stepTraining(21.9)
assert(#partsCreated==3,"Retarget shortened the attack interval")
otherRoot.Position=Vector3.new(15,35,12)
stepTraining(22)
mark=assert(partsCreated[4])
assert(mark.CFrame.X==15,"Next strike did not aim at the latest target")
stepTraining(22+TrainingRules.Windup)
assert(health.Health==84 and otherHealth.Health==92,"Next strike ignored the latest target")

-- If the original target loses eligibility, clear their strike and keep
-- the newer target for the next interval instead of silently substituting.
bot.trainingTarget=player
stepTraining(26)
mark=assert(partsCreated[5])
bot.trainingTarget=other
session.flight=true
stepTraining(26.1)
assert(mark.destroyed and not bot.strike,"Original target cancellation was ignored")
assert(bot.trainingTarget==other,"Cancellation lost the next target")
stepTraining(26+TrainingRules.Windup)
assert(health.Health==84 and otherHealth.Health==92,"Cancelled strike still dealt damage")
stepTraining(30)
assert(#partsCreated==6 and bot.strike,"New target could not begin the next strike")
assert(otherCharacter:GetAttribute("TrainingStrikeAt")==50+TrainingRules.Windup,"Selected character missed the deadline")
local center=otherCharacter:GetAttribute("TrainingStrikeCenter")
assert(center.X==otherRoot.Position.X and center.Z==otherRoot.Position.Z and center.Y==bot.trainingSurfaceY,"Selected character missed the ground center")
assert(playerCharacter:GetAttribute("TrainingStrikeAt")==nil,"Cue leaked to a bystander")
session.flight=false
otherSession.flight=true
stepTraining(30.1)
assert(otherCharacter:GetAttribute("TrainingStrikeAt")==nil and otherCharacter:GetAttribute("TrainingStrikeCenter")==nil,"Cancelled strike retained HUD")
otherSession.flight=false
bot.trainingTarget=player
stepTraining(34)
serverClock=100
playerCharacter:SetAttribute("TrainingStrikeAt",serverClock)
playerCharacter:SetAttribute("TrainingStrikeCenter",otherRoot.Position)
stepTraining(34+TrainingRules.Windup)
assert(playerCharacter:GetAttribute("TrainingStrikeAt")==serverClock and playerCharacter:GetAttribute("TrainingStrikeCenter")==otherRoot.Position,"Older strike cleared a newer cue")
bot.trainingTarget=player
stepTraining(38)
mark=assert(bot.strike.warning)
assert(math.abs(mark.CFrame.Y-mark.Size.X/2-bot.trainingSurfaceY-.02)<.0001,"Strike warning floats above painted pad")
local before=health.Health
root.Position=Vector3.new(pos.X,bot.trainingSurfaceY+6.1,pos.Z)
stepTraining(38+TrainingRules.Windup)
assert(health.Health==before and mark.destroyed,"Ground strike hit above its vertical band")
root.Position=pos
bot.trainingTarget=player
stepTraining(42)
mark=assert(bot.strike.warning)
before=health.Health
local atStart=losChecks
session.micReady=false
stepTraining(42.35)
assert(bot.strike and not mark.destroyed and losChecks==atStart,"Microphone readiness interrupted an already marked strike")
stepTraining(42+TrainingRules.Windup)
assert(health.Health==before-8 and mark.destroyed,"Marked strike did not resolve after microphone readiness changed")
stepTraining(46)
assert(not bot.strike,"Unavailable microphone started a new training strike")
session.micReady=true

bot.trainingTarget=player
stepTraining(46)
mark=assert(bot.strike.warning)
before=health.Health
atStart=losChecks
clearSight=false
stepTraining(46.4)
assert(bot.strike and not mark.destroyed and losChecks==atStart,"Brief cover cleared a marked strike")
clearSight=true
stepTraining(46+TrainingRules.Windup)
assert(health.Health==before-8 and mark.destroyed,"Clear target escaped after brief cover")
stepTraining(50)
mark=assert(bot.strike.warning)
before=health.Health
clearSight=false
stepTraining(50+TrainingRules.Windup)
assert(health.Health==before and mark.destroyed and not bot.strike,"Cover at impact did not block the strike")
stepTraining(54)
assert(not bot.strike,"Cover allowed a new training strike")
clearSight=true

bot.trainingTarget=player
stepTraining(54)
mark=assert(bot.strike.warning)
local previousCharacter=playerCharacter
playerCharacter=character()
stepTraining(54+TrainingRules.Windup)
assert(mark.destroyed and not bot.strike and health.Health==before,"Old strike damaged the replacement character")
assert(previousCharacter:GetAttribute("TrainingStrikeAt")==nil and playerCharacter:GetAttribute("TrainingStrikeAt")==nil,"Character replacement retained a training cue")
local sent=firstFeedback
assert(firstFeedbackCount==1 and sent[1]==player and sent[2]=="TrainingHit" and sent[3]==health and sent[4]==92,
 "Spar damage did not notify only the affected player after reducing health")
local sentBefore=#cues
local numbersBefore=#numbers
bot.trainingTarget=player
stepTraining(58);assert(bot.strike,"No dodge control strike")
session.dodgingUntil=60
stepTraining(58+TrainingRules.Windup)
local dodgeCue=cues[sentBefore+1]
assert(#cues==sentBefore+1 and dodgeCue[1]==player and dodgeCue[2]=="TrainingDodged" and dodgeCue[3]==health
 and dodgeCue[4]==before and health.Health==before,"An in-range roll did not confirm a trainer dodge")
stepTraining(59.3)
assert(#cues==sentBefore+1,"An old strike repeated its dodge cue")
stepTraining(62);assert(bot.strike,"No outside roll strike")
root.Position=Vector3.new(pos.X+5,pos.Y,pos.Z);session.dodgingUntil=64
stepTraining(62+TrainingRules.Windup)
assert(#cues==sentBefore+1 and health.Health==before,"A roll outside the volume falsely confirmed a dodge")
root.Position=pos
stepTraining(66);assert(bot.strike,"No line-of-sight roll strike")
clearSight=false;session.dodgingUntil=68
stepTraining(66+TrainingRules.Windup)
assert(#cues==sentBefore+1 and health.Health==before,"A roll behind cover falsely confirmed a dodge")
assert(#numbers==numbersBefore,"Dodged or blocked trainer attack sent damage numbers")
clearSight=true;session.dodgingUntil=0;health.Health=3
stepTraining(70);assert(bot.strike,"No lethal control strike")
stepTraining(70+TrainingRules.Windup)
assert(#cues==sentBefore+1 and ejections==1,"Training knockout issued extra hit feedback")
assert(#numbers==numbersBefore+1 and numbers[#numbers][1]==player and numbers[#numbers][2]==3,"Missing lethal trainer damage or wrong clamp")
assert(knockoutSource=="Rookie","Trainer knockout omitted its authoritative source")
print("PASS training strike visibility, cancellation, targeting, deadlines and cue fencing")
'''
trainer_pose_checks = r'''
local poseWrites=0
bot.model:SetAttribute("TrainingReleaseAt",nil)
local setAttribute=bot.model.SetAttribute
function bot.model:SetAttribute(key,value)
 poseWrites+=1
 setAttribute(self,key,value)
end
health.Health=100
bot.trainingTarget=player
serverClock=80;stepTraining(74)
assert(bot.model:GetAttribute("TrainingWindupEnds")==80+TrainingRules.Windup and poseWrites==1,
 "Committed strike did not publish the model deadline once")
assert(bot.model:GetAttribute("TrainingReleaseAt")==nil,"Windup published a premature release")
serverClock=80.8;stepTraining(74.8)
assert(poseWrites==1,"Trainer pose state was republished during windup")
session.flight=true;stepTraining(75)
assert(bot.model:GetAttribute("TrainingWindupEnds")==nil and bot.model:GetAttribute("TrainingReleaseAt")==nil and poseWrites==2,
 "Cancelled strike retained a trainer windup or release")
session.flight=false
bot.trainingTarget=player
serverClock=84;stepTraining(78)
session.dodgingUntil=80
serverClock=85.16;stepTraining(79.16)
assert(bot.model:GetAttribute("TrainingWindupEnds")==nil and bot.model:GetAttribute("TrainingReleaseAt")==85.16 and poseWrites==5,
 "Resolved strike did not release once at actual server time")
assert(health.Health==100,"Trainer animation changed strike dodge rules")
stepTraining(79.4)
assert(poseWrites==5,"Settled trainer pose state was republished")
print("PASS bounded visual phase cues through commit, cancel and actual resolve")
-- Replay both advanced drills with the normal server heartbeat and fake clock.
Enum.NormalId={Top=1};Enum.SurfaceGuiSizingMode={PixelsPerStud=1};Enum.ApplyStrokeMode={Border=1}
Enum.BorderStrokePosition={Inner=1};Enum.LineJoinMode={Miter=1}
local function runDrill(tier,when,side,expected,dodging)
 bot.training=tier;bot.trainingTarget=player;bot.root.Position=Vector3.new(8,35,0)
 root.Position=pos;session.micReady=false;session.holdTrainerUntil=when+.2
 session.dodgingUntil=if dodging then when+2 else 0
 health.Health=100
 serverClock=when
 stepTraining(when)
 local strike=assert(bot.strike,"Trainer skipped valid held input")
 assert(#strike.lanes==(tier.id=="brawler" and 1 or 3),"Incorrect lane count")
 assert(playerCharacter:GetAttribute("TrainingStrikeTier")==tier.id,"Trainer did not identify the drill")
 local first=strike.fills[1].BackgroundTransparency
 local x=strike.lanes[1].x
 bot.root.Position=Vector3.new(18,35,12)
 root.Position=Vector3.new(8+side,35,12)
 stepTraining(when+1)
 assert(health.Health==100 and strike.fills[1].BackgroundTransparency<first,"Early damage or frozen timing")
 assert(strike.lanes[1].x==x,"Lane tracked after commitment")
 stepTraining(when+1.12)
 assert(health.Health==expected,"Unexpected damage: "..tier.id.." at "..side)
 assert(strike.warning.destroyed and playerCharacter:GetAttribute("TrainingStrikeTier")==nil,"Stale lane metadata")
 stepTraining(when+2)
 assert(health.Health==expected and not bot.strike,"Late movement or recovery caused repeated damage")
end
runDrill(TrainingRules.Tiers[2],90,0,82)
runDrill(TrainingRules.Tiers[2],94,3,100)
runDrill(TrainingRules.Tiers[2],98,0,100,true)
runDrill(TrainingRules.Tiers[3],102,0,68)
runDrill(TrainingRules.Tiers[3],106,-4,100)
runDrill(TrainingRules.Tiers[3],110,4,100)
runDrill(TrainingRules.Tiers[3],114,9,68)
runDrill(TrainingRules.Tiers[3],118,9,100,true)
for index=2,3 do
 for d=0,32 do for step=1,96 do
  local a=step*math.pi/48
  local center=Vector3.new(8+d*math.cos(a),32,12+d*math.sin(a))
  local lanes=TrainingRules.Lanes(TrainingRules.Tiers[index].id,center,bot.root.Position,pos)
  assert(TrainingRules.InLanes(lanes,center,center),"Committed point missed")
  assert(not TrainingRules.InLanes(lanes,center,Vector3.new(center.X,39,center.Z)),"Lane hit above height")
  for _,lane in ipairs(lanes) do
   for _,u in {-1,1} do for _,v in {-1,1} do
    local x=lane.x+u*lane.c*lane.width*.5+v*lane.s*lane.length*.5
    local z=lane.z-u*lane.s*lane.width*.5+v*lane.c*lane.length*.5
    assert(math.max(math.abs(x-8),math.abs(z-12))<=32.000001,"Lane overhangs the court")
   end end
  end
 end end
end
print("PASS 8 trainer releases and 6,336 committed lane layouts")
'''

practice_checks = r'''
-- A positive private hit by any legal attack starts the trainer's own
-- bounded counter without setting a target on the shared trainer.
Config.BotRespawnSeconds=10
session.testBaseline={};session.holdTrainerUntil=nil;session.micReady=false;session.dodgingUntil=0
bot.model.Name="LocalTrainer";bot.root.Parent=true;bot.root.Position=Vector3.new(8,35,0)
bot.trainingTarget=nil;bot.maxHealth=80;bot.health=80;bot.credit={}
player.Character=playerCharacter
root.Position=pos
local sharedStrike,sharedPose,sharedHealth=bot.nextStrike,poseWrites,otherHealth.Health
local function start(tier,t)
 health.Health=100
 bot.training=tier;session.practiceBots=nil
 local count=#partsCreated
 assert(practiceHit(player,session,bot,1,t)==1)
 serverClock=t
 stepTraining(t)
 local active=assert(session.practiceTrainer,"Practice hit did not engage trainer")
 assert(active.strike and active.strike.target==player and not active.strike.warning)
 assert(playerCharacter:GetAttribute("PracticeWindupEnds")==t+TrainingRules.Windup)
 assert(playerCharacter:GetAttribute("PracticeTrainer")==bot.model.Name)
 assert(playerCharacter:GetAttribute("TrainingStrikeTier")==tier.id)
 assert(not bot.strike and not bot.trainingTarget and bot.health==80 and not next(bot.credit))
 assert(#partsCreated==count and bot.nextStrike==sharedStrike and poseWrites==sharedPose)
end
for i,tier in ipairs(TrainingRules.Tiers) do
 local t=130+i*10
 start(tier,t)
 stepTraining(t+.8);assert(health.Health==100)
 serverClock=t+1.2
 stepTraining(t+1.2)
 assert(health.Health==100-tier.damage and otherHealth.Health==sharedHealth)
 assert(playerCharacter:GetAttribute("PracticeReleaseAt")==serverClock and not playerCharacter:GetAttribute("PracticeWindupEnds"))
 assert(not session.practiceTrainer.strike and not playerCharacter:GetAttribute("TrainingStrikeAt"))
 stepTraining(t+3.9);assert(not session.practiceTrainer.strike)
 stepTraining(t+4);assert(session.practiceTrainer.strike)
 session.grouped=true;stepTraining(t+4.2);session.grouped=nil
 assert(not session.practiceTrainer and not playerCharacter:GetAttribute("TrainingStrikeAt"))
 assert(bot.nextStrike==sharedStrike and poseWrites==sharedPose)
end
start(TrainingRules.Tiers[1],180)
assert(practiceHit(player,session,bot,1000,180.4)==79)
stepTraining(181.2)
assert(not session.practiceTrainer and health.Health==100,"Defeated practice trainer released a strike")
start(TrainingRules.Tiers[2],190)
session.practiceBots=nil
stepTraining(191.2)
assert(not session.practiceTrainer and health.Health==100,"Stale practice strike survived respawn")
start(TrainingRules.Tiers[3],200)
clearSight=false
stepTraining(201.2)
assert(health.Health==100,"Practice ignored cover")
clearSight=true
stepTraining(226)
assert(not session.practiceTrainer and health.Health==100,"Practice counter ignored the timeout")
print("PASS private hit -> windup -> attack across three trainers, sandbox isolation, KO, cover, respawn and timeout")
'''


def run(source, expected=None, historical_rules=None):
    start = source.index('local function stepTraining(')
    end = source.index('local function stepSprint(', start)
    start_helper = source.index('local function clearTrainingStrike(')
    helper = source[start_helper:source.index('local function restoreBot(', start_helper)]
    fixture = setup
    if historical_rules is not None:
        fixture = fixture.replace(
            'local TrainingRules=require("../src/ReplicatedStorage/Shared/TrainingRules")',
            'local TrainingRules=(function()\n'+historical_rules+'\nend)()',
            1,
        )
    with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', suffix='.luau', dir=ROOT / 'tests', delete=False) as file:
        practice = ''
        if historical_rules is None:
            practice = 'local function toolAuthorized(p)return p==player end\n' + source[source.index('local function privatePve('):source.index('-- Dedicated sandbox targets.')]
        file.write(fixture + practice + helper + source[start:end] + checks + (trainer_pose_checks + practice_checks if historical_rules is None else ''))
        path = Path(file.name)
    try:
        result = subprocess.run(['luau', str(path)], text=True, capture_output=True)
    finally:
        path.unlink()
    output = result.stdout + result.stderr
    if expected:
        assert result.returncode and expected in output, output
        print('PASS negative control:', expected)
    else:
        assert not result.returncode, output
        print(output.strip())


parser = argparse.ArgumentParser()
parser.add_argument('--negative-controls', action='store_true')
args = parser.parse_args()
source = (ROOT / SOURCE_PATH).read_text(encoding='utf-8')
run(source)
if args.negative_controls:
    run(source.replace('s.practiceTrainer=record', 's.practiceTrainer=nil'), 'Practice hit did not engage trainer')
    dodge_cue='      effect:FireClient(p,"TrainingDodged",h)\n'
    assert source.count(dodge_cue)==1
    run(source.replace(dodge_cue,''),'An in-range roll did not confirm a trainer dodge')
    run(source.replace('TrainingRules.Hits(strike.position,r.Position,now<s.protectedUntil,false)',
                       '(now<s.dodgingUntil or TrainingRules.Hits(strike.position,r.Position,now<s.protectedUntil,false))',1),
        'A roll outside the volume falsely confirmed a dodge')
    run(source.replace('     and audible(bot.model,bot.root.Position,r.Position,c) then',
                       '     and (now<s.dodgingUntil or audible(bot.model,bot.root.Position,r.Position,c)) then',1),
        'A roll behind cover falsely confirmed a dodge')
    source_call='eject(p,h,bot.training.name)'
    assert source.count(source_call)==1
    run(source.replace(source_call,'eject(p,h)'),'Trainer knockout omitted its authoritative source')
    cue='      effect:FireClient(p,"TrainingHit",h)\n'
    assert source.count(cue)==1
    run(source.replace(cue,''),'Spar damage did not notify only the affected player after reducing health')
    debit='      h.Health-=bot.training.damage\n'
    run(source.replace(debit+cue,cue+debit),'Spar damage did not notify only the affected player after reducing health')
    baseline = subprocess.check_output(['git', 'show', f'b97f944:{SOURCE_PATH}'], cwd=ROOT, text=True, encoding='utf-8')
    baseline_rules = subprocess.check_output(['git', 'show', 'b97f944:src/ReplicatedStorage/Shared/TrainingRules.luau'], cwd=ROOT, text=True, encoding='utf-8')
    run(baseline, 'Strike retargeted during windup', baseline_rules)
    clear_if_current = 'if bot.trainingTarget==p then bot.trainingTarget=nil end'
    assert source.count(clear_if_current) == 1
    run(source.replace(clear_if_current, 'bot.trainingTarget=nil'), 'Cancellation lost the next target')
    cue_guard = 'strike.character:GetAttribute("TrainingStrikeAt")==strike.cueUntil'
    assert source.count(cue_guard)==1
    run(source.replace(cue_guard,'true'),'Older strike cleared a newer cue')
    run(source.replace('center.Y+.07','center.Y+1.4'),'Strike warning floats above painted pad')
    run(source.replace('if strike.lanes then TrainingRules.InLanes(strike.lanes,strike.position,r.Position)','if strike.lanes then true',1),
        'Unexpected damage: brawler at 3')
    run(source.replace('TrainingRules.Hits(strike.position,r.Position,','TrainingRules.Hits(strike.position,Vector3.new(r.Position.X,strike.position.Y+3,r.Position.Z),',1),'Ground strike hit above its vertical band')
    run(source.replace('or (strike and strike.character~=c)','or (strike and (strike.character~=c or not s.micReady))',1),'Microphone readiness interrupted an already marked strike')
    run(source.replace('     and audible(bot.model,bot.root.Position,r.Position,c) then','     then',1),'Cover at impact did not block the strike')
    run(source.replace('or (strike and strike.character~=c)','',1),'Old strike damaged the replacement character')
    run(source.replace('   bot.model:SetAttribute("TrainingWindupEnds",cueUntil)\n',''),
        'Committed strike did not publish the model deadline once')
    run(source.replace('else bot.model:SetAttribute("TrainingWindupEnds",nil) end','end'),
        'Cancelled strike retained a trainer windup or release')
    run(source.replace('    bot.model:SetAttribute("TrainingReleaseAt",workspace:GetServerTimeNow())\n',''),
        'Resolved strike did not release once at actual server time')

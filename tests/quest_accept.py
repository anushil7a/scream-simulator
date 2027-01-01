"""Actual acceptance branch with mocked quest/session callbacks; no native UI."""
from pathlib import Path
import subprocess
import tempfile
root=Path(__file__).resolve().parents[1]
source=(root/'src/ServerScriptService/Bootstrap.server.luau').read_text()
a=source.index(' elseif verb=="AcceptQuest" then')+len(' elseif verb=="AcceptQuest" then')
b=source.index(' elseif verb=="AbandonQuest" then',a)
setup='''
local p={};local stops=0;local notices={}
local definitions={beach={id='beach',name='Beach',goal=6},garden={id='garden',name='Garden',goal=3,event='Garden',coins=80,xp=130},delivery={id='delivery',name='Delivery',goal=1},sprint={id='sprint',name='Race',goal=1}}
local Config={GetQuest=function(id)return definitions[id] end}
local s={activeQuest='garden',questAttempt=1,data={availableQuests={beach=true,garden=true,delivery=true,sprint=true},quests={garden={progress=1,claimed=false}}},collected={bed=true}}
local root={Position={X=-429,Y=36,Z=-160}}
local function parts()return nil,root end
local function state(_,message)table.insert(notices,message)end
local QuestLifecycle=require('../src/ReplicatedStorage/Shared/QuestLifecycle')
local function stopQuest()stops+=1;QuestLifecycle.Clear(s,Config.GetQuest) end
'''
checks='''
local checks=0;local function check(v,msg)assert(v,msg);checks+=1 end
local previousOrigin={}
s.questMarkerOrigin=previousOrigin
accept(p,s,'garden')
check(stops==0 and s.data.quests.garden.progress==1 and s.collected.bed,'Duplicate acceptance erased garden progress')
check(s.questAttempt==1,'Duplicate acceptance invalidated the visible abandon action')
check(s.questMarkerOrigin==previousOrigin,'Duplicate acceptance re-anchored Garden guide')
for _,id in ipairs({'delivery','sprint'})do
 s.activeQuest=id;s.data.quests[id]={progress=0,claimed=false};s.questDeadline=90;s.raceStart=65;s.carrying=true;s.deliveryStop='Pier'
 accept(p,s,id)
 check(stops==0 and s.questDeadline==90 and s.raceStart==65 and s.carrying and s.deliveryStop=='Pier','Duplicate acceptance reset timed attempt '..id)
end
s.data.quests.sprint.progress=1;accept(p,s,'sprint')
check(stops==0 and s.data.quests.sprint.progress==1 and notices[#notices]=='Task complete · claim your reward.','Completed reward was reset')
accept(p,s,'garden')
check(stops==1 and s.activeQuest=='garden' and s.data.quests.garden.progress==0,'Switching quests stopped working')
check(s.questAttempt==2,'Switch did not create a new attempt')
check(s.questMarkerOrigin==root.Position,'Garden acceptance did not capture the player position')
stopQuest()
check(s.questMarkerOrigin==nil,'Abandon kept the old Garden guide origin')
root=nil;accept(p,s,'garden')
check(stops==3 and s.activeQuest=='garden' and s.questMarkerOrigin==nil,'Garden could not restart without a living avatar')
check(s.questAttempt==3,'Restart of the same quest reused an old attempt')
s.data.quests.delivery.claimed=true;accept(p,s,'delivery')
check(stops==3 and s.activeQuest=='garden','Claimed quest replaced active attempt')
s.data.availableQuests.sprint=false;accept(p,s,'sprint')
check(stops==3 and s.activeQuest=='garden','Locked quest replaced active attempt')
root={Position={X=150,Y=4,Z=455}}
accept(p,s,'beach')
local beachStart=root.Position
check(s.activeQuest=='beach' and s.questMarkerOrigin==beachStart,'Beach acceptance did not anchor the guide')
root.Position={X=-180,Y=4,Z=455}
accept(p,s,'beach')
check(s.questMarkerOrigin==beachStart,'Duplicate Beach acceptance moved the guide')
accept(p,s,'garden')
check(s.activeQuest=='garden' and s.questMarkerOrigin==root.Position,'Switching to Garden inherited the Beach anchor')
print('PASS '..checks..' actual quest acceptance checks with mocked session state')
'''
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False) as f:
 path=Path(f.name);f.write(setup+'\nlocal function accept(p,s,id)\n local arg={id=id,fromAttempt=s.activeQuest and s.questAttempt or nil}\n'+source[a:b]+'\nend\n'+checks)
try: subprocess.run(['luau',str(path)],cwd=root,check=True)
finally: path.unlink()

# Execute the real dispatcher with an explicit clock so the first choice
# can reach the server before its ordinary action cooldown expires.
dispatch_start=source.index('action.OnServerEvent:Connect(')
dispatcher=source[dispatch_start:source.index('\nend)\n',dispatch_start)+len('\nend)\n')]
dispatch_setup='''
local now=0
local os={clock=function()return now end}
local dispatch
local action={OnServerEvent={Connect=function(_,handler)dispatch=handler end}}
local player={}
local sessions={}
local function stopQuest(p)QuestLifecycle.Clear(sessions[p],Config.GetQuest) end
local talkCalls,closeCalls,syncCalls=0,0,0
local function coins(p,amount)sessions[p].data.coins+=amount;return amount end
local function xp(p,amount)sessions[p].data.xp+=amount;return amount end
local function talk(p,id)
 talkCalls+=1
 if id=='Mar' then
  local s=sessions[p]
  s.data.availableQuests.garden=true
  s.conversationBot={}
 end
end
local function closeConversation(p)
 closeCalls+=1
 sessions[p].conversationBot=nil
end
local state=function(_,message)if not message then syncCalls+=1 end end
'''
dispatch_checks='''
local s={nextAction=0,data={availableQuests={},quests={}}}
sessions[player]=s
dispatch(player,'AcceptQuest',{id='garden'})
assert(not s.activeQuest,'Locked quest accepted before discovery')
now=1
dispatch(player,'Talk','Mar')
assert(talkCalls==1 and s.conversationBot and s.data.availableQuests.garden,'Mar did not offer the quest')
now=1.01
dispatch(player,'AcceptQuest',{id='garden'})
dispatch(player,'EndConversation')
assert(s.activeQuest=='garden' and closeCalls==1 and not s.conversationBot,'Quick dialogue choice was lost on close')
now=1.02
dispatch(player,'Talk','Mar')
dispatch(player,'Sync')
assert(talkCalls==1 and syncCalls==0,'A rapid retry bypassed its throttle')
now=1.17
dispatch(player,'Sync')
dispatch(player,'Talk','Mar')
assert(talkCalls==2 and syncCalls==1,'Both action lanes should recover independently')
for _=1,24 do dispatch(player,'Unknown') end
assert(s.requestCount==30,'Quota setup did not reach exactly 30 requests')
now=1.4
dispatch(player,'Talk','Mar')
assert(talkCalls==2,'Talk bypassed the global quota')
print('PASS quick dialogue choice, close, per-action cooldowns and global quota')
Config.ResonanceLayout={}
local changed={}
for _,case in ipairs({
 {'AcceptQuest',{id='delivery',fromAttempt=1},1},
 {'AbandonQuest',{id='garden',attempt=1},1},
 {'ClaimQuest','garden',3},
 {'questProgress',nil,1},
}) do
 local verb,arg,progress=table.unpack(case,1,3)
 local garden={progress=progress,claimed=false}
 local hall={nextAction=0,activeQuest='garden',questAttempt=1,data={
  availableQuests={delivery=true,garden=true},quests={garden=garden},coins=10,xp=20,
 }}
 sessions[player]=hall
 if verb=='questProgress' then questProgress(player,'Garden') else dispatch(player,verb,arg) end
 if hall.activeQuest~='garden' or hall.questAttempt~=1 or hall.data.quests.delivery
  or hall.data.quests.garden~=garden or garden.progress~=progress or garden.claimed
  or hall.data.coins~=10 or hall.data.xp~=20 then table.insert(changed,verb) end
end
assert(#changed==0,'Resonance Hall mutated quest state through '..table.concat(changed,', '))
print('PASS four Resonance Hall quest entry points preserve state, coins and XP')
'''
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False) as f:
 progress=source[source.index('local function questProgress('):source.index('local function confirmBeamDodge(')]
 path=Path(f.name);f.write(setup+dispatch_setup+progress+dispatcher+'\n'+dispatch_checks)
try: subprocess.run(['luau',str(path)],cwd=root,check=True)
finally: path.unlink()

# The direct retry calls the normal acceptance branch. Replay the real
# failure formatter, lifecycle, server callbacks and client gate together.
soccer=(root/'src/ServerScriptService/SoccerChallenge.luau').read_text()
client=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
def section(code,first,last):
 start=code.index(first)
 return code[start:code.index(last,start)]
retry_setup=r'''
local mt={}
local function point(value)return setmetatable({value=value,Magnitude=vector.magnitude(value)},mt)end
local Vector3={new=function(x,y,z)return point(vector.create(x,y,z))end}
mt.__add=function(a,b)return point(a.value+b.value)end
mt.__sub=function(a,b)return point(a.value-b.value)end
local center=Vector3.new(111,3,197)
local lost,gates,goals={1,2,3},{1,2,3,4},{1,2,3,4,5}
local p={GetAttribute=function(self,key)return self[key]end}
local s={data={availableQuests={nick=true,garden=true},quests={}}}
local sessions={[p]=s}
local root={Position=center}
local function parts()return nil,root end
local q={nick={id='nick',goal=1,name='Nick'},garden={id='garden',goal=3,name='Mar'}}
local Config={CompactCity=true,CityLayout={Soccer={center=center}},GetQuest=function(id)return q[id]end}
local QuestLifecycle=require('../src/ReplicatedStorage/Shared/QuestLifecycle')
local Soccer={Cancel=function()end}
local runs={}
function Soccer.Start(_,notify,complete,failed)
 table.insert(runs,{complete=complete,failed=failed})
end
local function state()end
local rewards=0
local function questProgress()s.data.quests.nick.progress=1;rewards+=1 end
local academy,GuiService={},{}
local windowFocused=true
local forbidden=false
local function blocked()return forbidden end
local data
local notifications={Remove=function(_,key)assert(key=='nickRetry')end}
local notices=0
local function notify(text,urgent,key)
 assert(urgent and key=='nickRetry' and #text>0)
 notices+=1
end
local function sync()
 local nextData={nickRetry=s.nickRetry,activeQuest=s.activeQuest,quests=s.data.quests,availableQuests=s.data.availableQuests}
'''
retry_checks=r'''
p.Character={FindFirstChild=function(_,what)assert(what=="HumanoidRootPart");return root end}
local hit={Health=100}
local run={phase='Dribble',stage=2,deadline=99,notify=function()end}
local function check(ok,reason)assert(ok,reason)end
local token={id='nick',retryAttempt=1}
accept(token)
check(#runs==0,'A fresh profile retried a nonexistent attempt')
accept({id='nick'})
check(#runs==1 and s.questAttempt==1,'Start failed')
local function cone(now)
'''
retry_more=r'''
end
for _,t in {1,2,4,7,10} do cone(t) end
check(run.deadline==87 and run.penaltySeconds==12,'Double penalty charged inside grace period')
check(not failure(run,root,hit,87),'Expired before deadline')
local miss=failure(run,root,hit,88)
check(miss.reason=="Time's up" and miss.score=="1/4 gates" and miss.notice:find("12s",1,true),'Timeout omitted score or actual time lost')
runs[1].failed(miss)
sync();sync()
check(not s.activeQuest and s.nickRetry.attempt==1 and notices==1,'Failure did not end only once')
check(not s.data.nickRetry and rewards==0,'Retry granted credit or wrote to profile')
check(academy.nickRetryText(false)=="Time's up\n1/4 gates" and academy.nickRetryText(true)=="RETRY\n1/4 gates",'Retry text lost context')
check(academy.canRetryNick(),'Fresh failure has no retry')
local b={}
GuiService.SelectedObject=b
academy.guideSelection={kind='quest',id='garden'}
academy.retryNick(b)
academy.guideSelection=nil
forbidden=true;academy.retryNick(b);forbidden=false
windowFocused=false;academy.retryNick(b);windowFocused=true
p.TestFlight=true;academy.retryNick(b);p.TestFlight=nil
data.activeQuest='garden';academy.retryNick(b);data.activeQuest=nil
check(requests==0 and GuiService.SelectedObject==b,'Stale or blocked tap replaced an objective')
root.Position=center+Vector3.new(91,0,0)
academy.retryNick(b);accept(token)
check(#runs==1 and requests==0,'Out-of-court restart bypassed the distance check')
root.Position=center
s.data.availableQuests.nick=false;accept(token);s.data.availableQuests.nick=true
accept({id='nick',retryAttempt=0})
accept({id='garden',retryAttempt=1})
check(#runs==1 and not s.activeQuest,'Spoofed retry accepted')
academy.retryNick(b)
check(requests==1 and GuiService.SelectedObject==nil and #runs==2 and s.questAttempt==2 and not s.nickRetry,'New attempt not created')
sync()
accept(token);runs[1].complete();runs[1].failed(miss)
check(s.activeQuest=='nick' and rewards==0 and not s.nickRetry,'Old callback ended new attempt')
run.phase='Targets';run.stage=4
local nextMiss=failure(run,root,hit,90)
check(nextMiss.score=='3/5 targets' and not nextMiss.notice:find("12s",1,true),'Gate time taken from target phase')
runs[2].failed(nextMiss)
accept(token)
check(#runs==2,'Repeated stale retry')
s.data.quests.nick.progress=1
accept({id='nick',retryAttempt=2})
check(#runs==2 and s.data.quests.nick.progress==1,'Earned reward lost')
s.data.quests.nick.progress=0
accept({id='garden'})
check(s.activeQuest=='garden' and not s.nickRetry,'Switched task retained retry')
run.phase='Find';run.found=2
root.Position=center+Vector3.new(151,0,0)
check(failure(run,root,hit,2).reason=='Left the court' and failure(run,root,hit,2).score=='2/3 balls','Missing departure reason')
hit.Health=0
check(failure(run,root,hit,2).reason=='Knocked out','Missing knockout reason')
check(failure(run,nil,nil,2).reason=='Avatar reset','Missing reset reason')
print("PASS Nick failure reasons, penalty accounting, secure retry and stale callbacks (simulated)")
'''
retry=(retry_setup+section(client,' if nextData.nickRetry then',' data=nextData')+
 '\n data=nextData\nend\n'+section(source,'local function stopQuest(p)','local function protect(p,s)')+
 section(soccer,'local function failure(run,root,h,now)','\nend\n')+'\nend\n'+
 'local function accept(arg)\n'+source[a:b]+'\nend\n'+
 '''local requests=0
local action={FireServer=function(_,verb,arg)
 assert(verb=='AcceptQuest' and arg.id=='nick')
 requests+=1;accept(arg)
end}
'''+section(client,'function academy.canRetryNick()','local function beamBlocked()')+
 retry_checks+section(soccer,'    if now>(run.nextConePenalty','    break\n')+retry_more)
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False,encoding='utf-8') as f:
 path=Path(f.name);f.write(retry)
try: subprocess.run(['luau',str(path)],cwd=root,check=True)
finally: path.unlink()

# Reproduce fast ball collection while the first instruction is queued
# behind other messages, then test failure, retry and abandonment.
messages=r'''
local queue=require('../src/StarterPlayer/StarterPlayerScripts/NotificationQueue')
local notifications=queue.new()
local data={}
local function notify(text,urgent,key)notifications:Push(text,urgent,key)end
local function receive(nextData)
'''+section(client,' if data and data.nickPhase and',' data=nextData')+r'''
 data=nextData
end
local function stage(phase,attempt,instruction)
 receive({activeQuest="nick",questAttempt=attempt,nickPhase=phase,nickInstruction=instruction})
end
local function has(key)
 if notifications.active and notifications.active.key==key then return notifications.active.text end
 for _,entry in notifications.pending do if entry.key==key then return entry.text end end
end
notify('Welcome',false,'welcome')
notify('Gear paid',false,'gearReceipt')
notify('Save delayed',true,'save')
stage('Find',1,'Recover the balls')
assert(not has('welcome') and has('nickInstruction')=='Recover the balls')
stage('Find',1,'Training ball 1/3')
stage('Find',1,'Training ball 2/3')
assert(#notifications.pending==2 and has('nickInstruction')=='Training ball 2/3')
stage('Dribble',1,'Clear gates')
assert(has('nickInstruction')=='Clear gates' and #notifications.pending==2)
stage('Dribble',1,nil)
assert(has('nickInstruction')=='Clear gates','Ordinary sync erased a current hint')
receive({nickRetry={attempt=1,notice='Time expired'}})
assert(not has('nickInstruction') and has('nickRetry')=='Time expired')
stage('Find',2,'Try again')
assert(not has('nickRetry') and has('nickInstruction')=='Try again')
assert(notifications.active.key=='save' and has('gearReceipt')=='Gear paid','Unrelated notice dropped')
notifications:Remove('save');notifications:Remove('gearReceipt')
assert(notifications.active.text=='Try again')
stage('Dribble',2,nil)
assert(not notifications.active,'Find hint survived an advance without a new message')
stage('Targets',2,'Last two move')
stage('Targets',3,nil)
assert(not notifications.active,'Previous generation survived a fresh attempt')
stage('Find',3,'Collect')
receive({activeQuest='garden'})
assert(not notifications.active,'Abandoned task instructions stayed on screen')
print("PASS scoped Nick toast replacement, failure, retry and unrelated save/receipt retention")
'''
assert 'state(p,message,nil,false,"nickInstruction")' in source
assert 'nickPhase=soccer and soccer.phase' in source
assert 'packet.nickInstruction=message;packet.message=nil' in source
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False,encoding='utf-8') as f:
 path=Path(f.name);f.write(messages)
try: subprocess.run(['luau',str(path)],cwd=root,check=True)
finally: path.unlink()

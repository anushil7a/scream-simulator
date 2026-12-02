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
local definitions={beach={id='beach',name='Beach',goal=6},garden={id='garden',name='Garden',goal=3},delivery={id='delivery',name='Delivery',goal=1},sprint={id='sprint',name='Race',goal=1}}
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
local talkCalls,closeCalls,syncCalls=0,0,0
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
'''
with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False) as f:
 path=Path(f.name);f.write(setup+dispatch_setup+dispatcher+'\n'+dispatch_checks)
try: subprocess.run(['luau',str(path)],cwd=root,check=True)
finally: path.unlink()

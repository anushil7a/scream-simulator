"""Actual developer authorization, command and sanitizer with mocked engine services.
No native execution, network, or real persistence. --baseline reproduces pre-fix failures.
"""
from config_fixture import inline_compact_layout
from pathlib import Path
import argparse, re, subprocess, tempfile
root=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser();parser.add_argument('--baseline',action='store_true');parser.add_argument('--negative-controls',action='store_true');args=parser.parse_args()
def read(name):
 if args.baseline:
  return subprocess.check_output(['git','show','4e37a44:'+name],cwd=root,text=True,encoding='utf-8')
 return (root/name).read_text(encoding='utf-8')
config=read('src/ReplicatedStorage/Shared/Config.luau')
config=inline_compact_layout(config,root)
profiles=read('src/ServerScriptService/Profiles.luau')
access=read('src/ServerScriptService/DeveloperAccess.luau')
server=read('src/ServerScriptService/Bootstrap.server.luau')
dev=server[server.index('local function dev(p,command)'):server.index('World.OnVehicleSweep=')]
visibility=re.search(r'devAccess=(Access\.IsAuthorized\(.*?\)),savingAvailable=',server).group(1)
if not args.baseline:
 dispatch_start=server.index('action.OnServerEvent:Connect(')
 dispatcher=server[dispatch_start:server.index('\nend)\n',dispatch_start)+len('\nend)\n')]
preamble=r"""
local Healing=require('../src/ReplicatedStorage/Shared/Healing')
local Combat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local Progression=require('../src/ReplicatedStorage/Shared/Progression')
local Lease=require('../src/ReplicatedStorage/Shared/ProfileLease')
local Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
local Color3={fromRGB=function(r,g,b)return {r,g,b}end}
local CFrame={new=function(...)return {...}end}
local Enum={CreatorType={User='User',Group='Group'}}
local script={Parent={WaitForChild=function(_,name)return name end}}
local config
local require=function(name)
 if name=='Healing' then return Healing elseif name=='VoiceCombat' then return Combat elseif name=='Progression' then return Progression
 elseif name=='Config' then return config elseif name=='Lease' then return Lease end
 error('Unexpected dependency '..tostring(name))
end
local function loadConfig()
"""
between=r"""
end
config=loadConfig();local Config=config
local studio=false
local RunService={IsStudio=function()return studio end}
local fixtureCode=nil
local services={ServerStorage={GetAttribute=function(_,name)assert(name=="EarlyTesterCode");return fixtureCode end},DataStoreService={GetDataStore=function()error('Live stores forbidden in developer tools test')end},
 ReplicatedStorage={Shared={Config='Config',ProfileLease='Lease'}},RunService=RunService,HttpService={GenerateGUID=function()return 'dev-fixture' end}}
local game={JobId='dev-fixture',GetService=function(_,name)return services[name]end,CreatorType=Enum.CreatorType.User,CreatorId=11499795799}
local warn=function()end
local function loadProfiles()
"""
helpers=r"""
end
local Profiles=loadProfiles()
local Access=(function()
"""
setup=r"""
end)()
local owner={UserId=11499795799,SetAttribute=function()end};local ordinary={UserId=1234,SetAttribute=function()end}
local VoiceCombat=Combat;local function cancelSustained()end
local localFixture=false
local TestBeamRules={Available=function(authorized,fixture)
 return authorized and ((fixture and studio and game.GameId==0 and game.PlaceId==0)
  or Access.IsOnlinePreviewTools(game.CreatorType,game.CreatorId,studio,game.GameId,game.PlaceId))
end}
local flightBounds={localOnly=true};local flightStarts=0;local flightStops=0
local TestFlight={Start=function(p,s,authorized,bounds,now)
 assert(authorized==true and type(s.testBaseline)=='table','Flight before isolated temporary baseline')
 flightStarts+=1;s.flight={};return true end,Stop=function(p,s)flightStops+=1;s.flight=nil end}
local function closeConversation()end
local Soccer={Cancel=function()end}
local sessions={};local busy=false;local notices=0;local healthSync=0;local entitlementWrites=0;local movement=false
local now=0;local os={clock=function()return now end}
local dispatch
local action={OnServerEvent={Connect=function(_,handler)dispatch=handler end}}
local function sendDestination(p,command)now+=.2;dispatch(p,'DevCommand',command)end
local Commerce={Busy=function()return busy end}
local function state()notices+=1 end
local testCharacter
local function parts()return testCharacter,nil,{Health=100,MaxHealth=100}end
local World={SafeSpawn={},Bots={}}
local function syncHealth()healthSync+=1 end
local protections=0
local function protect()assert(testCharacter,'Unexpected teleport');protections+=1 end
local endedTestBeams=0
local function testBeamEnd(_,s)endedTestBeams+=1;s.testBeam=nil end
local function stopQuest()error('Unexpected quest reset')end
local function restoreBot()error('Unexpected bot reset')end
local function xp(p,n)sessions[p].data.xp+=n end
local Entitlements={SetStudioMovement=function(_,enabled)movement=enabled;entitlementWrites+=1 end,HasStudioMovement=function()return movement end}
local function fresh(p,level,xpValue)
 sessions[p]={nextAction=0,voice=Combat.New(),data=Profiles.Sanitize({schemaVersion=4,level=level,xp=xpValue or 17,sound='TinyAah',aura='Gold',coins=123,
 amplifierOwned=true,amplifierEquipped=true,customColor='FA4FFF',useCustomColor=true,settings={volume=.4,reducedShake=true},
 achievements={FirstBeam=true},availableQuests={garden=true},quests={garden={progress=1,claimed=false}}})}
 return sessions[p]
end
local n=0;local function check(ok,msg)assert(ok,msg);n+=1 end
"""
checks=r"""
-- Actual access module, including nil players and boolean-only Studio admission.
check(not Access.IsAuthorized(nil,Enum.CreatorType.User,Access.OwnerUserId,false),'Nil live player authorized')
check(not Access.IsAuthorized(nil,Enum.CreatorType.User,Access.OwnerUserId,true),'Nil Studio player authorized')
check(Access.IsAuthorized(owner,Enum.CreatorType.User,Access.OwnerUserId,false),'Owner denied own user experience')
check(not Access.IsAuthorized(ordinary,Enum.CreatorType.User,Access.OwnerUserId,false),'Ordinary live player authorized')
check(not Access.IsAuthorized(owner,Enum.CreatorType.User,99,false),'Mismatched owner experience authorized')
check(not Access.IsAuthorized(owner,Enum.CreatorType.Group,Access.OwnerUserId,false),'Group experience authorized by user ID')
check(Access.IsAuthorized(ordinary,Enum.CreatorType.Group,99,true),'Studio ordinary player denied')
check(not Access.IsAuthorized(ordinary,Enum.CreatorType.User,Access.OwnerUserId,'true'),'Truthy nonboolean Studio flag authorized')
check(not Access.IsAuthorized(ordinary,Enum.CreatorType.User,Access.OwnerUserId),'Missing Studio flag opened access')
-- Actual state payload expression agrees with actual command enforcement.
for _,context in ipairs({{ordinary,false,Enum.CreatorType.User,11499795799,false},{owner,false,Enum.CreatorType.User,11499795799,true},
 {owner,false,Enum.CreatorType.Group,11499795799,false},{owner,false,Enum.CreatorType.User,99,false},{ordinary,true,Enum.CreatorType.Group,99,true}}) do
 local p=context[1];studio=context[2];game.CreatorType=context[3];game.CreatorId=context[4]
 check(visible(p)==context[5],'Replicated tool visibility disagrees with access')
 local s=fresh(p,1);dev(p,'AddLevels')
 check(s.data.level==(context[5] and 11 or 1),'Command entrypoint access or +10 failed')
 check((s.testBaseline~=nil)==context[5],'Denied command froze legitimate profile')
end
studio=false;game.CreatorType=Enum.CreatorType.User;game.CreatorId=Access.OwnerUserId
local s=fresh(owner,1);busy=true;dev(owner,'AddLevels');busy=false
check(s.data.level==1 and s.testBaseline==nil,'Busy purchase allowed test mutation')
for _,command in ipairs({false,1,{},'', 'AddLevels 100','addlevels','Unknown'}) do
 s=fresh(owner,1);dev(owner,command);check(s.data.level==1 and s.testBaseline==nil,'Malformed command changed profile')
end
s=fresh(owner,1);dev(owner,nil);check(s.data.level==1 and s.testBaseline==nil,'Nil command changed profile')
sessions[owner]=nil;dev(owner,'AddLevels');check(sessions[owner]==nil,'Missing session recreated')
-- Fixed +10 boundaries; no arbitrary level argument, no XP grants/style switching.
for _,level in ipairs({1,79,80,89,90,91,99,100}) do
 s=fresh(owner,level);local before=s.data
 dev(owner,'AddLevels',999)
 local expected=math.min(100,level+10)
 check(s.data.level==expected,'AddLevels did not add exactly ten with cap')
 check(s.data.xp==(expected==100 and 0 or 17),'AddLevels changed existing XP below cap')
 check(s.testBaseline.level==level,'Baseline captured after mutation')
 check(s.data.sound=='TinyAah' and s.data.aura=='Gold' and s.data.customColor=='FA4FFF' and s.data.useCustomColor,'Style changed with test level')
 check(s.data.amplifierOwned and s.data.amplifierEquipped and s.data.coins==123 and entitlementWrites==0,'Entitlement or coins changed')
 check(s.data~=before and s.testBaseline~=before and s.testBaseline~=s.data,'Baseline or test data aliases original')
 check(s.data.quests~=s.testBaseline.quests and s.data.quests.garden~=s.testBaseline.quests.garden and s.data.settings~=s.testBaseline.settings,'Nested baseline aliases test data')
end
s=fresh(owner,1);dev(owner,'AddLevels');local baseline=s.testBaseline
s.data.quests.garden.progress=7;s.data.settings.volume=.9;s.data.achievements.FirstBeam=false
for i=1,12 do dev(owner,'AddLevels') end
check(s.data.level==100 and s.data.xp==0,'Repeated tool exceeded cap')
check(s.testBaseline==baseline and baseline.level==1 and baseline.xp==17,'Repeat test recaptured modified baseline')
check(baseline.quests.garden.progress==1 and baseline.settings.volume==.4 and baseline.achievements.FirstBeam,'Nested legitimate baseline changed')
check(entitlementWrites==0 and healthSync>0,'Level tool modified movement entitlement or skipped health sync')
-- The actual dev dispatcher rejects preview/live contexts before touching profiles.
for _,context in ipairs({{false,true,0,0},{true,false,0,0},{true,true,9,0},{true,true,0,9}})do
 studio=context[1];localFixture=context[2];game.GameId=context[3];game.PlaceId=context[4]
 local test=fresh(owner,1);dev(owner,'Fly');check(test.flight==nil and test.testBaseline==nil,'Nonlocal Fly mutated session')
end
studio=true;localFixture=true;game.GameId=0;game.PlaceId=0
local staminaSession=fresh(owner,1)
staminaSession.grouped=true;dev(owner,'InfiniteStamina')
check(not staminaSession.testBaseline and not staminaSession.infiniteStamina,'Grouped stamina testing changed protected state')
staminaSession.grouped=false;dev(owner,'InfiniteStamina')
check(staminaSession.testBaseline and staminaSession.infiniteStamina and staminaSession.sprintLockedUntil==0,'Stamina test did not protect normal save')
local staminaBase=staminaSession.testBaseline
dev(owner,'InfiniteStamina')
check(not staminaSession.infiniteStamina and staminaSession.testBaseline==staminaBase,'Stamina off lost saved baseline')
local flightSession=fresh(owner,1);flightSession.activeQuest='garden'
dev(owner,'Fly');check(flightStarts==1 and flightSession.flight and flightSession.testBaseline.coins==123,'First Fly did not isolate before activation')
check(flightSession.activeQuest=='garden','Flight erased active quest identity')
local heldBaseline=flightSession.testBaseline;dev(owner,'Fly')
check(flightStops==1 and not flightSession.flight and flightSession.testBaseline==heldBaseline,'Off lost baseline or failed cleanup')

-- Everyone in the exact owner preview is an approved tester while the server flag is true.
-- The owner cannot use the new flight path in that place when the flag is false.
studio=false;localFixture=false;game.GameId=10769005350;game.PlaceId=90337242377543
s=fresh(owner,1);dev(owner,'Fly');check(s.flight and s.testBaseline,'Owner flight missing in exact City Preview')
Access.CityPreviewOwnerTools=false
s=fresh(owner,1);dev(owner,'Fly');check(not s.flight and not s.testBaseline,'Owner bypassed disabled exact preview access')
Access.CityPreviewOwnerTools=true
Access.PrelaunchAllTesters=true
local bad={{10769005350,90337242377544},{10769005351,90337242377543},{10769005350,0}}
for _,v in ipairs(bad) do
 game.GameId,game.PlaceId=v[1],v[2];s=fresh(owner,1);dev(owner,'Fly');check(not s.flight and not s.testBaseline,'Wrong live destination entered isolated flight')
end
game.GameId=10769005350;game.PlaceId=90337242377543
s=fresh(ordinary,1);dev(ordinary,'Fly')
check(s.flight and s.testBaseline.coins==123 and s.testBaseline~=s.data,'Exact preview flight must preserve real profile snapshot')
dev(ordinary,'Fly')
check(not s.flight and s.testBaseline.coins==123,'Online flight stop changed baseline')
s=fresh(ordinary,1);dev(ordinary,'ResetBots')
check(not s.testBaseline,'Online preview unlocked guarded Studio ResetBots')
Access.PrelaunchUniverseIds[10769005350]=nil
s=fresh(owner,1);dev(owner,'Fly')
check(not s.flight and not s.testBaseline,'Owner bypassed removed preview universe allowlist entry')

Access.PrelaunchAllTesters=false
local pairOwner={UserId=218290636,SetAttribute=function()end}
for _,context in ipairs({
 {'Hall',10776634121,129633453937072,Enum.CreatorType.User,218290636,pairOwner,true},
 {'Overworld',10776634121,115277690549844,Enum.CreatorType.User,218290636,pairOwner,true},
 {'QA Hall',10784958849,115056949592469,Enum.CreatorType.User,218290636,pairOwner,true},
 {'QA Overworld',10784958849,92579552592229,Enum.CreatorType.User,218290636,pairOwner,true},
 {'QA visitor',10784958849,92579552592229,Enum.CreatorType.User,218290636,ordinary,false},
 {'Pair mixup',10784958849,129633453937072,Enum.CreatorType.User,218290636,pairOwner,false},
 {'Visitor',10776634121,129633453937072,Enum.CreatorType.User,218290636,ordinary,false},
 {'Historical account',10776634121,115277690549844,Enum.CreatorType.User,218290636,owner,false},
 {'Historical creator',10776634121,129633453937072,Enum.CreatorType.User,11499795799,owner,false},
 {'Group creator',10776634121,129633453937072,Enum.CreatorType.Group,218290636,pairOwner,false},
 {'Foreign creator',10776634121,129633453937072,Enum.CreatorType.User,99,pairOwner,false},
 {'Foreign universe',10776634122,129633453937072,Enum.CreatorType.User,218290636,pairOwner,false},
 {'String universe','10776634121',129633453937072,Enum.CreatorType.User,218290636,pairOwner,false},
 {'Unknown place',10776634121,129633453937073,Enum.CreatorType.User,218290636,pairOwner,false},
 {'Missing place',10776634121,nil,Enum.CreatorType.User,218290636,pairOwner,false},
 {'String place',10776634121,'129633453937072',Enum.CreatorType.User,218290636,pairOwner,false},
 {'Archived City Preview',10769005350,90337242377543,Enum.CreatorType.User,218290636,pairOwner,false},
 {'Dec14 Hall',10787608691,140676738075387,Enum.CreatorType.User,218290636,pairOwner,true},
 {'Dec14 Overworld',10787608691,113152333117169,Enum.CreatorType.User,218290636,pairOwner,true},
 {'Dec14 visitor Hall',10787608691,140676738075387,Enum.CreatorType.User,218290636,ordinary,false},
 {'Dec14 visitor Overworld',10787608691,113152333117169,Enum.CreatorType.User,218290636,ordinary,false},
 {'Dec14 mismatch',10787608691,92579552592229,Enum.CreatorType.User,218290636,pairOwner,false},
 {'Dec14 foreign creator',10787608691,113152333117169,Enum.CreatorType.User,99,pairOwner,false},
}) do
 local label,p,allowed=context[1],context[6],context[7]
 game.GameId,game.PlaceId,game.CreatorType,game.CreatorId=context[2],context[3],context[4],context[5]
 Access.PrelaunchAllTesters=label=='Visitor'
 check(visible(p)==allowed,'Paired state access: '..label)
 if label=='Visitor' then check(onlinePreviewTools(),'Place capability incorrectly depended on player authorization') end
 s=fresh(p,1);dev(p,'AddLevels')
 check(s.data.level==(allowed and 11 or 1) and (s.testBaseline~=nil)==allowed,'Paired +10 command: '..label)
 if allowed then check(s.testBaseline.level==1 and s.testBaseline~=s.data,'Paired +10 failed profile isolation: '..label) end
 s=fresh(p,1);dev(p,'Fly')
 check((s.flight~=nil)==allowed and (s.testBaseline~=nil)==allowed,'Paired Fly command: '..label)
end

game.GameId=10776634121;game.PlaceId=129633453937072;game.CreatorId=218290636
local originalCompact=Config.CompactCity
Config.CompactCity=false;Config.ResonanceLayout={}
World.TestArenaSpawn={Position={X=0,Y=3.8,Z=320}}
local destination
testCharacter={PivotTo=function(_,target)destination=target end}
s=fresh(pairOwner,1);sendDestination(pairOwner,'Beach')
check(destination==nil and protections==0 and not s.testBaseline,'Hall Beach teleported or entered test mode')
s.testBaseline=Profiles.Sanitize(s.data);s.testBeam={}
sendDestination(pairOwner,'Beach')
check(destination==nil and protections==0 and endedTestBeams==0 and s.testBeam,'Hall Beach interrupted an active test beam')
s=fresh(ordinary,1);sendDestination(ordinary,'Arena')
check(destination==nil and not s.testBaseline,'Hall Arena accepted an ordinary player')
s=fresh(pairOwner,1);sendDestination(pairOwner,'Arena')
check(destination==World.TestArenaSpawn and protections==1 and s.testBaseline.level==1,'Hall Arena missed its authored destination')
sendDestination(pairOwner,'Hub')
check(destination==World.SafeSpawn and protections==2,'Hall Hub no longer uses the protected entry')
-- The same routing applies to the standalone Hall via Studio authorization.
studio=true;game.GameId=0;game.PlaceId=0
s=fresh(ordinary,1);destination=nil;sendDestination(ordinary,'Beach')
check(destination==nil and not s.testBaseline,'Standalone Hall exposed Beach')
sendDestination(ordinary,'Arena');check(destination==World.TestArenaSpawn,'Standalone Hall Arena missed its authored destination')
-- Published Overworld and the older legacy path keep their established coordinates.
studio=false;game.GameId=10776634121;game.PlaceId=115277690549844
World.TestArenaSpawn=nil;Config.CompactCity=originalCompact;Config.ResonanceLayout=nil
s=fresh(pairOwner,1);sendDestination(pairOwner,'Arena')
check(destination[1]==Config.CityLayout.Teleports.Arena,'Overworld Arena stopped using its staged layout')
sendDestination(pairOwner,'Beach');check(destination[1]==Config.CityLayout.Teleports.Beach,'Overworld Beach stopped using its staged layout')
game.GameId=10769005350;game.PlaceId=90337242377543;game.CreatorId=11499795799;Config.CompactCity=false
s=fresh(owner,1);sendDestination(owner,'Arena')
check(destination[1]==0 and destination[2]==6 and destination[3]==0,'Legacy Arena coordinates changed')
sendDestination(owner,'Beach')
check(destination[1]==0 and destination[2]==4 and destination[3]==403,'Legacy Beach coordinates changed')

-- Exercise the real dispatcher with an isolated server code. No client names or IDs grant access.
local function unlock(p,code,wait)
 now+=wait or 2.1
 dispatch(p,'UnlockTestTools',code)
end
for _,place in ipairs({{10776634121,129633453937072},{10776634121,115277690549844},
 {10784958849,115056949592469},{10784958849,92579552592229}}) do
 game.GameId,game.PlaceId,game.CreatorId,game.CreatorType=place[1],place[2],218290636,Enum.CreatorType.User
 studio=false
 local guest={UserId=10001,SetAttribute=function()end}
 local trial=fresh(guest,1)
 fixtureCode=nil;unlock(guest,nil)
 check(not visible(guest),'Missing code opened panel')
 fixtureCode='mock-key'
 unlock(guest,{});unlock(guest,'MOCK-KEY');unlock(guest,'wrong')
 sendDestination(guest,'AddLevels')
 check(not visible(guest) and not trial.testBaseline and trial.data.level==1,'Wrong code accepted')
 unlock(guest,fixtureCode,1)
 check(not visible(guest),'Lockout bypassed')
 unlock(guest,fixtureCode,61)
 check(visible(guest) and trial.testBeamAvailable and not trial.testBaseline,'Code did not unlock tools without mutating profile')
 sendDestination(guest,'AddLevels')
 check(trial.data.level==11 and trial.testBaseline.level==1,'Tester progress escaped sandbox')
 sendDestination(guest,'Fly')
 check(trial.flight~=nil,'Tester flight denied')
 check(not visible({UserId=guest.UserId}) and not visible(ordinary),'Grant transferred across players or rejoin')
 game.PlaceId=42
 check(not visible(guest),'Grant escaped place')
 unlock(ordinary,fixtureCode)
 game.PlaceId=place[2]
 check(not visible(ordinary),'Foreign place granted code')
end
print('PASS '..n..' actual developer access/command/sanitizer assertions; mocked engine, no native or real save validation')
"""
def assemble(access_source=access,dev_source=dev):
 tool_guard='' if args.baseline else server[server.index('local function onlinePreviewTools('):server.index('local flightBounds=')]
 return preamble+config+between+profiles+helpers+access_source+setup+tool_guard+'\nAccess.PrelaunchAllTesters=false -- retained owner-only policy matrix; enabled policy covered separately\n'+dev_source+('' if args.baseline else dispatcher)+'\nlocal function visible(p)return '+visibility+' end\n'
def run(code,expected=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',encoding='utf-8',delete=False) as f:
  path=Path(f.name);f.write(code)
 try:
  r=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True,encoding='utf-8');out=r.stdout+r.stderr
  if expected:
   assert r.returncode and expected in out,out
   print('PASS expected failure:',expected)
  else:
   print(out,end='');assert r.returncode==0,out
 finally:path.unlink()
if args.baseline:
 run(assemble()+"local s=fresh(owner,1);dev(owner,'AddLevels');check(s.data.level==11,'Missing +10 command')",'Missing +10 command')
 run(assemble()+"check(not Access.IsAuthorized(ordinary,Enum.CreatorType.User,Access.OwnerUserId,false),'Public live tools exposed')",'Public live tools exposed')
else:
 run(assemble()+checks)
 # Verify all actual persistence call sites still select the frozen baseline, not test state.
 saves=[line for line in server.splitlines() if 'pcall(Profiles.Save,p.UserId,' in line]
 assert len(saves)==4 and sum('s.testBaseline or s.data' in line for line in saves)==3,saves
 late=server[server.index(' if closing or not p.Parent then',server.index('local function joined(p)')):server.index(' local s={data=data',server.index('local function joined(p)'))]
 assert 'pcall(Profiles.Save,p.UserId,data,true,shutdownSaveDeadline)' in late and 'return' in late,'Unexpected raw-data save outside pre-session late-load release'
 assert 'devAccess=Access.IsAuthorized(p,game.CreatorType,game.CreatorId,RunService:IsStudio(),game.GameId,game.PlaceId)' in server,'Visibility omitted server Studio, universe or place context'
 assert 'return TestBeamRules.Available(Access.IsAuthorized(p,game.CreatorType,game.CreatorId,RunService:IsStudio(),game.GameId,game.PlaceId),localFixture)' in server
 assert 'check=toolAuthorized,previewAuthorized=' in server and 'TestFlight.Step(' not in server
 assert 'if s.flight then TestFlight.Stop(p,s,true)' in server
 assert 'TestFlight.Start(p,s,toolAuthorized(p),flightBounds,os.clock())' in server
 print('PASS three persistence call-site baseline selections and server-side visibility wiring (source checks only)')
 if args.negative_controls:
  bad_access=re.sub(r'function Access.IsAuthorized\(.*?\nend', 'function Access.IsAuthorized(player,creatorType,creatorId,isStudio)\n return player~=nil\nend',access,flags=re.S)
  assert bad_access!=access
  run(assemble(bad_access)+checks,'Ordinary live player authorized')
  for old,new,context in (
   ('player.UserId == WORLD_PAIR_OWNER_USER_ID or testers[player] == true','true','QA visitor'),
   ('return player.UserId == WORLD_PAIR_OWNER_USER_ID','return true','Dec14 visitor Hall'),
   ('placeId == 140676738075387','true','Dec14 mismatch'),
   ('and creatorId == WORLD_PAIR_OWNER_USER_ID','and true','Foreign creator'),
   ('WORLD_PAIR_OWNER_TOOLS and isStudio == false and creatorType == Enum.CreatorType.User','WORLD_PAIR_OWNER_TOOLS and isStudio == false','Group creator'),
   ('and (placeId == 129633453937072 or placeId == 115277690549844)','and true','Unknown place'),
   ('local WORLD_PAIR_OWNER_TOOLS = true','local WORLD_PAIR_OWNER_TOOLS = false','Hall'),
  ):
   assert old in access
   run(assemble(access.replace(old,new))+checks,'Paired state access: '+context)
  for old,new,failure in (
   ('and input == code','and true','Wrong code accepted'),
   ('now < (session.nextTestAttempt or 0)','false','Lockout bypassed'),
   ('testers[player]','testers[player.UserId]','Grant transferred'),
  ):
   assert old in access
   run(assemble(access.replace(old,new))+checks,failure)
  uncapped=dev.replace('math.min(Config.MaxLevel,s.data.level+10)','s.data.level+10')
  assert uncapped!=dev,'Cap mutation did not match source'
  run(assemble(dev_source=uncapped)+checks,'AddLevels did not add exactly ten with cap')
  recaptured=dev.replace('if not s.testBaseline then','if true then')
  assert recaptured!=dev
  run(assemble(dev_source=recaptured)+checks,'Repeat test recaptured modified baseline')
  aliased=dev.replace('s.testBaseline=Profiles.Sanitize(s.data)','s.testBaseline=s.data')
  assert aliased!=dev
  run(assemble(dev_source=aliased)+checks,'Baseline or test data aliases original')
  for old,expected in (
   (' if command=="Beach" and Config.ResonanceLayout then return end\n','Hall Beach teleported or entered test mode'),
   ('World.TestArenaSpawn or ','Hall Arena missed its authored destination'),
  ):
   assert old in dev
   run(assemble(dev_source=dev.replace(old,''))+checks,expected)

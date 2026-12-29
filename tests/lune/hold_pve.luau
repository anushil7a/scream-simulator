-- Actual client controls, Action dispatch, aim, protocol and damage functions.
-- Synthetic clock, rooms, players and raycasts. No native device claims.
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local luau=require("@lune/luau")
local V=rb.Vector3.new
local server="src/ServerScriptService/"
local shared="src/ReplicatedStorage/Shared/"
local client="src/StarterPlayer/StarterPlayerScripts/"
local env=table.clone(rb)
local function load(path)
 return luau.load(fs.readFile(path),{environment=env})()
end
local Attack=load(shared.."SustainedAttack.luau")
local Combat=load(shared.."VoiceCombat.luau")
local Controls=load(client.."SustainedControls.luau")
local Gate=load(shared.."VoiceActivation.luau")
local adapter=load(server.."SustainedAttackAdapter.luau").new(Attack,Combat,load(server.."SustainedAim.luau"))
local function nop() end
local t,arena,cover,dead,dispatch,awards
local attrs={}
local p={UserId=33,Character={FindFirstChild=nop},SetAttribute=function(_,k,v)attrs[k]=v end,
 GetAttribute=function(_,k)return attrs[k]end}
local root={Position=V(0,0,0)}
local h={Health=100}
local s={sustained=adapter.New(),voice={},micReady=false,data={level=1,sound="Default"},
 protectedUntil=0,dodgingUntil=0}
local config={Gear={Multiplier=function()return 1 end},HealQuietSeconds=12,
 GetSound=function()return {level=1}end,InArena=function()return arena end}
local rules=load(shared.."TrainingRules.luau")
local aim=V(0,1,15)
local function bot(id,tier)
 return {model={},root={Parent=true,Position=aim},id=id,alive=true,health=80,maxHealth=80,training=tier,credit={},start=aim}
end
local rookie,other=bot(1,rules.Tiers[1]),bot(2)
local body={Position=aim,Parent=true}
s.soundCheck=load(server.."SoundCheck.luau").Bind(body,Combat)
local world={Bots={},ReactToScream=nop,UpdateBot=nop}
local boss={model={},root={Position=aim},health=100,spec={id="solo"}}
local rooms={List=function()return {} end,CanHit=function()return true end,
 Hit=function(_,b,player,amount)assert(player==p);b.health-=amount;return amount end}
local function mockCast()
 if cover then return {Distance=3,Instance={}} end
end
local function bad()error("Wrong mode")end
local session={[p]=s}
local stubs={
 Vector3=rb.Vector3,Enum=rb.Enum,RaycastParams={new=function()return {}end},
 sessions=session,parts=function()if not dead then return p.Character,root,h end end,
 Config=config,World=world,TrainingRules=rules,VoiceCombat=Combat,Rules={InBeam=Combat.InBeam},
 bosses=rooms,bossRules={BodyHit=function()return 15,aim end},sustained=adapter,
 VoiceEligibility={Allowed=function()return s.voiceEligibility==true end},
 Players={GetPlayers=function()return {p}end},workspace={Raycast=mockCast,GetServerTimeNow=function()return t end},
 action={OnServerEvent={Connect=function(_,f)dispatch=f end}},effect={FireClient=nop,FireAllClients=nop},
 require=function(m)assert(m==Attack);return Attack end,ReplicatedStorage={Shared={SustainedAttack=Attack}},
 os={clock=function()return t end},beamColor=nop,beamVictory=nop,publishDamageNumber=nop,
 recordDamage=nop,recordCredit=nop,awardCombatKO=function()awards+=1 end,knockOutBot=function(b)b.alive=false end,
 Soccer={Hit=bad},BeachVolley={Hit=bad},toolAuthorized=bad,
}
local src=fs.readFile(server.."Bootstrap.server.luau"):gsub("\r","")
local function section(a,b)
 local i=assert(src:find(a,1,true),a)
 return src:sub(i,assert(src:find(b,i+1,true))-1)
end
local run=luau.load(section("local function sustainedEnd(","local function testBeamEnd(")
 ..section("local function sameCombatMode(","local function recordCredit(")
 ..section("local function audible(","local function resolveTestBeam(")
 ..section("local function sustainedContext(","local function clearTrainingStrike(")
 ..section("local function stepSustained(","local function cast(")
 ..section("action.OnServerEvent:Connect(","\nend)\n").."\nend)\nreturn stepSustained",{environment=stubs})()
local controls=Controls.new(Gate.new(),function(verb,arg)
 if verb~="SustainedStop" then assert(arg.power==nil and arg.sequence and arg.aim)end
 dispatch(p,verb,arg)
end,function()return aim end)
local function step(now)
 t=now
 controls:Step(.025,t,0,true,false,attrs.SustainedActive,attrs.SustainedSequence,t<(attrs.SustainedReadyAt or 0),true)
 if s.sustained.protocol.active then run(p,s,t) end
end
local function begin(now)
 t=now
 assert(controls:PressHold("E",now,true))
 assert(attrs.HoldPvEActive and attrs.SustainedActive and not s.testBaseline and not s.micReady)
end
t,arena,awards=0,false,0
controls:SelectHold(true)
assert(not controls:PressHold("E",0,false))
begin(0)
local localSource=fs.readFile(client.."Client.client.luau")
local micStart=assert(localSource:find(" local micInterruption=",1,true))
local micEnd=assert(localSource:find(" if reportedReady~=",micStart,true))
luau.load(localSource:sub(micStart,micEnd-1),{environment={
 mic={interruptionEpoch=2},observedMicInterruption=1,sustainedControl=controls,cancelCapture=bad,
}})()
s.micReady=true
dispatch(p,"MicReady",false)
assert(not s.micReady and attrs.HoldPvEActive and controls.attack and not controls.armed)
controls:ReleaseHold("other touch")
assert(attrs.HoldPvEActive)
for i=1,40 do step(i/40) end
assert(attrs.SoundCheckTicks==5 and not s.testBaseline and awards==0)
controls:ReleaseHold("E")
assert(not attrs.SustainedActive and not attrs.HoldPvEActive and attrs.SustainedReadyAt==6)
world.Bots={rookie,other}
begin(6)
for i=1,160 do step(6+i/40) end
local first=80-rookie.health
assert(first>=46 and first<=49 and other.health==80 and awards==0 and s.holdTrainerUntil>10)
step(10.025)
assert(not attrs.SustainedActive and not controls.attack and attrs.SustainedReadyAt==15)
begin(15)
for i=1,160 do step(15+i/40) end
step(19.025)
assert(awards==1 and not rookie.alive and other.health==80)
world.Bots={}
rooms.List=function()return {boss}end
cover=true
begin(24)
for i=1,12 do step(24+i/40) end
assert(boss.health==100)
cover=false
for i=13,20 do step(24+i/40) end
assert(boss.health<100)
local before=boss.health
arena=true
step(24.525)
assert(not attrs.SustainedActive and not attrs.HoldPvEActive and boss.health==before)
step(24.55)
arena=false
t=31
assert(not controls.attack)
-- Attack cancellation, active mode fencing and cooldown share the voice sequence.
begin(31)
controls:SelectHold(false)
assert(not attrs.SustainedActive and not controls.armed)
local seq=controls.sequence
local function request(verb)
 seq+=1
 dispatch(p,verb,{sequence=seq,power=1,aim=aim,level=100})
end
s.micReady=true;s.voiceEligibility=true
request("SustainedBegin")
assert(not attrs.SustainedActive)
t=37
request("HoldBegin")
assert(attrs.HoldPvEActive and s.sustained.protocol.active.power==Attack.HoldPower(0))
t+=.125
dispatch(p,"SustainedPulse",{sequence=seq,sample=1,aim=aim,power=1})
assert(not attrs.SustainedActive)
t+=6
request("SustainedBegin")
assert(attrs.SustainedActive and not attrs.HoldPvEActive)
t+=.125
dispatch(p,"HoldPulse",{sequence=seq,sample=1,aim=aim})
assert(not attrs.SustainedActive)
s.micReady=false;s.voiceEligibility=false
t+=6
request("SustainedBegin")
assert(not attrs.SustainedActive)
for _,key in {"grouped","flight","testBeam","portalTransfer","protectedUntil","dodgingUntil","knockedUntil"} do
 local old=s[key]
 s[key]=100
 request("HoldBegin")
 assert(not attrs.SustainedActive,key)
 s[key]=old
end
h.PlatformStand=true;request("HoldBegin");assert(not attrs.SustainedActive);h.PlatformStand=false
dead=true;request("HoldBegin");assert(not attrs.SustainedActive);dead=false
config.ResonanceLayout={};request("HoldBegin");assert(not attrs.SustainedActive);config.ResonanceLayout=nil
arena=true;request("HoldBegin");assert(not attrs.SustainedActive);arena=false
for _,point in {V(0/0,1,1),V(0,1,0),V(0,1,2100),"bad"} do
 seq+=1
 dispatch(p,"HoldBegin",{sequence=seq,aim=point})
 assert(not attrs.SustainedActive)
end
dispatch(p,"HoldBegin",{sequence=seq,aim=aim})
assert(not attrs.SustainedActive)
request("HoldBegin")
assert(attrs.HoldPvEActive)
t+=.51
run(p,s,t)
assert(not attrs.SustainedActive and attrs.SustainedInterruptedSequence==seq)
print("PASS hold PvE: confirmed practice, level 1 vs Rookie first cast",first,"second cast KO, solo boss, cover, boundary, sequence, cooldown, replay, timeout and mode isolation (synthetic)")

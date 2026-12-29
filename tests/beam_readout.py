"""Actual collection renderer/protocol/adapter with synthetic timing and UI stubs."""
from pathlib import Path
import argparse, subprocess, tempfile
root = Path(__file__).resolve().parents[1]
client = (root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
server = (root/'src/ServerScriptService/Bootstrap.server.luau').read_text()
start = client.index('  local nextStyle', client.index('title.Text="BEAM COLLECTION"'))
render = client[start:client.index(' elseif selected=="Quests"',start)]
assert 'for _,s in ipairs(Config.Sounds)' in render
endfn = server[server.index('local function sustainedEnd('):server.index('local function cancelSustained(')]
bar = client[client.index(' local fraction\n',client.index('voiceTimeTrack.Visible=')):client.index('\n end\n if academy.setBeamFace then',client.index('voiceTimeTrack.Visible='))]
preview = client[client.index('function academy.beamPreviewStats('):client.index('function academy.trainingLaunchStats()')]
preview_call = next(line for line in client.splitlines() if line.strip().startswith('local beamStats='))
publish_profile = next(line for line in server.splitlines() if 'p:SetAttribute("SustainedRangeProfile",string.format' in line)
setup = '''
local Combat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local attackAudioSettings=require('../src/ReplicatedStorage/Shared/AttackAudioConfig')
local Attack=require('../src/ReplicatedStorage/Shared/SustainedAttack')
local Adapter=require('../src/ServerScriptService/SustainedAttackAdapter').new(Attack,Combat,function(origin,aim)return aim-origin end)
local sessions={}
local checks=0
local function check(v,msg)assert(v,msg);checks+=1 end
local function near(a,b)return math.abs(a-b)<1e-6 end
local UDim2={new=function(...)return {...}end,fromOffset=function(...)return {...}end,fromScale=function(x,y)return {X=x,Y=y}end}
local Color3={fromRGB=function(...)return {...}end};local muted={};local gold={}
local Config={VoiceCombat=Combat,Sounds={{id='one',level=1,name='First',description='First sound'},{id='ten',level=10,name='Ten',description='Ten sound'},{id='cap',level=100,name='Cap',description='Cap sound'}}}
local DestructionRules={Types={}}
local action={FireServer=function()error('Rendering sent an action')end}
local messages={}
local function card()return {}end
local function label(_,text)table.insert(messages,text);return {}end
local function info(text)table.insert(messages,text)end
local function button()return {}end
local gui={AbsoluteSize={Y=600}}
local preview
local academy={beamColor=function()return gold end,menuContentWidth=function()return 620 end,
 BeamCollection={Draw=function(_,_,level,current,nextStyle,color)
  preview={level=level,current=current,nextStyle=nextStyle,color=color}
 end}}
local function draw(data,narrow,sustainedRules)
 preview=nil
 messages={}
'''
checks = '''
end
-- The repeated old per-style readout hid that level, not equipped sound, sets power.
for _,level in ipairs({1,10,50,100}) do
 for _,narrow in ipairs({false,true}) do
  for _,style in ipairs(Config.Sounds) do
   draw({level=level,sound=style.id},narrow,Attack)
   check(preview and preview.current.level==(level==50 and 10 or level) and preview.color==gold,'Beam preview followed equipped sound or lost tint')
   check((preview.nextStyle and preview.nextStyle.level)==(level==1 and 10 or level<100 and 100 or nil),'Next beam preview missed unlock or invented one at cap')
   local text=table.concat(messages,'\\n')
   check(string.find(text,'CURRENT BEAM · LEVEL '..level,1,true)~=nil,'Missing current-level beam summary')
   local _,count=string.gsub(text,'FULL%-POWER LIMITS','')
   check(count==1,'Stats repeated as individual sound properties')
   check(text:find('beam shape changes automatically every 10 levels',1,true) and text:find('Equipping a sound changes only the audio',1,true),'Sound/level distinction missing')
   check(text:find('Lower power and cover shorten reach',1,true) and text:find('full power and continuous contact',1,true),'Sustained limits missing')
   check(string.find(text,'Maximum DPS requires full power',1,true)~=nil,'Readout implies weaker voices deal no sustained damage')
   local stats=Combat.Stats(level,1,false)
   check(string.find(text,string.format('%.1f DPS · %.2f studs',stats.maxDps,stats.maxRange),1,true)~=nil,'Summary does not match authoritative caps')
   check(not string.find(text,'cooldown',1,true) and not string.find(text,'max attack',1,true),'Attack description still includes timing')
  end
 end
end
for _,stance in {"Focus","Sweep"} do
 draw({level=1,sound="one",pveStance=stance},true,Attack)
 local text=table.concat(messages," ")
 check(text:find("STANDARD · 30.00 studs",1,true) and text:find(stance=="Focus" and "FOCUS · 37.20 studs in PvE" or "SWEEP · 22.80 studs in PvE",1,true),"Collection confused PvP and stance range")
end
for _,style in ipairs(Config.Sounds) do
 draw({level=100,sound=style.id},false,nil)
 local text=table.concat(messages,' ')
 check(text:find('equipped style sets the burst effect',1,true) and text:find('level sets maximum damage and range',1,true),'Legacy style or limits missing')
 check(text:find('Lower power reduces both',1,true) and text:find('cover stops the burst',1,true),'Burst conditions missing')
 check(not text:find('continuous contact',1,true) and not text:find('every 10 levels',1,true),'Legacy burst inherited sustained instructions')
end
check(string.find(table.concat(messages,'\\n'),'28 damage',1,true)~=nil,'Legacy damage mislabeled DPS')
check(not string.find(table.concat(messages,'\\n'),'cooldown',1,true),'Legacy attack description still includes timing')
-- The fixed half-input Gear example matches a complete server-resolved clear cast.
for index,multiplier in ipairs({1,1.06}) do
 local context={origin=0,character={},level=1,gearMultiplier=multiplier}
 local s=Adapter.New()
 check(Adapter.Begin(s,0,{sequence=1,aim=10,power=.5},context),'Gear example cast did not start')
 local expectedReach=index==1 and 21 or 21.54
 local expectedDamage=index==1 and 43 or 44
 local total=0
 for tick=1,20 do
  local now=tick*.2
  if tick<20 then assert(Adapter.Pulse(s,now,{sequence=1,sample=tick,aim=10,power=.5},context)) end
  local hits=Adapter.Step(s,now,context,function(_,_,actual)
   check(near(actual.range,expectedReach),'Half-input gear example diverged from server reach')
   return {'target'},{}
  end)
  for _,hit in ipairs(hits)do total+=hit.damage end
 end
 check(total==expectedDamage,'Half-input gear example diverged from server damage')
end
-- Actual adapter/protocol: resolved range, amplified power and integer damage.
for _,level in ipairs({1,10,50,100}) do
 for _,power in ipairs({.08,.5,1}) do
  for _,amp in ipairs({false,true}) do
   local context={origin=0,character={},level=level,amplifier=amp}
   local s=Adapter.New();check(Adapter.Begin(s,0,{sequence=1,aim=10,power=power},context),'Start failed')
   local stats=Combat.Stats(level,power,amp);local total=0
   for tick=1,20 do
    local now=tick*.2
    if tick<20 then check(Adapter.Pulse(s,now,{sequence=1,sample=tick,aim=10,power=power},context),'Pulse failed')end
    local hits=Adapter.Step(s,now,context,function(_,_,actual)
     check(near(actual.range,stats.range),'Resolved range differs from shared stats')
     return {'target'},{}
    end)
    for _,hit in hits do total+=hit.damage end
   end
   check(total==math.floor(stats.maxDps*(.45+.55*stats.power)*4+1e-7),'Damage budget differs from displayed full-power cap')
   check(near(s.protocol.nextStart,9),'Full attack does not end in five-second cooldown')
   check(not Adapter.Begin(s,8.999,{sequence=2,aim=10,power=power},context),'Early restart accepted')
   check(Adapter.Begin(s,9,{sequence=3,aim=10,power=power},context),'Exact five-second restart rejected')
  end
 end
end
local p={UserId=1,attrs={},SetAttribute=function(self,key,value)self.attrs[key]=value end}
local effect={FireAllClients=function()end};local workspace={GetServerTimeNow=function()return 100 end}
'''
tail = '''
sustainedEnd(p,{nextStart=9},4)
check(p.attrs.SustainedReadyAt==105 and p.attrs.SustainedActive==false,'Server deadline replication wrong')
local context={origin=0,character={},level=1}
local stalled=Adapter.New()
check(Adapter.Begin(stalled,0,{sequence=1,aim=10,power=.5},context),'Timeout setup did not start')
local _,expired=Adapter.Step(stalled,.51,context,function()error('Expired beam resolved targets')end)
sustainedEnd(p,expired,.51)
check(expired.reason=='timeout' and p.attrs.SustainedInterruptedSequence==1,'Actual timeout did not replicate its sequence')
check(p.attrs.SustainedActive==false and near(p.attrs.SustainedReadyAt,104.99),'Timeout changed the authoritative cooldown')
local released=Adapter.New()
check(Adapter.Begin(released,0,{sequence=2,aim=10,power=.5},context),'Release setup did not start')
sustainedEnd(p,Adapter.Stop(released,.3,2),.3)
check(p.attrs.SustainedInterruptedSequence==nil,'Normal quiet release showed an interruption')
local academy={}
local data={level=1,gearMultiplier=1.06}
function p:GetAttribute(key)return self.attrs[key] end
'''+preview+'''
local function previewRange(power,voiceActive)
'''+preview_call+'''
 return beamStats.range
end
local context={origin=0,character={},level=1,gearMultiplier=1.06}
local casting=Adapter.New()
check(Adapter.Begin(casting,0,{sequence=15,aim=10,power=.5},context),'Mid-cast level regression did not start')
p.attrs.SustainedSequence=15
local function publish(intent,arg)
'''+publish_profile+'''
end
context.level=10;data.level=10
context.gearMultiplier=1.12;data.gearMultiplier=1.12
publish(casting.intent,{sequence=15})
check(Adapter.Pulse(casting,.125,{sequence=15,sample=1,aim=10,power=.5},context),'Mid-cast level regression did not pulse')
local actualRange
Adapter.Step(casting,.2,context,function(_,_,stats)actualRange=stats.range;return {},{} end)
check(actualRange and actualRange<22 and Combat.Stats(data.level,.5,false,false,data.gearMultiplier).range>22,'Target must lie between the old and new ranges')
check(near(previewRange(.5,true),actualRange),'Active HUD promised range outside the server cast after a level change')
check(near(previewRange(.5,false),Combat.Stats(10,.5,false,false,1.12).range),'Idle HUD held on to the completed cast')
data.testBeamActive=true;data.testBeamLevel=11;data.testBeamEffectivePower=.5
local testRange=Combat.Stats(11,.5,false).range
check(near(previewRange(0,false),testRange),'Test beam readout used idle microphone range')
data.testBeamEffectivePower=.8
check(near(previewRange(0,false),Combat.Stats(11,.8,false).range),'Test beam readout ignored power update')
data.testBeamActive=false
check(near(previewRange(0,false),Combat.Stats(data.level,0,false,false,data.gearMultiplier).range),'Ended test leaked into normal preview')
p.attrs.SustainedSequence=16
check(near(previewRange(.5,true),21),'A different sequence reused stale cast data')
p.attrs.SustainedRangeProfile='16|10|1.12'
check(near(previewRange(.5,true),previewRange(.5,false)),'Next cast did not pick up the updated stats')
sustainedEnd(p,Adapter.Stop(casting,.3,15),.3)
check(p.attrs.SustainedRangeProfile==nil,'Ended cast left its range profile replicated')
check(near(previewRange(.5,true),21),'Missing profile advertised reach during partial acknowledgement')
for _,profile in ipairs({'16|nan|1','16|10|inf','16|10|2','16|101|1','16|10.5|1','16|10|0'}) do
 p.attrs.SustainedRangeProfile=profile
 check(near(previewRange(.5,true),21),'Malformed cast profile advertised reach')
end
local function fill(voiceCooldown)
 local voiceActive=false;local sustainedRules=Attack;local voiceTimeFill={};local serverNow=100
'''+bar+'''
 return voiceTimeFill.Size.X
end
check(near(fill(5),0) and near(fill(2.5),.5) and near(fill(0),1),'UI cooldown bar denominator incorrect')
print('PASS '..checks..' actual renderer/adapter/deadline checks; synthetic UI/timing, no native or network evidence')
'''
def run(code,expected=None):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',encoding='utf-8',delete=False) as f:
  path=Path(f.name);f.write(code)
 try:
  r=subprocess.run(['luau',str(path)],capture_output=True,text=True,encoding='utf-8');out=r.stdout+r.stderr
  if expected:
   assert r.returncode and expected in out,out
   print('PASS negative control:',expected)
  else:
   print(out,end='');assert r.returncode==0,out
 finally:path.unlink()
if __name__=='__main__':
 parser=argparse.ArgumentParser();parser.add_argument('--negative-controls',action='store_true');args=parser.parse_args()
 code=setup+render+checks+endfn+tail
 run(code)
 if args.negative_controls:
  for old, new, failure in (
   ('level,currentStyle,nextStyle,academy.beamColor()', 'level,equippedStyle,nextStyle,academy.beamColor()', 'Beam preview followed equipped sound'),
   ('level,currentStyle,nextStyle,academy.beamColor()', 'level,currentStyle,nil,academy.beamColor()', 'Next beam preview missed unlock'),
   ('Your beam shape changes automatically every 10 levels.', 'Equip a sound to change the beam shape.', 'Sound/level distinction missing'),
   ('Your equipped style sets the burst effect.', 'Equipping a sound changes only the audio.', 'Legacy style or limits missing'),
  ):
   assert render.count(old) == 1
   run(setup + render.replace(old, new) + checks + endfn + tail, failure)
  run(code.replace('FULL-POWER LIMITS: %.1f DPS','5s cooldown FULL-POWER LIMITS: %.1f DPS'),'Attack description still includes timing')
  run(code.replace('local checks=0','Attack.Cooldown=10\nlocal checks=0',1),'Full attack does not end in five-second cooldown')
  run(code.replace('local checks=0','local originalBegin=Attack.Begin;Attack.Begin=function(s,now,...)s.nextStart=0;return originalBegin(s,now,...)end\nlocal checks=0',1),'Early restart accepted')
  run(code.replace('maximum.maxRange','maximum.maxRange+1'),'Summary does not match authoritative caps')
  run(code.replace('voiceCooldown/sustainedRules.Cooldown','voiceCooldown/10'),'UI cooldown bar denominator incorrect')
  run(code.replace('ended.reason=="timeout" and ended.sequence or nil','nil'),'Actual timeout did not replicate its sequence')
  run(code.replace('ended.reason=="timeout" and ended.sequence or nil','ended.sequence'),'Normal quiet release showed an interruption')
  run(code.replace('academy.beamPreviewStats(power,voiceActive)','Combat.Stats(data.level,power,false,false,data.gearMultiplier)'),'Active HUD promised range outside the server cast after a level change')
  run(code.replace('combat.Stats(data.testBeamLevel,data.testBeamEffectivePower,false)','combat.Stats(data.level,power,false)'),'Test beam readout used idle microphone range')
  run(code.replace('tonumber(sequence)==p:GetAttribute("SustainedSequence")','true'),'A different sequence reused stale cast data')
  run(code.replace('p:SetAttribute("SustainedRangeProfile",nil)',''),'Ended cast left its range profile replicated')

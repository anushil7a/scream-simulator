"""Actual label-selection function with mocked residents/camera; no streaming evidence."""
from pathlib import Path
import subprocess
import sys
import tempfile
root=Path(__file__).resolve().parents[1]
s=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
world=(root/'src/ServerScriptService/World.luau').read_text()
world_plate=world.split('local function nameplate(',1)[1].split('\nend',1)[0]
trainer_setup=world.split('Collection:AddTag(model,"CityResident")',1)[1].split('return bot',1)[0]
assert 'gui.StudsOffsetWorldSpace=Vector3.new(0,2.5,0)' in world_plate and 'gui.AlwaysOnTop=false' in world_plate
assert trainer_setup.lstrip().startswith('if training then')
assert world.count('StudsOffsetWorldSpace=Vector3.new(0,3.7,0)')==1
assert 'nameLabel.Parent.StudsOffsetWorldSpace=Vector3.new(0,3.7,0)' in trainer_setup
a=s.index('local function refreshResidentLabels(');b=s.index('local function requestTalk()',a)
t=s.index('local function liveTalkHumanoid(')
presentation=s[t:s.index('\nownClient(',t)]
request=s[b:s.index('local talkButton=',b)]
teardown=s[s.index('\nownClient(',t):s.index('local localFlightTools=',t)]
reactor=(root/'src/StarterPlayer/StarterPlayerScripts/VoiceReactor.luau').read_text()
landscape=reactor[reactor.index('function Reactor.CompactLandscape('):reactor.index('function Reactor.Layout(')]
setup='local Reactor={}\n'+landscape+'''
local academy={VoiceReactor=Reactor}
local Enum={HighlightDepthMode={Occluded=1,AlwaysOnTop=2},TextTruncate={None=0,AtEnd=1}}
local gold,gui={},{}
local outlineCount=0
local Instance={new=function(class)
 assert(class=='Highlight');outlineCount+=1
 return {Destroy=function(self)self.destroyed=true end}
end}
local cleanup
local function ownClient(fn)cleanup=fn end
local windowFocused=true
local GuiService={MenuIsOpen=false}
local UIS={GetFocusedTextBox=function()return nil end}
local modal={Visible=false}
local p={Character={}}
local talkTarget
local sent={}
local action={FireServer=function(_,verb,id)table.insert(sent,{verb,id}) end}
local reachable=true
local reachChecks=0
local InteractionRules={CanReachNpc=function(_,resident)
 reachChecks+=1
 return reachable and resident.blocked~=true
end}
local trainingVector={}
local function typeof(value)
 return getmetatable(value)==trainingVector and "Vector3" or type(value)
end
academy.TrainingRules={Radius=32}
local pos=setmetatable({},{__sub=function()return {Magnitude=5}end})
local root={Position=pos,Parent={}}
local projections=0
local camera={WorldToViewportPoint=function(_,point)
 projections+=1
 return {},point.offscreen~=true
end}
local writes=0
local function billboard(props)
 local enabled=true
 return setmetatable(props,{
  __index=function(_,key)if key=="Enabled" then return enabled end end,
  __newindex=function(self,key,value)
   if key=="Enabled" then writes+=1;enabled=value else rawset(self,key,value) end
  end,
 })
end
local nameplate=billboard({});local words={Visible=true}
local speech=billboard({FindFirstChildOfClass=function()return words end})
local head={Position=pos,FindFirstChild=function(_,name)return name=='Nameplate' and nameplate or speech end}
local bot={root={Position=pos},head=head,h={Health=100,MaxHealth=100},active=true}
function bot:FindFirstChild(name)return name=='Head' and self.head or self.root end
function bot:FindFirstChildOfClass()return self.h end
function bot:GetAttribute()return self.active end
'''
checks='''
local checks=0;local function check(v,msg)assert(v,msg);checks+=1 end
check(refreshResidentLabels(root,camera,{bot})==bot and nameplate.Enabled and speech.Enabled,'Valid resident labels missing')
local before=writes
for _=1,30 do refreshResidentLabels(root,camera,{bot}) end
check(writes==before and nameplate.Enabled and speech.Enabled,'Steady selection rewrote resident billboards')
academy.talkNameplate=nameplate;nameplate.Enabled=false;before=writes
refreshResidentLabels(root,camera,{bot})
check(writes==before and not nameplate.Enabled,'Selection re-enabled compact Talk identity')
bot.h.Health=80;refreshResidentLabels(root,camera,{bot})
check(nameplate.Enabled,'Compact Talk suppression hid newly hurt resident HP')
bot.h.Health=100;academy.talkNameplate=nil
local saved=bot.root;bot.root=nil
check(refreshResidentLabels(root,camera,{bot})==nil,'Incomplete resident remained target')
check(not nameplate.Enabled and not speech.Enabled,'Missing root retained stale labels')
bot.root=saved
check(refreshResidentLabels(root,camera,{bot})==bot and nameplate.Enabled,'Restored resident failed to recover')
bot.active=false;refreshResidentLabels(root,camera,{bot})
check(not nameplate.Enabled and not speech.Enabled,'Inactive resident retained labels')
bot.active=true;refreshResidentLabels(root,camera,{bot});refreshResidentLabels(root,nil,{bot})
check(not nameplate.Enabled and not speech.Enabled,'Missing camera retained labels')
local plazaRoot={Parent={},Position=setmetatable({},{__sub=function(_,point)return {Magnitude=point.distance}end})}
local function resident(distance,hp,speaking,offscreen,blocked,homeDistance)
 local plate=billboard({})
 local bubble=billboard({FindFirstChildOfClass=function()return {Visible=speaking==true} end})
 local candidate={
  root={Position=setmetatable({},{__sub=function()return {Magnitude=distance}end})},
  head={Position={offscreen=offscreen},FindFirstChild=function(_,name)return name=='Nameplate' and plate or bubble end},
  h={Health=hp,MaxHealth=100},active=true,blocked=blocked,plate=plate,bubble=bubble,
  FindFirstChild=bot.FindFirstChild,FindFirstChildOfClass=bot.FindFirstChildOfClass,
 }
 function candidate:GetAttribute(key)
  if key=='TrainingHome' then return homeDistance and setmetatable({distance=homeDistance},trainingVector) end
  return self.active
 end
 return candidate
end
local crowd={}
for i=1,200 do crowd[i]=resident(40+i,100,i%2==0) end
local trainer=resident(28,55,false,false,false,32)
local outsideHome=resident(27,55,false,false,false,32.001)
local speaker=resident(23.9,100,true)
local offscreen=resident(8,100,false,true)
local blocked=resident(9,100,false,false,true)
local close=resident(10,100)
local tie=resident(10,100)
for _,candidate in {outsideHome,trainer,speaker,offscreen,blocked,close,tie} do table.insert(crowd,candidate) end
projections,reachChecks=0,0
check(refreshResidentLabels(plazaRoot,camera,crowd)==close,'Talk target changed for offscreen, blocked or tied resident')
check(reachChecks==2,'Reach checks ran for an offscreen, tied or distant resident')
check(close.plate.Enabled and trainer.plate.Enabled and speaker.bubble.Enabled
 and not tie.plate.Enabled and not offscreen.plate.Enabled and not outsideHome.plate.Enabled,
 'Projection gating changed range, training, speech or tie behavior')
for _,candidate in ipairs(crowd) do
 if candidate==close or candidate==trainer or candidate==speaker then continue end
 check(not candidate.plate.Enabled and not candidate.bubble.Enabled,'Ineligible resident retained stale labels')
end
check(projections==5,string.format('Ineligible residents still projected (%d calls, expected 5)',projections))
print('PASS mixed 207-resident refresh: '..projections..' viewport projections and '..reachChecks..' reach checks')
print('PASS '..checks..' actual resident label checks with mocked objects')
'''
talk_checks=r'''
local identity={Text='Rookie · Lv 1'}
bot.Parent={}
bot.GetAttribute=function(self,name)
 if name=='TrainingTier' then return self.tier end
 if name=='DisplayName' then return self.displayName end
 if name=='NpcId' then return self.npcId end
 return self.active
end
function nameplate:FindFirstChild(name) if name=='Identity' then return identity end end
function nameplate:IsDescendantOf(target) return target==bot end
local talk={Visible=true,Size={X={Offset=120}},TextSize=14}
bot.tier='rookie';nameplate.Enabled=true
academy.presentTalk(talk,bot,false,true)
check(talk.Text=='TALK [T]\nRookie · Lv 1' and talk.TextSize==12 and not nameplate.Enabled,'Compact trainer identity missing or doubled')
bot.h.Health=40
academy.presentTalk(talk,bot,false,true)
check(nameplate.Enabled and talk.Text=='TALK [T]\nRookie · Lv 1','Damage did not restore world HP presentation')
bot.h.Health=100
academy.presentTalk(talk,bot,false,true)
academy.presentTalk(talk,bot,false,false)
check(nameplate.Enabled and talk.Text=='TALK [T]' and talk.TextSize==14,'Wide layout did not restore the nameplate')
academy.presentTalk(talk,bot,true,true)
check(talk.Text=='TALK\nRookie · Lv 1' and not nameplate.Enabled,'Touch caption retained a keyboard hint')
talk.Size.X.Offset=44
academy.presentTalk(talk,bot,true,true)
check(talk.Text=='TALK' and nameplate.Enabled,'Narrow target lost identity or control')
talk.Size.X.Offset=120;academy.presentTalk(talk,bot,false,true);talk.Visible=false
academy.presentTalk(talk,bot,false,true)
check(nameplate.Enabled and talk.Text=='TALK [T]','A hidden Talk action retained the combined identity')
talk.Visible=true;academy.presentTalk(talk,bot,false,true)
academy.presentTalk(talk,nil,false,true)
check(not nameplate.Enabled and talk.Text=='TALK [T]','Cleared target re-enabled an out-of-range plate')
academy.presentTalk(talk,bot,false,true);bot.active=false
academy.presentTalk(talk,bot,false,true)
check(not nameplate.Enabled and talk.Text=='TALK [T]','Inactive cached fighter regained its plate')
bot.active=true;bot.h.Health=100;academy.presentTalk(talk,bot,false,true);bot.h.Health=0
academy.presentTalk(talk,bot,false,true)
check(not nameplate.Enabled and talk.Text=='TALK [T]','Dead cached fighter regained its plate')
bot.h.Health=100
bot.tier=nil;nameplate.Enabled=true;identity.Text='Alex';bot.npcId='resident-alex'
local phone={X=784,Y=360}
academy.presentTalk(talk,bot,true,false,false,phone)
check(not nameplate.Enabled and talk.Text=='TALK\nAlex','Compact ordinary resident identity missing or doubled')
local outline=academy.talkOutline
check(outline and outline.Enabled and outline.Adornee==bot and outline.DepthMode==Enum.HighlightDepthMode.Occluded
 and outline.FillTransparency==1,'Compact ordinary resident lost its world association')
identity.Text='Alexandra Rivera Montgomery'
academy.presentTalk(talk,bot,true,false,true,phone)
check(talk.Text=='TALK [LT/L2]\nAlexandra Rivera Montgomery' and talk.TextTruncate==Enum.TextTruncate.AtEnd
 and talk.TextSize==12,'Long compact identity lost its truncation or controller hint')
check(outlineCount==1,'Repeated presentation recreated the world cue')
local secondPlate=billboard({FindFirstChild=function()return {Text='Taylor'}end})
local secondHead={FindFirstChild=function()return secondPlate end}
local second={Parent={},active=true,npcId='resident-taylor',head=secondHead,h={Health=100,MaxHealth=100}}
second.GetAttribute=bot.GetAttribute
second.FindFirstChild=bot.FindFirstChild
second.FindFirstChildOfClass=bot.FindFirstChildOfClass
function secondPlate:IsDescendantOf(target)return target==second end
academy.presentTalk(talk,second,true,false,false,phone)
check(talk.Text=='TALK\nTaylor' and outline.Adornee==second and not secondPlate.Enabled and not nameplate.Enabled
 and outlineCount==1,'Crowd selection left the world cue on the previous resident')
talkTarget=second;requestTalk()
check(#sent==1 and sent[1][1]=='Talk' and sent[1][2]=='resident-taylor','Talk sent a caption or previous target instead of current NPC ID')
reachable=false;requestTalk();reachable=true
check(#sent==1,'Unreachable resident sent a Talk request')
second.h.Health=65
academy.presentTalk(talk,second,true,false,false,phone)
check(secondPlate.Enabled and outline.Adornee==second,'Combined resident identity hid injured HP')
second.h.Health=100;academy.presentTalk(talk,second,true,false,false,phone)
second.Parent=nil
academy.presentTalk(talk,second,true,false,false,phone)
check(not outline.Enabled and outline.Adornee==nil and talk.Text=='TALK','Streamed-out resident retained its world cue')
nameplate.Enabled=true
academy.presentTalk(talk,bot,false,false,false,{X=1280,Y=720})
check(nameplate.Enabled and talk.Text=='TALK [T]' and not outline.Enabled
 and talk.TextTruncate==Enum.TextTruncate.None,'Desktop changed ordinary resident label behavior')
talk.Size.X.Offset=44
academy.presentTalk(talk,bot,true,false,true,phone)
check(talk.Text=='TALK' and nameplate.Enabled and not outline.Enabled,'Narrow ordinary Talk lost its world identity')
talk.Size.X.Offset=120
bot.displayName='Alex';identity.Text=''
academy.presentTalk(talk,bot,true,false,false,phone)
check(talk.Text=='TALK\nAlex' and outline.Adornee==bot,'Late streamed identity did not use authored resident name')
talk.Visible=false
academy.presentTalk(talk,bot,true,false,false,phone)
check(not outline.Enabled and outline.Adornee==nil,'Hidden Talk button left a resident outlined')
cleanup()
check(outline.destroyed and academy.talkOutline==nil,'Talk outline survived client teardown')
print('PASS '..checks..' resident selection and Talk presentation checks with mocked objects')
'''

selection=s[a:b]

def run(presenter,selector=selection):
 with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False,encoding='utf-8') as f:
  path=Path(f.name);f.write(setup+selector+request+presenter+teardown+checks+talk_checks)
 try: return subprocess.run(['luau',str(path)],cwd=root,text=True,capture_output=True)
 finally: path.unlink()

result=run(presentation)
assert not result.returncode,result.stderr
print(result.stdout,end='')
if '--negative-controls' in sys.argv:
 for before,after,error in (
  ('if nameplate and nameplate.Enabled then table.insert(enabled,nameplate) end',
   'if nameplate then nameplate.Enabled=false end','Steady selection rewrote resident billboards'),
  ('nearestPlate=(nameplate~=academy.talkNameplate or h.Health<h.MaxHealth) and nameplate or nil',
   'nearestPlate=nameplate','Selection re-enabled compact Talk identity'),
  ('if not canTalk and not canShowDamage and not canShowSpeech then continue end',
   '','Ineligible residents still projected (207 calls, expected 5)'),
 ):
  assert selection.count(before)==1,before
  result=run(presentation,selection.replace(before,after))
  assert result.returncode and error in result.stderr,result.stderr
  print('PASS negative control:',error)
 for before,after,error in (
  ('caption..="\\n"..name','caption=caption','Compact trainer identity missing or doubled'),
  ('if humanoid.Health>=humanoid.MaxHealth then','if true then','Damage did not restore world HP presentation'),
  ('button.Visible and width>=84','button.Visible','Narrow target lost identity or control'),
  ('and humanoid and previous:IsDescendantOf(target)','and true','Cleared target re-enabled an out-of-range plate'),
  ('and humanoid.Health>0','and true','Dead cached fighter regained its plate'),
  ('if shortLandscape or phone and not trainer then','if shortLandscape then','Compact ordinary resident identity missing or doubled'),
  ('if not trainer then outlined=target end','if false then outlined=target end','Compact ordinary resident lost its world association'),
  ('if outline.Adornee~=outlined then outline.Adornee=outlined end','if not outline.Adornee then outline.Adornee=outlined end',
   'Crowd selection left the world cue on the previous resident'),
  ('textSize==12 and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None','Enum.TextTruncate.None',
   'Long compact identity lost its truncation or controller hint'),
 ):
  assert presentation.count(before)==1,before
  result=run(presentation.replace(before,after))
  assert result.returncode and error in result.stderr,result.stderr
  print('PASS negative control:',error)

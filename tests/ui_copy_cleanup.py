"""Actual collection/copy fragments, mocked UI rectangles; not native text-fit evidence."""
from pathlib import Path
import subprocess,tempfile,sys
R=Path(__file__).resolve().parents[1]
source=(R/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
def build(c):
 a=c.index('  local nextStyle',c.index('title.Text="BEAM COLLECTION"'));collection=c[a:c.index(' elseif selected=="Quests"',a)]
 a=c.index('  local touch=',c.index('title.Text="SETTINGS & CONTROLS"'))
 inputs=c[a:c.index('  if academy.fold then',a)]
 help=inputs+c[c.index('  local attackHelp',a):c.index('  if not mic.eligible and not mic.checkPending then',a)]
 return r'''
local Combat=require('../src/ReplicatedStorage/Shared/VoiceCombat')
local attackAudioSettings=require('../src/ReplicatedStorage/Shared/AttackAudioConfig')
local checks=0;local function check(v,m)assert(v,m);checks+=1 end
local UDim2={new=function(a,b,c,d)return {a,b,c,d}end,fromOffset=function(x,y)return {0,x,0,y}end}
local Config={VoiceCombat=Combat,Sounds={{id='one',level=1,name='First',description='First sound'},{id='cap',level=100,name='Cap',description='Last sound'}}}
local cards,messages={},{};local sent={};local muted,gold={},{foo=true};local action={FireServer=function(_,verb,id)table.insert(sent,{verb,id})end}
local function card(height)local c={height=height,children={}};table.insert(cards,c);return c end
local function label(c,text,size,pos)table.insert(c.children,{text=text,size=size,pos=pos});table.insert(messages,text);return {}end
local function button(c,id,text,size,pos,callback)table.insert(c.children,{text=text,size=size,pos=pos,button=true,callback=callback});return {}end
local nextTab
local function toggleTab(tab)nextTab=tab end
local function info(text)table.insert(messages,text);return {} end
local gui={AbsoluteSize={Y=600}}
local preview
local academy={beamColor=function()return gold end,menuContentWidth=function()return 620 end,
 BeamCollection={Draw=function(_,_,level,current,nextStyle,color)
  preview={level=level,current=current,nextStyle=nextStyle,color=color}
 end}}
local function draw(data,narrow,sustainedRules)
 preview=nil
 cards={};messages={}
'''+collection+r'''
end
for _,width in ipairs({288,328,358,592,672})do
 local narrow=width<500
 for _,level in ipairs({1,100})do for _,automatic in ipairs({false,true})do
 table.clear(sent);draw({level=level,sound='one'},narrow,automatic and {} or nil)
 check(#sent==0,'Render emitted equip command')
 local text=table.concat(messages,'\n')
 check(not string.find(text,'SOUND STYLE',1,true),'Repeated style label')
 check(not string.find(text,'Train at the',1,true),'Repeated training direction')
 check(string.find(text,'Higher-level beams reach farther',1,true) and not text:lower():find('stud',1,true),'Stats removed')
 local top=table.remove(cards,1)
 check((preview~=nil)==automatic,'Burst style incorrectly advertised automatic progression')
 check(top.height==70 and #top.children==3,'Next unlock must share the first card with Gear')
 check(top.children[1].text==(automatic and 'PvE STANCE' or (level==100 and 'BEAM STYLES' or 'NEXT STYLE')),'Milestone heading was wrong')
 check(top.children[2].text==(automatic and 'Standard' or (level==100 and 'All unlocked' or 'Cap · Lv 100')),'Next unlock or cap was wrong')
 if automatic then
  check(string.find(cards[1].children[1].text,'NO STYLE SOUND',1,true)==nil,'Playable starter sound was mislabeled')
  check(string.find(cards[2].children[1].text,'NO STYLE SOUND',1,true)==nil,'Configured sound was mislabeled')
 end
 check(top.children[3].text=='VIEW GEAR' and top.children[3].size[2]==(narrow and 92 or 112) and top.children[3].size[4]==44,'Gear shortcut was removed')
 nextTab=nil;top.children[3].callback()
 check(nextTab=='Style','Gear shortcut did not open Gear')
 check(top.children[2].pos[2]+width+top.children[2].size[2]<width+top.children[3].pos[2],'Milestone overlapped the Gear shortcut')
 check(string.find(text,automatic and 'Pick any unlocked sound.' or 'Styles only change visuals.',1,true),'Wrong collection explanation')
 for _,c in ipairs(cards)do
  check(c.children[#c.children].size[4]>=44,'Small equip button')
  check(#c.children==(automatic and 2 or 3),'Unexpected description row')
  check(c.height==(automatic and (narrow and 108 or 64) or (narrow and 150 or 76)),'Empty card space retained')
  for _,child in ipairs(c.children)do
   local x=child.pos[1]*width+child.pos[2];local y=child.pos[3]*c.height+child.pos[4]
   local w=child.size[1]*width+child.size[2];local h=child.size[3]*c.height+child.size[4]
   check(x>=0 and x+w<=width and y>=0 and y+h<=c.height,'Card child outside bounds')
  end
  if narrow then local previous=c.children[#c.children-1];check(c.children[#c.children].pos[4]>=previous.pos[4]+previous.size[4]+8,'Button overlaps description')end
  local button=c.children[#c.children];button.callback()
 end
 check(#sent==(level==100 and 2 or 1),'Locked/unlocked callback gate changed')
 check(cards[1].children[#cards[1].children].text=='EQUIPPED','Equipped label lost')
 check(cards[2].children[#cards[2].children].text==(level==100 and 'EQUIP' or 'LEVEL 100'),'Unlock label lost')
 check((string.find(text,'First sound',1,true)~=nil)==not automatic,'Mode description mismatch')
 end end
end
draw({level=100,sound='cap'},true,{})
check(cards[1].height==70 and #cards[1].children==3,'Configured equipped sound retained no-style-sound milestone')
check(string.find(cards[2].children[1].text,'NO STYLE SOUND',1,true)==nil,'Unequipped starter sound was mislabeled')
local Enum={PreferredInput={Gamepad='gamepad',Touch='touch',KeyboardAndMouse='keyboard'}}
local function settings(preferredInput,touchSupported,sustainedControl,hall,travel,linked)
 messages={};local sustainedRules={MaxDuration=4,Cooldown=5};local mic={status='Microphone ready'}
 local UIS={TouchEnabled=touchSupported,PreferredInput=preferredInput}
 Config.ResonanceLayout=hall
 Config.ResonanceTravel=travel
 Config.ResonanceTravelLinked=linked
 Config.DodgeCooldown=4;Config.SprintDuration=6;Config.SprintRecovery=3;Config.SprintRegenDelay=1
'''+help+r'''
if hall and sustainedControl then
 local hint=table.remove(messages,1)
 check(string.find(hint,'VOICE MASTERY',1,true) and string.find(hint,'free at level 50',1,true)
  and string.find(hint,'permanent pass',1,true),'Missing free Hold unlock or pass explanation')
end
return messages
end
for _,input in ipairs({'gamepad','touch','keyboard'})do
 for _,automatic in ipairs({false,true})do for _,hall in ipairs({false,true})do
 local rows=settings(input,true,automatic and {} or nil,hall)
 local function has(row,phrase)return string.find(rows[row],phrase,1,true)~=nil end
 if input=='gamepad' then
  check(has(1,'RB/R1'),'Controller beam key missing')
  check(has(3,'Left stick') and has(3,'Right stick') and has(3,'LB/L1') and has(3,'L3'),'Controller movement keys missing')
  check(has(4,'Y/Triangle') and has(4,'B/Circle: back'),'Controller menu keys missing')
  check(hall and has(4,'cyan signs') and has(4,'training portal prompt') or not hall and has(4,'LT/L2'),'Controller world help wrong')
  check(not has(3,'W/A/S/D') and not has(4,'F:'),'Controller help leaked keyboard keys')
 elseif input=='touch' then
  check(has(1,automatic and 'Tap BEAMS' or 'Hold BEAM') and has(4,hall and 'Touch and hold' or 'Tap TALK'),'Touch help wrong')
 else
  check(has(1,'E / BEAM') and has(3,'Shift / SPRINT') and has(4,hall and 'F:' or 'T: talk'),'Keyboard help wrong on hybrid device')
 end
 check(has(#rows-1,'HEADSET SETUP') and has(#rows-1,'Choose Mic'),'Voice setup guidance missing')
 check(rows[#rows]=='MICROPHONE\nMicrophone ready','Microphone status repeats instructions')
 check((string.find(rows[1],'Beams start OFF.',1,true)~=nil)==automatic,'Wrong default OFF mode copy')
 check(has(2,'Stopping attacks does not mute voice.') and has(2,'mic icon to mute yourself')
  and has(2,'Roblox menu') and has(2,'speaker icon to mute someone'),'Voice safety weakened')
 check(has(2,'Under People, choose Block') and has(2,'flag for Report Abuse'),'Block or report route missing')
 check(string.find(rows[2],'Roblox may record voice for moderation.',1,true),'Moderation notice removed')
 if automatic then
  check(string.find(rows[1],'normal speech can fire attacks',1,true) and string.find(rows[1],'Go quiet before each beam.',1,true),'Automatic safety instructions removed')
  check(string.find(rows[1],'voice chat is unchanged',1,true),'OFF voice distinction removed')
 else check(string.find(rows[1],'Hold',1,true) and string.find(rows[1],'release',1,true),'Legacy controls mislabeled')end
end end end
for _,input in ipairs({'gamepad','touch','keyboard'}) do
 local standalone=settings(input,true,{},true)[4]
 check(string.find(standalone,'training portal',1,true) and string.find(standalone,'Return to arena',1,true)
  and string.find(standalone,'Training Landing',1,true),
  'Standalone Hall Settings did not explain both portal directions')
 for _,linked in {false,true} do
  local paired=settings(input,true,{},true,true,linked)[4]
  check(string.find(paired,'overworld portal',1,true) and not string.find(paired,'training portal',1,true),
   'Paired Hall Settings did not name the overworld portal for '..input)
  check(not string.find(paired,'Return to arena',1,true),'Paired Hall Settings advertised the standalone return')
 end
end
print('PASS '..checks..' actual copy/renderer rectangle assertions; no native text fit claim')
'''
def run(c):
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir=R/'tests',delete=False,encoding='utf8')as f:f.write(build(c));p=Path(f.name)
 try:return subprocess.run(['luau',str(p)],text=True,capture_output=True,timeout=15)
 finally:p.unlink()
out=run(source);print(out.stdout,end='');assert out.returncode==0,out.stderr
if '--negative-controls' in sys.argv:
 cases=[('narrow and 108 or 64','narrow and 194 or 118','Empty card space retained'),('narrow and 60 or 10','narrow and 40 or 10','Button overlaps description'),('Beams start OFF. BEAMS ON:','BEAMS ON:','Wrong default OFF mode copy'),('Stopping attacks does not mute voice.','Stopping attacks mutes voice.','Voice safety weakened'),('label(c,s.description,','label(c,"SOUND STYLE",','Repeated style label')]
 cases.extend([
  ('mic icon to mute yourself','mic icon','Voice safety weakened'),
  ('speaker icon to mute someone','speaker icon','Voice safety weakened'),
  ('Under People, choose Block','Under People','Block or report route missing'),
  ('flag for Report Abuse','flag','Block or report route missing'),
 ])
 for old,new,message in cases:
  assert old in source
  out=run(source.replace(old,new));assert out.returncode and message in out.stderr,(message,out.stderr)
 out=run(source.replace('if not sustainedRules then\n   label(c,s.description,','if true then\n   label(c,s.description,'));assert out.returncode and 'Unexpected description row' in out.stderr,out.stderr
 for old,new,message in [
   ('local milestone=card(noStyleSoundEquipped and 86 or 70)','local milestone=card(140)','Next unlock must share the first card with Gear'),
   ('function() toggleTab("Style") end)','function() toggleTab("Map") end)','Gear shortcut did not open Gear'),
   ('not attackAudioSettings.FallbackForLevel(style.level)','not attackAudioSettings.AssetForLevel(style.level)','Next unlock must share the first card with Gear'),
   ('gamepad and "RB/R1" or touch and "Tap BEAMS"', 'touch and "Tap BEAMS"', 'Controller beam key missing'),
   ('local touch=UIS.PreferredInput==Enum.PreferredInput.Touch', 'local touch=UIS.TouchEnabled', 'Keyboard help wrong on hybrid device'),
   ('sustainedRules and not attackAudioSettings.FallbackForLevel(s.level)','sustainedRules and not attackAudioSettings.AssetForLevel(s.level)','Playable starter sound was mislabeled'),
 ]:
  assert old in source
  out=run(source.replace(old,new));assert out.returncode and message in out.stderr,(message,out.stderr)
 for old,new,message in [
  ('Config.ResonanceLayout and not Config.ResonanceTravel and', 'Config.ResonanceLayout and false and',
   'Standalone Hall Settings did not explain both portal directions'),
  ('Config.ResonanceLayout and not Config.ResonanceTravel and', 'Config.ResonanceLayout and',
   'Paired Hall Settings advertised the standalone return'),
  ('Config.ResonanceTravel and "overworld portal" or "training portal"', '"training portal"',
   'Paired Hall Settings did not name the overworld portal'),
 ]:
  out=run(source.replace(old,new));assert out.returncode and message in out.stderr,(message,out.stderr)
 print('PASS copy/layout negative controls')

"""Exercise the actual reticle and cover helper with GUI doubles, without Studio."""
import argparse
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / 'src/StarterPlayer/StarterPlayerScripts/AimFeedback.luau').read_text(encoding='utf-8')
CLIENT = (ROOT / 'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text(encoding='utf-8')
HITS = (ROOT / 'src/StarterPlayer/StarterPlayerScripts/HitFeedback.luau').read_text(encoding='utf-8')
SETUP = r'''
local nodes,writes,destroyed={},0,0
local Instance={new=function(class)
 assert(class=='Frame')
 local props={}
 function props:Destroy() assert(not self.dead);self.dead=true;destroyed+=1 end
 local node=setmetatable({},{__index=props,__newindex=function(_,k,v)writes+=1;props[k]=v end})
 table.insert(nodes,node)
 return node
end}
local UDim2={fromOffset=function(x,y)return {x=x,y=y}end}
local Color3={fromRGB=function(r,g,b)return {r,g,b}end}
local function load()
'''
CHECKS = r'''
end
local Feedback=load()
local center={};local size=UDim2.fromOffset(24,24)
local cross={Text="+",Position=center,Size=size,Visible=false,ZIndex=3,Parent={}}
local ui=Feedback.new(cross)
local function inspect(expected)
 local n,left,right,top,bottom=0,24,0,24,0
 local segments={}
 for _,node in ipairs(nodes) do
  assert(node.Parent==cross and node.Active==false and node.Interactable==false and node.Selectable==false,
   'Reticle captured input')
  if not node.Visible then continue end
  local x,y=node.Position.x,node.Position.y
  local w,h=node.Size.x,node.Size.y
  assert(w>0 and h>0 and x>=0 and y>=0 and x+w<=24 and y+h<=24,'Reticle escaped its box')
  assert(x+w<=10 or x>=14 or y+h<=10 or y>=14,'Center pixel is covered')
  if node.Name=='Mark' then
   n+=1
   left,right=math.min(left,x),math.max(right,x+w)
   top,bottom=math.min(top,y),math.max(bottom,y+h)
   table.insert(segments,table.concat({x,y,w,h},','))
   assert(node.ZIndex==5 and node.BackgroundTransparency<=.4,'Foreground is unreadable')
  else
   assert(node.Name=='Keyline' and node.ZIndex==4 and node.BackgroundTransparency<=.45,
    'Missing contrast against pale surfaces')
  end
 end
 assert(n==expected,'Wrong mark count')
 assert(left+right==24 and top+bottom==24,'Reticle drifted')
 assert(cross.Text=='' and cross.Position==center and cross.Size==size,'Changed the aiming anchor')
 return table.concat(segments,';')
end
local idle=inspect(8)
assert(not cross.Visible,'Hidden reticle became visible')
cross.Visible=true
ui:Step(true,false)
local armed=inspect(8)
assert(idle~=armed,'Armed state relies only on color')
local settled=writes
for _=1,300 do ui:Step(true,false) end
assert(writes==settled and #nodes==16,'Stationary aim wrote GUI properties')
ui:Step(true,true)
local cooling=inspect(4)
ui:Step(false,true)
assert(inspect(4)==cooling,'Cooldown lost priority')
ui:Step(false,false)
assert(inspect(8)==idle and cross.Visible,'Idle corners did not return')
print('PASS fixed center, input passthrough, idle corners, armed notches, cooldown gap and stationary writes')
ui:Step(true,false,'SustainedCover')
local blocked=inspect(4)
ui:Step(true,false,'SustainedEvaded')
assert(blocked~=inspect(7) and blocked~=armed,'Interruption geometry lost')
ui:Step(false,false)

assert(not ui:Cover(0,1) and not ui:Cover(1.5,1) and not ui:Cover(2,0/0),'Invalid event counted')
assert(not ui:Cover(4,1),'First interruption taught too early')
assert(not ui:Cover(4,2) and not ui:Cover(3,3),'Duplicate or stale interruption counted')
assert(not ui:Cover(5,32),'Forgotten interruption was counted')
assert(ui:Cover(6,42),'Second recent interruption did not teach')
assert(not ui:Cover(7,51) and not ui:Cover(8,61),'Hint repeated after teaching')
ui:Hit()
assert(not ui:Cover(9,71) and not ui:Cover(10,81),'Hit did not suppress teaching')
ui:Reset()
assert(not ui:Cover(1,100),'First event after respawn reused evidence')
ui:Hit()
assert(not ui:Cover(2,110) and not ui:Cover(3,120),'Hit before teaching did not suppress it')
ui:Reset()
assert(not ui:Cover(5,130),'Early hint before reset')
ui:Step(true,false)
ui:Reset()
assert(inspect(8)==idle and not ui:Cover(6,140) and ui:Cover(7,150),'Respawn retained previous life')
ui:Destroy();ui:Destroy()
settled=writes
ui:Step(true,false);ui:Reset()
assert(destroyed==16 and cross.Text=='+' and writes==settled and not ui:Cover(8,160),'Cleanup left feedback alive')
print('PASS isolated casts, stale-event rejection, expiry, hit suppression, respawn and teardown')
'''

def client_slice(start, end):
    first = CLIENT.index(start)
    return CLIENT[first:CLIENT.index(end, first)]


EVENT = client_slice(' if kind=="SustainedCover" or kind=="SustainedEvaded"', ' if kind=="SustainedBeamEnd"')
VISIBLE = client_slice(' local attackCue=alive and windowFocused', ' local topDamageLane=')
STEP = client_slice(' if academy.aimFeedback and reticle.Visible then', ' local power=academy.VoiceReactor.Power')
INTEGRATION = r'''
local reticle=cross
local academy={aimFeedback=Feedback.new(cross)}
local hitFeedback=(function()
''' + HITS + r'''
end)().new()
local seq,now,active=1,1,true
local windowFocused,alive=true,true
local os={clock=function()return now end}
local p={GetAttribute=function(_,key)
 if key=='SustainedActive' then return active end
 if key=='SustainedSequence' then return seq end
end}
local attackAudio={}
local function playGameplayCue()end
local beamScreenFeedback={Hit=function()end}
local function screenFeedbackAllowed()return false end
local function send(kind,id,aura)
''' + EVENT + r'''
end
local function hint()
''' + VISIBLE + r'''
 return attackCue and academy.attackCueText
end
active=false;send('SustainedCover',1);active=true
send('SustainedCover',2)
assert(not hint(),'Stale or inactive cover was displayed')
send('SustainedNoHit',1)
seq=2;now=9;send('SustainedEvaded',2)
seq=3;now=18;send('SustainedCover',3)
assert(hint()=='BEAM HIT COVER','Air or evasion counted as cover')
send('SustainedHit',3,0)
seq=4;now=27;send('SustainedCover',4)
assert(hint()=='COVER · SIDESTEP','Second cover lacked a sidestep hint')
windowFocused=false;assert(not hint(),'Hint survived focus loss');windowFocused=true
now=28.4;assert(hint()=='COVER · SIDESTEP','Hint ended too quickly')
now=28.5;assert(not hint(),'Hint did not expire')
academy.aimFeedback:Reset()
seq=5;now=36;send('SustainedCover',5)
seq=6;now=45;send('SustainedCover',6)
assert(hint()=='COVER · SIDESTEP')
send('SustainedHit',6,12)
assert(not hint(),'A hit did not interrupt the hint')
for id=7,10 do
 seq=id;now+=9;send('SustainedCover',id)
 assert(hint()=='BEAM HIT COVER','Hit failed to suppress later teaching')
end
local data={micReady=true}
local sustainedControl={armed=false,gate={needsQuiet=false}}
local voiceActive,voiceCooldown,beamFloorReady,inputMuted=false,0,true,false
local function beamBlocked()return false end
local function step()
''' + STEP + r'''
 return academy.aimFeedback.shape
end
local resting=step()
sustainedControl.armed=true
local firing=step()
assert(firing~=resting,'Arming did not change the reticle')
inputMuted=true;assert(step()==resting,'Muted reticle promised a cast');inputMuted=false
beamFloorReady=false;assert(step()==resting,'Safe floor promised a cast');beamFloorReady=true
sustainedControl.gate.needsQuiet=true;assert(step()==resting,'Quiet gate promised a cast')
voiceCooldown=2;local cooldown=step()
assert(cooldown~=resting and cooldown~=firing,'Cooldown ignored')
voiceActive=true;assert(step()==firing,'Cast looked like cooldown')
academy.aimFeedback:Destroy()
print('PASS client event, expiry, interruption and voice readiness branches with local doubles')
'''


def run(source, expected=None, integration=''):
    with TemporaryDirectory() as temp:
        fixture = Path(temp) / 'aim-feedback.luau'
        fixture.write_text(SETUP + source + '\n' + CHECKS + integration, encoding='utf-8')
        result = subprocess.run(['luau', str(fixture)], capture_output=True, text=True, timeout=15)
    if expected:
        assert result.returncode != 0 and expected in result.stderr, result.stdout + result.stderr
        print('PASS control:', expected)
    else:
        assert result.returncode == 0, result.stderr
        print(result.stdout, end='')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--negative-controls', action='store_true')
    args = parser.parse_args()
    for forbidden in ('TweenService', 'task.', ':Connect(', 'workspace', 'CurrentCamera', 'FireServer', 'GetPlayers'):
        assert forbidden not in SOURCE, forbidden
    run(SOURCE, integration=INTEGRATION)
    if args.negative_controls:
        for old, new, error in [
            ('f.Interactable=false', 'f.Interactable=true', 'Reticle captured input'),
            ('{2,11,7,2}', '{2,11,11,2}', 'Center pixel is covered'),
            ('canFire and ready', 'canFire and social', 'Armed state relies only on color'),
            ('onCooldown and cooling', 'false', 'Wrong mark count'),
            (' or self.shape==shape', '', 'Stationary aim wrote GUI properties'),
            ('sequence<=self.last', 'sequence==0 or sequence<self.last', 'Duplicate or stale interruption counted'),
            ('now-previous<=30', 'true', 'Forgotten interruption was counted'),
            ('self.done=true\n  return true', 'return true', 'Hint repeated after teaching'),
            ('self.done=true\n self.first=nil', 'self.first=nil', 'Hit before teaching did not suppress it'),
            ('self.first=nil\n self:Step', 'self:Step', 'Respawn retained previous life'),
        ]:
            assert SOURCE.count(old) == 1, old
            run(SOURCE.replace(old, new), error)

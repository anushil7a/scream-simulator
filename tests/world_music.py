"""Exercise actual world-score LocalScript and menu control with local service doubles."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
client = root / 'src/StarterPlayer/StarterPlayerScripts'
script = (client / 'WorldMusic.client.luau').read_text(encoding='utf8')
menu = (client / 'Client.client.luau').read_text(encoding='utf8')
control = menu[menu.index('  if p:GetAttribute("WorldMusicReady")==true then'):menu.index('  setting("AttackAudio"')]
cache = menu[menu.index('local function menuKey()'):menu.index('render=function()')]
start = menu.index('connectClient(p:GetAttributeChangedSignal("WorldMusicReady")')
refresh = menu[start:menu.index('\nend)', start)+5]
fixture = r'''
local count=0
local function check(test,label) assert(test,label); count+=1 end
do
 local selected,modal="Settings",{Visible=true}
 local gui,content={AbsoluteSize={X=800,Y=500}},{Size={X={Offset=-40}}}
 local UIS={PreferredInput={Name="Gamepad"}}
 local data,academy,mic,p={},{},{},{}
 local ready,update
 function p:GetAttribute(key) assert(key=="WorldMusicReady");return ready end
 function p:GetAttributeChangedSignal(key) return key end
 local function connectClient(signal,fn) assert(signal=="WorldMusicReady");update=fn end
 local game={GetService=function(_,name)
  assert(name=="HttpService")
  return {JSONEncode=function(_,fields)return tostring(fields.music) end}
 end}
 -- INCLUDE CACHE
 local key,rebuilds,calls=menuKey(),0,0
 local function render()
  calls+=1
  local nextKey=menuKey()
  if nextKey~=key then key=nextKey;rebuilds+=1 end
 end
 -- INCLUDE REFRESH
 ready=true;update();check(rebuilds==1,"Music did not appear when loading finished")
 update();check(rebuilds==1,"Unchanged music availability rebuilt settings")
 ready=nil;update();check(rebuilds==2,"Music control survived an unavailable track")
 modal.Visible=false;ready=true;update()
 modal.Visible=true;selected="Shop";ready=nil;update()
 check(calls==3,"Music event refreshed closed or unrelated menu")
end
local function scenario(hall,id,failures,stopAt)
 local f={tries=0,waits=0,attrs={}}
 local function signal()
  local s={}
  function s:Connect(fn)
   self.fn=fn
   return {Disconnect=function() s.fn=nil end}
  end
  return s
 end
 local script={Destroying=signal()}
 local function stop() script.Destroying.fn() end
 local function point(at) if stopAt==at then stop() end end
 local p={}
 function p:GetAttribute(k) return f.attrs[k] end
 function p:SetAttribute(k,v)
  f.attrs[k]=v
  if k=="WorldMusicReady" and v then point("ready") end
 end
 local service={FindFirstChild=function()return stopAt=="duplicate" end}
 local run={Heartbeat=signal()}
 local content={PreloadAsync=function(_,objects)
  f.tries+=1
  objects[1].IsLoaded=f.tries>failures
  point("loading")
 end}
 local storage={WaitForChild=function()
  point("Shared")
  return {WaitForChild=function(_,name) point(name);return name end}
 end}
 local services={Players={LocalPlayer=p},SoundService=service,RunService=run,ContentProvider=content,ReplicatedStorage=storage}
 local game={GetService=function(_,name)return assert(services[name]) end}
 local function require(name)
  point("require"..name)
  if name=="Config" then return {ResonanceLayout=hall and {} or nil} end
  assert(name=="WorldMusicConfig")
  local ids={Overworld=123,Hall=234}
  if id~=nil then ids[hall and "Hall" or "Overworld"]=id end
  return ids
 end
 local task={wait=function() f.waits+=1;point("retry") end}
 local Instance={new=function(class)
  assert(class=="Sound" and f.track==nil)
  f.track={plays=0,stops=0,disposed=0}
  function f.track:Play()
   assert(self.Volume==0 and self.Parent==service and self.IsLoaded)
   self.plays+=1
   point("playing")
  end
  function f.track:Stop() self.stops+=1 end
  function f.track:Destroy() self.disposed+=1 end
  return f.track
 end}
 local function setting(name,_,_,read,change)
  assert(name=="WorldMusic")
  f.read,f.change=read,change
 end
 local function boot()
 -- INCLUDE SCRIPT
 end
 boot()
 -- INCLUDE CONTROL
 f.stop=stop
 f.clock=run.Heartbeat
 return f
end
for _,hall in {false,true} do
 for _,id in {0,-1,"12",true,12.5,0/0,math.huge,2^53} do
  local f=scenario(hall,id,0)
  check(not f.track and not f.read and not f.clock.fn,"Unconfigured score allocated")
 end
 for _,phase in {"Shared","Config","requireConfig","WorldMusicConfig","requireWorldMusicConfig","duplicate"} do
  local f=scenario(hall,nil,0,phase)
  check(not f.track and not f.clock.fn,"Teardown guard failed "..phase)
 end
 for _,phase in {"loading","retry","failed"} do
  local f=scenario(hall,nil,3,phase)
  check(not f.clock.fn and not f.read and f.track.plays==0 and f.track.disposed==1,"Failed track played or leaked")
  check(f.tries==(phase=="failed" and 3 or 1),"Retry limit changed")
 end
 for _,phase in {"ready","playing"} do
  local interrupted=scenario(hall,nil,0,phase)
  check(not interrupted.clock.fn and not interrupted.attrs.WorldMusicReady and interrupted.track.disposed==1,
   "Late music listener after "..phase.." teardown")
  check(interrupted.track.plays==(phase=="playing" and 1 or 0),"Attempted playback after teardown")
 end
 local f=scenario(hall,nil,2)
 local t=f.track
 check(t.SoundId==(hall and "rbxassetid://234" or "rbxassetid://123"),"World mismatch")
 check(t.Looped and not t.PlayOnRemove and f.tries==3 and f.waits==2 and f.attrs.WorldMusicReady,"Load or loop failure")
 check(f.read()=="LOW","Wrong music default")
 local tick=f.clock.fn
 tick(.1);check(t.Volume==0,"Unknown mic calibration leaked")
 f.attrs.BossAudioSuppressed=false
 tick(.1);local first=t.Volume
 tick(.1);check(first>0 and first<t.Volume and t.Volume<=.055,"No gentle onset")
 f.change();check(f.read()=="NORMAL","Music level not independent")
 for i=1,30 do tick(.1) end
 check(t.Volume>.11 and t.Volume<=.12,"Volume ceiling")
 f.attrs.BossAudioVoiceActive=true
 tick(.1);check(t.Volume>.11,"Missing mic ducked exploration music")
 for _,key in {"SustainedActive","MusicVoiceActive"} do
  f.attrs[key]=true
  tick(.01);check(t.Volume<=.036001,"Duck late on "..key)
  f.attrs[key]=false
  tick(.02);check(t.Volume>.036 and t.Volume<.06,"Release abrupt")
 end
 f.attrs.BossAudioSuppressed=true
 tick(.01);check(t.Volume==0,"Calibration bleed")
 f.attrs.BossAudioSuppressed=false
 f.change();tick(.2);check(f.read()=="OFF" and t.Volume==0 and f.attrs.WorldMusicReady,"Muted music or busker leaked")
 f.change();tick(.1);check(f.read()=="LOW" and t.Volume>0 and t.plays==1,"Level reset playback")
 f.stop();f.stop();tick(.05)
 check(not f.attrs.WorldMusicReady and not f.clock.fn and t.stops==1 and t.disposed==1,"Teardown failed")
end
print("PASS "..count.." world music checks, simulated service and menu inputs")
'''
source = fixture.replace('-- INCLUDE SCRIPT', script).replace('-- INCLUDE CONTROL', control)
source = source.replace('-- INCLUDE CACHE', cache).replace('-- INCLUDE REFRESH', refresh)
with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / 'music.luau'
    path.write_text(source, encoding='utf8')
    subprocess.run(['luau', str(path)], check=True)

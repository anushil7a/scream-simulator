"""Run the real reward overlay and cue mixer with mock GUI and audio handles."""
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
MODULE = ROOT / "src/StarterPlayer/StarterPlayerScripts/BossRewardFeedback.luau"
setup = r'''
local Mix=require("../src/StarterPlayer/StarterPlayerScripts/CueAudioMix")
local config=table.clone(require("../src/ReplicatedStorage/Shared/GameplayAudioConfig"))
local receiptGain=config.Cues.Receipt.Gain
config.Asset=function(k)return config.Fallbacks[k].Asset end
local plays=0
local audio=Mix.new(config,function(k)
 plays+=1
 return {sound={SoundId=config.Asset(k),Volume=0}}
end,function(h,v)h.sound.Volume=v end,function(h)h.stopped=true end)
local nodes={}
local Instance={new=function(class)
 local node={class=class,Destroy=function(self)self.Parent=nil end}
 table.insert(nodes,node)
 return node
end}
local function xy(x,y)return {X=x,Y=y} end
local Vector2={new=xy}
local UDim={new=xy}
local UDim2={fromScale=xy,fromOffset=xy,new=function(_,x,_,y)return xy(x,y)end}
local Color3={fromRGB=function(...)return {...}end}
local Enum={Font={GothamBold="bold"},TextXAlignment={Left="L",Right="R"}}
local Feedback=(function()
'''
checks = r'''
end)()
local wallet={AbsoluteSize=xy(128,24),TextBounds=xy(52,14)}
local xp={AbsoluteSize=xy(204,19),TextBounds=xy(98,12)}
local f=Feedback.new(wallet,xp,audio)
local count=#nodes
local function packet(c,x,deadline)
 return {messageKey="bossReceipt",message="Boss paid",bossReward={id="metro",coins=c,xp=x},
  testSession=false,bossRewardDeadlines={metro=deadline or 300}}
end
for _,obj in nodes do
 if obj.class~="UICorner" then assert(not obj.Active and not obj.Selectable and not obj.Interactable) end
end
for _,key in {"bossReward","messageKey","message","bossRewardDeadlines"} do
 local p=packet(3,2);p[key]=nil;assert(not f:Observe(p,1),"missing "..key)
end
for _,key in {"questReceipt","gearReceipt","cooldown","knockout","trainingReceipt"} do
 local p=packet(3,2);p.messageKey=key;assert(not f:Observe(p,1),"unpaid notice")
end
local test=packet(5,2);test.testSession=true;assert(not f:Observe(test,1),"temporary developer mode")
for _,bad in {-1,1.2,0/0,math.huge,"1",false} do
 assert(not f:Observe(packet(bad,1),1) and not f:Observe(packet(1,bad),1),"malformed amount")
end
assert(not f:Observe(packet(0,0),1),"zero credit")
f:Step(1.4,true,false)
assert(plays==0 and not f.coins.root.Visible and not f.xp.root.Visible)
assert(f:Observe(packet(35,100),2))
f:Step(2,true,false)
local left,right=f.coins.root.Position.X,f.xp.root.Position.X
assert(f.coins.delta.Text=="+35" and f.xp.delta.Text=="+100" and plays==0)
for i=1,20 do
 f:Step(2+i/60,true,false)
 assert(f.coins.root.Position.X+6<=76 and f.coins.root.Position.X>=48,"wallet overlap")
 assert(f.xp.root.Position.X-6>=98 and f.xp.root.Position.X<=156,"XP overlap")
end
assert(f.coins.root.Position.X>left and f.xp.root.Position.X<right,"no collection motion")
assert(plays==1 and #audio.entries==1,"wrong cue count")
local e=audio.entries[1]
assert(e.handle.sound.PlaybackSpeed>1.5 and e.handle.sound.Volume<config.TotalVolume
 and e.expires-e.started<.16 and config.Cues.Receipt.Gain==receiptGain,"quiet isolated tick")
local initial=e.handle.sound.Volume
assert(math.abs(initial-config.TotalVolume*(receiptGain or 1)*.62)<1e-7,"boss tick ignored receipt volume")
audio:Step(e.started+.016,.016)
assert(math.abs(e.handle.sound.Volume-initial)<1e-7,"boss tick surged on second frame")
audio:Step(2.55,.15)
assert(e.handle.stopped)
f:Step(3,true,false)
assert(not f.coins.root.Visible and not f.xp.root.Visible)
assert(not f:Observe(packet(35,100),4),"duplicate deadline")
audio:SetEnabled(false)
assert(f:Observe(packet(0,100,600),5))
f:Step(5,true,true)
local x=f.xp.root.Position.X
assert(not f.coins.root.Visible and f.xp.root.Visible)
audio:SetEnabled(true)
f:Step(5.34,true,true)
assert(x==f.xp.root.Position.X and f.xp.glint.BackgroundTransparency==1,"motion during reduced effects")
assert(plays==1,"muted reward replayed")
wallet.TextBounds.X=128
assert(f:Observe(packet(55,0,900),6))
f:Step(6,true,false)
assert(not f.xp.root.Visible and f.coins.root.Visible and not f.coins.delta.Visible
 and f.coins.root.Position.X==134,"narrow layout")
f:Step(6.1,false,false)
f:Step(6.34,true,false)
assert(not f.coins.root.Visible and plays==1,"hidden replay")
audio:SetContext(false,true)
assert(f:Observe(packet(35,100,1200),7))
audio:SetContext(false,false)
f:Step(7.34,true,false)
assert(plays==1,"calibration replay")
assert(audio:Play("LevelUp",8))
assert(f:Observe(packet(1,20,1500),8,true))
f:Step(8.34,true,false)
assert(plays==2,"clashed with level up")
-- Sample the receipt after the short level cue and its own delayed arrival.
local receiptTime=8+math.max(.48,config.Cues.LevelUp.Lifetime+.03)+.02
audio:Step(receiptTime,.1)
f:Step(receiptTime,true,false)
assert(plays==3,"lost tick on level up")
audio:Step(9.2,.1)
assert(audio:Play("BeamUnlock",10))
-- The level state often precedes the boss reward as a separate packet.
assert(f:Observe(packet(35,100,1800),10.01,false))
f:Step(10.4,true,false)
assert(plays==4,"clashed with milestone")
audio:Step(11.53,.1)
audio:SetContext(true,false)
f:Step(11.53,true,false)
assert(plays==5 and #audio.entries==1,"lost tick after milestone")
assert(audio.entries[1].handle.sound.Volume<=config.TotalVolume*config.VoiceDuck,"lost voice duck")
audio:SetEnabled(false)
assert(#audio.entries==0,"mute failed to stop active tick")
audio:SetEnabled(true)
assert(f:Observe(packet(1,20,2100),14,false))
f:Step(14.1,true,false)
audio:SetEnabled(false)
f:Step(14.2,true,false)
audio:SetEnabled(true)
f:Step(14.4,true,false)
assert(plays==5,"late unmute revived tick")
assert(#nodes==count,"GUI allocation on receipts")
f:Destroy();f:Destroy()
assert(not f.coins.root.Parent and not f.xp.root.Parent and not f:Observe(packet(2,3,2400),15))
print("PASS boss rewards: real cue mix, eligibility, motion, limits, layout, suppression and cleanup (mock handles)")
'''

def run(source, expected=None):
    with tempfile.NamedTemporaryFile("w", dir=ROOT / "tests", suffix=".luau", delete=False) as file:
        path = Path(file.name)
        file.write(setup + source + checks)
    try:
        result = subprocess.run(["luau", str(path)], cwd=ROOT, capture_output=True, text=True)
    finally:
        path.unlink()
    if expected:
        assert result.returncode and expected in result.stderr, result.stdout + result.stderr
        print("PASS negative control:", expected)
    else:
        assert result.returncode == 0, result.stdout + result.stderr
        print(result.stdout.strip())

source = MODULE.read_text(encoding="utf-8")
run(source)
if "--negative-controls" in sys.argv:
    for original, change, error in [
        ("or r.coins+r.xp==0", "or false", "zero credit"),
        ("or packet.testSession", "or false", "temporary developer mode"),
        ("self.seen[r.id]=deadline", "", "duplicate deadline"),
        ("if reduced then", "if false then", "motion during reduced effects"),
        ("entry.cue=table.clone(entry.cue)", "", "quiet isolated tick"),
        ("entry.cue.Gain=(entry.cue.Gain or 1)*.62", "entry.cue.Gain=.62", "boss tick surged on second frame"),
        ("if not visible or", "if false or", "hidden replay"),
        ("mix.enabled and not mix.suppressed", "mix.enabled", "calibration replay"),
        ("or entry.cue==cues.BeamUnlock", "", "clashed with milestone"),
        ("not self.audio.enabled or", "false or", "late unmute revived tick"),
    ]:
        assert source.count(original) == 1
        run(source.replace(original, change), error)

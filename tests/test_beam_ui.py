"""Actual guarded Client UI and audition branch, mocked services/layout only."""
from pathlib import Path
import subprocess, sys, tempfile
root=Path(__file__).resolve().parents[1]
s=(root/'src/StarterPlayer/StarterPlayerScripts/Client.client.luau').read_text()
a=s.index(' do\n  local TestBeamTools=')
# The normal reticle's child marks and their lifetime are exercised by
# aim_feedback.py and client_startup_lifecycle.py. Only take the base label here.
live=s[s.index('local reticle=label('):s.index('do\n local Aim=loadClientDependency')]
ui=s[a:s.index('\nend\nlocal testButton=',a)]
a=s.index(' if kind=="TestBeamEnd" then')
fx=s[a:s.index(' if kind=="SustainedHit" then',a)]
setup=r'''
local checks=0;local function check(v,m)assert(v,m);checks+=1 end
local Module=require('../src/StarterPlayer/StarterPlayerScripts/TestBeamTools')
local now=1;local os={clock=function()return now end}
local localFlightTools=true;local capability
local remotes={GetAttribute=function()return capability end,GetAttributeChangedSignal=function()return 'capability'end}
local Config={GetSound=function()return {level=1}end}
local attackAudio={PrepareLocal=function()end}
local academy={}
function academy.layoutTestCommands(v)academyLayout=v;academy.testerToolsVisible=v end
local script={Parent={}};local clientDestroyed=false
local function loadClientDependency()return Module end;local function clientCheckpoint()return true end
local data={settings={},devAccess=true,testBeamAvailable=true,testBeamActive=false,testBeamPower=0,testBeamCooldown=0}
local windowFocused=true;local modal={Visible=false};local conversationPanel={Visible=false}
local GuiService={MenuIsOpen=false,MenuOpened='menu'}
local mouse={X=95,Y=95};local centerAim=false
local function usesCenterAim()return centerAim end
local UIS={GetMouseLocation=function()return mouse end,WindowFocusReleased='blur',GetFocusedTextBox=function()return nil end}
local flight=false;local voiceReady=0;local p={CharacterRemoving='respawn',GetAttribute=function(_,name)if name=='SustainedReadyAt' then return voiceReady end return flight end}
local devPanel={Visible=true,AbsolutePosition={X=0,Y=0},AbsoluteSize={X=196,Y=230},GetPropertyChangedSignal=function()return 'visible'end}
local aimGui={AbsolutePosition={X=0,Y=-36}};local Enum={TextXAlignment={Center=1}}
local view=setmetatable({X=800,Y=600},{__div=function(v,d)return {X=v.X/d,Y=v.Y/d}end})
aimGui.AbsoluteSize=setmetatable({X=894,Y=600},getmetatable(view))
local rayX,rayY
local workspace={GetServerTimeNow=function()return now+1000 end,CurrentCamera={ViewportSize=view,ViewportPointToRay=function(_,x,y)rayX,rayY=x,y;return {Origin=23,Direction=1}end}}
local dark={};local white={};local testContent={};local gold={};local muted={};local connections={};local cleanups={};local controls={};local sent={}
local action={FireServer=function(_,verb,arg)table.insert(sent,{verb,arg})end}
local Run={Heartbeat='tick'}
local UDim2={fromOffset=function(x,y)return {X=x,Y=y}end,new=function(xs,x,ys,y)return {X=196*xs+x,Y=y}end}
local function button(_,name,text,size,pos,callback)local b={Text=text,Size=size,Position=pos,call=callback};controls[name]=b;return b end
local function label(parent,text,size,pos,fontSize,color)local b={TextColor3=color,Text=text,Size=size,Position=pos};table.insert(controls,b);return b end
local function connectClient(signal,fn)connections[signal]=fn end
local function ownClient(fn)table.insert(cleanups,fn)end
local function cancelCapture()end
local nearbyTarget
local function aimRay(pixel)
 local ray=workspace.CurrentCamera:ViewportPointToRay(pixel.X,pixel.Y)
 return ray,nil,nil,nearbyTarget or ray.Origin+ray.Direction*1000
end
'''
capability=s[s.index('function academy.testToolsAllowed()'):s.index('\ndevPanel=frame',s.index('function academy.testToolsAllowed()'))]
setup+=capability+'\n'
checks=r'''
local function last()return sent[#sent]end
connections.tick()
check(controls.TestBeam.Text=='TEST BEAM','Action label')
data.level=79;connections.tick()
local testSoundLabel
for _,item in ipairs(controls)do if item.Name=='TestBeamPower' then testSoundLabel=item end end
check(testSoundLabel and testSoundLabel.Text=='TEST SOUND · LEVEL 70 · 50%','Tester did not identify temporary audio tier')
data.level=1
local crosshair;for _,v in ipairs(controls)do if v.Name=='TestBeamCrosshair' then crosshair=v end end
check(crosshair and crosshair.Visible,'Test center crosshair missing')
local hint
for _,v in controls do if v.Name=='TestBeamAimHint' then hint=v end end
check(reticle.TextColor3==white and crosshair.TextColor3==gold,'Reticle palette changed')
local function outlined(v)
 return v and v.TextStrokeColor3==dark and v.TextStrokeTransparency==0
end
check(outlined(reticle) and outlined(crosshair) and outlined(hint),'Aim contrast lost against bright beams')
for _,name in ipairs({'BeamZero','BeamLess','BeamMore','BeamFull','TestBeam'})do
 local b=controls[name];check(b.Selectable and b.Size.X>=44 and b.Size.Y>=44,'Not touch/keyboard accessible: '..name)
 check(b.Position.X+b.Size.X<=196 and b.Position.Y+b.Size.Y<=164,'Clipped narrow UI: '..name)
end
controls.BeamZero.call();controls.TestBeam.call();check(#sent==0,'Zero fired from UI')
controls.BeamFull.call();controls.BeamLess.call();controls.TestBeam.call();check(last()[1]=='TestBeamBegin' and last()[2].power==90 and last()[2].aim==1023,'UI power/aim mapping')
check(rayX==400 and rayY==300,'Panel click aimed at its own UI')
mouse={X=650,Y=180};nearbyTarget=42;now+=.14;connections.tick()
check(last()[2].aim==42,"Test cursor failed to converge on the nearby live-aim target")
check(rayX==650 and rayY==180 and crosshair.Position.X==636,'Free mouse failed to steer the next pulse and reticle')
mouse={X=95,Y=249};now+=.14;connections.tick()
check(rayX==650 and rayY==180,'Panel hover redirected beam into UI')
centerAim=true;now+=.14;connections.tick()
check(rayX==400 and rayY==300,'Hybrid input switch did not restore center aiming')
check(crosshair.Position.X==433 and hint.Position.X==397 and academy.testAimPoint.X==400,'Notched phone test aim missed the centered ray')
local initial=devPanel.AbsolutePosition
devPanel.AbsolutePosition={X=350,Y=144};connections.tick()
check(not crosshair.Visible and not hint.Visible and academy.testAimPoint.X==400,'Aim glyph obscures Test Tools or altered the ray')
devPanel.AbsolutePosition={X=350,Y=280};connections.tick()
check(crosshair.Visible and not hint.Visible,'Aim caption overlaps the button below the reticle')
devPanel.AbsolutePosition=initial;connections.tick()
check(crosshair.Visible and hint.Visible,'Aim indicators did not return after resize')
centerAim=false;nearbyTarget=nil
connections.tick();check(controls.TestBeam.Text=='STOP TEST BEAM','Stop affordance missing')
data.testBeamActive=true;data.testBeamPower=90;connections.tick()
local actual=false;for _,v in ipairs(controls)do if v.Text=='Active: 90% · preview' then actual=true end end
check(actual,'Acknowledged power missing')
controls.TestBeam.call();check(last()[1]=='TestBeamStop','Click did not stop')
-- A mouse travels through world pixels on the way to the panel.
data.testBeamActive=false
local function hover(x,y,elapsed)
 mouse={X=x,Y=y};now+=elapsed;connections.tick()
end
local function approach()
 hover(620,182,.02);hover(622,183,.18)
 hover(450,175,.04);hover(198,150,.04);hover(95,150,.04)
end
approach()
check(crosshair.Position.X==608,'Panel approach lost settled aim')
now+=1;controls.TestBeam.call()
check(rayX==622 and rayY==183,'Button cast started at the panel edge')
hover(90,148,.11)
check(rayX==622 and rayY==183,'Panel pulse left the settled aim')
hover(375,268,.11)
check(rayX==375 and rayY==268,'Settling delayed active steering')
-- A pause, then a quick sweep onto the panel during a shot must not rewind aim.
data.testBeamActive=true
hover(375,268,.14)
hover(220,184,.04)
hover(95,150,.08)
check(rayX==220 and rayY==184 and crosshair.Position.X==206,'Active panel crossing rewound aim')
hover(500,210,.12)
check(rayX==500 and rayY==210,'Leaving panel failed to resume steering')
controls.TestBeam.call()
data.testBeamActive=false
for _,reset in {'blur','menu','respawn','visible'} do
 approach()
 if reset=='visible' then devPanel.Visible=false end
 connections[reset]();devPanel.Visible=true
 controls.TestBeam.call()
 check(rayX==400 and rayY==300,'Stale panel aim after '..reset)
 controls.TestBeam.call()
end
approach()
capability=false;academy.refreshTesterTools();capability=true;academy.refreshTesterTools()
controls.TestBeam.call();check(rayX==400 and rayY==300,'Revocation retained a stale target')
controls.TestBeam.call();capability=nil
approach()
workspace.CurrentCamera.ViewportSize=setmetatable({X=480,Y=300},getmetatable(view))
controls.TestBeam.call();check(rayX==240 and rayY==150,'Resizing retained a stale target')
controls.TestBeam.call();workspace.CurrentCamera.ViewportSize=view
hover(602,178,.05);hover(602,178,.15);hover(320,170,.8);hover(95,150,.05)
controls.TestBeam.call()
check(rayX==320,'Old idle target captured a later panel visit')
controls.TestBeam.call()
connections.blur()
for _,signal in ipairs({'visible','blur','menu','respawn'})do
 data.testBeamActive=false;devPanel.Visible=true;controls.TestBeam.call()
 if signal=='visible' then devPanel.Visible=false end
 connections[signal]();check(last()[1]=='TestBeamStop','Lifecycle stop failed: '..signal)
end
devPanel.Visible=true;controls.TestBeam.call();flight=true;connections.tick();check(last()[1]=='TestBeamStop','Flight and beam overlap');check(not crosshair.Visible,'Crosshair shown during flight');flight=false
controls.TestBeam.call();cleanups[1]();check(last()[1]=='TestBeamStop','Retirement did not stop')
workspace.CurrentCamera=nil;data.testBeamActive=false;local before=#sent;controls.TestBeam.call();check(#sent==before,'Absent camera fired')
workspace.CurrentCamera={ViewportSize=setmetatable({X=320,Y=240},getmetatable(view)),ViewportPointToRay=function(_,x,y)check(x==160 and y==120,'Resized viewport center mismatch');return {Origin=10,Direction=2}end}
UIS.TouchEnabled=true;controls.TestBeam.call();check(last()[1]=='TestBeamBegin' and last()[2].aim==2010,'Touch aim differs from desktop center');controls.TestBeam.call()
-- New damaging mode is only described when the server explicitly advertises it.
local function shown(text)for _,v in ipairs(controls)do if v.Text==text then return true end end;return false end
data.testBeamDamageAvailable=true;data.testBeamActive=false;connections.tick()
check(shown('Practice on bosses and NPCs') and shown('Enter the ring · no test rewards.'),'Local boss requirement missing')
local beforeCooldown=#sent
data.testBeamCooldown=5;data.testBeamReadyAt=now+1005
voiceReady=now+1001;connections.tick()
check(shown('Cooldown: 5.0s'),'Earlier voice deadline masked test cooldown')
voiceReady=now+1006;connections.tick()
check(shown('Cooldown: 6.0s'),'Earlier test deadline masked voice cooldown')
voiceReady=0
now+=4.8;connections.tick()
check(shown('Cooldown: 0.2s'),'Cooldown froze between packets')
controls.TestBeam.call();check(#sent==beforeCooldown,'Early tap fired')
now+=.21;connections.tick()
check(shown('Enter the ring · no test rewards.'),'Expired timer stayed visible')
controls.TestBeam.call();check(#sent==beforeCooldown+1,'Stale packet swallowed ready tap')
controls.TestBeam.call()
data.testBeamCooldown=0;data.testBeamReadyAt=nil
voiceReady=now+1002;connections.tick()
check(shown('Cooldown: 2.0s'),'Voice cooldown missing')
local count=#sent;controls.TestBeam.call();check(#sent==count,'Voice cooldown fired')
voiceReady=0
localFlightTools=false;capability=true;connections.tick()
check(shown('Practice on bosses and NPCs') and shown('Enter the ring · no test rewards.'),'Hosted practice prompt missing')
Config.ResonanceLayout={};connections.tick()
check(shown('Hits testers in PvP') and shown('Both players need a test session.'),'Hall mode claims boss damage or lacks isolation instructions')
Config.ResonanceLayout=nil
localFlightTools=true;capability=nil
controls.TestBeam.call();data.testBeamActive=true;data.testBeamPower=90;connections.tick()
check(shown('Active: 90% · test damage'),'Real server active power lost in damage mode')
controls.TestBeam.call();data.testBeamActive=false
for _,invalid in ipairs({false,1,'true'})do
 data.testBeamDamageAvailable=invalid;connections.tick()
 check(shown('Preview · no damage'),'Nonboolean damage capability advertised damaging beam')
end
data.testBeamDamageAvailable=nil;connections.tick();check(shown('Preview · no damage'),'Legacy/missing State falsely advertises damage')
-- Online UI starts rejected and never infers a scope from client game IDs.
localFlightTools=false;capability=nil;academy.refreshTesterTools()
check(not controls.TestBeam.Visible and academyLayout==false,'Online controls appeared without server capability')
local before=#sent;controls.TestBeam.call();check(#sent==before,'Hidden queued online click dispatched')
for _,invalid in ipairs({false,1,'true',{}})do
 capability=invalid;academy.refreshTesterTools();check(not controls.TestBeam.Visible,'Nonboolean capability showed online tools')
end
capability=true;data.devAccess=false;academy.refreshTesterTools();check(not controls.TestBeam.Visible,'Capability bypassed per-user authorization')
data.devAccess=true;data.testBeamAvailable=false;academy.refreshTesterTools();check(not controls.TestBeam.Visible,'Capability bypassed per-user State')
data.testBeamAvailable=true;academy.refreshTesterTools();check(controls.TestBeam.Visible and academyLayout==true,'Server online capability did not activate rows')
data.testBeamActive=false;controls.TestBeam.call();check(last()[1]=='TestBeamBegin','Authorized online click failed')
capability=false;connections.capability();check(last()[1]=='TestBeamStop' and not controls.TestBeam.Visible and not crosshair.Visible,'Capability revoke failed immediate stop/hide')
capability=true;academy.refreshTesterTools();controls.TestBeam.call();data.devAccess=false;academy.refreshTesterTools();check(last()[1]=='TestBeamStop' and not controls.TestBeam.Visible,'Per-user revoke failed stop/hide')
data.devAccess=true;data.testBeamAvailable=true;capability=nil
localFlightTools=true;capability=false;academy.refreshTesterTools();check(not controls.TestBeam.Visible,'Local startup fallback overrode explicit server denial')
capability='true';academy.refreshTesterTools();check(not controls.TestBeam.Visible,'Local fallback accepted malformed replicated capability')
capability=nil;academy.refreshTesterTools();check(controls.TestBeam.Visible,'Guarded local startup fallback lost')
-- The audition uses the same beam mixer, with a separate key and only for the caster.
local removed,updated;local sustainedBeams={Remove=function(_,key)removed=key end,Update=function(_,key)updated=key end}
local pulses,stops,audioRemoved={},{},{}
local attackAudio={
 Pulse=function(_,key,_,_,isLocal,tier,distance,sequence)table.insert(pulses,{key,isLocal,tier,distance,sequence})end,
 Stop=function(_,key,_,sequence)table.insert(stops,{key,sequence})end,
 Remove=function(_,key)table.insert(audioRemoved,key)end,
}
local pos={};local position={};setmetatable(position,{__sub=function()return {Magnitude=1}end})
p.Character={FindFirstChild=function()return {Position=position}end}
p.UserId=7
local Players={GetPlayerByUserId=function(_,id)return id==7 or id==9 end}
local function typeof()return 'Color3'end
local function effect(kind,id,length,attackLevel,audioSequence)
 local aura=kind=='TestBeamEnd' and audioSequence or {};local direction={};local beamWidth=4
__EFFECT_FRAGMENT__
end
localFlightTools=false;capability=nil;effect('TestBeam',7,20,1,4);check(updated==nil and #pulses==0,'Test FX without server capability')
capability=true;effect('TestBeam',7,20,1,4);check(updated=='test:7','Authorized online FX not rendered');updated=nil;capability=nil
check(#pulses==1 and pulses[1][1]=='test:7' and pulses[1][2] and pulses[1][3]==1 and pulses[1][4]==1 and pulses[1][5]==4,
 'Authorized audition did not receive local starter tier and sequence')
localFlightTools=true;effect('TestBeam',7,20,59,5);check(updated=='test:7','Test visuals missing/disturb normal beam key')
check(#pulses==2 and pulses[2][3]==50 and pulses[2][5]==5,'Audition did not use the temporary level tier')
effect('TestBeam',9,20,100,6);check(updated=='test:9' and #pulses==2,'A bystander test cast was audible')
effect('TestBeamEnd',7,nil,nil,5);check(removed=='test:7' and stops[1][1]=='test:7' and stops[1][2]==5,'End did not clear matching test beam audio')
updated=nil;effect('TestBeam',8,20);check(updated==nil and removed=='test:8','Unknown attacker admitted')
effect('TestBeam',7,0,100,6);check(removed=='test:7' and audioRemoved[1]=='test:7' and #pulses==2,'Zero length not cleared')
print('PASS '..checks..' actual Test Beam UI/audition checks; mocked services and layout')
'''.replace('__EFFECT_FRAGMENT__',fx)
def run(fragment, removed=None, expected="Aim contrast lost against bright beams"):
    with tempfile.NamedTemporaryFile(mode='w',suffix='.luau',dir=root/'tests',delete=False) as f:
        path=Path(f.name)
        f.write(setup+fragment+checks)
    try:
        result=subprocess.run(['luau',str(path)],cwd=root,capture_output=True,text=True)
        if removed:
            assert result.returncode and expected in result.stderr, result.stderr
            print('PASS control:',removed)
        else:
            assert result.returncode == 0, result.stderr
            print(result.stdout.strip())
    finally:
        path.unlink()

run(live+ui)
if '--negative-controls' in sys.argv:
    for target in ('reticle','testAim','testAimHint'):
        stroke=target+'.TextStrokeTransparency=0'
        assert (live+ui).count(stroke)==1
        run((live+ui).replace(stroke,target+'.TextStrokeTransparency=1'),target)
    for old,new,error in [
        ('Enter the ring · no test rewards.','Requires boss level.','Local boss requirement missing'),
        ('deadline and deadline-now or data.testBeamCooldown','data.testBeamCooldown','Cooldown froze between packets'),
        ('shared-now,deadline','0,deadline','Earlier test deadline masked voice cooldown'),
        ('cooldown=remainingCooldown,','','Stale packet swallowed ready tap'),
        ('if usesCenterAim() then pixel=aimGui.AbsoluteSize/2 end','','Notched phone test aim missed the centered ray'),
        ('not testBeam.running and ', '', 'Active panel crossing rewound aim'),
        ('now-settledAt<=.6','false','Panel approach lost settled aim'),
        ('now-settledAt<=.6','true','Old idle target captured a later panel visit'),
        ('if not allowed then clearTestAim();','if not allowed then ','Revocation retained a stale target'),
    ]:
        assert ui.count(old)==1
        run(live+ui.replace(old,new),error,error)

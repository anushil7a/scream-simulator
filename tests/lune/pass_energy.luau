-- Simulated client, clock and mixer. Real Lune geometry and shared beam rules.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local function signal()
 local s={}
 function s:Connect(cb)
  self.cb=cb
  return {Disconnect=function() self.cb=nil end}
 end
 return s
end
local function folder(t)
 function t:WaitForChild(name) return assert(self[name],name) end
 return t
end
local V,C=rb.Vector3,rb.Color3
local origin,aim=V.new(0,4,0),-V.zAxis
local tint=C.fromRGB(80,184,255)
local root={Position=origin}
local player={
 CharacterRemoving=signal(),UserId=41,Character={FindFirstChild=function(_,name)
  if name=="HumanoidRootPart" then return root end
 end},BossAudioEnabled=true,BossAudioSuppressed=false,BossAudioVoiceActive=false,
 KitAttackMix="NORMAL",BossReducedEffects=false,
}
local changes={}
function player:GetAttribute(name) return self[name] end
function player:GetAttributeChangedSignal(name) changes[name]=signal();return changes[name] end
local function equip(pattern,style,finisher)
 player.KitPattern=pattern;player.KitStyle=style;player.KitFinisher=finisher
 changes.KitStyle.cb()
 changes.KitFinisher.cb()
end
local shared="src/ReplicatedStorage/Shared/"
local clients="src/StarterPlayer/StarterPlayerScripts/"
local function load(path) return luau.load(fs.readFile(path..".luau"))() end
local rules=load(shared.."VoiceCombat")
local config={Auras={Gold=C.fromRGB(255,215,0)},VoiceCombat=rules}
local event,heartbeat=signal(),signal()
local gui={ReducedMotionEnabled=false}
local input={WindowFocused=signal(),WindowFocusReleased=signal()}
local services={
 ReplicatedStorage=folder({
  Shared=folder({Config=config,BeamStyle=load(shared.."BeamStyle")}),
  ScreamRemotes=folder({Effect={OnClientEvent=event}}),
 }),
 Players={LocalPlayer=player},RunService={Heartbeat=heartbeat},GuiService=gui,
 UserInputService=input,SoundService={},
}
local env=table.clone(rb)
local time=10
env.os={clock=function() return time end}
env.game={GetService=function(_,name) return assert(services[name]) end}
env.require=function(module) return module end
env.script={Destroying=signal(),Parent=folder({SustainedBeams=load(clients.."SustainedBeams")})}
env.workspace=rb.Instance.new("Workspace")
local camera=rb.Instance.new("Camera")
camera.CFrame=rb.CFrame.new(0,5,15)
camera.Parent=env.workspace
env.workspace.CurrentCamera=camera
local count,starts,sound=0,0,nil
env.Instance={new=function(kind)
 if kind=="Sound" then
  assert(not sound,"More than one pass voice")
  sound={IsLoaded=true,
   Play=function(self) self.active=true;starts+=1 end,
   Stop=function(self) self.active=false end,Destroy=function(self) self.destroyed=true end}
  return sound
 elseif kind=="EqualizerSoundEffect" then return {} end
 count+=1
 return rb.Instance.new(kind)
end}
luau.load(fs.readFile(clients.."PassEnergy.client.luau"),{environment=env})()
local function step(dt) time+=dt;heartbeat.cb(dt) end
local function rig(name) return env.workspace:FindFirstChild(name or "KitEnergy") end
local function pulse(seq,length,actor,color,dir,width)
 event.cb("SustainedBeam",origin,actor or player.UserId,color or "Gold",dir or aim,length or 60,width or 4.15,"starter",90,seq)
end
local function victory(who)
 event.cb("BeamVictory",V.new(0,2,-14),90,tint,who or player.Character)
end
local function burst()
 local parent=assert(rig("KitFinisher"))
 local depth,width,span,height,n=0,0,0,0,0
 local hot,cold,curves,segments=0,0,0,0
 for _,line in parent:GetChildren() do
  if line:IsA("Beam") and line.Enabled then
   local p,q=line.Attachment0.Position,line.Attachment1.Position
   assert(math.max(p.Magnitude,q.Magnitude)<8.6 and line.Width1==0,"Victory blocked the view or lost its taper")
   assert(math.min(p.Y,q.Y)>-1.1,"Ground-level victory buried the lower half")
   segments+=line.Segments
   if line.Segments>=4 and math.abs(line.CurveSize0)>.08 then curves+=1 end
   for _,stop in line.Color.Keypoints do
    local c=stop.Value
    if c.R>.65 and c.B<.30 then hot+=1 end
    if c.B>.71 and c.R<.54 then cold+=1 end
   end
   width+=line.Width0;depth=math.max(depth,math.abs(p.Z),math.abs(q.Z))
   span+=math.abs(p.X);height+=p.Y;n+=1
  end
 end
 assert(segments<=60 and curves>=4,"Finisher lost curled silhouette or exceeded segment budget")
 return {depth=depth,width=width,x=span/n,y=height/n,hot=hot,cold=cold}
end
local function strokes(part,length,width)
 assert(part.Anchored and not (part.CanCollide or part.CanTouch or part.CanQuery))
 local n,total=0,0
 for _,line in part:GetChildren() do
  if line:IsA("Beam") and line.Enabled then
   n+=1
   assert(line.Width1==0)
   for _,attach in {line.Attachment0,line.Attachment1} do
    local p=attach.Position
    total+=n*(p.X+p.Y*2+p.Z*3+line.Width0)
    if length then
     assert(-p.Z>0 and -p.Z<=length*rules.CoreEnd,"Reached beyond core")
     local radius=rb.Vector2.new(p.X,p.Y).Magnitude+(attach==line.Attachment0 and line.Width0*.5 or 0)
     assert(radius<=rules.CoreRadius(length,width,-p.Z)+.0001,"Outside strike radius")
    end
   end
  end
 end
 return n,total
end
equip(0,0,0);pulse(1);victory()
assert(not rig() and not sound and count==0,"Plain loadout allocated effects")
equip(2,2,1)
event.cb("TestBeam",origin,player.UserId,"Gold",aim,60,4)
event.cb("SustainedHit",origin,2,35)
event.cb("BossReward",origin,90,tint,player.Character)
pulse(2,60,29)
victory({})
assert(not rig() and not rig("KitFinisher") and starts==0)
pulse(2);step(.04)
local n,initial=strokes(rig(),60,4.15)
assert(n==14 and starts==1 and sound.Volume>0 and sound.Volume<.02)
step(.04)
assert(initial~=select(2,strokes(rig(),60,4.15)),"Static core")
pulse(2,.17,nil,tint,V.yAxis,.52);step(.04)
assert(strokes(rig(),.17,.52)==14 and starts==1)
assert((rig().CFrame.LookVector-V.yAxis).Magnitude<.001)
local blue=false
for _,line in rig():GetChildren() do
 if line:IsA("Beam") and line.Color.Keypoints[1].Value==tint then blue=true end
end
assert(blue,"Entitled tint did not follow event")
event.cb("SustainedBeamEnd",nil,41,1)
assert(rig())
event.cb("SustainedBeamEnd",nil,41,2)
pulse(2)
assert(not rig() and not sound.active and starts==1)
equip(1,1,1);pulse(3);step(.05)
assert(strokes(rig(),60,4.15)==14 and starts==2)
player.BossAudioSuppressed=true;step(.01)
assert(not sound.active and sound.Volume==0)
pulse(4);victory()
assert(starts==2 and strokes(rig("KitFinisher"))==10)
local start=burst()
assert(start.hot>=5,"Starfall lost flame accent on blue beam")
assert(start.width>0 and start.depth>.1,"Starfall was invisible or flat at contact")
step(.20)
local strike=burst()
assert(strike.y<start.y-1 and strike.width>start.width,"Starfall did not gather before impact")
step(.22)
local spray=burst()
assert(spray.x>strike.x+.65 and spray.depth>.5,"Starfall missed the outward spray")
step(.32)
assert(burst().width<spray.width*.4,"Starfall did not dissolve")
player.BossAudioSuppressed=false;step(.21)
assert(not rig() and not rig("KitFinisher"))
pulse(4);assert(starts==2,"Replayed attack after dropout")
player.KitAttackMix="OFF";pulse(5);assert(starts==2)
player.KitAttackMix="LOW";player.BossAudioVoiceActive=true
player.BossCombatHint="Step aside"
pulse(6);step(.016)
assert(starts==3 and sound.Volume>0 and sound.Volume<=.011*.35*.2)
player.BossCombatHint=nil;step(.022)
assert(sound.Volume>0 and sound.Volume<=.011*.35*.2,"Cosmetic tail rebounded over the impact")
player.BossAudioEnabled=false;step(.01)
assert(not sound.active)
victory();assert(starts==3)
player.BossAudioEnabled=true;player.BossAudioVoiceActive=false
equip(0,0,2);step(.01)
assert(not rig() and not rig("KitFinisher"))
player.BossCombatHint="Move"
victory();step(.12)
assert(sound.Volume>0 and sound.Volume<=.024*.2,"Finisher masked the boss")
player.BossCombatHint=nil
assert(starts==4 and strokes(rig("KitFinisher"))==10)
victory();assert(starts==4,"Stacking victory audio")
local split=burst()
assert(split.cold>=10,"Rift lost its cool plasma edges")
step(.25);assert(not sound.active)
local wide=burst()
assert(wide.x>split.x+1 and wide.depth>.5,"Rift halves did not split in depth")
step(.20);assert(burst().x>wide.x,"Rift shards did not fan away")
equip(2,1,1)
gui.ReducedMotionEnabled=true;step(.01)
pulse(7);victory()
assert(not rig() and not rig("KitFinisher") and starts==4)
gui.ReducedMotionEnabled=false
player.BossReducedEffects=true;pulse(8);victory()
assert(not rig() and not rig("KitFinisher"))
player.BossReducedEffects=false;sound.IsLoaded=false
pulse(9);sound.IsLoaded=true;pulse(9)
assert(starts==4 and rig(),"Cold asset started late")
input.WindowFocusReleased.cb();pulse(10)
assert(not rig())
input.WindowFocused.cb();pulse(11)
assert(rig() and starts==5)
player.CharacterRemoving.cb();pulse(11)
assert(not rig() and not sound.active)
for seq=12,33 do
 equip(seq%3,seq%2+1,seq%2+1)
 pulse(seq);step(.05);victory();step(.07)
 assert(strokes(rig(),60,4.15)<=14 and strokes(rig("KitFinisher"))<=10)
end
-- Compare each variant alone, at equal age, over all eleven real diameters.
local seq=33
for tier=0,10 do
 local stats=rules.Stats(math.max(1,tier*10),1)
 local prior
 for _,loadout in {{1,0},{2,0},{0,1},{0,2}} do
  seq+=1
  equip(loadout[1],loadout[2],0)
  pulse(seq,stats.range,nil,nil,nil,stats.width)
  step(.09)
  local size,signature=strokes(rig(),stats.range,stats.width)
  assert(size==(loadout[1]==0 and 6 or 8) and signature~=prior)
  prior=signature
  step(.12)
  assert(select(2,strokes(rig(),stats.range,stats.width))~=signature,"Motionless variant")
 end
end
assert(count==2+3*24,"Pools grew across repeated casts")
event.cb("SustainedBeamEnd",nil,player.UserId,seq+1,player,true)
player.CharacterRemoving.cb()
pulse(seq+1)
assert(not rig(),"End-before-pulse was forgotten on respawn")
event.cb("SustainedBeam",origin,player.UserId,"Gold",aim,60,4,"starter",90,seq+2,{},true)
assert(not rig(),"Old player identity revived a paid cast")
event.cb("SustainedBeamEnd",nil,player.UserId,seq+2,nil,true)
pulse(math.huge)
pulse(seq+2);assert(rig(),"Missing player reference suppressed fresh cast")
step(4.3);pulse(seq+2);assert(rig(),"Valid same-cast return suppressed")
step(.21);assert(not rig(),"Old pulse extended the original maximum")
pulse(seq+2);assert(not rig(),"Expired cast was replayed")
local actor=player.Character
local head=rb.Instance.new("Part")
head.Size=V.new(2,1,1)
head.Position=origin
head.CFrame=rb.CFrame.new(origin)
actor.Parent=env.workspace
actor.FindFirstChild=function(_,name) return if name=="Head" then head else root end
event.cb("SustainedBeam",origin,41,"Gold",aim,60,4,"starter",90,seq+3,player,true,actor)
head.Position=origin+V.xAxis*4
step(.04)
local mouth=head.Position-V.zAxis*.48-V.yAxis*.15
assert((rig().CFrame.Position-mouth).Magnitude<.001,"Paid layer stayed at old head")
assert((rig().CFrame.LookVector-(origin+aim*60-mouth).Unit).Magnitude<.001,"Paid layer lost endpoint")
player.Character={}
step(.04)
assert(not rig(),"Paid layer followed a replacement avatar")
player.Character=actor
-- Sample every full-rate visual frame, including both palette changes with
-- the same source tint. Keep the inner cut tied to the equipped colour.
for _,kind in {2,1} do
 equip(0,0,kind)
 victory()
 for i=1,26 do
  step(1/30)
  local phase=burst()
  assert(phase.width>0 and (kind==1 and phase.hot>=5 or kind==2 and phase.cold>=10))
  local cut=false
  for _,edge in rig("KitFinisher"):GetChildren() do
   if edge:IsA("Beam") and edge.Color.Keypoints[1].Value==tint then cut=true end
  end
  assert(cut and count==2+3*24,"Finisher lost tint or allocated another pool")
 end
 step(.04);assert(not rig("KitFinisher"),"Burst outlived defeat")
end
env.script.Destroying.cb()
assert(not heartbeat.cb and not event.cb and sound.destroyed and not sound.active)
assert(not rig() and not rig("KitFinisher"))
print("PASS PassEnergy owner events, two patterns/styles/finishers, taper, tints, 24 stroke cap, mute, comfort, single voice and cleanup. Lune offline only.")

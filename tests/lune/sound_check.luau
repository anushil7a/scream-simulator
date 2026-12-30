-- Real production combat, microphone thresholds, cabinet generation and
-- collection logic. Raycasts, transport and input are synthetic.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local env=table.clone(rb)
env.workspace={}
env.RaycastParams={new=function()return {} end}
local v=rb.Vector3.new
local server="src/ServerScriptService/"
local client="src/StarterPlayer/StarterPlayerScripts/"
local shared="src/ReplicatedStorage/Shared/"
local function load(path)
 return luau.load(fs.readFile(path..".luau"),{environment=env})()
end
local combat=load(shared.."VoiceCombat")
local attack=load(shared.."SustainedAttack")
local direction=load(server.."SustainedAim")
local adapter=load(server.."SustainedAttackAdapter").new(attack,combat,direction)
local speaker=load(server.."SoundCheck")
local view=load(client.."SoundCheckView")
local gate=load(shared.."VoiceActivation")
local power=load(shared.."MicPower")
local checks=0
local function check(ok,why)
 assert(ok,why);checks+=1
end
local parent=rb.Instance.new("Folder")
local spawn=v(-300,36,-260)
local base=spawn+v(-7.8,-3.8,-16.8)
local body=speaker.Cabinet(parent,rb.CFrame.lookAt(base,v(spawn.X,base.Y,spawn.Z)))
body.Position=body.CFrame.Position -- Lune has no engine property synchronization.
local module=speaker.Bind(body,combat)
local distance=(body.Position-spawn).Magnitude-1.2
check(distance<=combat.Stats(1,gate.OnPower,false).range,"First legal level-one shot falls short")
check(body.CanCollide and body.Parent.PrimaryPart==body,"No solid cabinet")
for _,child in body.Parent:GetChildren() do
 check(child.Anchored and (child==body or not child.CanCollide),"Decorative obstruction")
end
local function shot(length,hit)
 return {origin=spawn,direction=(body.Position-spawn).Unit,length=length,width=.52,
  obstruction=hit and {Instance=hit}}
end
check(speaker.Classify(body,shot(distance,body),combat)=="hit","Front face")
check(speaker.Classify(body,shot(8),combat)=="closer","Range hint")
check(speaker.Classify(body,shot(8,{}),combat)=="cover","Wall bypass")
local miss=shot(22);miss.direction=v(0,0,1)
check(not speaker.Classify(body,miss,combat),"Rear contact")
check(not module.Contact({}, {},0,shot(distance,body)),"No gameplay intent")
local serverCode=fs.readFile(server.."Bootstrap.server.luau")
local start=assert(serverCode:find("local function resolveSustained(",1,true))
local stop=assert(serverCode:find("local function clearTrainingStrike(",start,true))
local barrier={Instance=body,Distance=distance}
local resolveCast=luau.load(serverCode:sub(start,stop-1).."return resolveSustained",{environment={
 World={SoundCheck=module,Bots={{id=3,alive=true,root={Parent=true,Position=spawn}}}},
 Config={InArena=function()return false end},
 Players={GetPlayers=function()return {} end},sessions={},canDamageBots=function()return true end,
 beamObstruction=function()return barrier end,actorHit=function()return true end,
}})()
local ctx={origin=spawn,position=spawn,player={}}
local ids,_,sample=resolveCast(ctx,(body.Position-spawn).Unit,combat.Stats(1,.5,false),0)
check(#ids==0 and sample.soundCheck=="hit","Speaker shot damaged a passing NPC")
barrier=nil
local ordinary=resolveCast(ctx,v(0,0,1),combat.Stats(1,.5,false),0)
check(ordinary[1]=="bot:3","Speaker disabled an ordinary NPC hit")
for _,hold in {true,false} do
 local journeys=0
 local player={SetAttribute=function(self,key,value) self[key]=value end}
 local session={sustained=adapter.New(),journey=function(kind,mode)
  check(kind=="Contact" and mode==hold,"Input cohort drift")
  journeys+=1
 end}
 local ctx={level=1,origin=spawn,character={},holdPvE=hold}
 local request={sequence=1,power=.5,aim=body.Position}
 check(adapter.Begin(session.sustained,0,request,ctx),"First legal cast blocked")
 local function resolve(_,dir,stats)
  check(stats.range>=distance and dir:Dot((body.Position-spawn).Unit)>.99,"Out of range")
  return {},{},shot(distance,body)
 end
 for i=1,9 do
  local t=i*.2;request.sample=i
  check(adapter.Pulse(session.sustained,t,request,ctx),"Pulse rejected")
  local hits,ended,_,beam=adapter.Step(session.sustained,t,ctx,resolve)
  check(#hits==0 and not ended and beam,"Practice created damage")
  if i==2 then
   check(not module.Contact(player,session,t,shot(6,{})),"Cover credited")
  else
   check(module.Contact(player,session,t,beam),"Missed speaker")
   module.Contact(player,session,t,beam)
  end
  check(player.SoundCheckTicks==math.min(i-(i>=2 and 1 or 0),5),"Progress regression or double count")
 end
 check(journeys==1 and player.SoundCheckTicks==5,"Repeat completion or analytics")
 adapter.Stop(session.sustained,1.9,1)
 check(not module.Contact(player,session,2,shot(distance,body)),"Released input credited")
end
local meter=power.new()
check(not meter:Calibrate(table.create(60,.008),table.create(60,.01)),"Noise indistinguishable from speech")
check(meter:Calibrate(table.create(60,.001),table.create(60,.012)),"Quiet ordinary voice rejected")
local trigger=gate.new()
for _=1,8 do trigger:Step(.05,meter:Step(.001,.05),true,true,true,false) end
local fired=false
for _=1,15 do
 if trigger:Step(.05,meter:Step(.012,.05),true,true,true,false)=="start" then fired=true end
end
check(fired,"Calibrated voice cannot trigger")
for key,text in {cover="cover",closer="closer",hit="grille"} do
 local _,hint=view.Hint(1,key,false,"E",true,true,0,true,false,false)
 check(hint:find(text),"Confusing hint "..key)
end
local styles={}
for i=0,10 do table.insert(styles,{level=math.max(1,i*10)}) end
for index,style in styles do
 local old,current=view.Pair(styles,style.level,100)
 check(current==style and old==styles[index-1],"Locked appearance exposed")
end
local old,current=view.Pair(styles,90,10)
check(old==styles[2] and current==styles[10],"Earlier look unavailable")
local rig={}
local trial={visuals={Destroy=function(r)check(r==rig,"Wrong rig") end},trial={rig=rig}}
view.Animate(trial,{}, {},false,true)
check(not trial.trial,"Interrupted preview leaked")
check(not fs.readFile(client.."SoundCheckView.luau"):find("FireServer",1,true),"Preview can send gameplay requests")
-- Exercise the same menu controls and comparison animation as the player.
local style=load(shared.."BeamStyle")
local sharedMock={WaitForChild=function(_,name) assert(name=="BeamStyle");return style end}
local rs={WaitForChild=function(_,name) assert(name=="Shared");return sharedMock end}
env.game={GetService=function(_,name) assert(name=="ReplicatedStorage");return rs end}
env.require=function(module)assert(module==style);return style end
local collection=load(client.."BeamCollection")
local controls={armed=true,SetArmed=function(self,value)self.armed=value end,Cancel=function(self)self.attack=nil end}
local function card(h)
 local frame=rb.Instance.new("Frame")
 frame.Size=rb.UDim2.fromOffset(290,h)
 frame.Parent=parent
 return frame
end
local function label(row,text)
 local l=rb.Instance.new("TextLabel");l.Text=text;l.Parent=row;return l
end
local callbacks={}
local function button(row,id,text,size,pos,callback)
 local b=rb.Instance.new("TextButton")
 b.Name=id;b.Text=text;b.Parent=row;b.Size=size;b.Position=pos
 callbacks[id]=callback
 return b
end
local mic={ready=true,status="Ready",Calibrate=function(self) self.phase="quiet";self.phaseStarted=os.clock() end,
 CancelCalibration=function(self)self.phase=nil end}
local state={}
view.Calibration(state,card,label,button,mic,controls)
callbacks.CalibrateInput()
check(not controls.armed and mic.phase=="quiet","Calibration did not disarm")
view.RefreshCalibration(state,mic,controls)
check(state.explanation.Text:find("does not mute"),"Misleading social voice promise")
controls.holdSelected=true
view.Step({check=state},nil,nil,mic,controls,0,false,false,true,{ResonanceLayout=true})
local phone={X=374,Y=666}
check(view.Pocket(phone,true,nil,0,"Hold PvE on the ring")=="Gold ring · 1s\nAim + hold PvE","Portrait action")
check(view.Pocket(phone,true,nil,3,"Move closer to the grille")=="Speaker  3/5\nMove closer","Portrait range")
check(not view.Pocket(phone,false,nil,1,"Hold") and not view.Pocket(phone,true,{},1,"Hold"),"Fold or trial lost its cue")
check(not view.Pocket({X=666,Y=374},true,nil,0,"Hold"),"Landscape lost its sign")
local widePhone={X=666,Y=374}
check(view.Pocket(widePhone,true,nil,0,"Hold PvE on the ring",true,true)=="Gold ring · 1s\nHold PvE","Skip overlaps hold instruction")
local tablet={X=819,Y=1180}
for _,x in {38,780} do
 local edge=view.SignClips(v(x,465,1),tablet,194)
 check(edge and view.Pocket(tablet,true,nil,0,"Hold PvE on the ring",edge)=="Gold ring · 1s\nAim + hold PvE","Tablet edge clipping")
end
check(not view.SignClips(v(410,465,1),tablet,194),"Visible tablet sign was hidden")
check(not mic.phase and not state.calibrate.Interactable,"Hold mode kept sampling mic")
controls.holdSelected=false
mic.ready=false;mic.checkPending=true
view.RefreshCalibration(state,mic,controls)
check(not state.calibrate.Interactable and state.calibrate.Text=="CHECKING VOICE","Pending check reported as unavailable")
mic.checkPending=false;mic.eligible=true;mic.input={Parent=true,Muted=true}
view.RefreshCalibration(state,mic,controls)
check(not state.calibrate.Interactable and state.calibrate.Text=="MUTED IN ROBLOX","Muted reported as unavailable")
mic.input.Muted=false
view.RefreshCalibration(state,mic,controls)
check(state.calibrate.Text=="CONNECTING MIC","Mic connection reported as unavailable")
mic.missingInput=true
view.RefreshCalibration(state,mic,controls)
check(not state.calibrate.Interactable and state.calibrate.Text=="MIC UNAVAILABLE","Missing mic did not show unavailable")
for _,entry in styles do entry.name="Tier "..entry.level end
local avatar=rb.Instance.new("Model")
local head=rb.Instance.new("Part");head.Name="Head";head.Parent=avatar
head.Size=v(2,1,1);head.Position=spawn;head.CFrame=rb.CFrame.new(spawn)
local player={Character=avatar,GetAttribute=function()return false end}
local tint=rb.Color3.fromRGB(255,203,99)
local reviews,closed=0,0
local camera={WorldToViewportPoint=function()return nil,true end,CFrame=head.CFrame}
local target=body
env.workspace.CurrentCamera=camera
do
 local root={Parent=avatar,Position=spawn}
 local origin=spawn+v(0,1.5,0)
 local pose=rb.CFrame.lookAt(origin+v(0,2,12),origin)
 local first={CameraType=rb.Enum.CameraType.Custom,CameraSubject=head,Focus=rb.CFrame.new(origin),CFrame=pose}
 local function bearing(direction)return math.atan2(-direction.X,-direction.Z) end
 for _,viewport in {rb.Vector2.new(666,374),rb.Vector2.new(374,666),rb.Vector2.new(1920,1080)} do
  first.ViewportSize=viewport
  local frame=assert(view.Opening(first,root,body,spawn))
  local before,after=pose.LookVector,frame.LookVector
  check(math.abs(before.Y-after.Y)<.001,"Opening changed pitch")
  check(math.abs((frame.Position-origin).Magnitude-(pose.Position-origin).Magnitude)<.001,"Opening changed zoom")
  check(bearing(after)>bearing(before) and bearing(after)<bearing(body.Position-origin),"Ring should sit off the avatar's shoulder")
  local separation=math.abs(bearing(body.Position-frame.Position)-bearing(after))
  check(separation>math.rad(5) and separation<math.rad(13),"Ring not clear of the player's shoulder")
 end
 first.CameraType=rb.Enum.CameraType.Scriptable
 check(not view.Opening(first,root,body,spawn),"Scripted camera overridden")
 first.CameraType=rb.Enum.CameraType.Custom;first.CFrame=pose*rb.CFrame.Angles(0,.5,0)
 check(not view.Opening(first,root,body,spawn),"Player turn overwritten")
 first.CFrame=pose;root.Position+=v(8,0,0)
 check(not view.Opening(first,root,body,spawn),"Departing player turned around")
 -- Use the same portal-dimming function as live city trim. The travel
 -- prompt's radius, availability and visibility are entirely independent.
 local source=fs.readFile(client.."PortalResonance.client.luau")
 local code=assert(source:match("(local function intro%(.+)local function remove"))
 local intro=luau.load(code.."return intro",{environment=env})()
 local gate=rb.Instance.new("Folder");gate.Name="HallGateway"
 local cityWorld=rb.Instance.new("Folder");gate.Parent=cityWorld
 local district=rb.Instance.new("Folder");district.Name="MasterOverworld";district.Parent=cityWorld
 local city=rb.Instance.new("Folder");city.Name="NexusCity";city.Parent=district
 local tile=rb.Instance.new("Part");tile.Name="Inlay_hall_portal";tile.Parent=city
 local icon=rb.Instance.new("Frame");icon.BackgroundColor3=rb.Color3.fromRGB(255,248,224);icon.Parent=tile
 local shade=icon.BackgroundColor3
 local rail=rb.Instance.new("Part");rail.Material=rb.Enum.Material.Neon;rail.LocalTransparencyModifier=.08;rail.Parent=gate
 local anchor=rb.Instance.new("Part");anchor.Material=rb.Enum.Material.SmoothPlastic;anchor.Parent=gate
 local prompt=rb.Instance.new("ProximityPrompt");prompt.Enabled=true;prompt.MaxActivationDistance=10;prompt.Parent=anchor
 local model=rb.Instance.new("Model");model.Parent=anchor
 local hub=rb.Instance.new("Part");hub.Parent=model
 local beam=rb.Instance.new("Beam");beam.Transparency=rb.NumberSequence.new(.52,.06);beam.Enabled=true;beam.Parent=hub
 local iris={model=model,hub=hub,hall=true}
 intro(iris,true)
 check(beam.Transparency.Keypoints[2].Value<.1,"Hall intro dimmed")
 iris.hall=false;intro(iris,true);intro(iris,true)
 check(beam.Transparency.Keypoints[2].Value>.85 and rail.LocalTransparencyModifier>.6,"City portal competes with speaker")
 check(icon.BackgroundColor3.R<shade.R,"Bright floor icon competes with onboarding")
 check(beam.Enabled and prompt.Enabled and prompt.MaxActivationDistance==10,"Portal disabled during speaker check")
 intro(iris,false)
 check(icon.BackgroundColor3==shade,"Floor icon failed to recover")
 check(math.abs(beam.Transparency.Keypoints[2].Value-.06)<.001 and math.abs(rail.LocalTransparencyModifier-.08)<.001,
  "Original city signal not restored after first contact")
end
-- Inset-adjusted landscape repro. The original health rectangle covers the
-- speaker at (212,173). Folding it must not make the overlap alternate.
local vec=rb.Vector2.new
local aim={AbsoluteSize=vec(666,374),AbsolutePosition=vec(0,-60)}
local hud={AbsolutePosition=vec(14,64),AbsoluteSize=vec(242,94)}
local tracker={AbsolutePosition=vec(14,160),AbsoluteSize=vec(190,50),Visible=true}
local projected=v(212,173,1)
body.Parent.Cone6.Position=body.Parent.Cone6.CFrame.Position
local focus={body=body,ticks=0,tick={}}
camera.WorldToViewportPoint=function()return projected,projected.Z>0 end
check(view.Focus(focus,true,aim,hud,tracker,true),"Did not react to covered speaker")
check(focus.compact and not focus.trim and focus.tick.Visible,"Wrong landscape fold")
check(focus.tick.Position.X.Offset<333 and focus.tick.Position.Y.Offset<187,"Direction tick missed upper left")
hud.AbsoluteSize=vec(164,60)
check(not view.Focus(focus,true,aim,hud,tracker,true) and focus.compact,"Fold oscillated after exposing target")
focus.ticks=1
view.Focus(focus,true,aim,hud,tracker,true)
check(focus.compact and not focus.tick.Visible,"First contact lost target or kept directional tick")
focus.ticks=5
check(view.Focus(focus,true,aim,hud,tracker,true) and not focus.compact and not focus.tick.Visible,"Completion did not restore HUD")
focus.ticks=0;hud.AbsoluteSize=vec(242,94)
view.Focus(focus,true,aim,hud,tracker,true);focus.skipped=true
check(view.Focus(focus,true,aim,hud,tracker,true) and not focus.compact and not focus.tick.Visible,"Skip retained onboarding")
focus.skipped=nil
projected=v(140,255,1)
view.Focus(focus,true,aim,hud,tracker,true)
check(focus.trim and not focus.compact,"Tracker did not yield to the target")
aim.AbsoluteSize=vec(374,666);projected=v(-15,208,1)
view.Focus(focus,true,aim,hud,tracker,true)
check(focus.tick.Visible and focus.tick.Position.X.Offset<187,"Offscreen portrait tick missing")
projected=v(187,333,1)
view.Focus(focus,true,aim,hud,tracker,true)
check(not focus.tick.Visible,"Bearing obscured an aligned reticle")
check(view.Direction(v(180,333,-1),vec(187,333))==0,"Rear objective behind camera")
check((view.Destination(spawn).position-body.Position).Magnitude>6 and
 (view.Destination(spawn).position-body.Position).Magnitude<20,"Speaker route does not stop at a usable range")
env.workspace.Raycast=function()return {Instance=target,Position=body.Position} end
local showcase={BeamCollection=collection,menuContentWidth=function()return 290 end,beamColor=function()return tint end,
 check={body=body,create=function()return {} end,visuals={
  Update=function(_,origin,_,_,width,color,level)
   check((origin-(head.Position+v(0,-.15,-.48))).Magnitude<.001,"Preview detached from lips")
   check(width==.62 and color==tint and level==1,"Look changed core, color or tier")
  end,
  Animate=function()reviews+=1 end,
  Destroy=function()reviews+=1 end,
 }}}
local selections={}
showcase.selectGuide=function(kind,id)table.insert(selections,kind.."/"..id) end
local function draw(index)
 view.Showcase(showcase,{Sounds=styles,VoiceCombat=combat},{level=styles[index].level},card,label,button,styles[index],
  styles[index+1],false,player,controls,function()closed+=1 end,function()end,styles[1])
end
for index=2,11 do
 draw(index)
 local preview=showcase.beamIllustration
 check(preview.compare and #preview.movers>1,"Missing side-by-side reveal")
 preview.start-=1
 check(collection.Step(preview,false)==preview,"Short reveal")
 check(collection.Step(preview,true)==nil,"Reduced-motion reveal continued animating")
end
styles[1].name="Tiny Aah";styles[2].name="Echo Pop";styles[3].name="Panic Chicken"
draw(2)
local studio=showcase.check.sample.Parent
check(studio.LOOKValue.Text:find("Echo Pop") and studio.SOUNDValue.Text=="Tiny Aah" and studio.POWERValue.Text:find("DPS"),"Missing explicit look, sound or power")
check(studio.CompareLook.Text:find("Panic Chicken") and studio.SwapLook.Text:find("Tiny Aah"),"Look controls omitted tier names")
check(studio.TryBeam.Text:find("3s"),"Missing trial duration")
callbacks.SwapLook();draw(2);callbacks.TryBeam()
check(showcase.check.trial and closed==1,"No speaker rehearsal")
view.Animate(showcase.check,player,{level=10},true,false)
target={}
view.Animate(showcase.check,player,{level=10},true,false)
check(reviews==2 and not showcase.check.trial,"Occluded rehearsal was not cancelled")
callbacks.TryBeam()
check(not showcase.check.trial and closed==1,"Blocked rehearsal started")
check(showcase.check.sample.Text=="GUIDE TO SPEAKER" and #selections==0,"Stale trial tap changed route")
callbacks.TryBeam()
check(closed==2 and #selections==1 and selections[1]=="speaker/sound-check","Explicit route failed")
target=body;view.RefreshTry(showcase.check,player)
check(showcase.check.sample.Text:find("3s"),"Returned to speaker but guide did not become trial")
print("PASS",checks,"sound check, hold and simulated voice, calibration, unlocked appearances and interrupted preview")

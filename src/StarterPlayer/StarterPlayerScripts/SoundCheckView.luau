-- This display owns no network events. Only the server can light a lamp.
local View={}
local amber=Color3.fromRGB(255,208,101)
local aqua=Color3.fromRGB(112,243,216)
local cool=Color3.fromRGB(54,86,96)

-- Work in full-viewport pixels (the same space as the crosshair), not
-- coordinates inset by the top bar. Keep the last expanded rectangles so
-- a successful fold cannot trigger an expand/fold loop on the next frame.
local function covers(point,rect,margin)
 return rect and point.X>=rect.left-margin and point.X<=rect.right+margin
  and point.Y>=rect.top-margin and point.Y<=rect.bottom+margin
end
local function bounds(object,origin)
 local corner=object.AbsolutePosition-origin
 return {left=corner.X,top=corner.Y,right=corner.X+object.AbsoluteSize.X,bottom=corner.Y+object.AbsoluteSize.Y}
end

function View.Direction(point,center)
 local dx,dy=point.X-center.X,point.Y-center.Y
 if point.Z<=0 then
  dx,dy=-dx,-dy
  if math.abs(dx)+math.abs(dy)<1 then dx=1 end
 elseif dx*dx+dy*dy<15*15 then return end
 return math.atan2(dy,dx)
end

local function pointer(parent)
 local tick=Instance.new("Frame")
 tick.Name="SpeakerBearing";tick.Size=UDim2.fromOffset(16,16)
 tick.AnchorPoint=Vector2.new(.5,.5);tick.BackgroundTransparency=1
 tick.Active=false;tick.Selectable=false;tick.Interactable=false
 for _,sign in {-1,1} do
  local edge=Instance.new("Frame")
  edge.Name="Tip";edge.Size=UDim2.fromOffset(10,3);edge.BorderSizePixel=0
  edge.Position=UDim2.fromOffset(3,6.5+sign*3);edge.Rotation=-sign*37
  edge.BackgroundColor3=amber
  local stroke=Instance.new("UIStroke");stroke.Thickness=1.5;stroke.Color=Color3.fromRGB(18,28,49)
  stroke.Parent=edge;edge.Parent=tick
 end
 tick.Parent=parent
 return tick
end

function View.Focus(state,active,aim,hud,tracked,centerAim,mouse)
 local previous,trim=state.compact,state.trim
 local camera=workspace.CurrentCamera
 local showTick=false
 state.compact=false;state.trim=false
 if active and state.body and state.body.Parent and camera and not state.skipped and state.ticks and state.ticks<5 then
  local cone=state.body.Parent:FindFirstChild("Cone6")
  local point,visible=camera:WorldToViewportPoint((cone or state.body).Position)
  if state.viewport~=aim.AbsoluteSize then
   state.viewport=aim.AbsoluteSize;state.expanded=nil;state.tracker=nil
  end
  if not previous then state.expanded=bounds(hud,aim.AbsolutePosition) end
  if not trim then state.tracker=bounds(tracked,aim.AbsolutePosition) end
  state.compact=visible and covers(point,state.expanded,previous and 38 or 28)==true
  state.trim=visible and tracked.Visible and covers(point,state.tracker,trim and 34 or 24)==true
  local center=centerAim and aim.AbsoluteSize*.5 or mouse
  -- Once the player finds the ring, remove the bearing. Keep the compact
  -- layout until all five indicators have lit or the player leaves/skips.
  local angle=state.ticks==0 and center and View.Direction(point,center)
  if angle then
   state.tick=state.tick or pointer(aim)
   state.tick.Rotation=math.deg(angle)
   state.tick.Position=UDim2.fromOffset(center.X+math.cos(angle)*24,center.Y+math.sin(angle)*24)
   showTick=true
  end
 end
 if state.tick and state.tick.Visible~=showTick then state.tick.Visible=showTick end
 return previous~=state.compact or trim~=state.trim
end

-- A portrait phone can place the sign under the objective and beyond the
-- left edge. Reuse the objective's two lines instead of covering the ring.
function View.SignClips(point,viewport,width)
 local edge=width*.5+8
 -- The sign is anchored above its world point, with a 42px plate.
 return point.Z<=0 or point.X<edge or point.X>viewport.X-edge
  or point.Y<50 or point.Y>viewport.Y-8
end

function View.Pocket(size,tracked,trial,ticks,hint,force,narrow)
 if not tracked or not force and (size.X>=550 or size.X>=size.Y) or trial or ticks>=5 then return nil end
 local brief={
  ["Aim here after the shield"]="Wait for shield",
  ["Hold PvE on the ring"]="Aim + hold PvE",
  ["Aim here and speak normally"]="Aim + talk",
  ["Aim at the gold ring"]="Aim at gold ring",
  ["Low input? Check Settings"]="Check Settings",
  ["Step out from cover"]="Clear the path",
  ["Move closer to the grille"]="Move closer",
  ["Stay on the grille"]="Keep aiming",
 }
 local line=brief[hint] or hint
 -- On a short rail only 90px remain before Skip. Keep both lines clear of
 -- its hit target and leave the full wording for larger screens.
 if narrow then
  local tiny={
   ["Wait for shield"]="Shield active",["Aim + hold PvE"]="Hold PvE",
   ["Aim at gold ring"]="Aim at ring",["Check Settings"]="Check input",
   ["Clear the path"]="Step aside",["Settings  ›  Input"]="Check input",
  }
  line=tiny[line] or line:match("^(Hold .-) on the ring$") or line
  if line:find("Turn beams on",1,true) then line="Beams on" end
 end
 return (ticks>0 and "Speaker  "..ticks.."/5" or "Gold ring · 1s").."\n"..line
end

function View.Hint(ticks,hint,hold,binding,armed,active,cooldown,ready,low,protected)
 if ticks>=5 then return "IN SYNC", "Guide  ›  Rookie court" end
 local title=ticks==0 and "SOUND CHECK" or ("ON TARGET   "..ticks.." / 5")
 if protected then return title,"Aim here after the shield" end
 if cooldown>0 then return title,"Ready in "..math.ceil(cooldown).." s" end
 if active and hint=="cover" then return title,"Step out from cover" end
 if active and hint=="closer" then return title,"Move closer to the grille" end
 if active and hint=="hit" then return title,"Stay on the grille" end
 if active then return title,"Aim at the gold ring" end
 if hold then return title,"Hold "..binding.." on the ring" end
 if not ready then return title,"Settings  ›  Input" end
 if not armed then return title,binding.."  •  Turn beams on" end
 if low then return title,"Low input? Check Settings" end
 return title,"Aim here and speak normally"
end

local function sign(body)
 local gui=Instance.new("BillboardGui")
 gui.Name="SoundCheckGuide";gui.MaxDistance=58
 gui.StudsOffsetWorldSpace=Vector3.new(0,3.16,0)
 gui.SizeOffset=Vector2.new(0,.5)
 gui.AlwaysOnTop=false;gui.LightInfluence=0
 local plate=Instance.new("Frame")
 plate.BackgroundColor3=Color3.fromRGB(15,29,49)
 plate.BackgroundTransparency=.06;plate.Size=UDim2.fromScale(1,1)
 plate.BorderSizePixel=0;plate.Parent=gui
 local corner=Instance.new("UICorner")
 corner.CornerRadius=UDim.new(0,9);corner.Parent=plate
 local function line(name,y,h,color)
  local text=Instance.new("TextLabel")
  text.Name=name;text.Font=Enum.Font.GothamBold;text.BackgroundTransparency=1
  text.Size=UDim2.new(1,-8,0,h);text.Position=UDim2.fromOffset(4,y)
  text.TextColor3=color;text.TextSize=13;text.TextScaled=true;text.Text=""
  local max=Instance.new("UITextSizeConstraint");max.MaxTextSize=14;max.Parent=text
  text.Parent=plate;return text
 end
 local title=line("Title",4,16,amber)
 local hint=line("Hint",21,16,Color3.fromRGB(239,247,255))
 gui.Parent=body
 return gui,title,hint
end

function View.Calibration(state,card,label,button,mic,controls)
 local row=card(108);row.Name="InputCheck"
 state.explanation=label(row,"",UDim2.new(1,-24,0,50),UDim2.fromOffset(12,3),13)
 state.calibrate=button(row,"CalibrateInput","SOUND CHECK",UDim2.new(1,-24,0,44),UDim2.fromOffset(12,54),function()
  if mic.phase then mic:CancelCalibration();return end
  if mic.ready and not controls.holdSelected then
   controls:SetArmed(false)
   controls:Cancel()
   mic:Calibrate()
  end
 end)
 View.RefreshCalibration(state,mic,controls)
end

function View.RefreshCalibration(state,mic,controls)
 local text=state.explanation
 if not text or not text.Parent then return end
 local held=controls and controls.holdSelected
 local button=state.calibrate
 local muted=mic.input and mic.input.Parent and mic.input.Muted
 local pending=mic.checkPending or not mic.ready and mic.eligible and not muted and not mic.signalUnavailable
  and not mic.missingInput and not (mic.input and mic.input.Active==false)
 local live=not held and not muted and (mic.phase~=nil or mic.ready==true and not pending)
 button.Interactable=live;button.Selectable=live
 button.BackgroundColor3=live and Color3.fromRGB(28,97,116) or Color3.fromRGB(46,61,81)
 if held then
  text.Text=controls.voiceMastery and "HOLD  •  Full power. Switch to Mic to check voice levels."
   or "HOLD  •  Aim at the plaza speaker and hold for one second. Switch to mic to check voice levels."
  button.Text="HOLD MODE"
 elseif mic.phase then
  text.Text=mic.phase=="quiet" and "1 / 3   Stay quiet. This does not mute voice chat." or "2 / 3   Speak comfortably. No shouting needed."
  button.Text=string.format("CANCEL    •    %.1f s",math.max(0,2-(os.clock()-mic.phaseStarted)))
 elseif mic.checkPending then
  text.Text=mic.status
  button.Text=mic.checkStalled and "VOICE CHECK DELAYED" or "CHECKING VOICE"
 elseif muted then
  text.Text="Unmute in Roblox to check your mic. This does not turn beams on."
  button.Text="MUTED IN ROBLOX"
 elseif pending then
  text.Text=mic.status
  button.Text="CONNECTING MIC"
 else
  text.Text=mic.ready and (mic.calibrationMessage or "Tune your mic to normal speech. Beams turn off. This does not mute Roblox voice chat.") or mic.status
  button.Text=mic.ready and (mic.calibrationMessage and "CHECK AGAIN" or "SOUND CHECK   •   4 s") or "MIC UNAVAILABLE"
 end
end

-- Orbit the ordinary spawn camera once, leaving the ring just clear of
-- the avatar's head. Preserve pitch, zoom, camera mode and control ownership.
function View.Opening(camera,root,body,spawn)
 if not camera or camera.CameraType~=Enum.CameraType.Custom or not camera.CameraSubject
  or camera.CameraSubject.Parent~=root.Parent or (root.Position-spawn).Magnitude>5.5 then return end
 local look=camera.CFrame.LookVector
 local flat=Vector3.new(look.X,0,look.Z)
 if flat.Magnitude<.9 or flat.Unit.Z>-.995 then return end
 local focus=camera.Focus.Position
 local zoom=(camera.CFrame.Position-focus).Magnitude
 if zoom<5.9 or zoom>18 or (focus-root.Position).Magnitude>5 then return end
 local toward=body.Position-focus
 local side=camera.ViewportSize.X<camera.ViewportSize.Y and 11 or 19
 local bearing=math.atan2(-toward.X,-toward.Z)
 local yaw=math.clamp(bearing-math.rad(side),0,math.rad(23))
 local orbit=CFrame.Angles(0,yaw,0)*Vector3.new(0,look.Y,-flat.Magnitude)
 return CFrame.lookAt(focus-orbit*zoom,focus)
end

local function arrival(state,player,root,body,spawn,active,visible,now)
 if state.intro~=active or state.introBody~=body then
  if state.ring and state.ring.Parent then
   state.ring.Color=state.originalColor;state.ring.Material=state.originalMaterial
  end
  state.ring=nil
  state.intro=active;state.introBody=body;state.owner=player
  player:SetAttribute("PlazaSoundCheck",active or nil)
  if active and body then
   local ring=body.Parent:FindFirstChild("Cone1")
   if ring then
    state.ring=ring;state.originalColor=ring.Color;state.originalMaterial=ring.Material
    ring.Color=Color3.fromRGB(243,171,57);ring.Material=Enum.Material.Neon
   end
  end
 end
 if state.framed then return end
 state.entered=state.entered or now
 if now-state.entered>1.3 then state.framed=true;return end
 if not root or not body or not visible or not active then return end
 state.framed=true
 local input=game:GetService("UserInputService")
 if game:GetService("GuiService").ReducedMotionEnabled or player:GetAttribute("BossReducedEffects")==true
  or input.VREnabled or input:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
  or root.AssemblyLinearVelocity.Magnitude>2 then return end
 local camera=workspace.CurrentCamera
 local cf=View.Opening(camera,root,body,spawn)
 if cf then camera.CFrame=cf end
end

local function updateMeter(model,ticks)
 for i=1,5 do
  local bar=model:FindFirstChild("Meter"..i)
  if bar then
   bar.Material=ticks>=i and Enum.Material.Neon or Enum.Material.SmoothPlastic
   bar.Color=ticks==5 and aqua or ticks>=i and amber or cool
  end
 end
 local cone=model:FindFirstChild("Cone6")
 if cone and ticks==5 then cone.Color=aqua;cone.Material=Enum.Material.Neon end
end

function View.Step(academy,root,player,mic,controls,cooldown,active,visible,settings,config,cue,notify,size,touch,tracked)
 local state=academy.check
 state.pocket=nil
 if mic.phase and (not settings or controls and controls.holdSelected) then mic:CancelCalibration() end
 if settings then View.RefreshCalibration(state,mic,controls) end
 if config.ResonanceLayout or not controls then return end
 local model=workspace:FindFirstChild("SoundCheck")
 local body=model and model.PrimaryPart
 if state.body~=body then
  if state.gui then state.gui:Destroy();state.gui=nil end
  state.body=body;state.ticks=nil
 end
 local ticks=player:GetAttribute("SoundCheckTicks") or 0
 local now=os.clock()
 state.near=body and root and (root.Position-body.Position).Magnitude<39
 arrival(state,player,root,body,config.CityLayout.Spawn,state.near and ticks==0 and not state.skipped
  and academy.idleOffer=="speaker" and not state.trial or false,visible,now)
 if ticks==5 and not academy.soundCheckPassed then
  academy.soundCheckPassed=true;state.answered=now
  cue("SoundCheck")
  if academy.canGuideTraining() then
   notify("Sound check complete  •  Use Guide for Rookie training.",false,"soundCheck")
  end
 end
 if not body then return end
 if state.ticks~=ticks then updateMeter(model,ticks);state.ticks=ticks end
 local show=visible and state.near and (state.trial or academy.idleOffer=="speaker"
  or not academy.guideSelection and (now-(state.answered or -10)<5
   or active and player:GetAttribute("SoundCheckHint")=="hit"))
 if not show then
  if state.gui then state.gui.Enabled=false end
  return
 end
 if not state.gui then state.gui,state.title,state.hint=sign(body) end
 state.gui.Enabled=true
 state.gui.Size=UDim2.fromOffset(size.X<550 and 152 or 194,42)
 local hold=controls.holdSelected
 local bind=academy.gamepad and "RB / R1" or touch and (hold and (controls.voiceMastery and "100%" or "PvE") or "BEAMS") or "E"
 local low=not hold and controls.armed and mic.ready and mic.power<controls.gate.OnPower
 state.quiet=low and (state.quiet or now) or nil
 local protected=(player:GetAttribute("ProtectionEnds") or 0)>workspace:GetServerTimeNow()
 local title,hint=View.Hint(ticks,player:GetAttribute("SoundCheckHint"),hold,bind,controls.armed,active,cooldown,mic.ready,
  state.quiet and now-state.quiet>5,protected)
 if hold and controls.holdRestriction then hint=controls.holdRestriction end
 if state.trial then title="PREVIEW";hint="No damage" end
 local camera=workspace.CurrentCamera
 local clipped=camera and View.SignClips(camera:WorldToViewportPoint(body.Position+state.gui.StudsOffsetWorldSpace),
  camera.ViewportSize,state.gui.Size.X.Offset)
 state.pocket=View.Pocket(size,tracked and not state.trim and academy.idleOffer=="speaker",state.trial,ticks,hint,
  state.compact or clipped,state.tracker and state.tracker.right-state.tracker.left<220)
 if state.pocket or clipped then state.gui.Enabled=false end
 state.title.Text=title;state.title.TextColor3=ticks==5 and aqua or amber
 state.hint.Text=hint
end

function View.Pair(styles,level,preferred)
 local previous,current,chosen
 for _,style in ipairs(styles) do
  if style.level>level then continue end
  if style.level==preferred then chosen=style end
  if not current or current.level<style.level then
   previous=current;current=style
  elseif not previous or previous.level<style.level then previous=style end
 end
 if chosen and chosen~=current then return chosen,current end
 return previous,current
end

-- This rehearsal never enters the real beam manager or sends a remote. A
-- moving character, wall, interrupted session or live attack ends it early.
local function clearTrial(state)
 if state.trial then
  state.visuals.Destroy(state.trial.rig)
  state.trial=nil
 end
end
local function mouthPosition(head)
 return head.Position+head.CFrame.LookVector*(head.Size.Z*.48)-head.CFrame.UpVector*(head.Size.Y*.15)
end

local function available(body,player)
 local character=player.Character
 local head=character and character:FindFirstChild("Head")
 if not body or not body.Parent or not head then return end
 local mouth=mouthPosition(head)
 local delta=body.Position-mouth
 if delta.Magnitude<6 or delta.Magnitude>29 then return end
 local camera=workspace.CurrentCamera
 if not camera then return end
 local _,onScreen=camera:WorldToViewportPoint(body.Position)
 if not onScreen then return end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={character};params.RespectCanCollide=true
 local hit=workspace:Raycast(mouth,delta,params)
 if not hit or hit.Instance~=body then return end
 return head,params
end

function View.Destination(spawn)
 -- A walkable spot eleven studs in front of the grille, even before the
 -- cabinet streams in. Routing to the solid cabinet would obstruct arrival.
 return {position=spawn+Vector3.new(-3.6,0,-5.6),label="Plaza speaker",arrivalDistance=5}
end

function View.RefreshTry(state,player)
 local sample=state.sample
 if not sample or not sample.Parent then return end
 local ready=available(state.body,player)~=nil
 if ready==state.ready then return end
 state.ready=ready
 sample.Text=ready and "TRY FOR 3s   ·   NO DAMAGE" or "GUIDE TO SPEAKER"
 sample.BackgroundColor3=ready and Color3.fromRGB(24,116,114) or Color3.fromRGB(43,80,130)
 sample.TextColor3=ready and Color3.fromRGB(255,255,255) or amber
end

function View.Showcase(academy,config,data,card,label,button,current,nextStyle,short,player,controls,close,redraw,sound)
 local state=academy.check
 local width=academy.menuContentWidth()
 local old,now=View.Pair(config.Sounds,data.level,state.look)
 if not old or state.look~=old.level then state.look=nil end
 local compare=old~=nil and not config.ResonanceLayout and (state.compare~=false or not nextStyle)
 local selected=state.look and old or now
 academy.beamIllustration=academy.BeamCollection.Draw(card,label,data.level,compare and old or current,
  compare and now or nextStyle,academy.beamColor(),width,short,compare,selected.level)
 local row=card(config.ResonanceLayout and 80 or old and 181 or 129);row.Name="BeamStudio"
 local stats=config.VoiceCombat.Stats(data.level,1,false)
 local function field(index,name,value,color)
  local y=(index-1)*21+5
  label(row,name,UDim2.fromOffset(58,21),UDim2.fromOffset(12,y),12,color).Font=Enum.Font.GothamBold
  local l=label(row,value,UDim2.new(1,-78,0,21),UDim2.fromOffset(68,y),width<375 and 12 or 14)
  l.TextXAlignment=Enum.TextXAlignment.Right
  l.Name=name.."Value"
  return l
 end
 field(1,"LOOK",selected.name.."  ·  LV "..selected.level,amber)
 field(2,"SOUND",sound and sound.name or "Default",aqua)
 field(3,"POWER",string.format("Lv %d   ·   %.1f max DPS",data.level,stats.maxDps),aqua)
 if config.ResonanceLayout then return end
 local swap=old and (state.look and now or old)
 local function add(name,title,index,callback)
  local slot=index and .5 or 1
  local b=button(row,name,title,UDim2.new(slot,-12,0,44),UDim2.new(slot*(index or 0),6,0,index and 128 or 76),callback)
  b.TextSize=width<410 and 12 or 14;b.TextWrapped=true
  return b
 end
 state.ready=nil
 state.sample=add("TryBeam","GUIDE TO SPEAKER",nil,function()
  if state.ready==nil then return end
  if state.ready==false then
   academy.selectGuide("speaker","sound-check")
   close()
   return
  end
  local head,params=available(state.body,player)
  if not head then
   View.RefreshTry(state,player)
   return
  end
  if not controls or controls.attack or data.testBeamActive or player:GetAttribute("SustainedActive") then
   state.sample.Text="FINISH YOUR BEAM FIRST"
   state.ready=nil
   return
  end
  controls:SetArmed(false)
  clearTrial(state)
  local rig=state.create()
  if not rig then return end
  state.trial={rig=rig,head=head,origin=head.Position,params=params,start=os.clock(),level=selected.level,
   width=config.VoiceCombat.Stats(data.level,1,false).width,tint=academy.beamColor()}
  close()
 end)
 View.RefreshTry(state,player)
 if old then
  add("SwapLook","USE LOOK\n"..swap.name,0,function()
   state.look=swap~=now and swap.level or nil
   state.compare=true;redraw()
  end)
  add("CompareLook",compare and (nextStyle and "PREVIEW LV "..nextStyle.level.."\n"..nextStyle.name or "REPLAY") or "COMPARE\n"..now.name,1,function()
   state.compare=not compare or nextStyle==nil;redraw()
  end)
 end
end

function View.Animate(state,player,data,visible,reduced)
 local t=state.trial
 local now=os.clock()
 local camera=workspace.CurrentCamera
 if not t then return end
 if not visible or not camera or data.testBeamActive or now-t.start>=3 or t.level>data.level or not state.body
  or not t.head.Parent or t.head.Parent~=player.Character or (t.head.Position-t.origin).Magnitude>2.5 then
  clearTrial(state)
  return
 end
 local mouth=mouthPosition(t.head)
 local hit=workspace:Raycast(mouth,state.body.Position-mouth,t.params)
 if not hit or hit.Instance~=state.body then clearTrial(state);return end
 local delta=hit.Position-mouth
 state.visuals.Update(t.rig,mouth,delta.Unit,delta.Magnitude,t.width,t.tint,t.level,reduced)
 state.visuals.Animate(t.rig,now,camera.CFrame.Position,reduced,false,reduced,false,false,nil,true)
end

function View.Destroy(state)
 clearTrial(state)
 if state.owner then
  state.framed=true
  arrival(state,state.owner,nil,nil,nil,false,false,0)
 end
 if state.tick then state.tick:Destroy();state.tick=nil end
 if state.gui then state.gui:Destroy();state.gui=nil end
end
return View

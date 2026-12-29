-- This display owns no network events. Only the server can light a lamp.
local View={}
local amber=Color3.fromRGB(255,208,101)
local aqua=Color3.fromRGB(112,243,216)
local cool=Color3.fromRGB(54,86,96)

-- A portrait phone can place the sign under the objective and beyond the
-- left edge. Reuse the objective's two lines instead of covering the ring.
function View.Pocket(size,tracked,trial,ticks,hint)
 if not tracked or size.X>=550 or size.X>=size.Y or trial or ticks>=5 then return nil end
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
 return (ticks>0 and "Speaker  "..ticks.."/5" or "Gold ring · 1s").."\n"..(brief[hint] or hint)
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
 local live=not held and (mic.phase~=nil or mic.ready==true)
 button.Interactable=live;button.Selectable=live
 button.BackgroundColor3=live and Color3.fromRGB(28,97,116) or Color3.fromRGB(46,61,81)
 if held then
  text.Text="HOLD  •  Aim at the plaza speaker and hold for one second. Switch to mic to check voice levels."
  button.Text="HOLD MODE"
 elseif mic.phase then
  text.Text=mic.phase=="quiet" and "1 / 3   Stay quiet. This does not mute voice chat." or "2 / 3   Speak comfortably. No shouting needed."
  button.Text=string.format("CANCEL    •    %.1f s",math.max(0,2-(os.clock()-mic.phaseStarted)))
 else
  text.Text=mic.ready and (mic.calibrationMessage or "Tune your mic to normal speech. Beams turn off. This does not mute Roblox voice chat.") or mic.status
  button.Text=mic.ready and (mic.calibrationMessage and "CHECK AGAIN" or "SOUND CHECK   •   4 s") or "MIC UNAVAILABLE"
 end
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
 local bind=academy.gamepad and "RB / R1" or touch and (hold and "PvE" or "BEAMS") or "E"
 local low=not hold and controls.armed and mic.ready and mic.power<controls.gate.OnPower
 state.quiet=low and (state.quiet or now) or nil
 local protected=(player:GetAttribute("ProtectionEnds") or 0)>workspace:GetServerTimeNow()
 local title,hint=View.Hint(ticks,player:GetAttribute("SoundCheckHint"),hold,bind,controls.armed,active,cooldown,mic.ready,
  state.quiet and now-state.quiet>5,protected)
 if hold and controls.holdRestriction then hint=controls.holdRestriction end
 if state.trial then title="PREVIEW";hint="No damage" end
 state.pocket=View.Pocket(size,tracked and academy.idleOffer=="speaker",state.trial,ticks,hint)
 if state.pocket then state.gui.Enabled=false end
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

function View.Showcase(academy,config,data,card,label,button,current,nextStyle,short,player,controls,close,redraw)
 local state=academy.check
 local width=academy.menuContentWidth()
 local old,now=View.Pair(config.Sounds,data.level,state.look)
 if not old or state.look~=old.level then state.look=nil end
 local compare=old~=nil and (state.compare~=false or not nextStyle)
 academy.beamIllustration=academy.BeamCollection.Draw(card,label,data.level,compare and old or current,
  compare and now or nextStyle,academy.beamColor(),width,short,compare)
 local row=card(99);row.Name="BeamStudio"
 local selected=state.look and old or now
 local note=label(row,"",UDim2.new(1,-20,0,36),UDim2.fromOffset(10,1),12,aqua)
 note.TextXAlignment=Enum.TextXAlignment.Center
 note.Text=string.format("Your view  •  Lv %d this visit\nTry at the plaza speaker  •  No damage",selected.level)
 local swap=old and (state.look and now or old)
 local slot=old and 1/3 or 1
 local function add(name,title,index,callback)
  local b=button(row,name,title,UDim2.new(slot,-12,0,44),UDim2.new(slot*index,6,0,43),callback)
  b.TextSize=width<410 and 12 or 14;b.TextWrapped=true
  return b
 end
 local sample=add("TryBeam","TRY LV "..selected.level,0,function()
  local head,params=available(state.body,player)
  if not head then
   note.Text="Face the gold speaker by the fountain.\nStand 6–29 studs away."
   return
  end
  if not controls or controls.attack or data.testBeamActive or player:GetAttribute("SustainedActive") then
   note.Text="Finish your current beam first."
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
 sample.BackgroundColor3=Color3.fromRGB(24,121,117)
 if old then
  add("SwapLook","USE LV "..swap.level,1,function()
   state.look=swap~=now and swap.level or nil
   state.compare=true;redraw()
  end)
  add("CompareLook",compare and (nextStyle and "NEXT" or "REPLAY") or "COMPARE",2,function()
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
 if state.gui then state.gui:Destroy();state.gui=nil end
end
return View

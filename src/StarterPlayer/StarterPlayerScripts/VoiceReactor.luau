-- Voice Reactor presentation only. The editable design is maintained separately.
-- Input is the existing normalized mic envelope, NOT decibels or frequency bands.
-- Never starts capture, changes voice eligibility, or sends a remote.
local Reactor={}
Reactor.Theme={Panel=Color3.fromRGB(18,33,66),Well=Color3.fromRGB(8,16,34),Edge=Color3.fromRGB(101,159,241),Text=Color3.fromRGB(239,247,247),Quiet=Color3.fromRGB(71,110,155),Cyan=Color3.fromRGB(101,230,234),Violet=Color3.fromRGB(183,149,255)}
function Reactor.Power(value)
 if type(value)~="number" or value~=value then return 0 end
 return math.clamp(value,0,1)
end
function Reactor.CompactPortrait(width,height,touch)
 return touch and type(height)=="number" and height>width and width>=344 and width<452
end
function Reactor.CompactLandscape(width,height,touch,gamepad)
 return touch and not gamepad and width>height and width<900 and height<450
end
function Reactor.Layout(width,touch,height)
 local wide=width>=1100 and not touch
 if Reactor.CompactPortrait(width,height,touch) then
  -- Keep the passive meter out of the two bottom corner control lanes.
  return width-222,84
 end
 return wide and 300 or math.min(230,math.max(140,width-28)),wide and 96 or 84
end
function Reactor.InputStatus(mic,serverReady,compact,gamepad,wideAccess)
 if not mic.ready then
  local input=mic.input
  if input and input.Parent then
   if input.Active==false then return wideAccess and "Mic inactive · Check Roblox Voice" or "Mic inactive","MIC INACTIVE\nCheck Roblox Voice" end
   if mic.signalUnavailable then return wideAccess and "No mic signal · Check your input" or "No mic signal","NO MIC SIGNAL\nCheck your input" end
  elseif mic.eligible then
   if mic.missingInput then
    return wideAccess and "No mic · Check Roblox Voice" or gamepad and "Check Roblox Voice" or compact and "No mic · check Voice" or "No Roblox mic · check Voice","NO MIC INPUT\nCheck Roblox Voice"
   end
   return gamepad and "Check Roblox Voice" or "Waiting for mic input","BEAMS OFF\nWaiting for mic input"
  end
 end
 if not mic.ready or serverReady~=true then
  return compact and "Connecting mic" or "Connecting microphone…","BEAMS OFF\nConnecting microphone"
 end
end
function Reactor.IsInterrupted(interrupted,sequence)
 return type(interrupted)=="number" and interrupted==sequence
end
function Reactor.CooldownStatus(remaining,needsQuiet,compact,interrupted,sequence)
 if Reactor.IsInterrupted(interrupted,sequence) then
  return string.format(compact and "Interrupted · %.1fs" or "Beam interrupted · %.1fs",remaining)
 end
 return string.format(needsQuiet and "Cooldown %.1fs · go quiet" or "Cooldown %.1fs",remaining)
end
function Reactor.Status(defaultText,eligibilityHint,off,width,height,touch)
 if eligibilityHint then return eligibilityHint end
 local compact=Reactor.CompactPortrait(width,height,touch)
 if off then
  return compact and "BEAMS OFF\nVoice chat unchanged" or "BEAMS OFF · TALK FREELY\nVoice chat is unchanged"
 end
 return defaultText
end
function Reactor.new(parent)
 local theme=Reactor.Theme
 local function frame(name,size,position,color,container)
  local f=Instance.new("Frame");f.Name=name;f.Size=size;f.Position=position;f.BackgroundColor3=color;f.BorderSizePixel=0;f.Active=false;f.Selectable=false;f.Interactable=false;f.Parent=container
  return f
 end
 local root=frame("MicPower",UDim2.fromOffset(230,84),UDim2.new(.5,-115,1,-96),theme.Panel,parent)
 root.Active=false
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=root
 local stroke=Instance.new("UIStroke");stroke.Color=theme.Edge;stroke.Thickness=1;stroke.Parent=root
 local text=Instance.new("TextLabel");text.Name="Status";text.BackgroundTransparency=1;text.Position=UDim2.fromOffset(10,4);text.Size=UDim2.new(1,-20,0,40);text.Font=Enum.Font.GothamMedium;text.TextSize=12;text.TextColor3=theme.Text;text.TextWrapped=true;text.TextXAlignment=Enum.TextXAlignment.Left;text.Text="LIVE MIC 0%\nListening";text.Parent=root
 local well=frame("RecentAmplitude",UDim2.new(1,-20,0,24),UDim2.new(0,10,1,-32),theme.Well,root)
 well.ClipsDescendants=true
 local bars={};local history={}
 for i=1,28 do
  history[i]=0
  local bar=frame("Sample"..i,UDim2.new(1/28,-3,0,2),UDim2.fromScale((i-1)/28,.5),theme.Quiet,well)
  bar.AnchorPoint=Vector2.new(0,.5);bars[i]=bar
 end
 -- Retain the existing threshold/progress track as a truthful instantaneous input cue.
 local track=frame("Track",UDim2.new(1,-20,0,3),UDim2.new(0,10,1,-5),theme.Well,root)
 local fill=frame("Fill",UDim2.fromScale(0,1),UDim2.new(),theme.Edge,track)
 local reactor={root=root,text=text,fill=fill,track=track,bars=bars,history=history,elapsed=0}
 function reactor:DockTrack(button)
  local targetParent=button or root
  if track.Parent==targetParent then return end
  -- The Cast face owns the live input rail. Its lower rail still shows attack/cooldown time.
  track.Position=button and UDim2.fromOffset(10,3) or UDim2.new(0,10,1,-5)
  track.Parent=targetParent
 end
 local heights=table.create(#bars,2)
 local lastPower,lastReduced,lastEnabled=0,false,false
 local samplesToClear=0
 function reactor:Step(power,dt,reduced,enabled)
  power=Reactor.Power(power)
  reduced=not not reduced;enabled=not not enabled
  local powerChanged=power~=lastPower
  if powerChanged then self.fill.Size=UDim2.fromScale(power,1) end
  self.elapsed+=math.clamp(type(dt)=="number" and dt==dt and dt or 0,0,.2)
  local sampled=self.elapsed>=.04
  if sampled then
   self.elapsed=0
   -- Keep advancing until the last nonzero sample has left the display.
   sampled=power>0 or samplesToClear>0
   if sampled then
    table.remove(self.history,1);table.insert(self.history,power)
    samplesToClear=power>0 and #bars or samplesToClear-1
   end
  end
  -- Normal motion changes on history samples. Reduced motion follows current input.
  local geometryChanged=reduced~=lastReduced or (reduced and powerChanged or not reduced and sampled)
  local paletteChanged=enabled~=lastEnabled
  if geometryChanged or paletteChanged then
   for i,bar in ipairs(self.bars) do
    if geometryChanged then
     local amplitude=reduced and power or self.history[i]
     local height=2+amplitude*20
     if height~=heights[i] then
      bar.Size=UDim2.new(1/28,-3,0,height)
      heights[i]=height
     end
    end
    if paletteChanged then bar.BackgroundColor3=enabled and (i<=18 and theme.Cyan or theme.Violet) or theme.Quiet end
   end
  end
  lastPower,lastReduced,lastEnabled=power,reduced,enabled
 end
 return reactor
end
return Reactor

-- Owner-local pitch marks. The server still validates the beam and owns
-- the impulse, cone collision, score, clock and moving target.
local Shot=require(game:GetService("ReplicatedStorage").Shared.SoccerShot)
local Guide={}
local V,cf,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local ink,mint,gold,ivory=rgb(19,43,48),rgb(61,235,191),rgb(255,198,76),rgb(255,246,213)
local sides=16
local function marker(folder,name,color)
 local p=Instance.new("Part")
 p.Name=name;p.Anchored=true;p.CanQuery=false;p.CanTouch=false;p.CanCollide=false;p.CastShadow=false
 p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.Parent=folder
 return p
end
local function strip(track,name,color,width,height)
 local f=Instance.new("Frame")
 f.Name=name;f.AnchorPoint=Vector2.new(.5,.5);f.Size=UDim2.fromOffset(width,height)
 f.BorderSizePixel=0;f.BackgroundColor3=color;f.ZIndex=track.ZIndex+2
 f.Active=false;f.Selectable=false;f.Interactable=false;f.Parent=track
 return f
end
local function build(track,goal)
 local v={ring={},arrows={},goal=goal,original=goal.LocalTransparencyModifier}
 local folder=Instance.new("Folder");folder.Name="NickShotGuide"
 v.folder=folder
 for i=1,sides do v.ring[i]=marker(folder,"ScoringArc",i%4==0 and ivory or mint) end
 for i=1,8 do
  local arm=marker(folder,"LineOfPlay",ivory)
  arm.Size=V(.22,.07,1.38);v.arrows[i]=arm
 end
 local anchor=marker(folder,"ActiveGate",mint);anchor.Size=V(.2,.2,.2);anchor.Transparency=1
 v.anchor=anchor
 local gui=Instance.new("BillboardGui")
 gui.Name="GateInfo";gui.Size=UDim2.fromOffset(158,44);gui.MaxDistance=130
 gui.StudsOffsetWorldSpace=V(0,4.3,0);gui.LightInfluence=0;gui.Parent=anchor
 local label=Instance.new("TextLabel");label.Name="Instruction";label.Size=UDim2.fromScale(1,1)
 label.Font=Enum.Font.GothamBold;label.TextSize=13;label.TextColor3=ivory
 label.BackgroundColor3=ink;label.BackgroundTransparency=.06;label.BorderSizePixel=0;label.Parent=gui
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=label
 local edge=Instance.new("UIStroke");edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 edge.Thickness=2;edge.Color=mint;edge.Parent=label
 v.label=label
 local band=strip(track,"SoftShot",gold,1,5);band.BackgroundTransparency=.34
 v.band=band
 v.start=strip(band,"Min",gold,2,8);v.start.Position=UDim2.fromScale(0,.5)
 v.stop=strip(band,"Max",gold,2,8);v.stop.Position=UDim2.fromScale(1,.5)
 v.aim=strip(track,"SuggestedShot",ivory,3,8);v.aim.ZIndex=track.ZIndex+5
 goal.LocalTransparencyModifier=1
 folder.Parent=workspace
 return v
end
local function retire(self)
 local v=self.view
 if not v then return end
 if v.goal.LocalTransparencyModifier==1 then v.goal.LocalTransparencyModifier=v.original end
 if v.caption and v.caption.Parent and v.caption.Text==v.cue then v.caption.Text=v.savedCaption end
 v.folder:Destroy();v.band:Destroy();v.aim:Destroy()
 self.view=nil
end
local function layout(v,course,phase,stage,ball,goal,y,onset,gain)
 local radius=Shot.Radius(phase,stage)
 local center=V(goal.X,y+.085,goal.Z)
 local source=V(ball.X,y+.075,ball.Z)
 local low,high,step,power,bend=Shot.Guide(course,phase,stage,ball,goal,onset,gain)
 v.low=low;v.high=high
 v.band.Position=UDim2.fromScale((low+high)/2,.5)
 v.band.Size=UDim2.new(high-low,0,0,5)
 v.aim.Visible=power~=nil
 if power then v.aim.Position=UDim2.fromScale(power,.5) end
 v.anchor.CFrame=cf(center)
 local title=(phase=="Dribble" and "GATE "..stage.."/4" or "TARGET "..stage.."/5")
 if phase=="Targets" and stage>=4 then title..=" · MOVING"
 elseif power and power<=high then title..=" · SOFT SHOT" end
 local advice=if not power then "Find a clear angle"
  else string.format("Match mic to %.0f%%",power*100)
 v.label.Text=title.."\n"..advice
 -- Centreline follows the real scoring radius, including the smaller
 -- moving targets. The arrows lead from the ball, never the avatar.
 for i,p in v.ring do
  local t=i*math.pi*2/sides
  p.Size=V(2*radius*math.tan(math.pi/sides),.08,i%4==0 and .58 or .30)
  p.CFrame=cf(center)*CFrame.Angles(0,t,0)*cf(0,0,radius)
 end
 local length=step and step.Magnitude or 0
 local count=math.clamp(math.floor((length-1)/4),0,4)
 v.cue=count>0 and (bend and "Aim ball along gold arrows" or "Aim ball along arrows") or "Aim through your ball"
 if v.caption and v.caption.Text~=v.cue then v.caption.Text=v.cue end
 local axis=count>0 and CFrame.lookAt(source,source+step)
 for i,p in v.arrows do
  local j=math.ceil(i/2)
  if j>count then p.Transparency=1;continue end
  local sign=i%2==1 and 1 or -1
  p.Transparency=.02;p.Color=bend and gold or ivory
  p.CFrame=axis*cf(.46*sign,0,-1.2-(length-2)*j/count)*CFrame.Angles(0,.75*sign,0)
 end
end
function Guide.new(player,track,config)
 local self={elapsed=1,course=config.CompactCity and config.CityLayout.Soccer}
 local key="SoccerAttempt_"..player.UserId
 function self:Step(dt,data,power,visible,onset)
  if self.dead or not visible or data.activeQuest~="nick" or config.ResonanceLayout then
   retire(self);self.elapsed=1;return
  end
  self.elapsed+=dt
  if self.elapsed<.05 then return end
  self.elapsed=0
  local world=workspace:FindFirstChild("ScreamSimulatorWorld")
  local model=world and world:FindFirstChild(key)
  local phase=model and model:GetAttribute("Phase")
  local stage=model and model:GetAttribute("Stage")
  local y=model and model:GetAttribute("PitchSurface")
  local ball=model and model:FindFirstChild("ChallengeBall")
  local goal=model and model:FindFirstChild("Target")
  if not ball or not goal or model:GetAttribute("OwnerUserId")~=player.UserId
   or (phase~="Dribble" and phase~="Targets") or type(stage)~="number" or type(y)~="number" then
   retire(self);return
  end
  if self.view and (self.view.goal~=goal or self.view.source~=ball) then retire(self) end
  if not self.view then self.view=build(track,goal) end
  local v=self.view
  v.source=ball
  if not v.caption or not v.caption.Parent then
   local panel=ball:FindFirstChild("ChallengeCaption")
   v.caption=panel and panel:FindFirstChildOfClass("TextLabel")
   if v.caption then
    v.savedCaption=v.caption.Text
    if v.cue then v.caption.Text=v.cue end
   end
  end
  local gain=math.clamp(data.gearMultiplier or ((data.amplifierEquipped and 1.12 or 1)*(data.megaphoneEquipped and 1.06 or 1)),1,1.32)
  if v.stage~=stage or v.phase~=phase or v.onset~=onset or v.gain~=gain or v.y~=y
   or (v.ball-ball.Position).Magnitude>.14 or (v.target-goal.Position).Magnitude>.04 then
   v.stage=stage;v.phase=phase;v.onset=onset;v.gain=gain;v.y=y
   v.ball=ball.Position;v.target=goal.Position
   layout(v,self.course,phase,stage,v.ball,v.target,y,onset,gain)
  end
  local soft=power>=v.low and power<=v.high
  if v.soft~=soft then v.soft=soft;v.band.BackgroundColor3=soft and mint or gold end
 end
 function self:Destroy()
  self.dead=true;retire(self)
 end
 return self
end
return Guide

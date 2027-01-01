-- Shared, server-simulated beach activity. Hits arrive only after normal mic-cast
-- validation; this module never creates attacks, rewards, or client-owned physics.
local Run=game:GetService("RunService")
local Rules=require(script.Parent.CombatRules)
local Config=require(game:GetService("ReplicatedStorage").Shared.Config)
local Coast=require(game:GetService("ReplicatedStorage").Shared.CoastRules)
local compact=Config.CompactCity and Config.CityLayout.Volley
local Volley={}
local V=Vector3.new
local serve=compact and compact.serve or V(-50,4,489)
local boardPosition=compact and compact.board or V(-75,5,484)
local minimum=compact and compact.min or V(-70,0,479)
local maximum=compact and compact.max or V(-30,0,531)
local playerMinimum=compact and compact.playerMin or V(-77,0,472)
local playerMaximum=compact and compact.playerMax or V(-23,0,538)
local netZ=compact and compact.netZ or 505
local netMinX=compact and compact.netMinX or -70
local netMaxX=compact and compact.netMaxX or -30
local minimumCrossingHeight=compact and compact.minimumCrossingHeight or 10.2
local floorBallY=compact and compact.floorBallY or 2.1
local gameState
local cyan,amber,deep=Color3.fromRGB(73,239,223),Color3.fromRGB(255,191,63),Color3.fromRGB(17,40,64)
local function landingRing(model)
 local pad=Instance.new("Part")
 pad.Name="PredictedLanding";pad.Anchored=true;pad.Transparency=1;pad.Size=V(5,.05,5)
 pad.CanCollide=false;pad.CanTouch=false;pad.CanQuery=false;pad.CastShadow=false;pad.Parent=model
 local surface=Instance.new("SurfaceGui")
 surface.Name="Landing";surface.Face=Enum.NormalId.Top;surface.CanvasSize=Vector2.new(128,128)
 surface.Active=false;surface.LightInfluence=0;surface.Enabled=false;surface.Parent=pad
 for index,width in {118,110,96,87,23,14} do
  local circle=Instance.new("Frame");circle.Name="Ring"..index
  circle.AnchorPoint=Vector2.new(.5,.5);circle.Position=UDim2.fromScale(.5,.5)
  circle.Size=UDim2.fromOffset(width,width);circle.BackgroundTransparency=1
  local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=circle
  local edge=Instance.new("UIStroke");edge.Thickness=index==2 and 10 or 6
  edge.Color=index==2 and cyan or index==6 and amber or deep;edge.Parent=circle
  circle.Parent=surface
 end
 return pad,surface
end
local function label(state,text)
 state.label.Text=text
 state.model:SetAttribute("Rally",state.rally)
 state.model:SetAttribute("BestRally",state.best)
 state.model:SetAttribute("Phase",state.phase)
 state.model:SetAttribute("DuoReturns",state.duo and math.max(0,state.rally-1) or nil)
end
local function reset(state)
 state.position=serve;state.velocity=V(0,0,0);state.phase="Ready";state.rally=0;state.crossed=false
 state.duo=nil;state.first=nil;state.second=nil;state.last=nil
 state.prompt.Enabled=compact~=nil;state.ring.Enabled=false
 state.label.BackgroundColor3=deep;state.ball.Color=amber
 state.ball.Position=serve
 label(state,"MIC VOLLEY   /   BEST "..state.best.."\nBeam the ball for free play\nOr select Duo, then serve")
end
local function fault(state,reason)
 state.ring.Enabled=false
 state.phase="Resetting";state.resetAt=os.clock()+3;state.velocity=V(0,0,0)
 label(state,reason.." · RALLY "..state.rally.."\nBest "..state.best.." · next serve in 3s")
end
function Volley.Start(parent)
 if gameState then
  if gameState.connection then gameState.connection:Disconnect() end
  gameState.model:Destroy()
 end
 local model=Instance.new("Model");model.Name="BeachVolley";model.Parent=parent
 local ball=Instance.new("Part");ball.Name="VolleyBall";ball.Shape=Enum.PartType.Ball;ball.Size=V(2.2,2.2,2.2);ball.Color=Color3.fromRGB(250,205,84);ball.Material=Enum.Material.SmoothPlastic;ball.Anchored=true;ball.CanCollide=false;ball.CanTouch=false;ball.CanQuery=false;ball.Parent=model
 local board=Instance.new("Part");board.Name="CourtReadout";board.Size=V(.1,.1,.1);board.Position=boardPosition;board.Anchored=true;board.Transparency=1;board.CanCollide=false;board.CanTouch=false;board.CanQuery=false;board.CastShadow=false;board.Parent=model
 local gui=Instance.new("BillboardGui");gui.Size=UDim2.fromOffset(230,66);gui.AlwaysOnTop=false;gui.Parent=board
 local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.BackgroundColor3=Color3.fromRGB(25,48,51);text.BackgroundTransparency=.12;text.TextColor3=Color3.fromRGB(255,239,205);text.TextSize=13;text.Font=Enum.Font.GothamMedium;text.TextWrapped=true;text.Parent=gui
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=text
 local stroke=Instance.new("UIStroke");stroke.Name="ReadoutStroke";stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Color=Color3.fromRGB(235,190,105);stroke.Thickness=1;stroke.Transparency=.4;stroke.Parent=text
 gui.MaxDistance=72;gui.StudsOffsetWorldSpace=V(0,4,0)
 local pad,ring=landingRing(model)
 local prompt=Instance.new("ProximityPrompt")
 prompt.ActionText="Duo · 3 returns";prompt.ObjectText="Mic Volley · serve next"
 prompt.MaxActivationDistance=10;prompt.RequiresLineOfSight=false;prompt.HoldDuration=.25
 prompt.Parent=board
 local state={model=model,ball=ball,label=text,best=0,pad=pad,ring=ring,prompt=prompt}
 gameState=state;reset(state)
 -- Arming is local to the next serve by that player and never reserves
 -- the shared court. A partner joins by returning from the opposite side.
 prompt.Triggered:Connect(function(player)
  local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  if not compact or state.phase~="Ready" or not root or (root.Position-board.Position).Magnitude>11 then return end
  player.Character:SetAttribute("VolleyDuoUntil",workspace:GetServerTimeNow()+25)
 end)
 state.connection=Run.Heartbeat:Connect(function(dt)
  if not model.Parent then state.connection:Disconnect();return end
  if state.phase=="Resetting" then if os.clock()>=state.resetAt then reset(state) end;return end
  if state.phase~="Playing" then return end
  dt=math.min(dt,.1)
  local old=state.position
  local position=old+state.velocity*dt+V(0,-.5*state.gravity*dt*dt,0)
  state.velocity+=V(0,-state.gravity*dt,0)
  local crossed=(old.Z<netZ and position.Z>=netZ) or (old.Z>netZ and position.Z<=netZ)
  if crossed then
   local alpha=(netZ-old.Z)/(position.Z-old.Z)
   local crossingX=old.X+(position.X-old.X)*alpha
   if crossingX<netMinX or crossingX>netMaxX then
    fault(state,"Out of bounds")
   elseif old.Y+(position.Y-old.Y)*alpha<minimumCrossingHeight then
    fault(state,"Net hit")
   elseif not state.crossed then
    state.crossed=true;state.rally+=1;state.best=math.max(state.best,state.rally)
    if state.duo and state.rally==4 then
     fault(state,"DUO CLEARED · 3/3")
     text.BackgroundColor3=Color3.fromRGB(11,96,79)
    else
     label(state,(state.duo and "DUO   /   "..(state.rally-1).." OF 3 RETURNS" or "MIC VOLLEY · RALLY "..state.rally)
      .."\nAim at the descending ball\nSoft = short   /   Strong = deep")
    end
   end
  end
  if state.phase=="Playing" then
   if position.X<minimum.X or position.X>maximum.X or position.Z<minimum.Z or position.Z>maximum.Z then fault(state,"Out of bounds")
   elseif position.Y<=floorBallY then position=V(position.X,floorBallY,position.Z);fault(state,"Ball landed") end
  end
  state.position=position
  ball.CFrame=CFrame.new(position)*CFrame.Angles(os.clock()*2,0,os.clock())
 end)
 return model
end
function Volley.Hit(player,origin,direction,length,width,power)
 local state=gameState
 if not state or not state.model.Parent or state.phase=="Resetting" then return false end
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 if not root or not humanoid or humanoid.Health<=0 or root.Position.X<playerMinimum.X or root.Position.X>playerMaximum.X
  or root.Position.Z<playerMinimum.Z or root.Position.Z>playerMaximum.Z or (root.Position-state.position).Magnitude>35 then return false end
 if not Rules.InBeam(origin,direction,state.position,length,width,1.1) then return false end
 local flat=V(direction.X,0,direction.Z)
 if flat.Magnitude<.05 then return false end
 local id=player.UserId
 if state.phase=="Ready" and (character:GetAttribute("VolleyDuoUntil") or 0)>workspace:GetServerTimeNow() and direction.Z>0 and root.Position.Z<netZ then
  state.duo=id;character:SetAttribute("VolleyDuoUntil",nil)
 end
 if not Coast.CanReturn(state,id,root.Position.Z,direction.Z,netZ) then return false end
 if state.duo then
  if not state.first then state.first=id elseif not state.second then state.second=id end
  state.last=id
  state.ball.Color=id==state.first and cyan or amber
 end
 local landing
 state.velocity,state.gravity,landing=Coast.Shot(state.position,flat,power,netZ,floorBallY,state.duo)
 state.prompt.Enabled=false
 local inside=landing.X>=minimum.X and landing.X<=maximum.X and landing.Z>=minimum.Z and landing.Z<=maximum.Z
 state.ring.Enabled=inside
 if inside then state.pad.Position=V(landing.X,floorBallY-.81,landing.Z) end
 state.phase="Playing";state.crossed=false
 label(state,(state.duo and "DUO   /   "..math.max(0,state.rally-1).." OF 3 RETURNS" or "MIC VOLLEY · RALLY "..state.rally)
  ..(inside and "\nMove behind the ring" or "\nHeading out · return early").."\nAim back across the net")
 return true
end
return Volley

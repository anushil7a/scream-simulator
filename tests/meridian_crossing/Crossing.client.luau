do
 if game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0 then
  Run:BindToRenderStep("MeridianWalkFixture",Enum.RenderPriority.Input.Value+5,function()
   local target=p:GetAttribute("MeridianWalkTo")
   local character=p.Character
   if not target or not character then return end
   local root=character:FindFirstChild("HumanoidRootPart")
   local humanoid=character:FindFirstChildOfClass("Humanoid")
   if not root or not humanoid then return end
   local offset=(target-root.Position)*Vector3.new(1,0,1)
   humanoid:Move(offset.Magnitude>.45 and offset.Unit or Vector3.zero,false)
  end)
  task.spawn(function()
   local probe=remotes:WaitForChild("MeridianReentryLabels",35)
   if not probe then return end
   probe:FireServer("ready")
   local deadline=os.clock()+32
   repeat task.wait(.04) until probe:GetAttribute("ShotAt") or os.clock()>=deadline
   local shot=probe:GetAttribute("ShotAt")
   if not shot then return end
   local layout=require(RS.Shared.CompactLayout)
   local center=layout.MasterArenaCenter
   local edgeZ=assert(probe:GetAttribute("GardenEdgeZ"))
   local samples={}
   local function position(player)
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local d=root.Position-center
    return {x=d.X,y=d.Y,z=d.Z,signedDistance=edgeZ-root.Position.Z}
   end
   local other
   for _,player in ipairs(game.Players:GetPlayers()) do if player~=p then other=player end end
   while not probe:GetAttribute("ReadoutDone") and #samples<48 do
    local t=workspace:GetServerTimeNow()-shot
    local camera=workspace.CurrentCamera
    if t>=-.5 and camera and zone.Parent then
     local pos,size,view=zone.AbsolutePosition,zone.AbsoluteSize,camera.ViewportSize
     table.insert(samples,{seconds=t,text=zone.Text,visible=zone.Visible and zone.Parent==gui and gui.Enabled,fit=zone.TextFits,
      onScreen=pos.X>=0 and pos.Y>=0 and pos.X+size.X<=view.X and pos.Y+size.Y<=view.Y,
      bounds={pos.X,pos.Y,size.X,size.Y},viewport={view.X,view.Y},
      own=position(p),other=other and position(other)})
    end
    task.wait(.125)
   end
   probe:FireServer("samples",samples)
   Run:UnbindFromRenderStep("MeridianWalkFixture")
  end)
  task.spawn(function()
   local probe=remotes:WaitForChild("MeridianReentryLabels",35)
   if not probe then return end
   local limit=os.clock()+34
   repeat task.wait(.05) until probe:GetAttribute("ShotAt") or os.clock()>=limit
   if probe:GetAttribute("AttackerId")~=p.UserId or not probe:GetAttribute("ShotAt") then return end
   assert(sustainedControl,"meridian fixture needs production automatic voice")
   mic:Destroy()
   mic.ready=true
   local defender
   for _,player in ipairs(game.Players:GetPlayers()) do
    if player~=p then defender=player;break end
   end
   local nativeAimRay=aimRay
   aimRay=function()
    local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    if not root then return nativeAimRay() end
    local origin=previewAttackOrigin(root)
    local target=defender and defender.Character and defender.Character:FindFirstChild("HumanoidRootPart")
    if not target or (target.Position-origin).Magnitude<.01 then return nativeAimRay() end
    return Ray.new(origin,(target.Position-origin).Unit),nil,nil,target.Position
   end
   Run:BindToRenderStep("MeridianReentryFixture",Enum.RenderPriority.First.Value,function()
    windowFocused=true -- Both Studio client windows cannot have OS focus together.
   end)
   local beganAt=probe:GetAttribute("ShotAt")
   repeat
    sustainedControl:SetArmed(true)
    task.wait(.05)
   until workspace:GetServerTimeNow()>=beganAt
   mic.power=.65
   task.wait(3.98)
   mic.power=0
   task.wait(.55)
   sustainedControl:SetArmed(false)
   Run:UnbindFromRenderStep("MeridianReentryFixture")
  end)
 end
end

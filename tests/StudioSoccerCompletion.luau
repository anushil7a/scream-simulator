-- Supply the actual Soccer service from ordinary Bootstrap in disposable Play.
-- Synthetic aim/actor positioning at >=4-second shot intervals, not live mic/input proof.
return function(Soccer,livePlayer,isComplete)
 assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0 and game.GameId==0,"Local Studio only")
 local V=Vector3.new
 local actor=livePlayer and livePlayer.Character or Instance.new("Model")
 local original=livePlayer and actor:GetPivot()
 local root
 if livePlayer then root=actor.HumanoidRootPart else
  actor.Name="SoccerCompletionActor";actor.Parent=workspace
  root=Instance.new("Part");root.Name="HumanoidRootPart";root.Anchored=true;root.CanCollide=false;root.Parent=actor
  local humanoid=Instance.new("Humanoid");humanoid.Parent=actor
 end
 local player=livePlayer or {UserId=-903,DisplayName="Completion audit",Character=actor}
 local attemptName="SoccerAttempt_"..player.UserId
 local completed,failed,shots=0,0,0
 local messages={}
 local phase,stage,detour,previousGate
 local ok,err=xpcall(function()
  if not livePlayer then Soccer.Start(player,function(message) table.insert(messages,message);workspace:SetAttribute("SoccerCompletionProgress",message) end,function() completed+=1 end,function() failed+=1 end) end
  local attempt=assert(workspace.ScreamSimulatorWorld:FindFirstChild(attemptName),"Missing court attempt")
  local origin=attempt.ChallengeBall.Position
  for i=1,3 do
   local point=attempt["LostTrainingBall"..i].Position
   actor:PivotTo(CFrame.new(point+V(0,2,0)))
   assert(Soccer.Collect(player,i),"Collection failed")
  end
  actor:PivotTo(CFrame.new(origin+V(0,2,0)))
  local deadline=os.clock()+200
  while Soccer.Status(player) and os.clock()<deadline do
   local status=Soccer.Status(player)
   local model=workspace.ScreamSimulatorWorld:FindFirstChild(attemptName)
   assert(model,"Active attempt missing")
   local currentStage=tonumber(status.detail:match("(%d+)/"))+1
   local ball=model.ChallengeBall.Position
   local destination=model.Target.Position
   if phase~=status.phase or stage~=currentStage then
    phase=status.phase;stage=currentStage;detour=nil
    if phase=="Dribble" then
     -- Approach gate one along the starting column, then turn at each previous gate's row.
     detour=previousGate and V(destination.X,origin.Y,previousGate.Z) or V(origin.X,origin.Y,destination.Z)
     previousGate=destination
    end
   end
   if detour and (detour-ball).Magnitude<6 then detour=nil end
   destination=detour or destination
   local delta=destination-ball
   if delta.Magnitude>.01 then
    local direction=delta.Unit
    local power=math.clamp((delta.Magnitude*1.07-12)/34,.08,1)
    Soccer.Hit(player,ball-direction*5,direction,30,4,power);shots+=1
   end
   task.wait(4.05)
  end
  if livePlayer then completed=isComplete() and 1 or 0 end
  assert(completed==1 and failed==0,"Course did not complete: completed="..completed..", failed="..failed)
  assert(Soccer.Status(player)==nil and not workspace.ScreamSimulatorWorld:FindFirstChild(attemptName),"Completed attempt leaked")
  Soccer.Hit(player,origin,V(1,0,0),30,4,1);task.wait(.2)
  assert(completed==1,"Completion repeated")
 end,debug.traceback)
 Soccer.Cancel(player);if livePlayer then actor:PivotTo(original);root.AssemblyLinearVelocity=Vector3.zero else actor:Destroy() end
 return {passed=ok,error=not ok and tostring(err) or nil,completed=completed,failed=failed,shots=shots,messages=messages}
end

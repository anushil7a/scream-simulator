task.spawn(function()
 local result={base=meridianCommit,samples={},clients={}}
 local function finish(ok,err)
  if meridianDone then return end
  meridianDone=true
  meridianObservation=nil
  result.ok=ok
  result.error=err and tostring(err) or nil
  local encoded=game:GetService("HttpService"):JSONEncode(result)
  meridianTest:EndTest(encoded)
 end
 local function waitFor(fn,seconds,label)
  local deadline=os.clock()+seconds
  repeat local found=fn();if found then return found end;task.wait(.04) until os.clock()>deadline
  error("Timeout waiting for "..label)
 end
 local function point(v) return {v.X,v.Y,v.Z} end
 local ok,err=xpcall(function()
  assert(localFixture and game.GameId==0 and game.PlaceId==0)
  local layout=require(ReplicatedStorage.Shared.CompactLayout)
  local center,radius=layout.MasterArenaCenter,layout.MasterArenaRadius
  local approach=layout.MeridianApproach
  assert(center and radius==58 and approach,"missing restored Garden PvP overlay")
  local entryX=approach.position.X
  local edgeZ=approach.position.Z+approach.size.Z/2
  result.placeId,result.gameId=game.PlaceId,game.GameId
  result.center,result.radius,result.edgeZ=point(center),radius,edgeZ
  local players=waitFor(function()
   local list=Players:GetPlayers()
   if #list~=2 then return end
   for _,player in ipairs(list) do if not sessions[player] or not parts(player) then return end end
   return list
  end,24,"two real local players")
  table.sort(players,function(a,b) return a.Name<b.Name end)
  local attacker,defender=players[1],players[2]
  local ac,ar,ah=parts(attacker)
  local dc,dr,dh=parts(defender)
  local sa,sd=sessions[attacker],sessions[defender]
  assert(not sa.canSave and not sd.canSave and sa.data.level==1 and sd.data.level==1)
  local function at(z)
   return Vector3.new(entryX,center.Y+3.4,edgeZ+z)
  end
  local startA,startD,finishD=at(15),at(6),at(-7)
  assert(Config.InMeridianBowl(startA) and Config.InMeridianBowl(startD))
  assert(Config.InArena(at(.6)) and not Config.InMeridianBowl(at(.6)),"Garden combat must continue outside the Bowl rim")
  local probe=Instance.new("RemoteEvent")
  probe.Name="MeridianReentryLabels"
  local ready={}
  probe:SetAttribute("AttackerId",attacker.UserId)
  probe:SetAttribute("GardenEdgeZ",edgeZ)
  probe.OnServerEvent:Connect(function(player,kind,samples)
   local role=player==attacker and "attacker" or player==defender and "defender"
   if not role then return end
   if kind=="ready" then
    ready[role]=true
   elseif kind=="samples" and type(samples)=="table" and #samples<=48 and not result.clients[role] then
    result.clients[role]=samples
   end
  end)
  probe.Parent=remotes
  ar.Anchored=true
  dr.Anchored=true
  ar.CFrame=CFrame.lookAt(startA,startD)
  dr.CFrame=CFrame.lookAt(startD,finishD)
  result.requestedStart=point(startD)
  result.anchoredStart=point(dr.Position)
  local support=RaycastParams.new()
  support.FilterDescendantsInstances={ac,dc};support.RespectCanCollide=true
  result.lane={}
  for _,z in ipairs({15,6,1,0,-1,-4,-7}) do
   local hit=workspace:Raycast(at(z)+Vector3.new(0,3,0),Vector3.new(0,-10,0),support)
   assert(hit and math.abs(hit.Position.Y-center.Y)<.6,"unexpected lane support at "..z)
   table.insert(result.lane,{offset=z,part=hit.Instance.Name,y=hit.Position.Y})
  end
  waitFor(function() return os.clock()>=sa.protectedUntil and os.clock()>=sd.protectedUntil end,10,"spawn shields")
  assert(Config.InArena(ar.Position) and Config.InArena(dr.Position) and not Config.InArena(finishD))
  local lastHp=dh.Health
  result.startHp=lastHp
  result.level=sa.data.level
  local insideRun,outsideRun,reentryRun=0,0,0
  meridianObservation=function(player,beam,contact,now,cast)
   if player~=attacker or meridianDone or not beam then return end
   local defenderPosition,attackerPosition=dr.Position,ar.Position
   local inside=Config.InArena(defenderPosition)
   local attackerInside=Config.InArena(attackerPosition)
   local hp=dh.Health
   local hitDamage=lastHp-hp
   lastHp=hp
   local signedDistance=edgeZ-defenderPosition.Z
   local onRay=Rules.InBeam(beam.origin,beam.direction,defenderPosition,beam.length,beam.width,1)
   local unobstructed=audible(ac,beam.origin,defenderPosition,dc)
   local sequence=attacker:GetAttribute("SustainedSequence")
   table.insert(result.samples,{seconds=now-cast,sequence=sequence,attacker=point(attackerPosition),
    defender=point(defenderPosition),origin=point(beam.origin),direction=point(beam.direction),attackerHp=ah.Health,hp=hp,damage=hitDamage,signedDistance=signedDistance,
    zone=inside and "arena" or "safe",attackerZone=attackerInside and "arena" or "safe",
    aligned=onRay,clear=unobstructed,protected=now<sd.protectedUntil,
    obstruction=beam.obstruction and beam.obstruction.Instance.Name,
    contact=contact and point(contact),power=beam.power})
   if hp<=35 then
    task.defer(finish,false,"defender HP guard")
    return
   end
   if not result.moveAt then
    insideRun=inside and hitDamage>0 and insideRun+1 or 0
    if insideRun==3 then
     result.moveAt=#result.samples
     task.defer(function() dr.Anchored=false;dr:SetNetworkOwner(defender);defender:SetAttribute('MeridianWalkTo',finishD) end)
    end
   elseif not result.returnAt then
    outsideRun=not inside and hitDamage==0 and onRay and unobstructed and outsideRun+1 or 0
    if outsideRun==3 then
     result.returnAt=#result.samples
     task.defer(function() defender:SetAttribute('MeridianWalkTo',startD) end)
    end
   else
    reentryRun=inside and hitDamage>0 and reentryRun+1 or 0
    result.reentryRun=math.max(result.reentryRun or 0,reentryRun)
   end
  end
  waitFor(function() return ready.attacker and ready.defender end,12,"both ready fixture clients")
  probe:SetAttribute("ShotAt",workspace:GetServerTimeNow()+2.25)
  waitFor(function() return result.moveAt and attacker:GetAttribute("SustainedActive")==false end,11,"normal beam end")
  probe:SetAttribute("ReadoutDone",true)
  waitFor(function() return result.clients.attacker and result.clients.defender end,4,"both actual label traces")
  assert(result.moveAt==3 and result.returnAt and (result.reentryRun or 0)>=2,
   "expected three damaging baseline ticks, three safe ticks, and two damaging reentry ticks")
  for i,s in ipairs(result.samples) do
   assert(math.abs(s.defender[1]-entryX)<approach.size.X/2,"defender left the marked crossing lane")
   assert((s.signedDistance<0)==(s.zone=="arena"),"zone disagrees with marked Garden edge at sample "..i)
   assert(s.attackerZone=="arena" and s.sequence==1 and s.aligned and s.clear and not s.protected,
    "ineligible geometric/control window at sample "..i)
   assert(s.damage>=0 and s.hp>35,"unexpected HP at sample "..i)
   if s.zone=="safe" then
    assert(s.damage==0 and not s.contact,"damage/contact on the safe approach at sample "..i)
   elseif i<=3 then
    assert(s.damage>0 and s.contact,"missing baseline damage/contact at sample "..i)
   end
   if s.damage>0 then
    local hit=s.contact
    assert(hit and (Vector3.new(table.unpack(hit))-Vector3.new(table.unpack(s.defender))).Magnitude<.1,
     "damage contact does not track defender")
   end
  end
  assert(defender.Character==dc and dh.Health>35 and Config.InArena(dr.Position),"defender did not walk safely back")
  -- Treat near-boundary replication transitions as timing evidence. Require
  -- readable, semantically correct labels at stable local positions.
  local function readable(sample)
   return sample.visible and sample.fit and sample.onScreen
  end
  local attackReadable=false
  for _,sample in ipairs(result.clients.attacker) do
   if sample.own and sample.own.signedDistance< -2.5 and sample.text=="ARENA • PvP ON" and readable(sample) then
    attackReadable=true
   end
  end
  local phase=0
  for _,sample in ipairs(result.clients.defender) do
   local distance=sample.own and sample.own.signedDistance
   if distance and readable(sample) then
    if distance< -2.5 and sample.text=="ARENA • PvP ON" and phase%2==0 then phase+=1
    elseif distance>1 and sample.text=="SAFE • PvP OFF" and phase==1 then phase+=1 end
   end
  end
  result.readability={attacker=attackReadable,defenderPhase=phase}
  assert(attackReadable and phase==3,"missing visible, fitting and on-screen client labels through reentry")
 end,debug.traceback)
 finish(ok,err)
end)

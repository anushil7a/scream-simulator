-- Arcade inputs are lane requests. Only the server creates a chart,
-- advances its clock and reports a completed personal score.
local Arcade={}
local modes={precision=true,chain=true,tempo=true}

local function integer(n,limit)
 return type(n)=="number" and n>=1 and n<=limit and n%1==0
end

-- GetNetworkPing is round-trip seconds. Freeze a bounded one-way estimate
-- for both input and expiry so transient ping cannot rewind the chart.
local function compensation(p)
 local ok,rtt=pcall(function()return p:GetNetworkPing() end)
 if ok and type(rtt)=="number" and rtt>0 and rtt<math.huge then return math.min(.1,rtt*.5) end
 return 0
end

local function best(s,mode)
 return s.records and s.records:Snapshot().career[mode] or 0
end

function Arcade.new(remote,Rules,sessions,Config,parts)
 local service={}
 local random=Random.new()
 local runs,budgets={},{}
 local serial=0
 local closed=false

 local function check(p,s,run)
  if not s or not s.data or (run and (run.session~=s or run.practice~=(s.testBaseline~=nil))) then
   return "Session changed · try again"
  end
  if s.portalTransfer then return "Travel in progress" end
  if s.hallDuel or (s.hallCard and s.hallCard.phase~="result") then return "Leave the duel first" end
  if s.flight or s.echoBoard then return "Land and dismount first" end
  if s.dashRun or s.raceStart then return "Finish your race first" end
  local clock=os.clock()
  if s.testBeam or (s.voice and s.voice.capture) or (s.sustained and s.sustained.protocol.active)
   or clock<(s.knockedUntil or 0) or (s.lastTravelCombatAt and s.lastTravelCombatAt>0 and clock<s.lastTravelCombatAt+4) then
   return "Wait until combat clears"
  end
  local c,r,h=parts(p)
  if not c or c~=s.character or not r or not h or not (h.Health>0)
   or (run and (run.character~=c or run.root~=r or run.humanoid~=h)) then
   return "Wait for your character"
  end
  if not (r.Position.Magnitude<math.huge) or Config.InArena(r.Position) then return "Move outside PvP" end
  if run then
   if h.Health<run.health then return "Under attack · try again" end
   run.health=h.Health
  end
  return nil,c,r,h
 end

 local function stop(p,run,reason)
  runs[p]=nil
  if p.Parent then remote:FireClient(p,"Stop",{id=run.id,reason=reason}) end
 end

 local function report(p,run,verdict,judged)
  local state=run.state
  local packet={id=run.id,index=state.index,score=state.score,streak=state.streak,
   bestStreak=state.bestStreak,hits=state.hits,perfect=state.perfect,verdict=verdict,judged=judged}
  if not state.done then remote:FireClient(p,"Progress",packet);return end
  runs[p]=nil
  local s=run.session
  packet.practice=run.practice
  packet.best=run.best
  if not run.practice and s.records then
   s.records:Score(run.mode,state.score)
   packet.best=best(s,run.mode)
  end
  packet.newBest=packet.best>run.best
  remote:FireClient(p,"Finish",packet)
 end

 local function advance(p,run,now,lane)
  local reason=check(p,sessions[p],run)
  if reason then stop(p,run,reason);return end
  -- Subtracting Unix timestamps introduces fractional microseconds of
  -- noise at exact opening and closing edges. Judge on whole microseconds.
  local elapsed=math.round((now-run.go-run.delay)*1e6)/1e6
  if elapsed<0 then return end
  local state=run.state
  local index=state.index
  Rules.Step(state,elapsed)
  if state.index~=index or state.done then
   -- A slow frame can expire several notes. Send a single authoritative
   -- snapshot before considering a press for the next playable note.
   report(p,run,"miss",state.index-1)
   if state.done then return end
  end
  if lane and now>=run.nextPress then
   run.nextPress=now+.045
   local verdict,judged=Rules.Press(state,elapsed,lane)
   if judged then report(p,run,verdict,judged) end
  end
 end

 local function start(p,budget,mode,nonce,now)
  local function deny(reason)
   remote:FireClient(p,"Denied",{nonce=nonce,reason=reason})
  end
  if runs[p] and runs[p].nonce==nonce then return end
  if now<budget.nextStart then deny("Wait a moment and try again");return end
  budget.nextStart=now+.45
  if runs[p] then deny("Finish your current game first");return end
  local s=sessions[p]
  local reason,c,r,h=check(p,s)
  if reason then deny(reason);return end
  local seed=random:NextInteger(1,2147483646)
  local chart=Rules.Build(mode,seed)
  if not chart then deny("Game unavailable");return end
  serial+=1
  local run={session=s,character=c,root=r,humanoid=h,health=h.Health,
   id=serial,mode=mode,nonce=nonce,go=now+2.8,delay=compensation(p),nextPress=0,
   state=Rules.New(chart),practice=s.testBaseline~=nil,best=best(s,mode)}
  runs[p]=run
  remote:FireClient(p,"Start",{id=run.id,mode=mode,seed=seed,go=run.go,
   nonce=nonce,practice=run.practice,best=run.best})
 end

 local connection=remote.OnServerEvent:Connect(function(p,verb,key,...)
  if closed or not p.Parent then return end
  -- Cancellation must work even after a burst of taps exhausts the budget.
  if verb=="Quit" then
   local active=runs[p]
   if active and key==active.id and select("#",...)==0 then stop(p,active,"Game closed") end
   return
  end
  local now=workspace:GetServerTimeNow()
  local budget=budgets[p]
  if not budget then
   budget={at=now,left=10,nextStart=0}
   budgets[p]=budget
  end
  budget.left=math.min(10,budget.left+(now-budget.at)*14)
  budget.at=now
  if budget.left<1 then return end
  budget.left-=1
  local arg=...
  local count=select("#",...)
  if verb=="Start" then
   if count==1 and integer(arg,9007199254740991) and type(key)=="string" and #key<=9 and modes[key] then
    start(p,budget,key,arg,now)
   end
   return
  end
  local run=runs[p]
  if not run or key~=run.id then return end
  if verb=="Press" and count==1 and integer(arg,4) then advance(p,run,now,arg) end
 end)

 function service:Step(now)
  for p,run in runs do
   if p.Parent then advance(p,run,now) else self:Remove(p) end
  end
 end
 function service:Remove(p)
  runs[p],budgets[p]=nil,nil
 end
 function service:Destroy()
  if closed then return end
  closed=true
  connection:Disconnect()
  table.clear(runs)
  table.clear(budgets)
 end
 return service
end

return Arcade

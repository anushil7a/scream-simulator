-- Session-only, mutually accepted friendly matches. Combat resolution remains
-- in Bootstrap. No profile, inventory, purchase or reward writes in this module.
local Duels={}
local Match={}
Match.__index=Match

function Match:Inside(pos)
 local dx,dz=pos.X-self.bay.x,pos.Z-self.bay.z
 return dx*dx+dz*dz<=self.radius*self.radius and pos.Y>=0 and pos.Y<=self.ceiling
end

-- Defer placement to the service tick. A lethal damage callback can run
-- inside the sustained adapter and must never replace its live intent.
function Match:Point(p)
 if self.phase=="live" and self.score[p] then
  self.phase="scored"
  self.winner=p
 end
end

function Duels.new(env)
 local api={}
 local sessions,layout=env.sessions,env.config.ResonanceLayout
 local rules=layout.Duel
 local waiting,pairsByPlayer,occupied={},{},{}
 local serial=0
 local function nextToken()
  serial+=1
  return serial
 end
 local function send(p,card,message)
  if not sessions[p] then return end
  sessions[p].hallCard=card
  env.state(p,message)
 end
 -- The panel and the actual join/ready guard use the same first blocker.
 local function blocker(p,now,rematch)
  local s=sessions[p]
  if not s or not s.sustained then return "Waiting for your character" end
  if s.testBeam or s.testBaseline or s.flight then return "Rejoin outside Test mode" end
  if s.portalTransfer then return "Travel in progress" end
  if s.grouped or s.pveOnly then return "Leave your party first" end
  if s.hallDuel then return "Duel in progress" end
  if s.voice.capture or s.sustained.protocol.active then return "Finish your attack" end
  if s.jumpPending or s.echoBoard or now<s.dodgingUntil or now<(s.knockedUntil or 0) then return "Finish moving" end
  -- A rematch starts with a full beam cooldown in the same Hall. The
  -- separate outbound travel timer is never cleared by a duel.
  if not rematch and (now<(s.sustained.protocol.nextStart or 0)
   or now<(s.lastTravelCombatAt or -math.huge)+10) then return "Wait for combat to clear" end
  local c,r,h=env.parts(p)
  if not c or c~=s.character or r.Anchored or h.Sit or h.SeatPart or h.PlatformStand then return "Stand at safe spawn" end
  if r.Position.Y<layout.Combat.minY or r.Position.Y>layout.Combat.maxY or not layout.IsSafeApron(r.Position) then
   return "Return to cyan spawn"
  end
  if not env.eligible(s,now) then return "Mic and voice access needed" end
  return nil
 end
 local function available(p,now,rematch)
  return blocker(p,now,rematch)==nil
 end
 function api:Requirement(p,now)
  local m=pairsByPlayer[p]
  return blocker(p,now,m and m.phase=="result")
 end
 local function cardFor(m,i)
  local p,q=m.players[i],m.players[3-i]
  return {phase=m.phase,opponent=q.DisplayName,token=m.token,ready=m.ready[p]==true,
   otherReady=m.ready[q]==true,level=rules.level,round=m.round,score=m.score[p],other=m.score[q],
   active=m.bay~=nil,endsAt=m.endsAt,won=m.lastWinner==p}
 end
 local function show(m,message)
  for i,p in m.players do send(p,cardFor(m,i),message) end
 end
 local function deadline(m,now,duration)
  m.deadline=now+duration
  m.endsAt=env.clock()+duration
 end
 local function release(m,p,now)
  local s=sessions[p]
  local before=m.before[p]
  if not before then return end
  if before.locked and before.root.Parent then before.root.Anchored=false end
  if not s or s.hallDuel~=m then return end
  s.hallDuel=nil
  p:SetAttribute("DuelRing",nil)
  p:SetAttribute("DuelCentre",nil)
  s.nextDodge,s.baseDodgeReady,s.extraDodgeReady=before.nextDodge,before.baseDodge,before.extraDodge
  p:SetAttribute("DodgeReady",before.baseDisplay)
  p:SetAttribute("ExtraDodgeReady",before.extraDisplay)
  s.nextHeal=now+env.config.HealQuietSeconds
  s.sprintCharge,s.sprintLockedUntil,s.sprintRegenAt=before.stamina,before.recovery,before.regen
  s.lastDodge,s.dodgeStride,s.sprintRunning=nil,nil,false
  s.protectedUntil=0
  p:SetAttribute("ProtectionEnds",0)
  env.cancel(p,s,now)
  local c,r,h=env.parts(p)
  if c and c==before.character and r==before.root then
   h.MaxHealth=env.config.HealthForLevel(s.data.level)
   h.Health=math.min(h.MaxHealth,before.health)
   env.reset(p,s,h,r)
   c:PivotTo(env.spawn)
   env.protect(p,s)
  end
 end
 local function finish(m,now,message,offer)
  if m.bay then occupied[m.bay]=nil end
  for _,p in m.players do release(m,p,now) end
  m.bay=nil
  m.before={}
  m.token=nextToken()
  m.phase="result"
  m.ready={}
  deadline(m,now,rules.rematch)
  for i,p in m.players do
   if not offer then pairsByPlayer[p]=nil end
   local view=offer and cardFor(m,i) or nil
   local caption=message
   if offer then
    local result=view.score==view.other and "Draw" or view.score>view.other and "You win" or "Match lost"
    caption=("%s  %d–%d · Rematch in Duels & Travel"):format(result,view.score,view.other)
   end
   send(p,view,caption)
  end
 end
 function api:Remove(p,now)
  if waiting[p] then waiting[p]=nil;send(p,nil,"Duel search closed.") end
  local m=pairsByPlayer[p]
  if m then finish(m,now,m.phase~="result" and "Friendly duel ended." or nil,false) end
 end
 local function round(m,now)
  m.round+=1
  m.phase="countdown"
  deadline(m,now,rules.countdown)
  for i,p in m.players do
   local s=sessions[p]
   local c,r,h=env.parts(p)
   if not m.before[p] then
    m.before[p]={character=c,root=r,health=h.Health,stamina=s.sprintCharge,
     nextDodge=s.nextDodge,baseDodge=s.baseDodgeReady,extraDodge=s.extraDodgeReady,
     baseDisplay=p:GetAttribute("DodgeReady"),extraDisplay=p:GetAttribute("ExtraDodgeReady"),
     recovery=s.sprintLockedUntil,regen=s.sprintRegenAt}
   end
   s.hallDuel=m
   p:SetAttribute("DuelRing",m.token)
   env.cancel(p,s,now)
   env.reset(p,s,h,r)
   s.lastDodge,s.dodgeStride=nil,nil
   s.credit={}
   s.apronPrevious=nil
   s.nextHeal=math.huge
   s.sprintCharge=env.config.SprintDuration
   s.sprintRunning=false
   s.sprintLockedUntil,s.sprintRegenAt=0,0
   s.nextDodge,s.baseDodgeReady,s.extraDodgeReady=0,0,0
   s.protectedUntil=m.deadline
   p:SetAttribute("DodgeReady",0)
   p:SetAttribute("ExtraDodgeReady",0)
   p:SetAttribute("ProtectionEnds",m.endsAt)
   local field=c:FindFirstChild("SpawnProtection")
   if field then field:Destroy() end
   h.MaxHealth=env.config.HealthForLevel(m.level)
   h.Health=h.MaxHealth
   h.WalkSpeed=env.config.WalkSpeed
   local side=(i+m.round)%2==0 and -1 or 1
   local centre=Vector3.new(m.bay.x,3.8,m.bay.z)
   p:SetAttribute("DuelCentre",centre)
   m.before[p].locked=true
   r.Anchored=true
   c:PivotTo(CFrame.lookAt(centre+Vector3.new(side*rules.startOffset,0,0),centre))
  end
  show(m)
 end
 local function start(m,now)
  local rematch=m.phase=="result"
  if not (available(m.players[1],now,rematch) and available(m.players[2],now,rematch)) then
   finish(m,now,"Both players need voice and a clear spawn.",false)
   return
  end
  local best
  for _,bay in layout.Bays do
   if not occupied[bay] and (bay.x~=0 or bay.z~=0) then
    local distance=bay.x^2+(bay.z-layout.HallEntry.z)^2
    if not best or distance<best then best=distance;m.bay=bay end
   end
  end
  if not m.bay then finish(m,now,"All records busy · try again soon.",false);return end
  occupied[m.bay]=true
  m.score={[m.players[1]]=0,[m.players[2]]=0}
  m.round,m.lastWinner=0,nil
  m.token=nextToken()
  round(m,now)
 end
 function api:Request(p,command,token,now)
  local s=sessions[p]
  if not s or type(command)~="string" then return end
  local m=pairsByPlayer[p]
  if command=="leave" then
   if (m and token==m.token) or (waiting[p] and token==waiting[p].token) then self:Remove(p,now) end
   return
  end
  if now<(s.nextDuelRequest or 0) then return end
  s.nextDuelRequest=now+.25
  if command=="join" and not m and token==nil and not waiting[p] then
   local reason=blocker(p,now)
   if reason then
    send(p,nil,reason)
    return
   end
   local oldest,other
   for q,ticket in waiting do
    if ticket.deadline>now and (not oldest or ticket.token<oldest) and available(q,now) then
     oldest,other=ticket.token,q
    end
   end
   if not other then
    local ticket={token=nextToken(),deadline=now+rules.search}
    waiting[p]=ticket
    send(p,{phase="queue",token=ticket.token,endsAt=env.clock()+rules.search},"Finding a friendly rival · wait at spawn.")
    return
   end
   waiting[other]=nil
   m=setmetatable({token=nextToken(),players={other,p},phase="offer",ready={},score={},before={},
    level=rules.level,radius=layout.OuterGroove,ceiling=layout.Combat.maxY},Match)
   pairsByPlayer[other],pairsByPlayer[p]=m,m
   deadline(m,now,rules.confirm)
   show(m,"Match found · confirm in Duels & Travel.")
  elseif command=="ready" and m and token==m.token and not m.ready[p]
   and now<m.deadline and (m.phase=="offer" or m.phase=="result") then
   local reason=blocker(p,now,m.phase=="result")
   if reason then
    env.state(p,reason)
    return
   end
   m.ready[p]=true
   if m.ready[m.players[1]] and m.ready[m.players[2]] then start(m,now) else show(m) end
  end
 end
 local function advance(m,now)
  local a,b=m.players[1],m.players[2]
  if not m.bay then
   if now>=m.deadline then
    finish(m,now,m.phase=="offer" and "Ready check expired." or nil,false)
   elseif m.phase=="offer" and not (available(a,now) and available(b,now)) then
    finish(m,now,"Stay at safe spawn for a friendly match.",false)
   end
   return
  end
  local health={}
  for _,p in m.players do
   local c,r,h=env.parts(p)
   local prior=m.before[p]
   if c~=prior.character or r~=prior.root or not h or not sessions[p] or sessions[p].portalTransfer then
    finish(m,now,"Duel ended · player unavailable.",false)
    return
   end
   if not m:Inside(r.Position) then
    finish(m,now,"Duel ended · stay inside the record.",false)
    return
   end
   health[p]=h.Health
  end
  if m.phase=="countdown" and now>=m.deadline then
   m.phase="live"
   deadline(m,now,rules.duration)
   for _,p in m.players do
    m.before[p].root.Anchored=false
    m.before[p].locked=false
    sessions[p].protectedUntil=0
    p:SetAttribute("ProtectionEnds",0)
   end
   show(m)
  elseif m.phase=="live" and now>=m.deadline then
   if health[a]==health[b] then
    if m.round>=3 or (m.round==1 and health[a]==env.config.HealthForLevel(m.level)) then
     finish(m,now,nil,true)
    else
     m.lastWinner=nil
     round(m,now)
    end
    return
   end
   m:Point(health[a]>health[b] and a or b)
  end
  if m.phase=="scored" then
   m.score[m.winner]+=1
   m.lastWinner=m.winner
   m.winner=nil
   if m.score[m.lastWinner]==2 or m.round>=3 then finish(m,now,nil,true)
   else round(m,now) end
  end
 end
 function api:Step(now)
  for p,ticket in waiting do
   if now>=ticket.deadline or not available(p,now) then self:Remove(p,now) end
  end
  for p,m in pairsByPlayer do
   if p==m.players[1] then advance(m,now) end
  end
 end
 return api
end
return Duels

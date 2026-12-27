-- One authoritative simulation per solo player or party. No group key ever crosses the network.
local Service=require(script.Parent.BossService)
local Roster=require(script.Parent.PartyRoster)
local Rewards=require(script.Parent.PartyNpcRewards)
local Config=require(game:GetService("ReplicatedStorage").Shared.Config)
local Rooms={}
Rooms.__index=Rooms
local empty=table.freeze({})

-- A private delivery tree replicates only to its owner. The local renderer mounts
-- the folder in the world. Clones are for presentation, never used to resolve hits.
local function detach(room,p)
 local channel=room.channels[p]
 if channel then
  for _,b in room.service.bosses do b.views[p]=nil end
  channel:Destroy()
  room.channels[p]=nil
 end
end

local function attach(room,p)
 local gui=p:FindFirstChildOfClass("PlayerGui")
 if not gui then detach(room,p);return end
 local channel=room.channels[p]
 if channel and channel.Parent==gui then return end
 detach(room,p)
 channel=Instance.new("ScreenGui")
 channel.Name="BossDelivery"
 channel.ResetOnSpawn=false
 channel.Enabled=false
 local folder=room.service.folder:Clone()
 for _,b in room.service.bosses do b.views[p]=folder[b.spec.id] end
 folder.Parent=channel
 channel.Parent=gui
 room.channels[p]=channel
end

local function makeRoom(self)
 local service=Service.new(nil,self.callbacks)
 service.sharedCooldowns=true
 service.cooldowns=self.cooldowns
 local room={service=service,channels={},connections={},count=0}
 for _,b in service.bosses do
  b.views={}
  b.owner=room
  local function on(signal,fn)
   table.insert(room.connections,signal:Connect(fn))
  end
  on(b.model.AttributeChanged,function(key)
   local value=b.model:GetAttribute(key)
   for _,view in b.views do
    if view.Parent then view:SetAttribute(key,value) end
   end
  end)
  on(b.root:GetPropertyChangedSignal("CFrame"),function()
   local frame=b.root.CFrame
   for _,view in b.views do
    local core=view.Parent and view:FindFirstChild("Core")
    if core then core.CFrame=frame end
   end
  end)
  local function warning(child)
   if child.Name~="DodgeWarning" then return end
   local current=b.model:FindFirstChild("DodgeWarning")
   for _,view in b.views do
    if not view.Parent then continue end
    local old=view:FindFirstChild("DodgeWarning")
    if old then old:Destroy() end
    if current then current:Clone().Parent=view end
   end
  end
  on(b.model.ChildAdded,warning)
  on(b.model.ChildRemoved,warning)
 end
 return room
end

function Rooms:List(p)
 local room=self.byPlayer[p]
 return room and room.service.bosses or empty
end

function Rooms:ResidentHit(bot,p,amount,now,ko,eligible,baseCoins,baseXP)
 for _,grant in Rewards.Hit(bot,p,self.roster,self.sessions,amount,now,ko,eligible,baseCoins,baseXP) do
  self.callbacks.resident(p,grant)
 end
end

function Rooms:CanHit(b,p,now)
 return b.owner~=nil and self.byPlayer[p]==b.owner and b.owner.service:CanHit(b,p,now)
end

function Rooms:Hit(b,p,damage,now)
 if not b.owner or self.byPlayer[p]~=b.owner then return 0 end
 return b.owner.service:Hit(b,p,damage,now)
end

function Rooms:RewardDeadlines(id)
 local deadlines
 for _,spec in self.catalog do
  local cd=self.cooldowns[spec.id..":"..id]
  if cd then
   deadlines=deadlines or {}
   deadlines[spec.id]=cd.displayUntil
  end
 end
 return deadlines
end

function Rooms:Drop(p)
 local room=self.byPlayer[p]
 if not room then return end
 detach(room,p)
 self.byPlayer[p]=nil
 room.count-=1
 for _,b in room.service.bosses do
  b.credit[p.UserId]=nil
  local character=p.Character
  if character then character:SetAttribute("BossTarget_"..b.spec.id,nil) end
  if b.health<=0 then
   local prior=self.respawns[p.UserId] or {}
   self.respawns[p.UserId]=prior
   prior[b.spec.id]=math.max(prior[b.spec.id] or 0,b.readyAt)
  end
 end
 if room.count==0 then
  self.groups[room.key]=nil
  for _,connection in room.connections do connection:Disconnect() end
  room.service.folder:Destroy()
 end
end

local function casting(s)
 return not not (s.testBeam or s.voice.capture or (s.sustained and s.sustained.protocol.active))
end

-- A jump over a safe path or above a terrace is not a safe exit. Use
-- server-observed ground contact and position for both party transitions.
local function groundedOutside(self,p)
 local _,root,h=self.parts(p)
 return root~=nil and h~=nil and h.FloorMaterial~=Enum.Material.Air and not Config.InArena(root.Position)
end

function Rooms:Bind(p)
 local key=self.roster:Group(p)
 local s=self.sessions[p]
 if not key or not s then return end
 local room=self.groups[key]
 if self.byPlayer[p]~=room or not room then
  self:Drop(p)
  if not room then
   room=makeRoom(self)
   room.key=key
   self.groups[key]=room
   -- Switching back to solo must not immediately revive a defeated boss.
   local prior=self.respawns[p.UserId]
   local now=os.clock()
   for _,b in room.service.bosses do
    local deadline=prior and prior[b.spec.id]
    if deadline and deadline>now then
     b.readyAt=deadline;b.health=0;b.phase="Defeated"
     b.model:SetAttribute("BossHealth",0)
     b.model:SetAttribute("BossState","Defeated")
     b.model:SetAttribute("BossRespawnAt",workspace:GetServerTimeNow()+deadline-now)
    end
   end
  end
  room.count+=1
  self.byPlayer[p]=room
  attach(room,p)
 end
 local count=#self.roster:Members(p)
 local grouped=count>1
 if not grouped then s.partyLeaveAfter=nil end
 if s.grouped and not grouped then
  -- A disconnect can dissolve a party mid-beam. Keep that cast PvE-only.
  s.partyExitLock=not groundedOutside(self,p) or casting(s)
 elseif grouped then
  s.partyExitLock=false
 end
 s.grouped=grouped
 s.pveOnly=grouped or s.partyExitLock==true
 p:SetAttribute("PartySize",count)
 p:SetAttribute("PartyExitLock",s.partyExitLock==true)
end

-- Recheck both sides synchronously. A pending invite is never a combat escape.
function Rooms:Busy(p,joining)
 local s=self.sessions[p]
 if not s or s.testBaseline or s.flight or s.portalTransfer or casting(s) then return "Finish your current action first." end
 if joining then
  if not groundedOutside(self,p) then return "Everyone must land outside PvP before joining." end
  if os.clock()-(s.lastTravelCombatAt or -math.huge)<10 then return "Wait 10 seconds after combat." end
 end
 for _,b in self:List(p) do
  if b.strike or (b.health>0 and b.health<b.spec.health and os.clock()-b.lastHit<=20) then
   return "Finish the boss fight or disengage for 20 seconds."
  end
 end
end

function Rooms:Push(p,message)
 if self.sessions[p] and self.roster:Group(p) then
  self.remote:FireClient(p,self.roster:View(p,workspace:GetServerTimeNow()),message)
 end
end

function Rooms:Add(p)
 if not self.roster:Add(p) then return end
 self:Bind(p)
 self:Push(p)
end

function Rooms:Remove(p)
 self:Drop(p)
 self.roster:Remove(p)
 self.nextAction[p]=nil
 for other in self.byPlayer do self:Bind(other) end
 self.dirty=true
end

function Rooms:Handle(p,verb,arg)
 if not self.byPlayer[p] or type(verb)~="string" or #verb>8 then return end
 local now=os.clock()
 if now<(self.nextAction[p] or 0) then return end
 self.nextAction[p]=now+.15
 if verb=="Sync" then self:Push(p);return end
 local reason
 local actor=self.sessions[p]
 -- A teammate must not be able to extend someone else's combat lock forever.
 -- After a denied departure let the requester disengage on their own timer.
 local independent=verb=="leave" and actor and actor.partyLeaveAfter and now>=actor.partyLeaveAfter
 local ok,message=self.roster:Act(p,verb,arg,workspace:GetServerTimeNow(),function(member)
  if independent then
   if member~=p then return true end
   if casting(actor) or actor.portalTransfer then reason="Finish your current action first.";return false end
   for _,b in self:List(p) do
    local entry=b.credit[p.UserId]
    if entry and now-entry.at<=20 then reason="Stop attacking bosses for 20 seconds before leaving.";return false end
   end
   return true
  end
  reason=self:Busy(member,verb=="accept")
  return reason==nil
 end)
 if not ok and reason and verb=="leave" and actor and not independent then
  actor.partyLeaveAfter=actor.partyLeaveAfter or now+20
  reason="Finish the fight or stop attacking for 20s, then leave."
 end
 if ok then
  if verb=="accept" or verb=="leave" or verb=="kick" then
   for member in self.sessions do self:Bind(member) end
  end
  self.dirty=true
 end
 self:Push(p,reason or message)
end

function Rooms:Step(now)
 for key,cd in self.cooldowns do
  if cd.expiresAt<=now then self.cooldowns[key]=nil end
 end
 for id,record in self.respawns do
  for key,at in record do if at<=now then record[key]=nil end end
  if not next(record) then self.respawns[id]=nil end
 end
 -- Replace a lost PlayerGui before movement can signal its stale private view.
 for p,room in self.byPlayer do attach(room,p) end
 for _,room in self.groups do room.service:Step(now) end
 local flush=self.dirty and now>=self.nextSync
 if flush then self.nextSync=now+.35;self.dirty=false end
 for p in self.byPlayer do
  local s=self.sessions[p]
  if s and s.partyExitLock then
   if groundedOutside(self,p) and not casting(s) then
    s.partyExitLock=false;s.pveOnly=false
    p:SetAttribute("PartyExitLock",false)
   end
  end
  if flush then self:Push(p) end
 end
end

function Rooms.new(remote,sessions,parts,callbacks)
 local self=setmetatable({
  remote=remote,callbacks=callbacks,parts=parts,sessions=sessions,
  roster=Roster.new(),byPlayer={},groups={},nextAction={},cooldowns={},respawns={},nextSync=0,
  catalog=require(game:GetService("ReplicatedStorage").Shared.BossCatalog).Entries,
 },Rooms)
 for p in sessions do self:Add(p) end
 remote.OnServerEvent:Connect(function(p,verb,arg)self:Handle(p,verb,arg)end)
 return self
end
return Rooms

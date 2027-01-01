-- One roster per server. Only Add and Remove may bind a UserId to a Player.
-- Group keys are opaque server objects, never supplied by or sent to a client.
local PartyRoster={}
PartyRoster.__index=PartyRoster
local CAP,TTL=4,30
local BURST,REFILL=12,4
local UNAVAILABLE="Invite unavailable."
local BUSY="Finish the boss fight first."

local function number(value)
    return type(value)=="number" and math.abs(value)<math.huge
end

local function integer(value)
    return number(value) and value%1==0 and math.abs(value)<=9007199254740991
end

local function solo(player)
    return {key={},members={player}}
end

function PartyRoster.new()
    return setmetatable({records={},byId={},serial=0},PartyRoster)
end

function PartyRoster:Add(player)
    if not player or not integer(player.UserId) or self.byId[player.UserId] then return false end
    local record={
        player=player,group=solo(player),residentCredit={},invites=true,incoming={},outgoing={},
        blocked={},recent={},tokens=BURST,
    }
    self.records[player]=record
    self.byId[player.UserId]=record
    return true
end

local function discard(invite)
    invite.sender.outgoing[invite.id]=nil
    invite.target.incoming[invite.id]=nil
end

local function issue(self,invite)
    self.serial+=1
    invite.id=self.serial
    invite.sender.outgoing[invite.id]=invite
    invite.target.incoming[invite.id]=invite
end

local function clear(list)
    for _,invite in list do discard(invite) end
end

local function expire(record,now)
    for _,list in {record.incoming,record.outgoing} do
        for _,invite in list do
            if invite.expiresAt<=now then discard(invite) end
        end
    end
end

local function detach(record)
    record.group.rally=nil -- a new roster needs fresh consent
    clear(record.incoming)
    clear(record.outgoing)
    local members=record.group.members
    -- Removing index one promotes the earliest remaining joiner. Survivors
    -- keep their encounter key, even when a disconnect leaves just one.
    table.remove(members,table.find(members,record.player))
end

function PartyRoster:Remove(player)
    local record=self.records[player]
    if not record then return false end
    detach(record)
    self.records[player]=nil
    self.byId[player.UserId]=nil
    return true
end

function PartyRoster:Group(player)
    local record=self.records[player]
    return record and record.group.key
end

-- Resident damage belongs to the contributor. A voluntary switch starts
-- fresh. A leader removing them changes their boss room but not this token.
function PartyRoster:ResidentCredit(player)
    local record=self.records[player]
    return record and record.residentCredit
end

function PartyRoster:Members(player)
    local record=self.records[player]
    return record and table.clone(record.group.members) or {}
end

local function public(player)
    return {userId=player.UserId,name=player.Name,displayName=player.DisplayName or player.Name}
end

local function pending(list,side)
    local rows={}
    for _,invite in list do
        local row=public(invite[side].player)
        row.id=invite.id
        row.expiresAt=invite.expiresAt
        if side=="sender" then
            -- The recipient can check every prospective member against
            -- local privacy settings without uploading a blocking list.
            row.memberIds={}
            for _,member in invite.sender.group.members do
                table.insert(row.memberIds,member.UserId)
            end
        end
        table.insert(rows,row)
    end
    table.sort(rows,function(a,b) return a.id<b.id end)
    return rows
end

-- Only the server's catalog supplies destinations. Ready is a signal, never
-- consent to pathfind, teleport, change a guide or spend a reward lock.
function PartyRoster:PollRally(player,now,alive)
    local group=self.records[player].group
    local rally=group.rally
    if not rally then return false end
    if now>=rally.expiresAt then group.rally=nil;return true end
    local changed=false
    for member,character in rally.ready do
        if not alive(member) or character~=member.Character then
            rally.ready[member]=nil
            changed=true
        end
    end
    return changed
end

function PartyRoster:View(player,now)
    local record=self.records[player]
    local view={invites=false,max=CAP,members={},incoming={},outgoing={},blocked={}}
    if not record or not number(now) then return view end
    expire(record,now)
    view.invites=record.invites
    view.leaderId=record.group.members[1].UserId
    local rally=record.group.rally
    if rally and rally.expiresAt>now then
        view.rally={id=rally.id,boss=rally.boss,expiresAt=rally.expiresAt}
    end
    for _,member in record.group.members do
        local entry=public(member)
        if view.rally then
            entry.reply=rally.declined[member] and "Pass" or rally.ready[member] and "Ready" or "Waiting"
        end
        table.insert(view.members,entry)
    end
    view.incoming=pending(record.incoming,"sender")
    view.outgoing=pending(record.outgoing,"target")
    for id in record.blocked do table.insert(view.blocked,id) end
    table.sort(view.blocked)
    return view
end

local function count(list)
    local n=0
    for _ in list do n+=1 end
    return n
end

-- Avoid disclosing who opted out or blocked whom. Check the entire group
-- again at acceptance, since another invite may have been accepted first.
local function compatible(self,sender,target)
    local members=sender.group.members
    if members[1]~=sender.player or #members>=CAP or #target.group.members~=1
        or not target.invites or sender==target then return false end
    for _,member in members do
        if self.records[member].blocked[target.player.UserId] or target.blocked[member.UserId] then
            return false
        end
    end
    return true
end

local function invitePeer(self,sender,target,now)
    if sender.nextInvite and now<sender.nextInvite then return false,"Wait before inviting again." end
    if not target or not compatible(self,sender,target) then return false,UNAVAILABLE end
    expire(target,now)
    if #sender.group.members+count(sender.outgoing)>=CAP or count(target.incoming)>=CAP then
        return false,UNAVAILABLE
    end
    for id,untilTime in target.recent do
        if untilTime<=now then target.recent[id]=nil end
    end
    local id=sender.player.UserId
    if target.recent[id] then return false,"Wait before inviting again." end
    -- Keep the pair cooldown on the recipient. Neither cancellation nor a
    -- quick sender reconnect can immediately reopen the same invitation.
    sender.nextInvite=now+2
    target.recent[id]=now+TTL
    issue(self,{sender=sender,target=target,expiresAt=now+TTL})
    return true,"Invite sent."
end

-- Server-supplied, synchronous combat check. No yields between validation
-- and the final roster write. Missing or uncertain status fails closed.
local function available(group,canChange)
    if type(canChange)~="function" then return false end
    for _,member in group.members do
        if canChange(member)~=true then return false end
    end
    return true
end

local function ballot(self,actor,verb,arg,now,catalog,alive)
    local group=actor.group
    local player=actor.player
    if #group.members<2 or not catalog then return false,"Join a party first." end
    local leader=group.members[1]==player
    local rally=group.rally
    if verb=="propose" then
        if not leader or type(arg)~="string" or #arg>24 then return false,"Only the leader can propose a boss." end
        if rally and now<rally.expiresAt then return false,"End the current rally first." end
        if now<(actor.nextRally or 0) then return false,"Please wait before proposing again." end
        for _,spec in ipairs(catalog) do
            if spec.id==arg then
                self.serial+=1
                group.rally={id=self.serial,boss=spec.id,expiresAt=now+180,ready={},declined={}}
                actor.nextRally=now+15
                return true,"Rally proposed. Choose Follow or Ready."
            end
        end
        return false,"Unknown boss."
    end
    if not rally or now>=rally.expiresAt or arg~=rally.id then return false,"Rally expired." end
    if verb=="endVote" then
        if not leader then return false,"Only the leader can end a rally." end
        group.rally=nil
        return true,"Rally ended."
    end
    if verb=="ready" then
        if not player.Character or not alive(player) then return false,"Respawn before readying." end
        if rally.ready[player]==player.Character then return false,"Already ready." end
        rally.declined[player]=nil
        rally.ready[player]=player.Character
        return true,"Ready. Follow for directions."
    end
    if verb=="pass" then
        if rally.declined[player] then return false,"Already declined." end
        rally.ready[player]=nil
        rally.declined[player]=true
        return true,"Rally declined."
    end
    if not rally.ready[player] and not rally.declined[player] then return false,"Already waiting." end
    rally.declined[player]=nil
    rally.ready[player]=nil
    return true,"Ready signal removed."
end

function PartyRoster:Act(player,verb,arg,now,canChange,catalog,alive)
    local actor=self.records[player]
    if not actor or not number(now) then return false,"Party unavailable." end
    if actor.last and actor.last>now then return false,"Please wait." end
    actor.tokens=math.min(BURST,actor.tokens+(now-(actor.last or now))*REFILL)
    actor.last=now
    if actor.tokens<1 then return false,"Please wait." end
    actor.tokens-=1
    if type(verb)~="string" or #verb>8 then return false,"Invalid party action." end
    expire(actor,now)
    if verb=="propose" or verb=="ready" or verb=="wait" or verb=="pass" or verb=="endVote" then
        return ballot(self,actor,verb,arg,now,catalog,alive)
    end
    if verb=="invites" and type(arg)=="boolean" then
        if actor.invites==arg then return false,"Invite setting unchanged." end
        actor.invites=arg
        if not arg then clear(actor.incoming) end
        return true,arg and "Invites on." or "Invites off."
    end
    if verb=="leave" then
        if arg~=nil or #actor.group.members==1 then return false,"No party to leave." end
        if not available(actor.group,canChange) then return false,BUSY end
        detach(actor)
        actor.group=solo(player)
        actor.residentCredit={}
        return true,"Left the party."
    end
    if not integer(arg) then return false,"Invalid party action." end
    if verb=="cancel" or verb=="decline" or verb=="accept" then
        local list=if verb=="cancel" then actor.outgoing else actor.incoming
        local invite=list[arg]
        if not invite then return false,UNAVAILABLE end
        if verb~="accept" then
            -- Declining at the end of the timer must still give a full
            -- quiet window before the same sender can ask again.
            invite.target.recent[invite.sender.player.UserId]=now+TTL
            discard(invite)
            return true,verb=="cancel" and "Invite canceled." or "Invite declined."
        end
        local sender=invite.sender
        if not compatible(self,sender,actor) then return false,UNAVAILABLE end
        if not available(actor.group,canChange) or not available(sender.group,canChange) then return false,BUSY end
        clear(sender.incoming)
        detach(actor)
        actor.group=sender.group
        actor.group.rally=nil
        actor.residentCredit={}
        table.insert(actor.group.members,player)
        -- A prior consent decision cannot include a newly added member.
        -- Replace serials on both ends, keeping the original deadline and
        -- cooldown. Removals alone leave an already disclosed subset.
        for _,other in table.clone(sender.outgoing) do
            discard(other)
            if other.expiresAt>now and compatible(self,sender,other.target) then issue(self,other) end
        end
        return true,"Joined the party."
    end
    if verb=="unblock" and actor.blocked[arg] then
        actor.blocked[arg]=nil
        return true,"Party invites unblocked."
    end
    local target=self.byId[arg]
    if not target or target==actor then return false,UNAVAILABLE end
    if verb=="invite" then return invitePeer(self,actor,target,now) end
    if verb=="kick" then
        if actor.group.members[1]~=player or actor.group~=target.group then return false,"Only the party leader can remove a member." end
        if not available(actor.group,canChange) then return false,BUSY end
        detach(target)
        target.group=solo(target.player)
        return true,"Member removed."
    end
    if verb=="block" then
        if actor.blocked[arg] or count(actor.blocked)>=64 then return false,"Use Invites Off to pause all invites." end
        actor.blocked[arg]=true
        -- Cancel both direct and indirect invites involving this pair.
        for _,record in {actor,target} do
            for _,request in record.incoming do
                if not compatible(self,request.sender,request.target) then discard(request) end
            end
        end
        return true,"Party invites blocked."
    end
    return false,"Invalid party action."
end

return PartyRoster

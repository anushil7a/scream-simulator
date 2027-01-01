-- Private performance records. Only server-confirmed outcomes reach this
-- module. The saved value is a flat table of numbers without session data.
local Records = {}
Records.__index = Records

local LIMIT = 1e12
local stamp = {}
local counters = {dodges=true, bossWins=true, trainerWins=true, pvpWins=true, assists=true}
local courses = {Standard="dashStandard", Boosted="dashBoosted"}
local arcade = {precision=true, chain=true, tempo=true}
local fields = {
    "casts", "connects", "damage", "best", "dodges", "bossWins", "trainerWins", "pvpWins",
    "assists", "duels", "duelWins", "duelDraws", "dashStandard", "dashBoosted", "precision", "chain", "tempo",
}

local function amount(key, value)
    if type(value)~="number" or not (value>0 and value<math.huge) then return 0 end
    -- Reject fractional counters and stored times, as Profiles.Sanitize
    -- does. A malformed time must never turn into a faster record.
    if key~="damage" and key~="best" and value%1~=0 then return 0 end
    return math.min(value,LIMIT)
end

local function copy(values)
    local result = {}
    if type(values)=="table" then
        for _,key in ipairs(fields) do
            local n = amount(key,values[key])
            if n>0 then result[key]=n end
        end
    end
    return result
end

function Records.new(session)
    return setmetatable({
        session=session, visit={}, revision=0,
        resolved=setmetatable({}, {__mode="k"}),
    }, Records)
end

local function eligible(self,duel)
    local s=self.session
    if s.testBaseline~=nil or s.testBeam or s.flight or s.portalTransfer or type(s.data)~="table" then return false end
    if duel then return s.hallDuel~=nil and s.hallDuel~=false end
    return not s.hallDuel
end

local function write(values,key,n,rule)
    local old=amount(key,values[key])
    local value
    if rule=="fastest" then value=old==0 and n or math.min(old,n)
    elseif rule=="best" then value=math.max(old,n)
    else value=math.min(old+n,LIMIT) end
    if old==value then return false end
    values[key]=value
    return true
end

local function record(self,key,n,rule)
    -- Resolve live on every write. Joining a sandbox can replace s.data.
    local data=self.session.data
    if type(data.records)~="table" then data.records={} end
    local visit=write(self.visit,key,n,rule)
    local career=write(data.records,key,n,rule)
    return visit or career
end

local function duelResult(values,result)
    -- A saturated count cannot accept another outcome. Keep wins plus
    -- draws at most equal to completed matches even at the storage limit.
    if not write(values,"duels",1) then return false end
    if result=="win" then write(values,"duelWins",1) end
    if result=="draw" then write(values,"duelDraws",1) end
    return true
end

local function changed(self,updated)
    if updated then self.revision+=1 end
    return updated
end

-- An accepted cast uses its own server-created intent. Sequence numbers
-- can repeat across characters; they are not unique record identifiers.
function Records:Begin(intent)
    if type(intent)~="table" or intent[stamp]~=nil or table.isfrozen(intent) then return false end
    self.active=nil
    if not eligible(self) then intent[stamp]=false;return false end
    local cast={damage=0}
    intent[stamp]=cast
    self.active=cast
    return changed(self,record(self,"casts",1))
end

function Records:Hit(intent,actual)
    local cast=self.active
    if not cast or type(intent)~="table" or intent[stamp]~=cast then return false end
    if not eligible(self) then self.active=nil;return false end
    local n=amount("damage",actual)
    if n<=0 then return false end
    local first=cast.damage==0
    cast.damage=math.min(cast.damage+n,LIMIT)
    -- Increment on confirmed ticks, including the closing tick. A release,
    -- timeout or a dropped visual packet cannot erase the previous damage.
    local updated=record(self,"damage",n)
    if first then updated=record(self,"connects",1) or updated end
    return changed(self,record(self,"best",cast.damage,"best") or updated)
end

function Records:Add(key)
    if not counters[key] or not eligible(self) then return false end
    if key=="pvpWins" and (self.session.pveOnly or self.session.grouped) then return false end
    return changed(self,record(self,key,1))
end

function Records:Duel(result)
    if result~="win" and result~="loss" and result~="draw" then return false end
    if not eligible(self,true) then return false end
    local match=self.session.hallDuel
    -- Rematches reuse the match object with a new token. No identity or
    -- token is retained on the profile or sent to the player's interface.
    local token=type(match)=="table" and match.token or true
    if self.resolved[match]==token then return false end
    self.resolved[match]=token
    self.active=nil
    local data=self.session.data
    if type(data.records)~="table" then data.records={} end
    local updated=duelResult(self.visit,result)
    return changed(self,duelResult(data.records,result) or updated)
end

function Records:Time(category,seconds)
    local key=courses[category]
    if not key or not eligible(self) or type(seconds)~="number" or not (seconds>0 and seconds<math.huge) then return false end
    local ms=math.max(1,math.round(math.min(seconds,LIMIT/1000)*1000))
    return changed(self,record(self,key,ms,"fastest"))
end

function Records:Score(key,value)
    if not arcade[key] or not eligible(self) then return false end
    local n=amount(key,value)
    if n<=0 then return false end
    return changed(self,record(self,key,n,"best"))
end

function Records:Snapshot()
    local s=self.session
    local data=s.testBaseline or s.data
    return {visit=copy(self.visit),career=copy(type(data)=="table" and data.records),revision=self.revision}
end
return Records

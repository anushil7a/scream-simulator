local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Lease=require(ReplicatedStorage.Shared.ProfileLease)
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local owner=game.JobId~="" and game.JobId or HttpService:GenerateGUID(false)
local locks,owned,admissions={},{},{}
local bindings=setmetatable({},{__mode="k"})
local acquisition=0
local incarnation=HttpService:GenerateGUID(false)
local RECOVERY_WINDOW=12
-- Two normal 60-second autosave intervals of headroom at admission.
local MIN_ADMISSION_LIFETIME=120
local RECOVERY_NOTICE="Loaded the last confirmed save. Recent progress may be missing."
local Profiles = {}
-- Both worlds write v6 at acquisition, before personal records can change.
-- A guarded v4 or v5 server must refuse that record even on
-- retries. Older unguarded builds remain unsafe serving or rollback writers.
local CURRENT_SCHEMA=6
local LEVEL_CAP_SCHEMA=4
-- Sanitize projects known data into this writer's schema. Never let an
-- incompatible value pass through that lossy projection inside UpdateAsync.
local function compatibleRecord(raw)
    if raw==nil then return true end
    if type(raw)~="table" then return false end
    local version=raw.schemaVersion
    return version==nil or (type(version)=="number" and version>=0 and version<=CURRENT_SCHEMA and version%1==0)
end
local store
local storeReady, storeResult = pcall(function()
    -- A detached local playtest always starts with temporary progress.
    if RunService:IsStudio() and game.GameId == 0 and game.PlaceId == 0 then
        return nil
    end
    local DataStoreService = game:GetService("DataStoreService")
    return DataStoreService:GetDataStore(RunService:IsStudio() and "ScreamSimulator_Studio_v2" or "ScreamSimulator_v1")
end)
if storeReady then
    store = storeResult
else
    warn("ScreamSimulator save data unavailable; using temporary test profiles.")
end

local function wholeNumber(value, fallback, minimum, maximum)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        return fallback
    end
    return math.clamp(math.floor(value), minimum, maximum)
end

-- Missing means unrecorded. Never floor a malformed time into a faster finish.
local recordKeys={"casts","connects","damage","best","dodges","bossWins","trainerWins","pvpWins","assists",
    "duels","duelWins","duelDraws","dashStandard","dashBoosted","precision","chain","tempo"}
local function copyRecords(target,source)
    for _,key in ipairs(recordKeys) do
        local value=source[key]
        if type(value)=="number" and value>0 and value<=1e12 and (key=="damage" or key=="best" or value%1==0) then
            target[key]=value
        end
    end
    if (target.connects or 0)>(target.casts or 0) then target.connects=nil end
    if (target.best or 0)>(target.damage or 0) then target.best=nil end
    local duels=target.duels or 0
    if (target.duelWins or 0)>duels then target.duelWins=nil end
    if (target.duelDraws or 0)>duels then target.duelDraws=nil end
    if (target.duelWins or 0)+(target.duelDraws or 0)>duels then
        -- Both plausible alone, no evidence which result to keep.
        target.duelWins,target.duelDraws=nil,nil
    end
end

function Profiles.Default()
    return {schemaVersion=CURRENT_SCHEMA,records={},styleKit=Config.StyleKit.Normalize(nil),amplifierOwned=false,amplifierEquipped=false,megaphoneOwned=false,megaphoneEquipped=false,achievements={},availableQuests={},coins=0,level=1,xp=0,sound="TinyAah",aura="Gold",quests={},combatChallenges={},settings={volume=0.55,reducedShake=false}}
end
function Profiles.Sanitize(raw)
    local data=Profiles.Default()
    if type(raw)~="table" then return data end
    if raw.schemaVersion==6 and type(raw.records)=="table" then copyRecords(data.records,raw.records) end
    -- Archive pre-cap progress once; never apply it to active level-100 combat.
    local preCap=raw.schemaVersion==nil or (type(raw.schemaVersion)=="number" and raw.schemaVersion<LEVEL_CAP_SCHEMA)
    local legacy=type(raw.legacyProgress)=="table" and raw.legacyProgress or preCap and raw or nil
    if legacy then
        data.legacyProgress={level=wholeNumber(legacy.level,1,1,300),xp=wholeNumber(legacy.xp,0,0,1000000000)}
        if Config.GetSound(legacy.sound) then data.legacyProgress.sound=legacy.sound end
    end
    data.amplifierOwned=raw.amplifierOwned==true
    data.amplifierEquipped=data.amplifierOwned and raw.amplifierEquipped==true
    data.megaphoneOwned=raw.megaphoneOwned==true
    data.megaphoneEquipped=data.megaphoneOwned and raw.megaphoneEquipped==true
    if type(raw.achievements)=="table" then
        for _,id in ipairs({"FoundNick","NickChampion","FirstBeam"}) do if raw.achievements[id]==true then data.achievements[id]=true end end
    end
    local journal=raw.bossMastery
    if type(journal)=="table" then
        local book={medals={},weekly={},crowns=wholeNumber(journal.crowns,0,0,100000)}
        local week=journal.week
        if type(week)=="number" and week>=0 and week<=100000 and week%1==0 then book.week=week end
        for _,id in ipairs({"metronome","aurelia","golem","typhon","ignis","leviathan","conductor"}) do
            if type(journal.medals)=="table" and journal.medals[id]==true then
                book.medals[id]=true
                if book.week and type(journal.weekly)=="table" and journal.weekly[id]==true then book.weekly[id]=true end
            end
        end
        data.bossMastery=book
    end
    data.coins=wholeNumber(raw.coins,0,0,1000000000)
    local day=raw.dailySignalDay
    if type(day)=="number" and day>=0 and day<=100000 and day%1==0 then
        data.dailySignalDay=day
        local streak=raw.dailySignalStreak
        data.dailySignalStreak=type(streak)=="number" and streak>=1 and streak<=28 and streak%1==0 and streak or 1
    end
    data.level,data.xp=Config.Progression.Normalize(raw.level,raw.xp)
    Config.Gear.Sanitize(data,raw)
    data.styleKit=Config.StyleKit.Normalize(raw.styleKit)
    if type(raw.journey)=="table" then
        local route=raw.journey.route
        local marks={}
        if route=="Hold" or route=="Voice" or route=="Solo" then marks.route=route end
        for _,key in ipairs({"entry","started","success","earned","ten","boss","won","hall","home"}) do
            if raw.journey[key]==true then marks[key]=true end
        end
        data.journey=marks
    end
    if type(raw.combatChallenges)=="table" then
        -- Keep retired counters dormant under their original IDs. No conversion
        -- into another objective or reward; repeated save/load preserves history.
        for _,specs in ipairs({Config.Progression.Challenges,Config.Progression.RetiredChallenges or {}}) do
            for _,spec in ipairs(specs) do
                data.combatChallenges[spec.id]=wholeNumber(raw.combatChallenges[spec.id],0,0,spec.goal-1)
            end
        end
    end
    local sound=Config.GetSound(raw.sound)
    if sound then data.sound=(sound.level<=data.level and sound or Config.SoundForLevel(data.level)).id end
    if type(raw.customColor)=="string" and #raw.customColor==6 and raw.customColor:match("^%x+$") then data.customColor=raw.customColor:upper();data.useCustomColor=raw.useCustomColor==true end
    if type(raw.aura)=="string" and Config.Auras[raw.aura] then data.aura=raw.aura end
    local questCatalog=Config.ProfileQuestCatalog or Config.Quests
    if type(raw.availableQuests)=="table" then
        for _,q in ipairs(questCatalog) do if raw.availableQuests[q.id]==true then data.availableQuests[q.id]=true end end
    end
    if type(raw.quests)=="table" then
        for _,q in ipairs(questCatalog) do
            local old=raw.quests[q.id]
            if type(old)=="table" then data.availableQuests[q.id]=true;data.quests[q.id]={progress=wholeNumber(old.progress,0,0,q.goal),claimed=old.claimed==true} end
        end
    end
    if type(raw.settings)=="table" then
        local v=raw.settings.volume
        if type(v)=="number" and math.abs(v)<math.huge then data.settings.volume=math.clamp(v,0,1) end
        data.settings.reducedShake=raw.settings.reducedShake==true
    end
    -- Preserve only the in-memory acquisition binding for legitimate baseline
    -- copies. No token is accepted from player data or persisted by Sanitize.
    bindings[data]=bindings[raw]
    -- Legacy shield and purchased-track fields are deliberately discarded.
    return data
end

-- Every retry uses the same immutable snapshot and (acquisition, revision).
-- An already committed operation is acknowledged without restamping its lease.
-- Callback retries must recheck the current record, not a cached ownership flag.
local function commit(userId,session,operation,deadline)
    for attempt=1,3 do
        if deadline and os.clock()>=deadline then return false,"deadline" end
        local success,result=pcall(function()
            return store:UpdateAsync("Player_"..userId,function(raw)
                if not compatibleRecord(raw) then return nil end
                local saved=type(raw)=="table" and raw._save
                if type(saved)=="table" and saved.token==session.token and saved.revision==operation.revision then return raw end
                if not Lease.Owns(raw,owner,session.token) then return nil end
                if type(saved)=="table" and saved.token==session.token and type(saved.revision)=="number" and saved.revision>=operation.revision then return nil end
                local record=Profiles.Sanitize(operation.snapshot)
                record._save={token=session.token,revision=operation.revision}
                if operation.release then return record end
                return Lease.Stamp(record,owner,os.time(),session.token)
            end)
        end)
        if success then
            if result==nil then return false,"ownership" end
            session.confirmed=Profiles.Sanitize(result)
            return true
        end
        warn("ScreamSimulator profile save failed",userId,attempt)
        if deadline then
            local remaining=deadline-os.clock()
            if remaining<=0 then return false,"deadline" end
            if attempt<3 then task.wait(math.min(attempt,remaining)) end
        else task.wait(attempt) end
    end
    return false,"retry"
end

-- A matching token alone is not enough to start writable gameplay. Slow
-- responses can consume the lease after the atomic callback has completed.
local function usableAcquisition(record,token)
    if not Lease.Owns(record,owner,token) then return false end
    local expires=record._lease.expires
    return type(expires)=="number" and expires<math.huge and expires-os.time()>=MIN_ADMISSION_LIFETIME
end

function Profiles.Load(userId, fromOtherPlace)
    if not store then return Profiles.Default(),false,"Saving is unavailable. This session uses temporary progress." end
    while locks[userId] or (owned[userId] and owned[userId].releasing) do
        task.wait(.05)
    end
    local previous=owned[userId]
    if previous and not previous.pending then
        return Profiles.Default(),false,"Your previous session is still saving. Rejoin shortly."
    end
    locks[userId]=true
    local admission=admissions[userId]
    local fallback=admission and admission.fallback or false
    local confirmed=previous and previous.confirmed or admission and admission.confirmed
    if previous then
        -- Recovery only runs on rejoin, within the same lock as acquisition.
        -- A slow engine request cannot be cancelled; the deadline bounds new
        -- attempts/backoff, not the duration of an already in-flight request.
        local recovered=commit(userId,previous,previous.pending,os.clock()+RECOVERY_WINDOW)
        fallback=not recovered
        confirmed=previous.confirmed
        owned[userId]=nil
    end
    if not admission then
        acquisition+=1
        -- Keep admission identity across unavailable/ambiguous acquisitions, but
        -- never retain the abandoned save operation or grant a writable handle.
        admission={token=owner..":"..incarnation..":"..acquisition,
            terminalToken=previous and previous.token,fallback=fallback,confirmed=confirmed}
        admissions[userId]=admission
    end
    local token=admission.token
    local observed,hadLease
    for attempt=1,3 do
        local contended,incompatible=false,false
        local success,result=pcall(function()
            return store:UpdateAsync("Player_"..userId,function(raw)
                contended=false
                incompatible=not compatibleRecord(raw)
                if incompatible then return nil end
                observed=type(raw)=="table" and Profiles.Sanitize(raw) or nil
                hadLease=type(raw)=="table" and type(raw._lease)=="table" and not Lease.Owns(raw,owner,token)
                if not Lease.CanAcquire(raw,owner,os.time(),token) then
                    -- A terminal local release has finished its bounded retry.
                    -- Only its exact token may be replaced before expiry.
                    if not (admission.terminalToken and Lease.Owns(raw,owner,admission.terminalToken)) then
                        contended=true
                        return nil
                    end
                end
                if Lease.Owns(raw,owner,token) then
                    if usableAcquisition(raw,token) then return raw end
                    -- Refresh only this exact, unconfirmed acquisition. Preserve
                    -- current stored data/markers, never an old local snapshot.
                    return Lease.Stamp(raw,owner,os.time(),token)
                end
                local record=Profiles.Sanitize(raw)
                record._save=type(raw)=="table" and raw._save or nil
                -- Retain a warning across a lost acquisition response.
                record._recovered=fallback or hadLease or false
                return Lease.Stamp(record,owner,os.time(),token)
            end)
        end)
        if success then
            if incompatible then
                admissions[userId]=nil;locks[userId]=nil
                return Profiles.Default(),false,"This server cannot read your save. Progress here is temporary. Rejoin an updated server."
            elseif Lease.Owns(result,owner,token) then
                if usableAcquisition(result,token) then
                    admissions[userId]=nil;locks[userId]=nil
                    local data=Profiles.Sanitize(result)
                    local session={token=token,revision=0,confirmed=Profiles.Sanitize(result)}
                    owned[userId]=session;bindings[data]=session
                    local notice=result._recovered==true
                    return data,true,notice and RECOVERY_NOTICE or nil,notice
                end
                -- The response arrived too late. Recheck/renew atomically on
                -- the next bounded attempt; no writable handle exists yet.
                observed=Profiles.Sanitize(result)
                warn("ScreamSimulator profile acquisition lifetime too short",userId,attempt)
            elseif fromOtherPlace~=true or not contended or attempt==3 then
                admissions[userId]=nil;locks[userId]=nil
                return observed or confirmed or Profiles.Default(),false,
                    RECOVERY_NOTICE.." Another session owns this profile; progress here is temporary. Rejoin shortly.",true
            end
        else
            warn("ScreamSimulator profile load failed",userId,attempt)
        end
        -- A place arrival can reach this server before the source has released
        -- its lease. The existing retry budget still revalidates each attempt.
        -- A callback may have read a durable checkpoint before the write or
        -- response failed. It is safe to display, never to grant ownership.
        confirmed=observed or confirmed
        admission.confirmed=confirmed
        task.wait(attempt)
    end
    locks[userId]=nil
    -- Never enable saving or overwrite storage with a default/cached fallback.
    return confirmed and Profiles.Sanitize(confirmed) or Profiles.Default(),false,
        (confirmed and RECOVERY_NOTICE.." " or "Could not confirm a saved profile. ").."Saving is unavailable; progress here is temporary.",confirmed~=nil
end

function Profiles.Save(userId,data,release,deadline)
    if not store then return false,"unavailable" end
    local session=owned[userId]
    if not session or bindings[data]~=session then return false,"ownership" end
    if release then
        if session.releasing or session.pending then return false,"ownership" end
        -- Reserve the handoff before waiting, regardless of which waiter wakes first.
        session.releasing=true
    end
    while locks[userId] do
        local remaining=deadline and deadline-os.clock()
        if remaining and remaining<=0 then break end
        task.wait(remaining and math.min(.05,remaining) or .05)
    end
    if release then session.releasing=nil end
    if deadline and os.clock()>=deadline then return false,"deadline" end
    if owned[userId]~=session or session.pending or session.releasing then return false,"ownership" end
    locks[userId]=true
    session.revision+=1
    local operation={snapshot=Profiles.Sanitize(data),release=release==true,revision=session.revision}
    local ok,reason=commit(userId,session,operation,deadline)
    if release and not ok then
        -- Keep only one frozen final snapshot. Caller tables may change later.
        session.pending=operation
    elseif reason=="ownership" or release then owned[userId]=nil end
    locks[userId]=nil
    return ok,reason
end

return Profiles

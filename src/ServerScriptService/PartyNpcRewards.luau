-- Ordinary residents only. Bootstrap owns damage, cast admission, cooldowns
-- and all currency writes. This module divides the existing base awards.
local Credit=require(game:GetService("ReplicatedStorage").Shared.CombatCredit)
local Budget=require(game:GetService("ReplicatedStorage").Shared.SustainedRewards)
local PartyNpcRewards={}

local function positive(value)
    return type(value)=="number" and value>0 and value<math.huge
end

local function direct(player,eligible,coins,xp)
    if eligible~=true or not (positive(coins) or positive(xp)) then return {} end
    return {{player=player,coins=coins or 0,xp=xp or 0}}
end

-- Largest remainder, with damage then UserId as deterministic tie breaks.
-- Keep the full life as denominator. Expired or disallowed damage must not
-- become a bonus for landing the final hit. A solo hit may have paid before
-- another player arrived, so deduct it from that player's due and the budget.
local function divide(entries,field,pool,spent,maximum)
    local left=math.max(0,pool-spent)
    if left==0 then return end
    local owed=0
    for _,row in entries do
        row.quota=math.max(0,pool*row.damage/maximum-row.prior[field])
        owed+=row.quota
    end
    if owed<=0 then return end
    local scale=math.min(1,left/owed)
    local extras=math.min(left,math.floor(owed+1e-8))
    for _,row in entries do
        local quota=row.quota*scale
        row[field]=math.floor(quota)
        row.fraction=quota-row[field]
        extras-=row[field]
    end
    table.sort(entries,function(a,b)
        if a.fraction~=b.fraction then return a.fraction>b.fraction end
        if a.damage~=b.damage then return a.damage>b.damage end
        return a.player.UserId<b.player.UserId
    end)
    for i=1,extras do entries[i][field]+=1 end
end

local function split(life,roster,sessions,now,test,maximum)
    local rows={}
    -- Entries retain only server tokens and scalar data, never a departed
    -- Player, a profile, or the roster. Resolve the live sessions at KO.
    for recipient,session in sessions do
        local entry=life.entries[recipient.UserId]
        if entry and entry.identity==session.rewardIdentity and not session.flight
            and entry.test==test and (session.testBaseline~=nil)==test
            and roster:ResidentCredit(recipient)==entry.token and now-entry.at<=Credit.Window then
            table.insert(rows,{player=recipient,damage=entry.damage,prior=entry,coins=0,xp=0})
        end
    end
    divide(rows,"coins",Budget.KOCoins,life.coins,maximum)
    divide(rows,"xp",Budget.KOXP,life.xp,maximum)
    local grants={}
    for _,row in rows do
        if row.coins>0 or row.xp>0 then
            table.insert(grants,{player=row.player,coins=row.coins,xp=row.xp})
        end
    end
    return grants
end

-- Call once per server-resolved hit, even when the cast was over budget.
-- eligible means the cast admitted this target, including later sustained
-- ticks that pay zero immediately. restoreBot replaces bot.credit per life.
function PartyNpcRewards.Hit(bot,player,roster,sessions,actual,now,ko,eligible,soloCoins,soloXP)
    if bot.training or not positive(actual) then return {} end
    if not roster then return direct(player,eligible,soloCoins,soloXP) end
    local maximum=bot.maxHealth
    if not positive(maximum) or type(now)~="number" or not (math.abs(now)<math.huge) then return {} end
    local ledger=bot.credit
    if ledger.consumed then return {} end
    local life=ledger.civilian
    if not life then
        life={entries={},coins=0,xp=0,damage=0}
        ledger.civilian=life
    end
    if ko then
        ledger.consumed=true
        ledger.civilian=nil
    end
    local session=sessions[player]
    local token=roster:ResidentCredit(player)
    local damage=math.min(actual,maximum-life.damage)
    life.damage+=damage
    if not token or not session or session.flight or type(session.rewardIdentity)~="table" then return {} end
    if not life.shared and #roster:Members(player)>1 then life.shared=true end
    local test=session.testBaseline~=nil
    local entry=life.entries[player.UserId]
    if eligible==true and damage>0 then
        -- Keep the original solo timing only while there is one contributor.
        -- A second admitted attacker shares this life even before a party
        -- arrives. Expiry never reopens the immediate grant for another user.
        if not entry and next(life.entries)~=nil then life.shared=true end
        if not entry or entry.identity~=session.rewardIdentity or entry.token~=token or entry.test~=test
            or now-entry.at>Credit.Window then
            entry={identity=session.rewardIdentity,token=token,test=test,damage=0,coins=0,xp=0}
            life.entries[player.UserId]=entry
        end
        entry.damage+=damage
        entry.at=now
    end
    -- The per-cast cooldown may expire several times during one life.
    -- Only one advance is payable. Settle even a solo KO against the
    -- remaining budget so a fresh cast cannot collect a second advance.
    if ko then return split(life,roster,sessions,now,test,maximum) end
    if not life.shared and life.coins==0 and life.xp==0 then
        local grants=direct(player,eligible,soloCoins,soloXP)
        local grant=grants[1]
        if entry and grant then
            entry.coins+=grant.coins
            entry.xp+=grant.xp
            life.coins+=grant.coins
            life.xp+=grant.xp
        end
        return grants
    end
    return {}
end

return PartyNpcRewards

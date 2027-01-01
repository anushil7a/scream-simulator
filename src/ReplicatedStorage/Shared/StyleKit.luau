-- Preferences only. Never use a saved value as proof of a pass. The server
-- supplies a synchronous lookup against its current entitlement cache.
local StyleKit={}
local passes={
    pattern="Spectrum",style="PremiumBeam",aura="AuraCollection",
    dodge="Afterimage",finisher="Finishers",
}

local function option(value)
    return value==0 or value==1 or value==2
end

local function choices(raw)
    local result={vip=raw.vip==nil or raw.vip==true}
    for field in passes do
        local value=raw[field]
        result[field]=option(value) and value or 0
    end
    return result
end

local function copyColor(target,source)
    local hex=source.customColor
    if type(hex)=="string" and #hex==6 and hex:match("^%x+$") then
        target.customColor=hex:upper()
        target.useCustomColor=source.useCustomColor==true
    else
        target.customColor=nil
        target.useCustomColor=false
    end
end

-- String keys preserve sparse slots across storage and remote serialization.
-- Rebuild an allowlisted, bounded tree for every save, load and migration.
function StyleKit.Normalize(raw)
    if type(raw)~="table" then raw={} end
    local result=choices(raw)
    result.slots={}
    if type(raw.slots)=="table" then
        for index=1,4 do
            local key=tostring(index)
            local slot=raw.slots[key] or raw.slots[index]
            if type(slot)=="table" then
                local preset=choices(slot)
                copyColor(preset,slot)
                result.slots[key]=preset
            end
        end
    end
    return result
end

local function allowed(owns,key)
    return type(owns)=="function" and owns(key)==true
end

local function restrict(selection,owns)
    for field,key in passes do
        if selection[field]~=0 and not allowed(owns,key) then selection[field]=0 end
    end
    if selection.vip and not allowed(owns,"Encore") then selection.vip=false end
    if selection.customColor and not allowed(owns,"Spectrum") then
        selection.customColor=nil
        selection.useCustomColor=false
    end
end

function StyleKit.Active(data,owns)
    local active=StyleKit.Normalize(data.styleKit)
    restrict(active,owns)
    if allowed(owns,"Loadouts") then
        for _,preset in active.slots do restrict(preset,owns) end
    else
        active.slots={}
    end
    return active
end

function StyleKit.Apply(data,request,owns)
    if type(data)~="table" or type(request)~="table" then return false,"Invalid style request." end
    local field,value=request.field,request.value
    if type(field)~="string" then return false,"Invalid style request." end
    local pass=passes[field]
    if pass then
        if not option(value) then return false,"Invalid style option." end
        if value~=0 and not allowed(owns,pass) then return false,"This style requires a pass." end
    elseif field=="vip" then
        if type(value)~="boolean" then return false,"Invalid VIP selection." end
        if not allowed(owns,"Encore") then return false,"VIP requires Encore." end
    elseif field=="save" or field=="load" or field=="delete" then
        if value~=1 and value~=2 and value~=3 and value~=4 then return false,"Invalid loadout slot." end
        if not allowed(owns,"Loadouts") then return false,"Loadouts pass required." end
    else
        return false,"Unknown style option."
    end

    local kit=StyleKit.Normalize(data.styleKit)
    local message="Style updated."
    if pass or field=="vip" then
        kit[field]=value
    else
        local key=tostring(value)
        if field=="save" then
            local preset=choices(kit)
            copyColor(preset,data)
            restrict(preset,owns)
            kit.slots[key]=preset
            message="Loadout "..key.." saved."
        elseif not kit.slots[key] then
            return false,"That loadout is empty."
        elseif field=="delete" then
            kit.slots[key]=nil
            message="Loadout "..key.." deleted."
        else
            -- Recheck at equip time. Locked options revert to the original
            -- look while the saved preset survives temporary loss of access.
            local preset=table.clone(kit.slots[key])
            restrict(preset,owns)
            for name in passes do kit[name]=preset[name] end
            if allowed(owns,"Encore") then kit.vip=preset.vip end
            if allowed(owns,"Spectrum") then copyColor(data,preset) end
            message="Loadout "..key.." equipped."
        end
    end
    data.styleKit=kit
    return true,message
end

return StyleKit

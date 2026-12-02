local Access = {}

-- Historical owner of the archived City Preview experience.
-- Studio is supplied by server RunService, never by a client argument.
-- The client only receives visibility; every test command is checked again here.
Access.OwnerUserId = 11499795799
-- Temporary owner-approved tester access. Disable before any public release.
-- Server-owned only: City Preview place 90337242377543 / universe 10769005350.
-- Verified cloud-reopen evidence: tests/evidence/city-preview-version14-2026-11-06.json.
Access.PrelaunchAllTesters = false
-- The exact City Preview can run the extended tools for the owner.
Access.CityPreviewOwnerTools = true
Access.PrelaunchUniverseIds = {[10769005350] = true}

-- Temporary owner playtesting in the verified Hall and Overworld place pair.
local WORLD_PAIR_OWNER_TOOLS = true
local WORLD_PAIR_OWNER_USER_ID = 218290636
local WORLD_PAIR_UNIVERSE_ID = 10776634121

local function isWorldPairPreview(creatorType, creatorId, isStudio, universeId, placeId)
    return WORLD_PAIR_OWNER_TOOLS and isStudio == false and creatorType == Enum.CreatorType.User
        and creatorId == WORLD_PAIR_OWNER_USER_ID and universeId == WORLD_PAIR_UNIVERSE_ID
        and (placeId == 129633453937072 or placeId == 115277690549844)
end

function Access.IsAuthorized(player, creatorType, creatorId, isStudio, universeId, placeId)
    if player == nil then return false end
    if isStudio == true then return true end
    if universeId == WORLD_PAIR_UNIVERSE_ID then
        return player.UserId == WORLD_PAIR_OWNER_USER_ID
            and isWorldPairPreview(creatorType, creatorId, isStudio, universeId, placeId)
    end
    return creatorType == Enum.CreatorType.User and creatorId == Access.OwnerUserId
        and (player.UserId == Access.OwnerUserId or (Access.PrelaunchAllTesters == true
            and type(universeId) == "number" and universeId > 0 and universeId < math.huge
            and universeId % 1 == 0 and Access.PrelaunchUniverseIds[universeId] == true))
end

-- Deliberately narrower than historical DevCommand visibility: exactly one
-- experience/place pair, not just a universe or the creator's other places.
function Access.IsCityPreviewTools(creatorType, creatorId, isStudio, universeId, placeId)
    return isStudio == false and (Access.CityPreviewOwnerTools == true or Access.PrelaunchAllTesters == true)
        and creatorType == Enum.CreatorType.User and creatorId == Access.OwnerUserId
        and universeId == 10769005350 and Access.PrelaunchUniverseIds[universeId] == true
        and placeId == 90337242377543
end

-- Availability applies to the place. Each player still needs IsAuthorized.
function Access.IsOnlinePreviewTools(creatorType, creatorId, isStudio, universeId, placeId)
    return isWorldPairPreview(creatorType, creatorId, isStudio, universeId, placeId)
        or Access.IsCityPreviewTools(creatorType, creatorId, isStudio, universeId, placeId)
end

return Access

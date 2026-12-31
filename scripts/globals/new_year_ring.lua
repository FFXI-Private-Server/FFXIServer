-----------------------------------
-- New Year's Ring, an item of this server only: worn on December 31 or January 1, server time, every year,
-- it doubles all experience and limit points from monsters. It does nothing on other days.
-- A New Year Moogle in each city gives it on those two days, one per character.
-- It is the game's Jubilee Ring, which nothing else here gives: our own client shows it with its new name.
-----------------------------------
require('scripts/globals/new_year_gift')
-----------------------------------
xi = xi or {}
xi.newYearRing = xi.newYearRing or {}

local ring = xi.newYearRing

ring.moogles = ring.moogles or {} -- { [zone] = id }
ring.isOn    = false -- Loading this file again moves the moogles to their places

local npcName = 'New Year Moogle'

-- Next to the Event Moogles
ring.places =
{
    [xi.zone.PORT_SAN_DORIA] = { x =  17.317, y = -4.000, z = -86.947, rotation = 192 },
    [xi.zone.PORT_BASTOK   ] = { x = 153.084, y =  8.500, z = -40.589, rotation = 128 },
    [xi.zone.PORT_WINDURST ] = { x = -64.640, y = -4.055, z = 143.542, rotation =  64 },
    [xi.zone.LOWER_JEUNO   ] = { x = -16.300, y =  0.000, z =  12.200, rotation =  64 },
}

-- What experience is multiplied by.
ring.multiplier = function(player)
    if player:hasEquipped(xi.item.NEW_YEARS_RING) and xi.newYearGift.year() then
        return 2
    end

    return 1
end

ring.onTrigger = function(player)
    local lines = { 'Happy New Year, kupo!' }

    if player:hasItem(xi.item.NEW_YEARS_RING) then
        table.insert(lines, 'You already have your New Year\'s Ring.')
    elseif
        player:getFreeSlotsCount() == 0 or
        not player:addItem({ id = xi.item.NEW_YEARS_RING, quantity = 1, silent = true })
    then
        table.insert(lines, 'I have a ring for you, but your bag is full. Make some room and come back, kupo!')
    else
        table.insert(lines, 'This New Year\'s Ring is for you.')
    end

    table.insert(lines, 'Wear the ring on December 31 and January 1, and you get twice the experience, every year!')

    for _, line in ipairs(lines) do
        player:printToPlayer(line, xi.msg.channel.NS_SAY, npcName)
    end
end

ring.show = function(isOn)
    for zoneId, place in pairs(ring.places) do
        local zone = GetZone(zoneId)

        if zone then
            if isOn and not ring.moogles[zoneId] then
                local npc = zone:insertDynamicEntity({
                    objtype    = xi.objType.NPC,
                    name       = 'New_Year_Moogle',
                    packetName = npcName,
                    look       = 981,
                    x          = place.x,
                    y          = place.y,
                    z          = place.z,
                    rotation   = place.rotation,
                    onTrigger  = function(player)
                        xi.newYearRing.onTrigger(player)
                    end,
                })

                ring.moogles[zoneId] = npc:getID()
            end

            local npc = ring.moogles[zoneId] and GetNPCByID(ring.moogles[zoneId])
            if npc then
                npc:setPos(place.x, place.y, place.z, place.rotation)
                npc:setStatus(isOn and xi.status.NORMAL or xi.status.DISAPPEAR)
            end
        end
    end

    ring.isOn = isOn
end

ring.onTimeServerTick = function()
    local isOn = xi.newYearGift.year() ~= nil
    if isOn ~= ring.isOn then
        ring.show(isOn)
    end
end

return ring

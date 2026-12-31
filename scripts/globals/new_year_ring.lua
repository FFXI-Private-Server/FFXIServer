-----------------------------------
-- New Year's Ring, an item of this server only: worn from December 31 to January 5, server time, every year,
-- it doubles all experience and limit points from monsters. It does nothing on other days.
-- The New Year Moogles in the cities give it on those days, one per character.
-- It is the game's Jubilee Ring, which nothing else here gives: our own client shows it with its new name.
-----------------------------------
xi = xi or {}
xi.newYearRing = xi.newYearRing or {}

local ring = xi.newYearRing

ring.moogles = ring.moogles or {} -- { [index in ring.places] = id }
ring.isOn    = false -- Loading this file again moves the moogles to their places

local npcName = 'New Year Moogle'

-- Next to the Event Moogles, then at every city gate to a field
ring.places =
{
    { zone = xi.zone.PORT_SAN_DORIA,     x =   17.317, y =  -4.000, z =  -86.947, rotation = 192 },
    { zone = xi.zone.PORT_BASTOK,        x =  153.084, y =   8.500, z =  -40.589, rotation = 128 },
    { zone = xi.zone.PORT_WINDURST,      x =  -64.640, y =  -4.055, z =  143.542, rotation =  64 },
    { zone = xi.zone.LOWER_JEUNO,        x =  -16.300, y =   0.000, z =   12.200, rotation =  64 },
    { zone = xi.zone.SOUTHERN_SAN_DORIA, x =  109.380, y =  -1.000, z =  -47.590, rotation =  60 }, -- East Ronfaure
    { zone = xi.zone.SOUTHERN_SAN_DORIA, x = -104.290, y =  -0.070, z =  -53.690, rotation = 123 }, -- West Ronfaure
    { zone = xi.zone.NORTHERN_SAN_DORIA, x = -243.040, y =   7.800, z =   49.840, rotation =  96 }, -- West Ronfaure
    { zone = xi.zone.NORTHERN_SAN_DORIA, x = -127.220, y =  11.800, z =  202.710, rotation =  65 }, -- Carpenters' Landing
    { zone = xi.zone.BASTOK_MINES,       x =   -9.810, y =  -1.160, z = -127.710, rotation = 100 }, -- South Gustaberg
    { zone = xi.zone.BASTOK_MARKETS,     x = -357.900, y = -10.600, z = -182.690, rotation = 122 }, -- South Gustaberg
    { zone = xi.zone.PORT_BASTOK,        x =  134.030, y =   4.970, z =   -1.290, rotation =   4 }, -- North Gustaberg
    { zone = xi.zone.WINDURST_WATERS,    x =  -45.000, y =  -5.200, z =  238.910, rotation = 224 }, -- West Sarutabaruta
    { zone = xi.zone.PORT_WINDURST,      x = -239.560, y =  -8.200, z =  194.500, rotation = 162 }, -- West Sarutabaruta
    { zone = xi.zone.WINDURST_WOODS,     x =  118.970, y =  -5.200, z =  -35.030, rotation =  32 }, -- East Sarutabaruta
    { zone = xi.zone.LOWER_JEUNO,        x = -117.040, y =  -0.090, z = -195.090, rotation = 104 }, -- Rolanberry Fields
    { zone = xi.zone.UPPER_JEUNO,        x = -104.260, y =  -0.200, z =  181.640, rotation = 190 }, -- Batallia Downs
    { zone = xi.zone.PORT_JEUNO,         x =   46.660, y =  -0.180, z =    6.150, rotation =  33 }, -- Sauromugue Champaign
    { zone = xi.zone.PORT_JEUNO,         x = -165.750, y =  10.820, z =   97.460, rotation = 255 }, -- Qufim Island
}

ring.isSeason = function(time)
    local date = os.date('*t', time)

    return (date.month == 12 and date.day == 31) or (date.month == 1 and date.day <= 5)
end

ring.isOpen = function()
    return ring.isSeason(GetSystemTime())
end

-- What experience is multiplied by.
ring.multiplier = function(player)
    if player:hasEquipped(xi.item.NEW_YEARS_RING) and ring.isOpen() then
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

    table.insert(lines, 'Wear the ring from December 31 to January 5, and you get twice the experience, every year!')

    for _, line in ipairs(lines) do
        player:printToPlayer(line, xi.msg.channel.NS_SAY, npcName)
    end
end

ring.show = function(isOn)
    for index, place in ipairs(ring.places) do
        local zone = GetZone(place.zone)

        if zone then
            if isOn and not ring.moogles[index] then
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

                ring.moogles[index] = npc:getID()
            end

            local npc = ring.moogles[index] and GetNPCByID(ring.moogles[index])
            if npc then
                npc:setPos(place.x, place.y, place.z, place.rotation)
                npc:setStatus(isOn and xi.status.NORMAL or xi.status.DISAPPEAR)
            end
        end
    end

    ring.isOn = isOn
end

ring.onTimeServerTick = function()
    local isOn = ring.isOpen()
    if isOn ~= ring.isOn then
        ring.show(isOn)
    end
end

return ring

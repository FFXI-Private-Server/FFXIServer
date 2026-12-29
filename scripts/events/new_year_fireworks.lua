-----------------------------------
-- New Year fireworks over the cities, every night in Vana'diel from December 26 to January 5 (Japan time).
-- The model holds the whole show and plays it over and over for as long as it can be seen.
-----------------------------------
xi = xi or {}
xi.events = xi.events or {}
xi.events.newYearFireworks = xi.events.newYearFireworks or {}

local fireworks = xi.events.newYearFireworks

fireworks.launchers = fireworks.launchers or {} -- What stands in each zone: { id, ... }
fireworks.isOn      = fireworks.isOn or false

local look = '0x0000470100000000000000000000000000000000' -- Model 327

-- The fireworks burst 150 yalms over the launcher and 40 to 65 to its side, so it stands deep under the ground
-- to have them above the roofs. After a change here, what stands is taken away and placed again.
local depth = 90

-- { x, y, z } of the ground
fireworks.places =
{
    [xi.zone.SOUTHERN_SAN_DORIA] = { {    0.000,   2.000,   -4.000 }, { -103.000,   2.000,  -10.000 }, {  104.000,   2.000,  -12.000 }, {  140.000, -2.000, 140.000 } },
    [xi.zone.NORTHERN_SAN_DORIA] = { {    0.000,  -0.200,   60.000 }, {  -86.000,  -0.200,   54.000 }, {   74.000,  -0.200,   46.000 } },
    [xi.zone.PORT_SAN_DORIA    ] = { {   10.000,  -4.000,  -95.000 }, {   -6.000,  -9.300, -140.000 }, {  -75.000,  -4.000, -105.000 } },
    [xi.zone.BASTOK_MINES      ] = { {    0.000,  -1.000,  -70.000 }, {   54.000,   0.000, -110.000 } },
    [xi.zone.BASTOK_MARKETS    ] = { { -325.000, -10.000, -145.000 }, { -200.000,  -6.000,  -78.000 }, {  -95.000,  -4.000, -102.000 }, { -217.000, -2.000, 60.000 } },
    [xi.zone.PORT_BASTOK       ] = { {  116.000,   8.500,  -40.000 }, { -170.000,  -6.000,   -8.000 }, {  -28.000,  -3.300,   16.000 } },
    [xi.zone.WINDURST_WATERS   ] = { {  -40.000,  -3.500,   66.000 }, {  -46.000,  -1.000, -166.000 }, {  148.000,   0.000,  150.000 } },
    [xi.zone.WINDURST_WALLS    ] = { {   44.000,  -3.600,  -62.000 }, {    2.000, -16.200,  120.000 }, {  115.000,  -3.000,  113.000 } },
    [xi.zone.PORT_WINDURST     ] = { {  -78.000,  -5.000,  146.000 }, {    0.000,  -4.000,  107.000 }, {  175.000,  -5.000,  150.000 } },
    [xi.zone.WINDURST_WOODS    ] = { {    0.000,   2.000,  -48.000 }, {   70.000,  -3.600, -120.000 }, {  -58.000,  -1.000, -110.000 } },
    [xi.zone.UPPER_JEUNO       ] = { {  -45.000,   0.000,    0.000 }, {  -52.000,   8.200,   92.000 } },
    [xi.zone.LOWER_JEUNO       ] = { {  -13.000,   0.000,  -30.000 }, {  -18.000,   0.000,   20.000 } },
    [xi.zone.PORT_JEUNO        ] = { {  -20.000,   0.000,    0.000 }, {  -77.000,   0.000,    0.000 } },
    [xi.zone.RULUDE_GARDENS    ] = { {    0.000,   3.000,    0.000 }, {  -70.000,   5.600,   -8.000 } },
}

if fireworks.depth ~= depth then
    for _, ids in pairs(fireworks.launchers) do
        for _, id in ipairs(ids) do
            local npc = GetNPCByID(id)
            if npc then
                npc:setStatus(xi.status.INVISIBLE)
            end
        end
    end

    fireworks.launchers = {}
    fireworks.isOn      = false
end

fireworks.depth = depth

fireworks.enabledCheck = function()
    local month = JstMonth()
    local day   = JstDayOfTheMonth()

    return (month == 12 and day >= 26) or (month == 1 and day <= 5)
end

fireworks.isNight = function()
    local hour = VanadielHour()

    return hour >= 18 or hour < 6
end

local function place(zone, spot, rotation)
    local npc = zone:insertDynamicEntity({
        objtype              = xi.objType.NPC,
        name                 = '     ',
        look                 = look,
        x                    = spot[1],
        y                    = spot[2] + depth,
        z                    = spot[3],
        rotation             = rotation,
        widescan             = 0,
        entityFlags          = 2075,
        namevis              = 64,
        releaseIdOnDisappear = true,
    })

    if npc then
        npc:setNpcAlwaysRelevant(true) -- Too deep to be in anyone's range
        return npc:getID()
    end
end

fireworks.show = function(isOn)
    for zoneId, spots in pairs(fireworks.places) do
        local zone = GetZone(zoneId)

        if zone then
            if isOn and not fireworks.launchers[zoneId] then
                local ids = {}
                for index, spot in ipairs(spots) do
                    table.insert(ids, place(zone, spot, index * 80 % 256))
                end

                fireworks.launchers[zoneId] = ids
            end

            for _, id in ipairs(fireworks.launchers[zoneId] or {}) do
                local npc = GetNPCByID(id)
                if npc then
                    npc:setStatus(isOn and xi.status.NORMAL or xi.status.INVISIBLE)
                end
            end
        end
    end

    fireworks.isOn = isOn
end

fireworks.onTimeServerTick = function()
    local isOn = fireworks.enabledCheck() and fireworks.isNight()
    if isOn ~= fireworks.isOn then
        fireworks.show(isOn)
    end
end

return fireworks

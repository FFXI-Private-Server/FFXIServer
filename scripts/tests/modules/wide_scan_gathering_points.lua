describe('Gathering points on wide scan', function()
    ---@type CClientEntityPair
    local player

    -- Asks for the wide scan list and returns the kind of each entry, by entity index.
    ---@return table<integer, integer>
    local function wideScan()
        local ffi  = require('ffi')
        local data = ffi.new('uint8_t[8]')
        data[4]    = 1

        -- The server limits how often a player can scan.
        xi.test.world:skipTime(5)
        player.packets:clear()
        player.packets:send(0x0F4, data, assert(ffi.sizeof(data)))
        xi.test.world:tick()

        local found = {}
        for _, packet in ipairs(player.packets:getIncoming()) do
            if packet.type == 0x0F4 then
                found[packet.data[0x04] + packet.data[0x05] * 256] = bit.band(packet.data[0x07], 7)
            end
        end

        return found
    end

    local points =
    {
        { zone = xi.zone.ZERUHN_MINES,      name = 'Mining_Point'     },
        { zone = xi.zone.EAST_RONFAURE,     name = 'Logging_Point'    },
        { zone = xi.zone.WEST_SARUTABARUTA, name = 'Harvesting_Point' },
        { zone = xi.zone.TAHRONGI_CANYON,   name = 'Excavation_Point' },
    }

    for _, point in ipairs(points) do
        it(string.format('lists every %s in zone %d as an NPC', point.name, point.zone), function()
            player = xi.test.world:spawnPlayer({ zone = point.zone })

            -- A zone starts with its points hidden until their first respawn.
            xi.test.world:skipTime(600)
            xi.test.world:tick()

            local npcs = player:getZone():queryEntitiesByName(point.name)
            assert(#npcs > 0, 'expected gathering points in the zone')

            for _, npc in ipairs(npcs) do
                player:setPos(npc:getXPos(), npc:getYPos(), npc:getZPos())
                assert(wideScan()[npc:getTargID()] == 1, string.format('expected %d on the list', npc:getID()))
            end
        end)
    end

    it('leaves a used up point out until it is back', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.ZERUHN_MINES })

        local npc = player:getZone():queryEntitiesByName('Mining_Point')[1]
        player:setPos(npc:getXPos(), npc:getYPos(), npc:getZPos())
        npc:setStatus(xi.status.DISAPPEAR)
        assert(wideScan()[npc:getTargID()] == nil, 'expected the hidden point to be left out')

        npc:setStatus(xi.status.NORMAL)
        assert(wideScan()[npc:getTargID()] == 1, 'expected the point back on the list')
    end)
end)

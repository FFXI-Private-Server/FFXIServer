describe('!zone jail', function()
    local command = require('scripts/commands/zone')
    local cells   = require('scripts/commands/jail').cells

    local function use(text)
        local player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE })
        command.onTrigger(player, string.format('!zone%s', text))
        xi.test.world:tick()

        return player
    end

    local function assertInCell(text, cellId)
        local player = use(text)
        assert(player:getZoneID() == xi.zone.MORDION_GAOL, string.format('"%s" did not lead to the jail', text))
        assert(math.abs(player:getXPos() - cells[cellId][1]) < 1 and math.abs(player:getZPos() - cells[cellId][3]) < 1, string.format('"%s" is not cell %u', text, cellId))
    end

    it('leads to the cells of !jail', function()
        assert(#cells == 32, 'the number of cells changed')
        assertInCell(' jail', 1)
        assertInCell(' jail 1', 1)
        assertInCell(' JAIL 32', 32)
    end)

    it('knows no other cells', function()
        for _, text in ipairs({ ' jail 0', ' jail 33' }) do
            assert(use(text):getZoneID() == xi.zone.WEST_RONFAURE, string.format('"%s" led somewhere', text))
        end
    end)

    it('still takes a zone number', function()
        assert(use(' 230'):getZoneID() == xi.zone.SOUTHERN_SAN_DORIA, 'not in San d\'Oria')
    end)
end)

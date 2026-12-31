describe('New adventurer mark', function()
    ---@type CClientEntityPair
    local player

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WAR, level = 5 })
        player:setNewPlayer(true)
    end)

    it('goes away for AI players when they enter a zone', function()
        player:setCharVar('AIPlayer', 1)
        player:gotoZone(xi.zone.EAST_RONFAURE)
        assert(not player:getNewPlayer(), 'the AI player still has it')
    end)

    it('stays for people', function()
        player:gotoZone(xi.zone.EAST_RONFAURE)
        assert(player:getNewPlayer(), 'a person lost it')
    end)
end)

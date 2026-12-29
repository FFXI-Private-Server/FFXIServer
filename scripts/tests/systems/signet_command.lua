describe('!signet', function()
    local command = require('scripts/commands/signet')

    it('gives signet instead of sanction', function()
        local player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE })
        player:addStatusEffect(xi.effect.SANCTION, { duration = 3600, origin = player })
        command.onTrigger(player)
        assert(player:hasStatusEffect(xi.effect.SIGNET), 'no signet')
        assert(not player:hasStatusEffect(xi.effect.SANCTION), 'sanction stayed')

        local left = player:getStatusEffect(xi.effect.SIGNET):getDuration() / 1000
        assert(left >= 4 * 3600 and left <= 24 * 3600, 'lasts ' .. left)
        command.onTrigger(player)
        assert(player:hasStatusEffect(xi.effect.SIGNET), 'gone when asked again')
    end)

    it('gives none to the dead', function()
        local player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE })
        player:setHP(0)
        command.onTrigger(player)
        assert(not player:hasStatusEffect(xi.effect.SIGNET), 'got one')
    end)
end)

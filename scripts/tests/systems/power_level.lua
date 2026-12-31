describe('!pl', function()
    ---@type CClientEntityPair
    local player
    ---@type CClientEntityPair
    local healer
    local command = require('scripts/commands/pl')

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WAR, level = 5 })
        healer = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WHM, level = 50 })
        healer:setCharVar('AIPlayer', 1)
        healer:setCharVar('[PL]Healer', 1)
        player:setPos(-100, -60, 300, 10)
        healer:setPos(-300, -60, 300, 10)

        -- Here all zones are in one process
        stub('SendLuaFuncStringToZone', function(_, _, text)
            assert(loadstring(text))()
        end)
    end)

    local function wanted()
        return player:getCharVar('[PL]Wanted') == 1
    end

    local function go(who)
        command.onTrigger(who or healer, 'go', player:getID(), player:getZoneID())
    end

    it('is asked for and ended', function()
        command.onTrigger(player)
        assert(wanted(), 'not asked')
        command.onTrigger(player, 'OFF')
        assert(not wanted(), 'not ended')
    end)

    it('is asked for again', function()
        command.onTrigger(player)
        command.onTrigger(player)
        assert(wanted(), 'asking again ended it')
        assert(player:getLocalVar('[PL]Again') > GetSystemTime(), 'not passed on')
    end)

    it('is not for level 10', function()
        player:setLevel(10)
        command.onTrigger(player)
        assert(not wanted(), 'level 10 got one')
    end)

    it('is not for cities', function()
        player:gotoZone(xi.zone.SOUTHERN_SAN_DORIA)
        command.onTrigger(player)
        assert(not wanted(), 'came to a city')
    end)

    it('ends at level 10', function()
        command.onTrigger(player)
        xi.player.onPlayerLevelUp(player)
        assert(wanted(), 'ended too early')
        player:setLevel(10)
        xi.player.onPlayerLevelUp(player)
        assert(not wanted(), 'goes on')
    end)

    it('moves the healer to the player', function()
        command.onTrigger(player)
        go()
        assert(healer:checkDistance(player) < 1, 'is not there')
        assert(math.abs(player:getXPos() + 100) < 1, 'the player moved')
    end)

    it('moves the healer to another zone', function()
        command.onTrigger(player)
        player:gotoZone(xi.zone.EAST_RONFAURE)
        local x, y, z, zone
        stub('xi.powerLevel.arrive', function(_, ...)
            x, y, z, _, zone = ...
        end)
        go()
        assert(zone == xi.zone.EAST_RONFAURE, 'wrong zone')
        assert(math.abs(x - player:getXPos()) < 1 and math.abs(z - player:getZPos()) < 1 and y, 'wrong place')
    end)

    it('only goes to who asked', function()
        go()
        assert(healer:checkDistance(player) > 100, 'went to someone who did not ask')
    end)

    it('can not be used by people', function()
        command.onTrigger(player)
        healer:setCharVar('AIPlayer', 0)
        go()
        healer:setCharVar('AIPlayer', 1)
        healer:setCharVar('[PL]Healer', 0)
        go()
        assert(healer:checkDistance(player) > 100, 'someone else used it')
    end)

    it('tells the healer about sleep and poison, and nobody else', function()
        local told = {}
        stub('CBaseEntity.printToPlayer', function(_, message)
            table.insert(told, message)
        end)

        player:setCharVar('[PL]Wanted', 1)
        player:addStatusEffect(xi.effect.SLEEP_I, { power = 1, duration = 60, origin = player })
        command.onTrigger(player, 'look', player:getID())
        assert(#told == 0, 'told the player')

        healer:setPos(player:getXPos(), player:getYPos(), player:getZPos())
        command.onTrigger(healer, 'look', player:getID())
        assert(#told == 1 and told[1] == string.format('[PL] %u sleep', player:getID()), told[1] or 'nothing told')
    end)

    it('teaches AI players the cures of their level, and nobody else', function()
        local mage = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WHM, level = 20 })
        xi.powerLevel.learnCures(mage)
        assert(not mage:hasSpell(xi.magic.spell.CURE_II), 'taught a person')
        mage:setCharVar('AIPlayer', 1)
        xi.powerLevel.learnCures(mage)
        assert(mage:hasSpell(xi.magic.spell.CURE_II), 'not taught')
        assert(not mage:hasSpell(xi.magic.spell.CURE_III), 'taught too early')
        assert(not mage:hasSpell(xi.magic.spell.RAISE), 'taught Raise too early')
        mage:setLevel(25)
        xi.powerLevel.learnCures(mage)
        assert(mage:hasSpell(xi.magic.spell.RAISE), 'not taught Raise')
    end)
end)

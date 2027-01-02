describe('!regen and !refresh', function()
    local regen   = require('scripts/commands/regen')
    local refresh = require('scripts/commands/refresh')

    local function spawn(level)
        return xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WHM, level = level })
    end

    it('gives more HP at higher levels', function()
        for level, power in pairs({ [1] = 1, [24] = 1, [25] = 2, [49] = 2, [50] = 3, [75] = 3 }) do
            local player = spawn(level)
            regen.onTrigger(player)
            assert(player:getStatusEffect(xi.effect.REGEN):getPower() == power, string.format('wrong at level %u', level))
        end
    end)

    it('gives 1 MP from level 10', function()
        local low = spawn(9)
        refresh.onTrigger(low)
        assert(not low:hasStatusEffect(xi.effect.REFRESH), 'level 9 got it')

        for _, level in ipairs({ 10, 75 }) do
            local player = spawn(level)
            refresh.onTrigger(player)
            assert(player:getStatusEffect(xi.effect.REFRESH):getPower() == 1, string.format('wrong at level %u', level))
        end
    end)

    it('keeps the stronger spell, and the spell replaces it', function()
        local player = spawn(75)
        player:addStatusEffect(xi.effect.REGEN, { power = 5, duration = 75, origin = player })
        player:addStatusEffect(xi.effect.REFRESH, { power = 3, duration = 150, origin = player })
        regen.onTrigger(player)
        refresh.onTrigger(player)
        assert(player:getStatusEffect(xi.effect.REGEN):getPower() == 5, 'the spell was replaced')
        assert(player:getStatusEffect(xi.effect.REFRESH):getPower() == 3, 'the spell was replaced')

        local other = spawn(75)
        regen.onTrigger(other)
        other:addStatusEffect(xi.effect.REGEN, { power = 5, duration = 75, origin = other })
        assert(other:getStatusEffect(xi.effect.REGEN):getPower() == 5, 'the spell did not take over')
    end)

    it('gives none to the dead', function()
        local player = spawn(75)
        player:setHP(0)
        regen.onTrigger(player)
        refresh.onTrigger(player)
        assert(not player:hasStatusEffect(xi.effect.REGEN) and not player:hasStatusEffect(xi.effect.REFRESH), 'got one')
    end)
end)

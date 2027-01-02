describe('God mode', function()
    ---@type CClientEntityPair
    local player

    ---@type CBaseEntity
    local mob

    -- walks up to the mob and tells if it attacks
    local function isNoticed()
        player.actions:move(mob:getXPos() + 1, mob:getYPos(), mob:getZPos())
        xi.test.world:tick()

        return mob:isEngaged()
    end

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WAR, level = 1 })

        local start = player:getPos()

        mob = player:getZone():insertDynamicEntity({
            objtype              = xi.objType.MOB,
            name                 = 'Guard',
            template             = 'Orcish_Fodder',
            releaseIdOnDisappear = true,
        })

        mob:setSpawn(start.x + 30, start.y, start.z)
        mob:spawn()
        mob:setMobMod(xi.mobMod.ALWAYS_AGGRO, 1)
        mob:setMobMod(xi.mobMod.DETECTION, xi.detects.HEARING)
        mob:setMobMod(xi.mobMod.NO_MOVE, 1)

        -- A mob leaves players alone for a while after it spawned.
        for _ = 1, 10 do
            xi.test.world:skipTime(5)
            xi.test.world:tickEntity(mob)
        end
    end)

    it('keeps monsters from attacking a GM', function()
        player:setGMLevel(5)
        player:setCharVar('GodMode', 1)
        assert(not isNoticed(), 'the mob attacked a GM in god mode')

        player:setCharVar('GodMode', 0)
        assert(isNoticed(), 'the mob did not attack after god mode')
    end)

    it('does nothing for a player who is not a GM', function()
        player:setCharVar('GodMode', 1)
        assert(isNoticed(), 'the mob did not attack a player')
    end)
end)

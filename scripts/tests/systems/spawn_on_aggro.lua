describe('Spawning on aggro', function()
    -- calls enough others into the same spot to make the list of nearby entities grow
    local function callOthers(mob)
        for _ = 1, 7 do
            local other = mob:getZone():insertDynamicEntity({
                objtype              = xi.objType.MOB,
                name                 = 'Helper',
                template             = 'Orcish_Fodder',
                releaseIdOnDisappear = true,
            })

            other:setSpawn(mob:getXPos(), mob:getYPos(), mob:getZPos())
            other:spawn()
        end
    end

    it('is safe while the player is being shown the mobs around', function()
        local player  = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WAR, level = 1 })
        local start   = player:getPos()
        local callers = {}
        local calls   = 0

        for index = 1, 30 do
            local mob = player:getZone():insertDynamicEntity({
                objtype  = xi.objType.MOB,
                name     = 'Caller',
                template = 'Orcish_Fodder',

                onMobEngage = function(mobArg)
                    calls = calls + 1
                    callOthers(mobArg)
                end,
            })

            mob:setSpawn(start.x + 15 + (index % 6) * 10, start.y, start.z + math.floor(index / 6) * 10)
            mob:spawn()
            mob:setMobMod(xi.mobMod.ALWAYS_AGGRO, 1)
            mob:setMobMod(xi.mobMod.DETECTION, xi.detects.HEARING)
            mob:setMobMod(xi.mobMod.NO_MOVE, 1)
            callers[index] = mob
        end

        -- A mob leaves players alone for a while after it spawned.
        for _ = 1, 10 do
            xi.test.world:skipTime(5)
        end

        for _, mob in ipairs(callers) do
            player:setHP(player:getMaxHP())
            player.actions:move(mob:getXPos() + 2, mob:getYPos(), mob:getZPos())
            xi.test.world:tick()
        end

        assert(calls > 10, 'the mobs did not notice the player')
    end)
end)

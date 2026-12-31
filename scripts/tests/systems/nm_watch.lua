describe('Notorious monster watch', function()
    local watch = xi.nmWatch
    local lizzy = '107 Leaping_Lizzy'
    local crab  = '107 Bubbly_Bernie'
    local now

    ---@type CBaseEntity
    local mob

    before_each(function()
        xi.test.world:spawnPlayer({ zone = xi.zone.SOUTH_GUSTABERG, job = xi.job.WAR, level = 10 })
        now = GetSystemTime()
        watch.check(now)
        mob = GetMobByID(watch.groups[lizzy][1])
    end)

    after_each(function()
        DespawnMob(mob:getID())
        mob:setLocalVar('pop', 0)
        SetServerVariable('[NM]107 Leaping_Lizzy', 0)
        SetServerVariable('[NK]107 Leaping_Lizzy', 0)
        watch.states[lizzy] = nil
    end)

    it('knows when one is up', function()
        assert(GetServerVariable('[NM]107 Leaping_Lizzy') == 0, 'Not waiting at first')

        SpawnMob(mob:getID())
        watch.check(now)
        assert(GetServerVariable('[NM]107 Leaping_Lizzy') == 1, 'Not up')
    end)

    it('knows when one comes back, and since when', function()
        local bernie = GetMobByID(watch.groups[crab][1])
        bernie:setRespawnTime(3600)
        watch.check(now)

        local due = GetServerVariable('[NM]107 Bubbly_Bernie')
        assert(math.abs(due - now - 3600) <= 5, string.format('Due in %d', due - now))
        assert(GetServerVariable('[NK]107 Bubbly_Bernie') == now, 'Wrong start')

        watch.check(now + 2)
        assert(GetServerVariable('[NM]107 Bubbly_Bernie') == due, 'Written again')
        assert(GetServerVariable('[NK]107 Bubbly_Bernie') == now, 'Started again')

        bernie:setRespawnTime(0)
        watch.check(now + 60)
        assert(GetServerVariable('[NM]107 Bubbly_Bernie') == 0, 'Still due')
        SetServerVariable('[NK]107 Bubbly_Bernie', 0)
    end)

    it('knows when a placeholder can bring one', function()
        mob:setLocalVar('pop', now + 600)
        watch.check(now)
        assert(GetServerVariable('[NM]107 Leaping_Lizzy') == -(now + 600), 'Wrong time')
    end)

    it('leaves out the placeholders', function()
        assert(not watch.groups['107 Rock_Lizard'], 'Watches a Rock Lizard')
    end)
end)

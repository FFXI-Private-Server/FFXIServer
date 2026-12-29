describe('New Year fireworks', function()
    local fireworks = xi.events.newYearFireworks
    local isNight   = fireworks.isNight
    local isEnabled = fireworks.enabledCheck

    after_each(function()
        fireworks.show(false)
        fireworks.isNight      = isNight
        fireworks.enabledCheck = isEnabled
    end)

    local function at(night, season)
        fireworks.isNight      = function() return night end
        fireworks.enabledCheck = function() return season end
        xi.server.onTimeServerTick()
    end

    it('stand in the city at night and are gone by day and out of season', function()
        xi.test.world:spawnPlayer({ zone = xi.zone.NORTHERN_SAN_DORIA })
        at(true, true)

        local ids = fireworks.launchers[xi.zone.NORTHERN_SAN_DORIA]
        assert(ids and #ids == #fireworks.places[xi.zone.NORTHERN_SAN_DORIA], 'Not every launcher was placed')
        assert(GetNPCByID(ids[1]):getStatus() == xi.status.NORMAL, 'Not visible at night')

        at(false, true)
        assert(GetNPCByID(ids[1]):getStatus() == xi.status.INVISIBLE, 'Visible by day')

        at(true, true)
        assert(fireworks.launchers[xi.zone.NORTHERN_SAN_DORIA] == ids, 'Placed twice')
        assert(GetNPCByID(ids[1]):getStatus() == xi.status.NORMAL, 'Did not come back')

        at(true, false)
        assert(GetNPCByID(ids[1]):getStatus() == xi.status.INVISIBLE, 'Visible out of season')
    end)

    it('come after the Starlight Celebration, which is off', function()
        assert(xi.events.starlightCelebration.enabledCheck() == false)
    end)
end)

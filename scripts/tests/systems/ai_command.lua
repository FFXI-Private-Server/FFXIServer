describe('!ai go', function()
    local command = require('scripts/commands/ai')

    local function visitor(name, level, zone, jobLevel)
        local went = {}
        return went,
        {
            getName        = function() return name end,
            getMainLvl     = function() return level end,
            getMainJob     = function() return xi.job.BLM end,
            getJobLevel    = function() return jobLevel or level end,
            getZoneID      = function() return zone end,
            isDead         = function() return false end,
            inMogHouse     = function() return false end,
            isInEvent      = function() return false end,
            printToPlayer  = function() end,
            setPos         = function(_, x, y, z, rot, to) went.zone = to end,
        }
    end

    local function goes(name, level, from, to, jobLevel)
        local went, who = visitor(name, level, from, jobLevel)
        command.onTrigger(who, 'go ' .. to)
        return went.zone
    end

    it('takes AI players from a town to an outpost, Selbina and Mhaura', function()
        assert(goes('[AI]Koko', 10, xi.zone.SOUTHERN_SAN_DORIA, xi.zone.VALKURM_DUNES) == xi.zone.VALKURM_DUNES)
        assert(goes('[AI]Koko', 10, xi.zone.SOUTHERN_SAN_DORIA, xi.zone.SELBINA) == xi.zone.SELBINA)
        assert(goes('[AI]Koko', 10, xi.zone.WINDURST_WOODS, xi.zone.MHAURA) == xi.zone.MHAURA)
        assert(goes('[AI]Koko', 9, xi.zone.BASTOK_MINES, xi.zone.QUFIM_ISLAND, 23) == xi.zone.QUFIM_ISLAND, 'level sync counted')
    end)

    it('takes nobody else, and nowhere else', function()
        assert(not goes('Koko', 75, xi.zone.SOUTHERN_SAN_DORIA, xi.zone.VALKURM_DUNES), 'a person went')
        assert(not goes('[AI]Koko', 9, xi.zone.SOUTHERN_SAN_DORIA, xi.zone.VALKURM_DUNES), 'too low')
        assert(not goes('[AI]Koko', 14, xi.zone.SOUTHERN_SAN_DORIA, xi.zone.JUGNER_FOREST), 'too low for Jugner')
        assert(not goes('[AI]Koko', 75, xi.zone.WEST_RONFAURE, xi.zone.VALKURM_DUNES), 'not from a town')
        assert(not goes('[AI]Koko', 75, xi.zone.SOUTHERN_SAN_DORIA, xi.zone.LOWER_JEUNO), 'not a destination')
    end)
end)

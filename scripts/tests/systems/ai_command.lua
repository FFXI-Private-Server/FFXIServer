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

describe('!ai back', function()
    local command = require('scripts/commands/ai')

    local function where(name, text, times)
        local vars, moves = {}, {}
        local who =
        {
            getName       = function() return name end,
            isDead        = function() return false end,
            inMogHouse    = function() return false end,
            isInEvent     = function() return false end,
            getBattlefield = function() return nil end,
            getRotPos     = function() return 0 end,
            getLocalVar   = function(_, var) return vars[var] or 0 end,
            setLocalVar   = function(_, var, value) vars[var] = value end,
            printToPlayer = function() end,
            setPos        = function(_, x, y, z) table.insert(moves, { x, y, z }) end,
        }
        for _ = 1, times or 1 do
            command.onTrigger(who, text)
        end
        return moves
    end

    it('moves a stuck AI player within its zone, once in a while', function()
        local moves = where('[AI]Otto', 'back -12.5 3.0 400.1', 3)
        assert(#moves == 1 and moves[1][1] == -12.5 and moves[1][2] == 3 and moves[1][3] == 400.1)
    end)

    it('never moves people', function()
        assert(#where('Otto', 'back -12.5 3.0 400.1') == 0)
    end)
end)

describe('!ai bind', function()
    local command = require('scripts/commands/ai')

    local function member(id, name, job, zone, isPC)
        local heard = {}
        return heard,
        {
            getID         = function() return id end,
            getName       = function() return name end,
            getMainJob    = function() return job end,
            getZoneID     = function() return zone or xi.zone.VALKURM_DUNES end,
            isPC          = function() return isPC ~= false end,
            printToPlayer = function(_, message) table.insert(heard, message) end,
        }
    end

    it('holds the mages of your own party, and nobody else', function()
        local told, player   = member(7, 'Otto', xi.job.WHM)
        local healer, white  = member(8, '[AI]Popo', xi.job.WHM)
        local nuker, black   = member(9, '[AI]Koko', xi.job.BLM)
        local tank, warrior  = member(10, '[AI]Dric', xi.job.WAR)
        local far, away      = member(11, '[AI]Sha', xi.job.WHM, xi.zone.SELBINA)
        local friend, person = member(12, 'Hilda', xi.job.BLM)
        player.getParty      = function() return { player, white, black, warrior, away, person } end

        command.onTrigger(player, 'bind')
        assert(healer[1] == '[AI] bind 7' and nuker[1] == '[AI] bind 7', 'not told')
        assert(#tank == 0 and #far == 0 and #friend == 0, 'told someone else')
        assert(told[1]:find('Popo') and told[1]:find('Koko'), told[1])

        command.onTrigger(player, 'UNBIND')
        assert(healer[2] == '[AI] unbind 7' and tank[1] == '[AI] unbind 7' and #friend == 0, 'not let go')
    end)
end)

describe('!ai bring', function()
    local command = require('scripts/commands/ai')
    ---@type CClientEntityPair
    local player
    ---@type CClientEntityPair
    local friend
    local names

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE })
        friend = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE })
        names  = {}

        -- Only the far zone matters, and characters here have no brackets in their names
        stub('SendLuaFuncStringToZone', function(_, zoneId, text)
            table.insert(names, { zone = zoneId, text = text })
        end)
    end)

    local function together()
        player.actions:inviteToParty(friend)
        friend.actions:acceptPartyInvite()
        friend:gotoZone(xi.zone.PORT_JEUNO)
        assert(friend:getLeaderID() == player:getLeaderID(), 'no party')
    end

    local function sentTo(zoneId)
        for _, sent in ipairs(names) do
            if sent.zone == zoneId then
                return sent.text
            end
        end
    end

    local function run(text, asAI)
        if asAI then
            text = text:gsub("other:getName%(%):sub%(1, 4%) == '%[AI%]'", 'true')
        end

        names = {}
        assert(loadstring(text))()
    end

    it('calls the party from every other zone, once a minute', function()
        together()
        command.onTrigger(player, 'bring')
        assert(sentTo(xi.zone.PORT_JEUNO), 'far zone not asked')
        assert(not sentTo(xi.zone.WEST_RONFAURE), 'asked its own zone')

        names = {}
        command.onTrigger(player, 'bring')
        assert(#names == 0, 'twice in a minute')
        local left = player:getCharVar('[AI]BringAgain') - GetSystemTime()
        assert(left > 50 and left <= 60, 'wait: ' .. left)
    end)

    it('moves AI players of the party, and never people', function()
        together()
        command.onTrigger(player, 'bring')
        local text = sentTo(xi.zone.PORT_JEUNO)

        run(text)
        assert(#names == 0, 'a person was called')
        run(text, true)
        assert(#names == 1 and names[1].zone == xi.zone.WEST_RONFAURE and names[1].text:find('is on the way'), 'nobody came')
        run(names[1].text)
    end)

    it('leaves other parties alone, and asks nobody when solo', function()
        command.onTrigger(player, 'bring')
        assert(#names == 0, 'asked while solo')
    end)
end)

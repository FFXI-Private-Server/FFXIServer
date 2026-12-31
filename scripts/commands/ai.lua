-----------------------------------
-- func: ai bring
-- desc: For every player. Brings the AI players in your party to you from any zone, and those in this zone.
--       It can be used once a minute.
--       It never moves people, and leaves AI players alone who are in someone else's party.
-- Only AI players move, people never do.
-- func: ai bind / ai unbind
-- desc: For every player. The white mages, black mages and summoners among the AI players in your party
--       stay exactly where they stand, and go on casting from there, until you say unbind.
-- func: ai go <zone number>
-- desc: Only for AI players, from level 10. Takes them from a town to an outpost, Selbina or Mhaura.
-- func: ai back <x> <y> <z>
-- desc: Only for AI players. When one has been stuck for five minutes, its program asks for this
--       with the place where players enter the zone.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = 's'
}

local waitSeconds = 60
local mostMoved   = 18 -- hundreds of them can be in a city
local waitVar     = '[AI]BringAgain'
local backSeconds = 240
local backVar     = '[AI]BackAgain'

-- Where an AI player may go from a town, with the levels of the outpost teleports
local destinations =
{
    [xi.zone.WEST_RONFAURE]          = { level = 10, region = xi.region.RONFAURE },
    [xi.zone.VALKURM_DUNES]          = { level = 10, region = xi.region.ZULKHEIM },
    [xi.zone.NORTH_GUSTABERG]        = { level = 10, region = xi.region.GUSTABERG },
    [xi.zone.WEST_SARUTABARUTA]      = { level = 10, region = xi.region.SARUTABARUTA },
    [xi.zone.BUBURIMU_PENINSULA]     = { level = 10, region = xi.region.KOLSHUSHU },
    [xi.zone.JUGNER_FOREST]          = { level = 15, region = xi.region.NORVALLEN },
    [xi.zone.PASHHOW_MARSHLANDS]     = { level = 15, region = xi.region.DERFLAND },
    [xi.zone.MERIPHATAUD_MOUNTAINS]  = { level = 15, region = xi.region.ARAGONEU },
    [xi.zone.QUFIM_ISLAND]           = { level = 15, region = xi.region.QUFIM_ISLAND },
    [xi.zone.THE_SANCTUARY_OF_ZITAH] = { level = 25, region = xi.region.LITELOR },
    [xi.zone.YUHTUNGA_JUNGLE]        = { level = 25, region = xi.region.ELSHIMO_LOWLANDS },
    [xi.zone.EASTERN_ALTEPA_DESERT]  = { level = 30, region = xi.region.KUZOTZ },
    [xi.zone.BEAUCEDINE_GLACIER]     = { level = 35, region = xi.region.FAUREGANDI },
    [xi.zone.YHOATOR_JUNGLE]         = { level = 35, region = xi.region.ELSHIMO_UPLANDS },
    [xi.zone.XARCABARD]              = { level = 40, region = xi.region.VALDEAUNIA },
    [xi.zone.CAPE_TERIGGAN]          = { level = 50, region = xi.region.VOLLBOW },
    [xi.zone.SELBINA]                = { level = 10, pos = { 36, -11, 35, 0, xi.zone.SELBINA } },
    [xi.zone.MHAURA]                 = { level = 10, pos = { -13, -15, 87, 0, xi.zone.MHAURA } },
}

local bound = set{ xi.job.WHM, xi.job.BLM, xi.job.SMN }

local towns = set{
    xi.zone.SOUTHERN_SAN_DORIA, xi.zone.NORTHERN_SAN_DORIA, xi.zone.PORT_SAN_DORIA,
    xi.zone.BASTOK_MINES, xi.zone.BASTOK_MARKETS, xi.zone.PORT_BASTOK, xi.zone.METALWORKS,
    xi.zone.WINDURST_WATERS, xi.zone.WINDURST_WALLS, xi.zone.PORT_WINDURST, xi.zone.WINDURST_WOODS,
    xi.zone.RULUDE_GARDENS, xi.zone.UPPER_JEUNO, xi.zone.LOWER_JEUNO, xi.zone.PORT_JEUNO,
    xi.zone.SELBINA, xi.zone.MHAURA,
}

local function tell(player, message)
    player:printToPlayer(message, xi.msg.channel.SYSTEM_3, '')
end

-- Nobody can make a character with brackets in the name.
local function isAI(entity)
    return entity:getName():sub(1, 4) == '[AI]'
end

-- Is this AI player in a party with a person, and is that person's party not yours?
local function isTaken(player, aiPlayer)
    local withPerson = false

    for _, member in pairs(aiPlayer:getParty()) do
        if member:getID() == player:getID() then
            return false
        elseif member:isPC() and not isAI(member) then
            withPerson = true
        end
    end

    return withPerson
end

-- Every zone can be a process of its own, and a process only knows the party members that are in it.
-- So each zone gets this to run: it sends the party's AI players over and tells the caller who is coming.
local farCall = [[
    local partyId, callerId, x, y, z, rot, zoneId = %u, %u, %.3f, %.3f, %.3f, %u, %u
    local zone = GetZone(%u)
    for _, other in pairs(zone and zone:getPlayers() or {}) do
        if
            other:getName():sub(1, 4) == '[AI]' and
            other:checkSoloPartyAlliance() > 0 and
            other:getLeaderID() == partyId
        then
            local name  = other:getName()
            local comes = not (other:isDead() or other:inMogHouse() or other:isInEvent() or other:getBattlefield() or other:getInstance())
            if comes then
                other:setPos(x, y, z, rot, zoneId)
            end

            SendLuaFuncStringToZone(zone:getID(), zoneId, string.format(
                'local caller = GetPlayerByID(%%u) if caller then caller:printToPlayer(%%q, xi.msg.channel.SYSTEM_3, "") end',
                callerId, name .. (comes and ' is on the way to you.' or ' can\'t come right now.')))
        end
    end
]]

local function bringFromAfar(player)
    if player:checkSoloPartyAlliance() == 0 then
        return
    end

    local here = player:getZoneID()

    for _, zoneId in pairs(xi.zone) do
        if zoneId > 0 and zoneId ~= here then
            SendLuaFuncStringToZone(here, zoneId, string.format(farCall,
                player:getLeaderID(), player:getID(), player:getXPos(), player:getYPos(), player:getZPos(), player:getRotPos(), here, zoneId))
        end
    end
end

local function bring(player)
    if
        player:inMogHouse() or
        player:isInEvent() or
        player:getBattlefield() or
        player:getInstance()
    then
        tell(player, 'You can\'t bring AI players here.')
        return
    end

    local now = GetSystemTime()
    local again = player:getCharVar(waitVar) -- also counts after changing zones
    if again > now then
        tell(player, string.format('You can do that again in %u seconds.', again - now))
        return
    end

    player:setCharVar(waitVar, now + waitSeconds, now + waitSeconds)
    bringFromAfar(player)

    local moved = 0
    local taken = 0
    local busy  = 0
    local free  = {}
    local mine  = {}

    for _, member in pairs(player:getParty()) do
        mine[member:getID()] = true
    end

    for _, other in pairs(player:getZone():getPlayers()) do
        if isAI(other) and other:getID() ~= player:getID() then
            if isTaken(player, other) then
                taken = taken + 1
            elseif other:inMogHouse() or other:isInEvent() or other:getBattlefield() then
                busy = busy + 1
            else
                -- Your own party comes first, then whoever is nearest
                table.insert(free, { player = other, order = mine[other:getID()] and -1 or player:checkDistance(other) })
            end
        end
    end

    table.sort(free, function(a, b)
        return a.order < b.order
    end)

    for i = 1, math.min(#free, mostMoved) do
        free[i].player:setPos(player:getXPos(), player:getYPos(), player:getZPos(), player:getRotPos())
        moved = moved + 1
    end

    if moved > 0 then
        tell(player, string.format('Brought %u AI player%s to you.', moved, moved == 1 and '' or 's'))
    elseif taken + busy == 0 and player:checkSoloPartyAlliance() == 0 then
        tell(player, 'There are no AI players in this zone.')
    end

    if #free > moved then
        tell(player, string.format('%u more are in this zone. Only the nearest %u come.', #free - moved, mostMoved))
    end

    if taken > 0 then
        tell(player, string.format('%u stayed: in a party with someone else.', taken))
    end

    if busy > 0 then
        tell(player, string.format('%u stayed: busy right now.', busy))
    end
end

-- Their program reads this line. It lets them go by itself when the player leaves the party or the zone.
local function bind(player, on)
    local names = {}

    for _, member in pairs(player:getParty()) do
        if
            member:isPC() and
            isAI(member) and
            member:getZoneID() == player:getZoneID() and
            (not on or bound[member:getMainJob()])
        then
            tell(member, string.format('[AI] %s %u', on and 'bind' or 'unbind', player:getID()))
            table.insert(names, member:getName())
        end
    end

    if #names == 0 then
        tell(player, on and 'There is no AI white mage, black mage or summoner here in your party.' or 'There are no AI players here in your party.')
    elseif on then
        tell(player, string.format('%s: staying right there. !ai unbind lets them move again.', table.concat(names, ', ')))
    else
        tell(player, 'Your AI players move freely again.')
    end
end

local function go(aiPlayer, zoneId)
    local place = destinations[zoneId]
    -- Level sync lowers the level only for the fight
    local level = math.max(aiPlayer:getMainLvl(), aiPlayer:getJobLevel(aiPlayer:getMainJob()))

    if
        not place or
        level < place.level or
        not towns[aiPlayer:getZoneID()] or
        zoneId == aiPlayer:getZoneID() or
        aiPlayer:isDead() or
        aiPlayer:inMogHouse() or
        aiPlayer:isInEvent()
    then
        return
    end

    if place.region then
        xi.teleport.toOutpost(aiPlayer, place.region)
    else
        aiPlayer:setPos(unpack(place.pos))
    end
end

local function back(aiPlayer, x, y, z)
    local now = GetSystemTime()

    if
        aiPlayer:isDead() or
        aiPlayer:inMogHouse() or
        aiPlayer:isInEvent() or
        aiPlayer:getBattlefield() or
        aiPlayer:getLocalVar(backVar) > now
    then
        return
    end

    aiPlayer:setLocalVar(backVar, now + backSeconds)
    aiPlayer:setPos(x, y, z, aiPlayer:getRotPos())
end

commandObj.onTrigger = function(player, text)
    local zoneId = text and tonumber(text:match('^go (%d+)$'))
    if zoneId and isAI(player) then
        go(player, zoneId)
        return
    end

    local x, y, z = (text or ''):match('^back (%-?[%d.]+) (%-?[%d.]+) (%-?[%d.]+)$')
    if x and isAI(player) then
        back(player, tonumber(x), tonumber(y), tonumber(z))
        return
    end

    local word = text and text:lower():match('^%s*(%a*)')
    if word == 'bring' then
        bring(player)
    elseif word == 'bind' or word == 'unbind' then
        bind(player, word == 'bind')
    else
        tell(player, '!ai bring - brings the AI players in your party to you from any zone, and those in this zone. Once a minute.')
        tell(player, '!ai bind - your party\'s AI white mages, black mages and summoners stay where they stand. !ai unbind ends it.')
    end
end

return commandObj

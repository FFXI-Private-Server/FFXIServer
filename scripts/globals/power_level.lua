-----------------------------------
-- !pl: a level 50 white mage of the AI players keeps a beginner healed.
--
-- The player asks with !pl. The program of the AI players sees that, picks a free healer and has it say "!pl go",
-- which only the healers can. It moves the healer to the player, never the player. Every zone can be a process
-- of its own, so the zones pass it on: healer's zone -> player's zone (where exactly?) -> healer's zone (go there).
-- The healer stays out of the party. Inside, its level would take away the player's experience.
--
-- The healers also raise. When a player lies knocked out in a party with AI players and none of them can raise, one of these
-- says "!pl raise". The healer then goes to the home point nearest to the player ("!pl home") and runs from there.
-----------------------------------
xi = xi or {}
xi.powerLevel = xi.powerLevel or {}

local endLevel   = 10
local wantedVar  = '[PL]Wanted'
local healerVar  = '[PL]Healer'
local againVar   = '[PL]Again'
local raiseVar   = '[PL]Raise'
local keepFor    = 24 * 60 * 60
local againAfter = 15
local raiseFor   = 10 * 60

local function tell(player, message)
    player:printToPlayer(message, xi.msg.channel.SYSTEM_3, '')
end

-- Nobody can make a character with brackets in the name.
local function isAI(player)
    return player:getName():sub(1, 4) == '[AI]' or player:getCharVar('AIPlayer') == 1
end

-- The level of the job itself, also while level sync lowers it
local function isTooHigh(player)
    return player:getJobLevel(player:getMainJob()) >= endLevel
end

local function isInCity(player)
    return player:inMogHouse() or bit.band(player:getZone():getTypeMask(), xi.zoneType.CITY) ~= 0
end

local function canBeReached(player)
    local closed = bit.bor(xi.zoneType.DYNAMIS, xi.zoneType.INSTANCED)

    return not isInCity(player) and
        not player:isInEvent() and
        not player:getBattlefield() and
        not player:getInstance() and
        bit.band(player:getZone():getTypeMask(), closed) == 0
end

-----------------------------------
-- For the player
-----------------------------------

xi.powerLevel.onCommand = function(player, text)
    if isAI(player) then
        return
    end

    if text == 'off' or text == 'stop' then
        if player:getCharVar(wantedVar) == 1 then
            player:setCharVar(wantedVar, 0)
            tell(player, 'Your healer leaves. Say !pl to get one again.')
        else
            tell(player, 'You have no healer.')
        end
    elseif isTooHigh(player) then
        tell(player, string.format('Healers are for players below level %u.', endLevel))
    elseif not canBeReached(player) then
        tell(player, 'Healers don\'t come here. Go outside the city and say !pl there.')
    elseif player:getCharVar(wantedVar) == 1 then
        -- Asked again: the later end of the variable tells the program to let the old healer go and pick one anew
        if player:getLocalVar(againVar) <= GetSystemTime() then
            player:setLocalVar(againVar, GetSystemTime() + againAfter)
            player:setCharVar(wantedVar, 1, GetSystemTime() + keepFor)
            player:setCharVar(raiseVar, 0)
        end

        tell(player, 'Your old healer is let go and a new one is coming. If they are all busy, you get the next free one. !pl off ends it.')
    else
        player:setCharVar(wantedVar, 1, GetSystemTime() + keepFor)
        tell(player, string.format('A healer is coming and stays with you until level %u. If they are all busy, you get the next free one. !pl off ends it.', endLevel))
    end
end

xi.powerLevel.onLevelUp = function(player)
    if player:getCharVar(wantedVar) == 1 and isTooHigh(player) then
        player:setCharVar(wantedVar, 0)
        tell(player, string.format('You reached level %u, so your healer leaves. Good luck!', endLevel))
    end
end

-----------------------------------
-- For all AI players who can heal
-----------------------------------

-- The level at which each job learns them
local cures =
{
    [xi.magic.spell.CURE_II ] = { [xi.job.WHM] = 11, [xi.job.RDM] = 14 },
    [xi.magic.spell.CURE_III] = { [xi.job.WHM] = 21, [xi.job.RDM] = 26 },
    [xi.magic.spell.POISONA ] = { [xi.job.WHM] = 6 },
    [xi.magic.spell.RAISE   ] = { [xi.job.WHM] = 25, [xi.job.RDM] = 38 },
}

-- They hardly ever find these scrolls, and people in their party die without them.
xi.powerLevel.learnCures = function(player)
    if not isAI(player) then
        return
    end

    local job   = player:getMainJob()
    local level = player:getJobLevel(job)

    for spell, levels in pairs(cures) do
        if levels[job] and level >= levels[job] and not player:hasSpell(spell) then
            player:addSpell(spell, { silentLog = true })
        end
    end
end

-----------------------------------
-- For an AI player whose party has nobody to raise a player
-----------------------------------

xi.powerLevel.onRaise = function(asker, playerId)
    if not isAI(asker) or not playerId then
        return
    end

    local player = GetPlayerByID(playerId)
    if
        not player or
        isAI(player) or
        not player:isDead() or
        player:getZoneID() ~= asker:getZoneID() or
        player:checkSoloPartyAlliance() == 0 or
        player:getLeaderID() ~= asker:getLeaderID()
    then
        return
    end

    if not canBeReached(player) then
        tell(asker, string.format('[PL] %u no', playerId))
        return
    end

    -- Somebody with a healer of their own is raised by that one
    if player:getCharVar(wantedVar) ~= 1 then
        player:setCharVar(raiseVar, 1, GetSystemTime() + raiseFor)
        player:setCharVar(wantedVar, 1, GetSystemTime() + raiseFor)
    end

    tell(asker, string.format('[PL] %u coming', playerId))
end

-----------------------------------
-- For the healers
-----------------------------------

local function isHealer(player)
    return isAI(player) and player:getCharVar(healerVar) == 1
end

xi.powerLevel.onHome = function(healer, index)
    local dest = index and xi.homepoint.getDestination(index)

    if
        not dest or
        not isHealer(healer) or
        healer:isInEvent() or
        healer:isDead()
    then
        return
    end

    healer:setPos(unpack(dest))
end

-- Tells a healer where the player lies
xi.powerLevel.calledTo = function(healerId, message)
    local healer = GetPlayerByID(healerId)

    if healer and isHealer(healer) then
        tell(healer, message)
    end
end

-- With straight, it is put next to someone to raise. That is for places it can not run to.
xi.powerLevel.onGo = function(healer, playerId, zoneId, straight)
    if
        not isHealer(healer) or
        healer:isInEvent() or
        healer:isDead() or
        not playerId or
        not zoneId or
        not xi.powerLevel.isZone(zoneId)
    then
        return
    end

    if zoneId == healer:getZoneID() then
        xi.powerLevel.whereIs(playerId, healer:getID(), zoneId, straight)
    else
        SendLuaFuncStringToZone(healer:getZoneID(), zoneId, string.format('xi.powerLevel.whereIs(%u, %u, %u, %s)',
            playerId, healer:getID(), healer:getZoneID(), tostring(straight == true)))
    end
end

-- A healer is not in the party, so its program can not see what is wrong with the player. It asks "!pl look <id>".
local ailments =
{
    sleep  = { xi.effect.SLEEP_I, xi.effect.SLEEP_II, xi.effect.LULLABY },
    poison = { xi.effect.POISON },
}

xi.powerLevel.onLook = function(healer, playerId)
    if not isHealer(healer) or not playerId then
        return
    end

    local player = GetPlayerByID(playerId)
    if
        not player or
        player:getZoneID() ~= healer:getZoneID() or
        player:getCharVar(wantedVar) ~= 1
    then
        return
    end

    for name, effects in pairs(ailments) do
        for _, effect in ipairs(effects) do
            if player:hasStatusEffect(effect) then
                tell(healer, string.format('[PL] %u %s', playerId, name))
                break
            end
        end
    end
end

xi.powerLevel.isZone = function(zoneId)
    for _, id in pairs(xi.zone) do
        if id == zoneId then
            return zoneId > 0
        end
    end

    return false
end

-- In the player's zone
xi.powerLevel.whereIs = function(playerId, healerId, healerZoneId, straight)
    local player = GetPlayerByID(playerId)

    if not player or isAI(player) or player:getCharVar(wantedVar) ~= 1 then
        return
    end

    local toRaise = player:getCharVar(raiseVar) == 1

    if toRaise and not player:isDead() then -- raised, or back at the home point
        player:setCharVar(raiseVar, 0)
        player:setCharVar(wantedVar, 0)
        return
    end

    if not toRaise and isTooHigh(player) then -- changed jobs
        player:setCharVar(wantedVar, 0)
        return
    end

    if not canBeReached(player) then
        return
    end

    local zoneId = player:getZoneID()

    if toRaise and not straight then
        local message = string.format('[PL] %u raise %u %.1f %.1f %.1f', playerId, zoneId, player:getXPos(), player:getYPos(), player:getZPos())

        if zoneId == healerZoneId then
            xi.powerLevel.calledTo(healerId, message)
        else
            SendLuaFuncStringToZone(zoneId, healerZoneId, string.format('xi.powerLevel.calledTo(%u, %q)', healerId, message))
        end

        return
    end

    if zoneId == healerZoneId then
        xi.powerLevel.arrive(healerId, player:getXPos(), player:getYPos(), player:getZPos(), player:getRotPos(), zoneId)
    else
        SendLuaFuncStringToZone(zoneId, healerZoneId, string.format('xi.powerLevel.arrive(%u, %.3f, %.3f, %.3f, %u, %u)',
            healerId, player:getXPos(), player:getYPos(), player:getZPos(), player:getRotPos(), zoneId))
    end
end

-- In the healer's zone
xi.powerLevel.arrive = function(healerId, x, y, z, rot, zoneId)
    local healer = GetPlayerByID(healerId)

    if not healer or not isHealer(healer) then
        return
    end

    if healer:getZoneID() == zoneId then
        healer:setPos(x, y, z, rot)
    else
        healer:setPos(x, y, z, rot, zoneId)
    end
end

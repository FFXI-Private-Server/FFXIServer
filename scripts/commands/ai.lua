-----------------------------------
-- func: ai bring
-- desc: For every player. Brings the AI players in this zone to you.
--       It never moves people, and leaves AI players alone who are in someone else's party.
-- Only AI players move, people never do.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = 's'
}

local waitSeconds = 10
local mostMoved   = 18 -- hundreds of them can be in a city
local waitVar     = '[AI]BringAgain'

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

local function bring(player)
    if player:inMogHouse() or player:isInEvent() or player:getBattlefield() then
        tell(player, 'You can\'t bring AI players here.')
        return
    end

    local now = GetSystemTime()
    if player:getLocalVar(waitVar) > now then
        tell(player, string.format('You can do that again in %u seconds.', player:getLocalVar(waitVar) - now))
        return
    end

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
        player:setLocalVar(waitVar, now + waitSeconds)
        tell(player, string.format('Brought %u AI player%s to you.', moved, moved == 1 and '' or 's'))
    elseif taken + busy == 0 then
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

commandObj.onTrigger = function(player, text)
    if text and text:lower():match('^%s*(%a*)') == 'bring' then
        bring(player)
    else
        tell(player, '!ai bring - brings the AI players in this zone to you.')
    end
end

return commandObj

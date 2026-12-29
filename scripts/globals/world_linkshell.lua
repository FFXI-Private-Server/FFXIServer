-----------------------------------
-- The linkshell for everybody: every player gets one linkpearl, once, and can ask for a new one with !linkpearl.
-- It was made in the game, and its owner has the linkshell itself. lsName is its name in the table linkshells,
-- where the dashes are 9s.
-----------------------------------
xi = xi or {}
xi.worldLinkshell = xi.worldLinkshell or {}

local lsName   = 'FFXI9Online9Chat'
local showName = 'FFXI-Online-Chat'
local givenVar = '[World]pearlGiven'
local broken   = 4

local function tell(player, message)
    player:printToPlayer(message, xi.msg.channel.SYSTEM_3, '')
end

-- The AI players never get one.
local function isAI(player)
    return player:getCharVar('AIPlayer') == 1 or player:getName():sub(1, 4) == '[AI]'
end

-- Its linkshell, pearlsack or linkpearl, wherever the player keeps it. What is in the recycle bin has been thrown away.
local function findOwn(player, only)
    for _, itemId in ipairs({ xi.item.LINKSHELL, xi.item.PEARLSACK, xi.item.LINKPEARL }) do
        for _, location in pairs(xi.inv) do
            if location ~= xi.inv.RECYCLE_BIN and (not only or location == only) then
                for _, item in pairs(player:findItems(itemId, location)) do
                    local data = item:getExData()
                    if data and data.name == lsName and data.flag ~= broken then
                        return item
                    end
                end
            end
        end
    end

    return nil
end

local function give(player)
    if player:getFreeSlotsCount() == 0 then
        return false
    end

    -- addLinkpearl is not asked to equip it: programs without equipLinkshell would leave the equipped item pointing at freed memory.
    return player:addLinkpearl(lsName, false)
end

-- Only the first time. Later on, what players wear is up to them.
local function equip(player)
    local item = findOwn(player, xi.inv.INVENTORY)
    if item then
        return player:equipLinkshell(item:getSlotID(), 1) or player:equipLinkshell(item:getSlotID(), 2)
    end

    return false
end

-- Called whenever a player enters a zone.
xi.worldLinkshell.onGameIn = function(player)
    if player:getCharVar(givenVar) == 1 or isAI(player) then
        return
    end

    -- The first pearl waits for programs that can equip it.
    if not player.equipLinkshell then
        return
    end

    -- The zone may not be ready yet at this point, so wait a moment.
    player:timer(4000, function(playerArg)
        if playerArg:getCharVar(givenVar) == 1 then
            return
        elseif findOwn(playerArg) then
            -- They asked for it before it came by itself.
            playerArg:setCharVar(givenVar, 1)
            equip(playerArg)
        elseif give(playerArg) then
            playerArg:setCharVar(givenVar, 1)
            if equip(playerArg) then
                tell(playerArg, 'You received a linkpearl for the ' .. showName .. ' linkshell and wear it now. Everybody can talk there.')
            else
                tell(playerArg, 'You received a linkpearl for the ' .. showName .. ' linkshell, where everybody can talk. Equip it from your items to join.')
            end

            tell(playerArg, 'If you lose it, type !linkpearl for a new one.')
        end
    end)
end

-- !linkshell and !linkpearl
xi.worldLinkshell.onCommand = function(player)
    if isAI(player) then
        return
    elseif findOwn(player) then
        tell(player, 'You already have a linkpearl for the ' .. showName .. ' linkshell. Look in your items, storage and Mog House too.')
    elseif player:getFreeSlotsCount() == 0 then
        tell(player, 'Your inventory is full. Make room for the linkpearl first.')
    elseif give(player) then
        tell(player, 'Here is your linkpearl for the ' .. showName .. ' linkshell. Equip it from your items to join.')
    else
        tell(player, 'The linkpearl could not be made right now. Please try again later.')
    end
end

return xi.worldLinkshell

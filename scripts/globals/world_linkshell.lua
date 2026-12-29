-----------------------------------
-- The World linkshell: every player gets one linkpearl, once, and can ask for a new one with !linkshell.
-- Its row in the table linkshells has the color. The owner has its number in the character variable
-- [World]owner, and gets the linkshell itself instead of a pearl.
-----------------------------------
xi = xi or {}
xi.worldLinkshell = xi.worldLinkshell or {}

local lsName   = 'World'
local givenVar = '[World]pearlGiven'
local ownerVar = '[World]owner'
local broken   = 4
local color    = { r = 3, g = 7, b = 15, a = 15 }

local function tell(player, message)
    player:printToPlayer(message, xi.msg.channel.SYSTEM_3, '')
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

    local shellId = player:getCharVar(ownerVar)
    local ok      = false

    if shellId > 0 then
        ok = player:addItem({
            id     = xi.item.LINKSHELL,
            exdata = { groupId = shellId, color = color, flag = 1, name = lsName },
        }) ~= nil
    else
        -- Never let addLinkpearl equip it on programs without equipLinkshell: that leaves the equipped item pointing at freed memory.
        ok = player:addLinkpearl(lsName, false)
    end

    if not ok then
        return false
    end

    return true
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
    if player:getCharVar(givenVar) == 1 or player:getCharVar('AIPlayer') == 1 then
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
                tell(playerArg, 'You received a linkpearl for the World linkshell and wear it now. Everybody can talk there.')
            else
                tell(playerArg, 'You received a linkpearl for the World linkshell, where everybody can talk. Equip it from your items to join.')
            end

            tell(playerArg, 'If you lose it, type !linkpearl for a new one.')
        end
    end)
end

-- !linkshell and !linkpearl
xi.worldLinkshell.onCommand = function(player)
    if findOwn(player) then
        tell(player, 'You already have a linkpearl for the World linkshell. Look in your items, storage and Mog House too.')
    elseif player:getFreeSlotsCount() == 0 then
        tell(player, 'Your inventory is full. Make room for the linkpearl first.')
    elseif give(player) then
        tell(player, 'Here is your linkpearl for the World linkshell. Equip it from your items to join.')
    else
        tell(player, 'The linkpearl could not be made right now. Please try again later.')
    end
end

return xi.worldLinkshell

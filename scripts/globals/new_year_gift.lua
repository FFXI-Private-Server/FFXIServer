-----------------------------------
-- New Year gift: everyone who logs in or makes a character on December 31 or January 1, server time,
-- gets a stack of fireworks and 10,000 gil. Once per character.
-----------------------------------
xi = xi or {}
xi.newYearGift = xi.newYearGift or {}

local gift = xi.newYearGift

gift.givenVar = '[NewYear]Gift' -- The year it was given for.
gift.item     = xi.item.TWINKLE_SHOWER
gift.count    = 99
gift.gil      = 10000

local function tell(player, message)
    player:printToPlayer(message, xi.msg.channel.SYSTEM_3, '')
end

-- The AI players don't get one.
local function isAI(player)
    return player:getCharVar('AIPlayer') == 1 or player:getName():sub(1, 4) == '[AI]'
end

-- The year that begins, or nil on all other days.
gift.yearFor = function(time)
    local date = os.date('*t', time)

    if date.month == 12 and date.day == 31 then
        return date.year + 1
    elseif date.month == 1 and date.day == 1 then
        return date.year
    end
end

gift.year = function()
    return gift.yearFor(GetSystemTime())
end

-- Called whenever a player enters a zone, so it comes later if there was no room for it.
gift.onGameIn = function(player)
    local year = gift.year()

    if not year or player:getCharVar(gift.givenVar) == year or isAI(player) then
        return
    end

    -- After the linkpearl, which new players get at 4 seconds.
    player:timer(6000, function(playerArg)
        if playerArg:getCharVar(gift.givenVar) == year then
            return
        end

        if
            playerArg:getFreeSlotsCount() == 0 or
            not playerArg:addItem({ id = gift.item, quantity = gift.count, silent = true })
        then
            tell(playerArg, 'A New Year gift is waiting for you. Make room in your bag, then go to another zone.')
            return
        end

        playerArg:setCharVar(gift.givenVar, year)
        playerArg:addGil(gift.gil)
        tell(playerArg, string.format('Happy New Year %d! Here are %d Twinkle Showers and 10,000 gil.', year, gift.count))
        tell(playerArg, 'Use the fireworks from your items, and watch the sky over the cities at night.')
        tell(playerArg, 'The New Year Moogles in Port San d\'Oria, Port Bastok, Port Windurst and Lower Jeuno have a ring for you that doubles your experience.')
    end)
end

return gift

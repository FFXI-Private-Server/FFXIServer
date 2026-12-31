-----------------------------------
-- Event Moogles: one menu for the server's events.
-- They stand in the three port cities, in Lower Jeuno, and where the weekend invasions happen.
-----------------------------------
require('modules/module_utils')
local common = require('modules/custom/lua/server_events/common')
-----------------------------------
local m = Module:new('event_moogle')

local npcName      = 'Event Moogle'
local moogleModel  = 981

local places =
{
    { zone = 'Port_San_dOria',    x =   14.817, y =  -4.000, z =  -86.947, rotation = 192 },
    { zone = 'Port_Bastok',       x =  153.084, y =   8.500, z =  -43.089, rotation = 128 },
    { zone = 'Port_Windurst',     x =  -67.140, y =  -4.055, z =  143.542, rotation =  64 },
    { zone = 'Lower_Jeuno',       x =  -18.352, y =   0.000, z =   15.200, rotation =  64 },
    { zone = 'West_Ronfaure',     x = -446.571, y = -19.807, z = -223.970, rotation =   0 },
    { zone = 'South_Gustaberg',   x =   53.825, y =  -0.411, z = -457.071, rotation = 128 },
    { zone = 'East_Sarutabaruta', x =   93.900, y =  -6.000, z = -350.500, rotation =   0 },
}

-- Looks and small conveniences only. { name, item, points }
local shop =
{
    { 'Instant Warp',    xi.item.SCROLL_OF_INSTANT_WARP,      3 },
    { 'Instant Reraise', xi.item.SCROLL_OF_INSTANT_RERAISE,   5 },
    { 'Snow Bunny Hat',  xi.item.SNOW_BUNNY_HAT,             50 },
    { 'Egg Helm',        xi.item.EGG_HELM,                   50 },
    { 'Witch Hat',       xi.item.WITCH_HAT,                  75 },
    { 'Pumpkin Head',    xi.item.PUMPKIN_HEAD,               75 },
    { 'Pitchfork',       xi.item.PITCHFORK,                  75 },
    { 'Trick Staff',     xi.item.TRICK_STAFF,                75 },
    { 'Dream Boots',     xi.item.DREAM_BOOTS,                75 },
    { 'Dream Trousers',  xi.item.DREAM_TROUSERS,             75 },
    { 'Dream Mittens',   xi.item.DREAM_MITTENS,              75 },
    { 'Dream Hat',       xi.item.DREAM_HAT,                 100 },
    { 'Coven Hat',       xi.item.COVEN_HAT,                 100 },
    { 'Charm Wand',      xi.item.CHARM_WAND,                100 },
    { 'Moogle Rod',      xi.item.MOOGLE_ROD,                100 },
    { 'Dream Robe',      xi.item.DREAM_ROBE,                150 },
    { 'Chocobo Masque',  xi.item.CHOCOBO_MASQUE,            200 },
}

-- For levels gained in one life, once each.
local hardcoreRewards =
{
    { levels = 10, item = xi.item.REDEYES,     name = 'Redeyes'     },
    { levels = 25, item = xi.item.HORROR_HEAD, name = 'Horror Head' },
    { levels = 50, item = xi.item.BOMB_MASQUE, name = 'Bomb Masque' },
    { levels = 75, item = xi.item.GOBLIN_SUIT, name = 'Goblin Suit' },
}

local hardcoreRewardsVar = '[Hardcore]Rewards' -- How many of them the player has had.

xi = xi or {}
xi.eventMoogle = xi.eventMoogle or {}
xi.eventMoogle.shop = shop

local moogleIds = {}

xi.eventMoogle.idIn = function(zoneId)
    return moogleIds[zoneId]
end

local function say(player, message)
    common.say(player, message, npcName)
end

-- The menu before has to be gone first, so wait a moment.
local function openMenu(player, title, options)
    player:timer(50, function(playerArg)
        playerArg:customMenu({ title = title, options = options })
    end)
end

local function notNow(player)
end

-----------------------------------
-- Daily hunt
-----------------------------------
local function hunt(player)
    say(player, xi.dailyHunt.talk(player))

    if xi.dailyHunt.canSwap(player) then
        openMenu(player, 'Keep this hunt?',
        {
            { 'Keep it', notNow },
            { 'Swap it once today', function(playerArg)
                xi.dailyHunt.swap(playerArg)
                say(playerArg, xi.dailyHunt.talk(playerArg))
            end },
        })
    end
end

-----------------------------------
-- Riddles
-----------------------------------
local function riddles(player)
    for _, line in ipairs(xi.riddles.talk(player)) do
        say(player, line)
    end
end

-----------------------------------
-- Points shop
-----------------------------------
xi.eventMoogle.buy = function(player, entry)
    local name, itemId, price = entry[1], entry[2], entry[3]

    if player:getCharVar(common.pointsVar) < price then
        say(player, string.format('The %s costs %d points and you have %d, kupo.', name, price, player:getCharVar(common.pointsVar)))
        return false
    end

    if player:hasItem(itemId) then
        say(player, 'You already have one of those, kupo!')
        return false
    end

    if player:getFreeSlotsCount() == 0 then
        say(player, 'Your bags are full, kupo! Make some room first.')
        return false
    end

    if not player:addItem({ id = itemId, quantity = 1 }) then
        say(player, 'You can\'t carry that right now, kupo.')
        return false
    end

    player:incrementCharVar(common.pointsVar, -price)
    say(player, string.format('One %s for %d points. You have %d left, kupo!', name, price, player:getCharVar(common.pointsVar)))

    return true
end

local perPage = 4

local function shopPage(player, first)
    local options = {}

    for index = first, math.min(first + perPage - 1, #shop) do
        local entry = shop[index]

        table.insert(options, { string.format('%s: %d', entry[1], entry[3]), function(playerArg)
            xi.eventMoogle.buy(playerArg, entry)
        end })
    end

    table.insert(options, { 'More', function(playerArg)
        shopPage(playerArg, first + perPage <= #shop and first + perPage or 1)
    end })
    table.insert(options, { 'Leave', notNow })

    openMenu(player, 'What would you like?', options)
end

local function openShop(player)
    say(player, string.format('You have %d event points, kupo!', player:getCharVar(common.pointsVar)))
    shopPage(player, 1)
end

-----------------------------------
-- Hardcore
-----------------------------------
xi.eventMoogle.hardcore = function(player)
    if not xi.hardcore.isOn(player) then
        say(player, 'Hardcore mode doubles your EXP, but a death puts your job back to level 1. It can never be turned off!')
        say(player, string.format('If you are sure, type !hardcore %s', player:getName()))
        return
    end

    local best = xi.hardcore.best(player)

    for index = player:getCharVar(hardcoreRewardsVar) + 1, #hardcoreRewards do
        local reward = hardcoreRewards[index]

        if best < reward.levels then
            say(player, string.format('Gain %d levels in one life for the %s. Your best is %d, kupo.', reward.levels, reward.name, best))
            return
        end

        if not common.giveItems(player, { reward.item }) then
            return
        end

        player:setCharVar(hardcoreRewardsVar, index)
        say(player, string.format('%d levels in one life! The %s is yours, kupo!', reward.levels, reward.name))
    end

    say(player, 'You have earned every Hardcore reward, kupo! Amazing!')
end

-----------------------------------
-- Times
-----------------------------------
local function times(player)
    local now   = GetSystemTime()
    local start = xi.invasion.nextStart(now)
    local site  = xi.invasion.siteFor(start)

    if xi.invasion.current then
        say(player, string.format('The %s are attacking right now, %s!', xi.invasion.current.site.army, xi.invasion.current.site.place))
    elseif start <= now then
        say(player, string.format('An invasion began %d minutes ago, %s!', math.floor((now - start) / 60), site.place))
    else
        local hours = math.floor((start - now) / 3600)
        local left  = hours >= 48 and string.format('%d days', math.floor(hours / 24)) or string.format('%d h %d min', hours, math.floor((start - now) % 3600 / 60))
        say(player, string.format('Next invasion: in %s, %s. It lasts 30 minutes.', left, site.place))
    end

    if xi.clammingContest.isOpen() then
        say(player, 'Clamming contest: nobody has found this week\'s Tropical Clam at Bibiki Bay yet!')
    else
        say(player, 'Clamming contest: won for this week. A new one starts on Saturday.')
    end

    say(player, 'Garrison: ready again 30 minutes after the last one at each outpost. Winning pays points, kupo.')
end

local function onTrigger(player, npc)
    say(player, 'Kupo! What shall we do today?')
    openMenu(player, 'Server events',
    {
        { 'Daily hunt',   hunt                    },
        { 'Riddles',      riddles                 },
        { 'Points shop',  openShop                },
        { 'Hardcore',     xi.eventMoogle.hardcore },
        { 'Event times',  times                   },
        { 'Leave',        notNow                  },
    })
end

for _, place in ipairs(places) do
    m:addOverride(string.format('xi.zones.%s.Zone.onInitialize', place.zone), function(zone)
        super(zone)

        local npc = zone:insertDynamicEntity({
            objtype    = xi.objType.NPC,
            name       = 'Event_Moogle',
            packetName = npcName,
            look       = moogleModel,
            x          = place.x,
            y          = place.y,
            z          = place.z,
            rotation   = place.rotation,
            widescan   = 1,
            onTrigger  = onTrigger,
        })

        moogleIds[zone:getID()] = npc:getID()
    end)
end

return m

-----------------------------------
-- Shared by the server events: points, announcements, dates and names.
-----------------------------------
local common = {}

common.pointsVar      = '[Events]Points'      -- What the player can spend.
common.totalPointsVar = '[Events]TotalPoints' -- Everything ever earned, for the leaderboard.

-- Zone names are stored without apostrophes.
local apostrophes =
{
    { 'San dOria',     'San d\'Oria'     },
    { 'dOraguille',    'd\'Oraguille'    },
    { 'RuLude',        'Ru\'Lude'        },
    { 'Carpenters',    'Carpenters\''    },
    { 'PsoXja',        'Pso\'Xja'        },
    { 'Sealions',      'Sealion\'s'      },
    { 'AlTaieu',       'Al\'Taieu'       },
    { 'HuXzoi',        'Hu\'Xzoi'        },
    { 'RuHmet',        'Ru\'Hmet'        },
    { 'ZiTah',         'Zi\'Tah'         },
    { 'RoMaeve',       'Ro\'Maeve'       },
    { 'Behemoths',     'Behemoth\'s'     },
    { 'RuAun',         'Ru\'Aun'         },
    { 'Dragons Aery',  'Dragon\'s Aery'  },
    { 'Delkfutts',     'Delkfutt\'s'     },
    { 'VeLugannon',    'Ve\'Lugannon'    },
    { 'RuAvitau',      'Ru\'Avitau'      },
    { 'LaLoff',        'La\'Loff'        },
    { 'Ranperres',     'Ranperre\'s'     },
    { 'Ordelles',      'Ordelle\'s'      },
    { 'Crawlers Nest', 'Crawlers\' Nest' },
    { 'FeiYin',        'Fei\'Yin'        },
    { 'Ifrits',        'Ifrit\'s'        },
    { 'QuBia',         'Qu\'Bia'         },
}

common.zoneName = function(zoneName)
    local name = zoneName:gsub('_', ' ')

    for _, entry in ipairs(apostrophes) do
        name = name:gsub(entry[1], entry[2])
    end

    return name
end

-- 'SOUTHERN_SAN_DORIA' -> 'Southern San Doria'
local function titleCase(name)
    return (name:lower():gsub('_', ' '):gsub('(%a)(%w*)', function(first, rest)
        local word = first .. rest
        return (word == 'of' or word == 'the') and word or first:upper() .. rest
    end))
end

-- The name of a zone that may belong to another program, which GetZone doesn't have.
common.zoneNameById = function(zoneId)
    for key, id in pairs(xi.zone) do
        if id == zoneId then
            local name = titleCase(key)

            for _, entry in ipairs(apostrophes) do
                name = name:gsub(titleCase(entry[1]), entry[2])
            end

            return (name:gsub('^the ', 'The '))
        end
    end

    return 'an unknown place'
end

-- Tells everyone online. Any player will do as the sender, the name is not shown.
common.announce = function(player, message)
    player:printToArea(message, xi.msg.channel.SYSTEM_3, xi.msg.area.SYSTEM, '', false)
end

-- For announcements that no player caused. With nobody online there is nobody to tell.
common.announceFromServer = function(message)
    for _, zoneId in pairs(xi.zone) do
        local zone = GetZone(zoneId)

        for _, player in pairs(zone and zone:getPlayers() or {}) do
            common.announce(player, message)
            return true
        end
    end

    return false
end

-- A chat line holds 150 letters, so longer messages are split between words.
local maxLine = 140

local function eachLine(message, send)
    while #message > maxLine do
        local cut = message:sub(1, maxLine):match('^.*() ') or maxLine
        send(message:sub(1, cut - 1))
        message = message:sub(cut + 1)
    end

    send(message)
end

common.tell = function(player, message)
    eachLine(message, function(line)
        player:printToPlayer(line, xi.msg.channel.SYSTEM_3, '')
    end)
end

-- As an NPC speaking to one player.
common.say = function(player, message, name)
    eachLine(message, function(line)
        player:printToPlayer(line, xi.msg.channel.NS_SAY, name)
    end)
end

-- The AI players don't take part in the events.
common.givePoints = function(player, amount)
    if player:getCharVar('AIPlayer') == 1 then
        return
    end

    player:incrementCharVar(common.pointsVar, amount)
    player:incrementCharVar(common.totalPointsVar, amount)
    common.tell(player, string.format('You earn %d event points. You now have %d.', amount, player:getCharVar(common.pointsVar)))
end

common.giveGil = function(player, amount)
    player:addGil(amount)
    common.tell(player, string.format('You obtain %s gil.', common.number(amount)))
end

-- All of them or none. Items the player already owns are left out, because these are all one per player.
common.giveItems = function(player, items)
    if player:getFreeSlotsCount() < #items then
        common.tell(player, 'Your inventory is full. Make some room and come back.')
        return false
    end

    for _, itemId in ipairs(items) do
        if not player:hasItem(itemId) then
            player:addItem({ id = itemId, quantity = 1 })
        end
    end

    return true
end

-- 12500 -> 12,500
common.number = function(value)
    local text = tostring(math.floor(value)):reverse():gsub('(%d%d%d)', '%1,'):reverse()
    return (text:gsub('^,', ''))
end

-- Changes at midnight, server time.
common.today = function()
    return tonumber(os.date('%Y%m%d', GetSystemTime()))
end

-- The date of the Saturday this week began on.
common.thisWeek = function()
    local date = os.date('*t', GetSystemTime())
    return tonumber(os.date('%Y%m%d', os.time({ year = date.year, month = date.month, day = date.day - date.wday % 7, hour = 12 })))
end

-- Compares names whether they are written with spaces or underscores.
common.plainName = function(name)
    return (name:lower():gsub('[^%w]', ''))
end

return common

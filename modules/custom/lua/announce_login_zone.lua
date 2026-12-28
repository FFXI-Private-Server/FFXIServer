-----------------------------------
-- Tells everyone online when a player logs in, and where:
--   Kbtaru logged in (Southern San d'Oria)
-- GMs who are hidden are not announced.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('announce_login_zone')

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

local function displayName(zoneName)
    local name = zoneName:gsub('_', ' ')

    for _, entry in ipairs(apostrophes) do
        name = name:gsub(entry[1], entry[2])
    end

    return name
end

m:addOverride('xi.player.onGameIn', function(player, firstLogin, zoning)
    super(player, firstLogin, zoning)

    if zoning then
        return
    end

    -- The zone may not be ready yet at this point, so wait a moment.
    player:timer(2500, function(playerArg)
        if playerArg:getGMHidden() then
            return
        end

        local message = string.format('%s logged in (%s)', playerArg:getName(), displayName(playerArg:getZoneName()))
        playerArg:printToArea(message, xi.msg.channel.SYSTEM_3, xi.msg.area.SYSTEM, '', false)
    end)
end)

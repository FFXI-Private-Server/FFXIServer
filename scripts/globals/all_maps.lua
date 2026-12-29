-----------------------------------
-- Every player has every map: whoever lacks some gets them on entering a zone, a few at a time, since each is saved
-- on its own.
-----------------------------------
xi = xi or {}
xi.allMaps = xi.allMaps or {}

local ranges =
{
    { xi.keyItem.MAP_OF_ABDH_ISLE_PURGONORGO, xi.keyItem.MAP_OF_ABDH_ISLE_PURGONORGO },
    { xi.keyItem.MAP_OF_THE_SAN_DORIA_AREA,   xi.keyItem.MAP_OF_DIO_ABDHALJS_GHELSBA },
    { xi.keyItem.MAP_OF_AL_ZAHBI,             xi.keyItem.MAP_OF_RAKAZNAR             },
    { xi.keyItem.MAP_OF_RALA_WATERWAYS_U,     xi.keyItem.MAP_OF_RAKAZNAR_U           },
}

local perStep = 8

xi.allMaps.missing = function(player)
    local list = {}

    for _, range in ipairs(ranges) do
        for keyItem = range[1], range[2] do
            if not player:hasKeyItem(keyItem) then
                table.insert(list, keyItem)
            end
        end
    end

    return list
end

local function give(player)
    local list = xi.allMaps.missing(player)

    for i = 1, math.min(perStep, #list) do
        player:addKeyItem(list[i])
    end

    if #list > perStep then
        player:timer(500, give)
    elseif #list > 0 then
        player:printToPlayer('You have every map now.', xi.msg.channel.SYSTEM_3, '')
    end
end

xi.allMaps.onGameIn = function(player)
    -- The AI players find their way without
    if player:getCharVar('AIPlayer') ~= 1 and player:getName():sub(1, 4) ~= '[AI]' then
        player:timer(4000, give)
    end
end

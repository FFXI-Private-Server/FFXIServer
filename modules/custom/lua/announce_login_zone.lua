-----------------------------------
-- Tells everyone online when a player logs in, and where:
--   Kbtaru logged in (Southern San d'Oria)
-- GMs who are hidden and the AI players are not announced.
-----------------------------------
require('modules/module_utils')
local common = require('modules/custom/lua/server_events/common')
-----------------------------------
local m = Module:new('announce_login_zone')

m:addOverride('xi.player.onGameIn', function(player, firstLogin, zoning)
    super(player, firstLogin, zoning)

    if zoning then
        return
    end

    -- The zone may not be ready yet at this point, so wait a moment.
    player:timer(2500, function(playerArg)
        if playerArg:getGMHidden() or playerArg:getCharVar('AIPlayer') == 1 then
            return
        end

        local message = string.format('%s logged in (%s)', playerArg:getName(), common.zoneName(playerArg:getZoneName()))
        common.announce(playerArg, message)
    end)
end)

-----------------------------------
-- Winning a Garrison also pays event points, more for the harder ones.
-- How often it can be done is set in settings/main.lua (GARRISON_ONCE_PER_WEEK, GARRISON_LOCKOUT).
-----------------------------------
require('modules/module_utils')
require('scripts/globals/garrison')
local common = require('modules/custom/lua/server_events/common')
-----------------------------------
local m = Module:new('garrison_points')

local winsVar = '[Garrison]Wins'
local points  =
{
    [20] = 10,
    [30] = 12,
    [40] = 14,
    [50] = 16,
    [99] = 20,
}

m:addOverride('xi.garrison.handleGilPayout', function(levelCap, players)
    super(levelCap, players)

    for _, player in ipairs(players) do
        player:incrementCharVar(winsVar, 1)
        common.givePoints(player, points[levelCap] or 10)
    end
end)

return m

-----------------------------------
-- Weekly clamming contest at Bibiki Bay: the first player to dig up a Tropical Clam wins.
-- A new one starts every Saturday at midnight, server time.
-----------------------------------
require('modules/module_utils')
require('scripts/globals/hobbies/clamming/logic')
local common = require('modules/custom/lua/server_events/common')
-----------------------------------
local m = Module:new('clamming_contest')

local weekVar  = '[Clamming]WonWeek' -- Server variable: the last week somebody won.
local winsVar  = '[Clamming]Wins'
local clamVar  = '[Clam]TropicalClam'
local prizeGil = 100000
local points   = 50

xi = xi or {}
xi.clammingContest = xi.clammingContest or {}

xi.clammingContest.isOpen = function()
    return GetServerVariable(weekVar) ~= common.thisWeek()
end

m:addOverride('xi.clamming.nodeOnEventUpdate', function(player, csid, option, npc)
    local before = player:getCharVar(clamVar)

    super(player, csid, option, npc)

    if player:getCharVar(clamVar) <= before or not xi.clammingContest.isOpen() then
        return
    end

    SetServerVariable(weekVar, common.thisWeek())
    player:incrementCharVar(winsVar, 1)
    common.tell(player, 'You found the first Tropical Clam of the week!')
    common.giveGil(player, prizeGil)
    common.givePoints(player, points)
    common.announce(player, string.format('%s found the first Tropical Clam and wins this week\'s clamming contest!', player:getName()))
end)

return m

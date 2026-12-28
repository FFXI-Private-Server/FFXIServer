-----------------------------------
-- Daily hunt: the Event Moogle names a monster near the player's level, once per day.
-- Paid the moment the last one falls. Resets at midnight, server time.
-----------------------------------
require('modules/module_utils')
local common   = require('modules/custom/lua/server_events/common')
local huntList = require('modules/custom/lua/server_events/hunt_list')
-----------------------------------
local m = Module:new('daily_hunt')

local dayVar     = '[Hunt]Day'     -- The day the hunt was given on.
local targetVar  = '[Hunt]Target'  -- Place in huntList.
local killsVar   = '[Hunt]Kills'
local levelVar   = '[Hunt]Level'   -- The player's level at the time, which sets the gil.
local swappedVar = '[Hunt]Swapped' -- The day of the last swap.
local totalVar   = '[Hunt]Total'   -- Hunts finished, for the leaderboard.

local killsNeeded = 10
local gilPerLevel = 100
local points      = 10

xi = xi or {}
xi.dailyHunt = xi.dailyHunt or {}

-- Easy Prey to a little above the player.
local function pickTarget(level, except)
    local choices = {}

    for index, hunt in ipairs(huntList) do
        if index ~= except and hunt[3] >= level - 6 and hunt[4] <= level + 1 then
            table.insert(choices, index)
        end
    end

    -- Only new characters have too few, and the easiest monsters suit them.
    if #choices == 0 then
        for index, hunt in ipairs(huntList) do
            if index ~= except and hunt[4] <= level + 2 then
                table.insert(choices, index)
            end
        end
    end

    return choices[math.randomInt(1, #choices)]
end

local function give(player, except)
    local level = player:getMainLvl()

    player:setCharVar(dayVar, common.today())
    player:setCharVar(targetVar, pickTarget(level, except))
    player:setCharVar(killsVar, 0)
    player:setCharVar(levelVar, level)
end

local function describe(hunt)
    return string.format('%s in %s, level %d to %d', hunt[2], common.zoneName(GetZone(hunt[1]):getName()), hunt[3], hunt[4])
end

xi.dailyHunt.hasToday = function(player)
    return player:getCharVar(dayVar) == common.today()
end

xi.dailyHunt.isDone = function(player)
    return xi.dailyHunt.hasToday(player) and player:getCharVar(killsVar) >= killsNeeded
end

xi.dailyHunt.canSwap = function(player)
    return xi.dailyHunt.hasToday(player) and
        not xi.dailyHunt.isDone(player) and
        player:getCharVar(swappedVar) ~= common.today()
end

xi.dailyHunt.swap = function(player)
    if xi.dailyHunt.canSwap(player) then
        player:setCharVar(swappedVar, common.today())
        give(player, player:getCharVar(targetVar))
    end
end

-- Gives today's hunt if the player doesn't have it yet. Returns what the moogle should say.
xi.dailyHunt.talk = function(player)
    if not xi.dailyHunt.hasToday(player) then
        give(player)
    end

    if xi.dailyHunt.isDone(player) then
        return 'You have finished today\'s hunt, kupo! Come back after midnight, server time.'
    end

    local hunt = huntList[player:getCharVar(targetVar)]

    return string.format('Today\'s hunt: %d x %s. You have %d so far. Pays %s gil and %d points, kupo!',
        killsNeeded, describe(hunt), player:getCharVar(killsVar), common.number(player:getCharVar(levelVar) * gilPerLevel), points)
end

m:addOverride('xi.mob.onMobDeathEx', function(mob, player, isKiller, isWeaponSkillKill)
    super(mob, player, isKiller, isWeaponSkillKill)

    if
        not player or
        not xi.dailyHunt.hasToday(player) or
        xi.dailyHunt.isDone(player)
    then
        return
    end

    local hunt = huntList[player:getCharVar(targetVar)]

    if
        not hunt or
        mob:getZoneID() ~= hunt[1] or
        common.plainName(mob:getPacketName()) ~= common.plainName(hunt[2])
    then
        return
    end

    player:incrementCharVar(killsVar, 1)

    local kills = player:getCharVar(killsVar)

    if kills < killsNeeded then
        common.tell(player, string.format('Daily hunt: %s %d/%d', hunt[2], kills, killsNeeded))
        return
    end

    common.tell(player, 'Daily hunt complete!')
    common.giveGil(player, player:getCharVar(levelVar) * gilPerLevel)
    common.givePoints(player, points)
    player:incrementCharVar(totalVar, 1)
end)

return m

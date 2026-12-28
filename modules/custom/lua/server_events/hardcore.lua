-----------------------------------
-- Hardcore mode
--
--   !hardcore <your own name>   asks for it. It starts one minute later.
--   !hardcore off               calls it off, during that minute only.
--   !hardcore                   shows how you are doing.
--
-- Once it has started it stays on for good. While it is on:
--   * EXP from monsters and training books is doubled.
--   * A death puts the main job back to level 1 and takes one level from the support job.
--   * Everyone online is told who died, to what, and where.
--   * [H] is shown in front of the name above the player's head.
--
-- Rewards are for levels gained since the last death, so turning it on at level 75 earns nothing.
-- The C++ half is in custom/cpp/hardcore.cpp.
-----------------------------------
require('modules/module_utils')
local common = require('modules/custom/lua/server_events/common')
-----------------------------------
local m = Module:new('hardcore')

local onVar      = '[Hardcore]On'      -- When it started. 0 is off.
local pendingVar = '[Hardcore]Pending' -- When it will start.
local levelsVar  = '[Hardcore]Levels'  -- Levels gained since the last death.
local bestVar    = '[Hardcore]Best'    -- The most levels gained in one life.
local deathsVar  = '[Hardcore]Deaths'

local waitSeconds = 60
local expBonus    = 100 -- Percent.

xi = xi or {}
xi.hardcore = xi.hardcore or {}

xi.hardcore.isOn = function(player)
    return player:getCharVar(onVar) > 0
end

xi.hardcore.levels = function(player)
    return player:getCharVar(levelsVar)
end

xi.hardcore.best = function(player)
    return player:getCharVar(bestVar)
end

-- Runs every time the player enters a zone, because all of this is forgotten on the way.
local function applyEffects(player)
    if player:getLocalVar('[Hardcore]Applied') == 0 then
        player:setLocalVar('[Hardcore]Applied', 1)
        player:addMod(xi.mod.EXP_BONUS, expBonus)
    end

    SetHardcoreTag(player)
end

local function start(player)
    player:setCharVar(pendingVar, 0)
    player:setCharVar(onVar, GetSystemTime())
    applyEffects(player)

    common.tell(player, 'Hardcore mode is now ON. You earn double EXP. If you die, your main job goes back to level 1.')
    common.announce(player, string.format('%s has entered Hardcore mode!', player:getName()))
end

-- The start time is checked again, so calling it off and asking again starts a new minute.
local function waitForStart(player, startTime)
    player:timer(math.max(1, startTime - GetSystemTime()) * 1000, function(playerArg)
        if
            not xi.hardcore.isOn(playerArg) and
            playerArg:getCharVar(pendingVar) == startTime
        then
            start(playerArg)
        end
    end)
end

local function showStatus(player)
    if xi.hardcore.isOn(player) then
        common.tell(player, string.format('Hardcore mode is ON. Levels gained since your last death: %d (best %d). Deaths: %d.',
            xi.hardcore.levels(player), xi.hardcore.best(player), player:getCharVar(deathsVar)))
    elseif player:getCharVar(pendingVar) > 0 then
        common.tell(player, 'Hardcore mode is about to start. To cancel, type !hardcore off')
    else
        common.tell(player, string.format('Hardcore mode is off. To turn it on, type !hardcore %s', player:getName()))
    end
end

local command = {}

command.cmdprops =
{
    permission = 0,
    parameters = 's'
}

command.onTrigger = function(player, text)
    text = text and text:lower() or ''

    if text == '' then
        showStatus(player)
    elseif text == 'off' then
        if player:getCharVar(pendingVar) > 0 then
            player:setCharVar(pendingVar, 0)
            common.tell(player, 'Hardcore mode has been cancelled.')
        elseif xi.hardcore.isOn(player) then
            common.tell(player, 'Hardcore mode has already started and can\'t be turned off.')
        else
            common.tell(player, 'Hardcore mode is not on.')
        end
    elseif text ~= player:getName():lower() then
        common.tell(player, string.format('You can only do this for yourself. Type !hardcore %s', player:getName()))
    elseif xi.hardcore.isOn(player) or player:getCharVar(pendingVar) > 0 then
        showStatus(player)
    else
        local startTime = GetSystemTime() + waitSeconds

        player:setCharVar(pendingVar, startTime)
        common.tell(player, 'Are you sure you want this? Hardcore mode starts in 1 minute and can never be turned off.')
        common.tell(player, 'You earn double EXP, but every death puts your main job back to level 1 and takes 1 level from your support job.')
        common.tell(player, 'To cancel, type !hardcore off')
        waitForStart(player, startTime)
    end
end

xi.module.registerCommand('hardcore', command)

m:addOverride('xi.player.onGameIn', function(player, firstLogin, zoning)
    super(player, firstLogin, zoning)

    if xi.hardcore.isOn(player) then
        applyEffects(player)
    elseif player:getCharVar(pendingVar) > 0 then
        if zoning then
            waitForStart(player, player:getCharVar(pendingVar))
        else
            -- Logging out during the minute calls it off.
            player:setCharVar(pendingVar, 0)
        end
    end
end)

m:addOverride('xi.player.onPlayerLevelUp', function(player)
    super(player)

    if xi.hardcore.isOn(player) then
        player:incrementCharVar(levelsVar, 1)
        player:setCharVar(bestVar, math.max(xi.hardcore.best(player), xi.hardcore.levels(player)))
    end
end)

-- The normal EXP loss comes first and can take a level, which would make the announcement one too low.
m:addOverride('xi.player.onPlayerLevelDown', function(player)
    super(player)

    if player:isDead() then
        player:setLocalVar('[Hardcore]LostLevel', 1)
    end
end)

m:addOverride('xi.player.onPlayerDeath', function(player)
    super(player)

    if not xi.hardcore.isOn(player) then
        return
    end

    local job    = xi.jobName[player:getMainJob()][1]
    local level  = player:getJobLevel(player:getMainJob()) + player:getLocalVar('[Hardcore]LostLevel')
    local zone   = common.zoneName(player:getZoneName())
    local killer = GetKillerName(player)

    if killer ~= '' then
        common.announce(player, string.format('%s %s/%d was killed by %s in %s', player:getName(), job, level, killer, zone))
    else
        common.announce(player, string.format('%s %s/%d died in %s', player:getName(), job, level, zone))
    end

    print(string.format('Hardcore: %s %s/%d died to "%s" in %s after %d levels', player:getName(), job, level, killer, zone, xi.hardcore.levels(player)))

    ApplyHardcoreDeath(player)

    player:setLocalVar('[Hardcore]LostLevel', 0)
    player:setCharVar('expLost', 0) -- Or Raise would give some of it back.
    player:setCharVar(levelsVar, 0)
    player:incrementCharVar(deathsVar, 1)
    common.tell(player, string.format('You died in Hardcore mode. Your %s is back to level 1.', xi.jobName[player:getMainJob()][2]))
end)

-- Training book pages pay EXP outside the usual EXP bonus.
m:addOverride('xi.regime.checkRegime', function(player, mob, regimeId, index, regimeType)
    local rate = xi.settings.main.BOOK_EXP_RATE

    if player and xi.hardcore.isOn(player) then
        xi.settings.main.BOOK_EXP_RATE = rate * (1 + expBonus / 100)
    end

    super(player, mob, regimeId, index, regimeType)

    xi.settings.main.BOOK_EXP_RATE = rate
end)

return m

-----------------------------------
-- Weekend invasion: beastmen attack a starter zone every Saturday and Sunday at 2 PM and 8 PM,
-- server time, and on December 31 and January 1 for twice the points. Three waves, then a boss, in 30 minutes.
-- Anyone above level 20 is brought down to 20 near the fighting, so new players can join in.
--
-- All of it is worked out from the clock. After a restart in the middle, the attack begins again.
-- Each zone has a program of its own: only the one with the attacked zone does anything.
-----------------------------------
require('modules/module_utils')
require('scripts/globals/server')
local common = require('modules/custom/lua/server_events/common')
-----------------------------------
local m = Module:new('invasion')

local days         = { [1] = true, [7] = true } -- Sunday and Saturday.
local hours        = { 14, 20 }
local warnSeconds  = 600
local lastSeconds  = 1800
local levelCap     = 20
local capDistance  = 60  -- Yalms from the middle.
local freeDistance = 80  -- The cap is taken off out here.
local payDistance  = 100
local gil          = 3000
local points       = 25
local losePoints   = 5

local warnedVar = '[Invasion]Warned' -- Server variables: start time of the last attack this was done for.
local doneVar   = '[Invasion]Done'
local winsVar   = '[Invasion]Wins'

-- Soldiers are { template in a zone's mobs.yaml, that zone, name shown }.
local sites =
{
    {
        zone     = xi.zone.WEST_RONFAURE,
        middle   = { x = -450.571, y = -19.807, z = -219.970 },
        place    = 'by the outpost in West Ronfaure',
        army     = 'Orcs',
        soldiers =
        {
            { 'Orcish_Brawler',     xi.zone.DAVOI, 'Orcish Raider'    },
            { 'Orcish_Footsoldier', xi.zone.DAVOI, 'Orcish Pillager'  },
            { 'Orcish_Cursemaker',  xi.zone.DAVOI, 'Orcish Hexer'     },
            { 'Orcish_Trooper',     xi.zone.DAVOI, 'Orcish Destroyer' },
        },
        boss     = { 'Orcish_Footsoldier', xi.zone.DAVOI, 'Warlord Grakbok' },
    },
    {
        zone     = xi.zone.SOUTH_GUSTABERG,
        middle   = { x = 49.825, y = -0.411, z = -457.071 },
        place    = 'by the training manual in the south of South Gustaberg',
        army     = 'Quadav',
        soldiers =
        {
            { 'Bronze_Quadav', xi.zone.BEADEAUX,           'Quadav Raider'   },
            { 'Brass_Quadav',  xi.zone.BEADEAUX,           'Quadav Breaker'  },
            { 'Iron_Quadav',   xi.zone.BEADEAUX,           'Quadav Bulwark'  },
            { 'Magnes_Quadav', xi.zone.RUHOTZ_SILVERMINES, 'Quadav Conjurer' },
        },
        boss     = { 'Steel_Quadav', xi.zone.BEADEAUX, 'Warlord ZaDhu' },
    },
    {
        zone     = xi.zone.EAST_SARUTABARUTA,
        middle   = { x = 89.900, y = -6.000, z = -346.500 },
        place    = 'by the signpost outside Windurst in East Sarutabaruta',
        army     = 'Yagudo',
        soldiers =
        {
            { 'Yagudo_Neophyte',  xi.zone.GHOYUS_REVERIE, 'Yagudo Raider'     },
            { 'Yagudo_Gyrovague', xi.zone.GHOYUS_REVERIE, 'Yagudo Zealot'     },
            { 'Yagudo_Votary',    xi.zone.GIDDEUS,        'Yagudo Pilgrim'    },
            { 'Yagudo_Prior',     xi.zone.CASTLE_OZTROJA, 'Yagudo Hexchanter' },
        },
        boss     = { 'Yagudo_Neophyte', xi.zone.GHOYUS_REVERIE, 'Warlord Zuu Kahn' },
    },
}

-- Lowest and highest level.
local waves =
{
    {  8, 11 },
    { 11, 14 },
    { 14, 17 },
}

local bossLevel = 20

xi = xi or {}
xi.invasion = xi.invasion or {}
xi.invasion.current = nil

local function isNewYear(date)
    return (date.month == 12 and date.day == 31) or (date.month == 1 and date.day == 1)
end

-----------------------------------
-- Times
-----------------------------------

-- The attack going on at this moment or else the next one.
xi.invasion.nextStart = function(now)
    local date = os.date('*t', now)

    for dayOffset = 0, 7 do
        for _, hour in ipairs(hours) do
            local start = os.time({ year = date.year, month = date.month, day = date.day + dayOffset, hour = hour })

            local onDay = os.date('*t', start)

            if (days[onDay.wday] or isNewYear(onDay)) and start + lastSeconds > now then
                return start
            end
        end
    end
end

-- Each attack is on the zone after the last one's.
xi.invasion.siteFor = function(start)
    local date  = os.date('*t', start)
    local noon  = os.time({ year = date.year, month = date.month, day = date.day, hour = 12 })
    local count = math.floor(noon / 86400) * #hours + (date.hour == hours[1] and 0 or 1)

    return sites[count % #sites + 1]
end

-----------------------------------
-- The fight
-----------------------------------

local function nearbyPlayers(run, distance)
    local players = {}

    for _, player in pairs(GetZone(run.site.zone):getPlayers()) do
        if player:checkDistance(run.site.middle) <= distance then
            table.insert(players, player)
        end
    end

    return players
end

local function tellNearby(run, message)
    for _, player in ipairs(nearbyPlayers(run, payDistance)) do
        common.tell(player, message)
    end
end

local function freeFromCap(player)
    if player:getLocalVar('[Invasion]Capped') == 1 then
        player:setLocalVar('[Invasion]Capped', 0)
        player:delStatusEffect(xi.effect.LEVEL_RESTRICTION)
    end
end

local function updateCaps(run, now)
    for _, player in pairs(GetZone(run.site.zone):getPlayers()) do
        local distance = player:checkDistance(run.site.middle)

        if distance > freeDistance then
            freeFromCap(player)
        elseif
            distance <= capDistance and
            player:isAlive() and
            player:getMainLvl() > levelCap and
            not player:hasStatusEffect(xi.effect.LEVEL_RESTRICTION)
        then
            player:setLocalVar('[Invasion]Capped', 1)
            player:addStatusEffect(xi.effect.LEVEL_RESTRICTION, {
                power    = levelCap,
                duration = math.max(run.finish - now, 1),
                origin   = player,
                flag     = xi.effectFlag.ON_ZONE,
            })
        end
    end
end

-- Somebody for a new arrival to run at. New characters are left for last.
local function pickVictim(run)
    local strong = {}
    local others = {}

    for _, player in ipairs(nearbyPlayers(run, capDistance)) do
        if player:isAlive() and player:getGMLevel() == 0 then
            table.insert(player:getMainLvl() >= 10 and strong or others, player)
        end
    end

    local list = #strong > 0 and strong or others

    return list[math.randomInt(1, math.max(#list, 1))]
end

local function spawnSoldier(run, soldier, minLevel, maxLevel, health)
    local zone   = GetZone(run.site.zone)
    local marker = GetNPCByID(run.marker)
    local angle  = math.random() * 2 * math.pi
    local pos    = GetFurthestValidPosition(marker, math.randomInt(12, 25), angle)

    local mob = zone:insertDynamicEntity({
        objtype              = xi.objType.MOB,
        name                 = 'Invader',
        packetName           = soldier[3],
        x                    = pos.x,
        y                    = pos.y,
        z                    = pos.z,
        rotation             = math.randomInt(0, 255),
        template             = soldier[1],
        templateZone         = soldier[2],
        minLevel             = minLevel,
        maxLevel             = maxLevel,
        releaseIdOnDisappear = true,
    })

    if not mob then
        return
    end

    mob:setSpawn(pos.x, pos.y, pos.z, 0)
    mob:setMobMod(xi.mobMod.NO_DROPS, 1)
    mob:setMobMod(xi.mobMod.ROAM_DISTANCE, 15)
    mob:spawn()
    DisallowRespawn(mob:getID(), true)
    mob:setLocalVar('[Invasion]Soldier', 1)

    if health then
        mob:setMaxHP(health)
        mob:setHP(health)
    end

    -- Entities are removed for good once they are gone, so keep their numbers and never the entities.
    run.mobs[mob:getID()] = true
    mob:addListener('DEATH', 'INVASION_DEATH', function(mobArg)
        run.mobs[mobArg:getID()] = nil
    end)
    mob:addListener('DESPAWN', 'INVASION_DESPAWN', function(mobArg)
        run.mobs[mobArg:getID()] = nil
    end)

    local victim = pickVictim(run)
    if victim then
        mob:updateEnmity(victim)
    end
end

local function nextWave(run)
    local count = #nearbyPlayers(run, capDistance)

    run.wave = run.wave + 1

    if waves[run.wave] then
        tellNearby(run, string.format('Wave %d of %d: the %s attack!', run.wave, #waves, run.site.army))

        for _ = 1, utils.clamp(3 + 2 * count, 5, 30) do
            local soldier = run.site.soldiers[math.randomInt(1, #run.site.soldiers)]
            spawnSoldier(run, soldier, waves[run.wave][1], waves[run.wave][2])
        end
    else
        tellNearby(run, string.format('%s has come to finish the fight!', run.site.boss[3]))
        spawnSoldier(run, run.site.boss, bossLevel, bossLevel, utils.clamp(1500 + 1500 * count, 3000, 45000))
    end
end

local function finish(run, won)
    local zone  = GetZone(run.site.zone)
    local count = 0
    local times = isNewYear(os.date('*t', run.start)) and 2 or 1

    xi.invasion.current = nil
    SetServerVariable(doneVar, run.start)

    for _, player in ipairs(nearbyPlayers(run, payDistance)) do
        if run.fighters[player:getID()] then
            count = count + 1

            if won then
                player:incrementCharVar(winsVar, 1)
                common.giveGil(player, gil)
                common.givePoints(player, points * times)
            else
                common.givePoints(player, losePoints * times)
            end
        end
    end

    for _, player in pairs(zone:getPlayers()) do
        freeFromCap(player)
    end

    for mobId in pairs(run.mobs) do
        DespawnMob(mobId, zone)
    end

    if won then
        common.announceFromServer(string.format('%s has fallen! %d adventurer%s drove the %s out of %s.',
            run.site.boss[3], count, count == 1 and '' or 's', run.site.army, common.zoneName(zone:getName())))
    else
        common.announceFromServer(string.format('The %s have plundered %s and marched home.', run.site.army, common.zoneName(zone:getName())))
    end
end

xi.invasion.begin = function(site, start, finishTime)
    xi.invasion.current =
    {
        site     = site,
        start    = start,
        finish   = finishTime,
        marker   = xi.eventMoogle.idIn(site.zone),
        wave     = 0,
        mobs     = {},
        fighters = {},
    }

    common.announceFromServer(string.format('The %s are attacking %s! All levels welcome.', site.army, site.place))
end

xi.invasion.stop = function()
    if xi.invasion.current then
        finish(xi.invasion.current, false)
    end
end

xi.invasion.sites = sites

-- One step. Waves only start with somebody there to fight them.
xi.invasion.update = function(now)
    local run = xi.invasion.current

    if not run then
        local start = xi.invasion.nextStart(now)
        local site  = xi.invasion.siteFor(start)

        if not GetZone(site.zone) then
            return
        elseif now >= start then
            if GetServerVariable(doneVar) ~= start then
                xi.invasion.begin(site, start, start + lastSeconds)
            end
        elseif now >= start - warnSeconds and GetServerVariable(warnedVar) ~= start then
            SetServerVariable(warnedVar, start)
            common.announceFromServer(string.format('The %s will attack %s in %d minutes! All levels welcome.',
                site.army, site.place, math.ceil((start - now) / 60)))
        end

        return
    end

    updateCaps(run, now)

    if now >= run.finish then
        finish(run, false)
    elseif next(run.mobs) == nil then
        if run.wave > #waves then
            finish(run, true)
        elseif #nearbyPlayers(run, capDistance) > 0 then
            nextWave(run)
        end
    end
end

local lastUpdate = 0

m:addOverride('xi.server.onTimeServerTick', function()
    super()

    local now = GetSystemTime()

    if now - lastUpdate >= 5 or now < lastUpdate then
        lastUpdate = now
        xi.invasion.update(now)
    end
end)

m:addOverride('xi.mob.onMobDeathEx', function(mob, player, isKiller, isWeaponSkillKill)
    super(mob, player, isKiller, isWeaponSkillKill)

    if player and xi.invasion.current and mob:getLocalVar('[Invasion]Soldier') == 1 then
        xi.invasion.current.fighters[player:getID()] = true
    end
end)

-----------------------------------
-- !invasion start <1, 2 or 3> / !invasion stop, for GMs.
-----------------------------------
local command = {}

command.cmdprops =
{
    permission = 4,
    parameters = 'si'
}

command.onTrigger = function(player, action, number)
    local site = sites[number or 1]

    if action == 'start' and site and not GetZone(site.zone) then
        common.tell(player, 'Go to the zone of the attack first.')
    elseif action == 'start' and site and not xi.invasion.current then
        local now = GetSystemTime()
        xi.invasion.begin(site, now, now + lastSeconds)
    elseif action == 'stop' and xi.invasion.current then
        xi.invasion.stop()
    else
        common.tell(player, 'Use !invasion start 1 (Ronfaure), 2 (Gustaberg) or 3 (Sarutabaruta), or !invasion stop')
    end
end

xi.module.registerCommand('invasion', command)

return m

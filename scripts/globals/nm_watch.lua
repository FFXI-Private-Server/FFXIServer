-----------------------------------
-- Keeps in the server variables which notorious monsters are up, for the website.
--
-- '[NM]<zone id> <Monster_Name>':
--      1      it is up
--      time   it appears by itself at this time
--     -time   its placeholders can not bring it before this time
--      0      it waits for a placeholder, a trade, or anything else
-- '[NK]<zone id> <Monster_Name>': when its respawn time began.
-- They are only written when they change.
-----------------------------------
xi = xi or {}
xi.nmWatch = {}

local watch    = xi.nmWatch
local interval = 30
-- Respawns come in waves of 30 seconds, so a monster can be a little late.
local late     = 40

watch.groups  = nil -- { [variable name] = { mob ids } }
watch.states  = {}
watch.checked = 0

-- A monster of which the zone has several is up when one is up, else the first to appear counts.
watch.stateOf = function(mobIds, now)
    local due      = nil
    local cooldown = nil

    for _, mobId in ipairs(mobIds) do
        local mob = GetMobByID(mobId)

        if mob and mob:isSpawned() then
            return 1
        end

        if mob then
            -- The respawn time of a slot is that of the placeholder in it.
            local remaining = #mob:getSpawnSlotMobs() == 0 and mob:getRespawnTime() or 0
            local pop       = mob:getLocalVar('pop')

            if remaining > 0 then
                due = math.min(due or math.huge, now + remaining)
            elseif pop > now then
                cooldown = math.min(cooldown or math.huge, pop)
            end
        end
    end

    return due or (cooldown and -cooldown) or 0
end

watch.find = function()
    watch.groups = {}

    for _, zoneId in pairs(xi.zone) do
        local zone    = GetZone(zoneId)
        local special = xi.zoneType.DYNAMIS + xi.zoneType.INSTANCED

        if zone and bit.band(zone:getTypeMask(), special) == 0 then
            for _, mob in pairs(zone:getMobs()) do
                if mob:isMobType(xi.mobType.NOTORIOUS) then
                    local name = string.format('%u %s', zoneId, mob:getName())

                    watch.groups[name] = watch.groups[name] or {}
                    table.insert(watch.groups[name], mob:getID())
                end
            end
        end
    end
end

watch.check = function(now)
    if not watch.groups then
        watch.find()
    end

    for name, mobIds in pairs(watch.groups) do
        local before = watch.states[name] or GetServerVariable(string.format('[NM]%s', name))
        local state  = watch.stateOf(mobIds, now)

        -- Its time has come, but it also needs the night, the weather or the next wave.
        if state == 0 and before ~= 1 and math.abs(before) <= now + late then
            state = before
        end

        -- Whole seconds are left, so the same time can come out a little different.
        if math.abs(state - before) > 5 or (state ~= before and (state == 1 or before == 1)) then
            SetServerVariable(string.format('[NM]%s', name), state)

            if state ~= 1 then
                SetServerVariable(string.format('[NK]%s', name), now)
            end

            before = state
        end

        watch.states[name] = before
    end
end

watch.onTimeServerTick = function()
    local now = GetSystemTime()

    -- The first check waits until the zones have started.
    if watch.checked == 0 then
        watch.checked = now
    elseif now - watch.checked >= interval then
        watch.checked = now
        watch.check(now)
    end
end

return watch

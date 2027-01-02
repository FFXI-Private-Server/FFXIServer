-----------------------------------
-- func: regen
-- desc: For every player. A small Regen that grows with level: always weaker than the Regen spell, which replaces it.
--       It goes away with level sync, a change of job or a knockout, as the spell does.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = ''
}

local minutes = 30

commandObj.onTrigger = function(player)
    if player:isDead() then
        player:printToPlayer('You can\'t use !regen while you are knocked out.', xi.msg.channel.SYSTEM_3, '')
        return
    end

    -- HP every 3 seconds: 1 from level 1, 2 from 25, 3 from 50
    local power = utils.clamp(1 + math.floor(player:getMainLvl() / 25), 1, 3)

    if not player:addStatusEffect(xi.effect.REGEN, { power = power, duration = minutes * 60, origin = player }) then
        player:printToPlayer('You already have a stronger Regen.', xi.msg.channel.SYSTEM_3, '')
        return
    end

    player:printToPlayer(string.format('You regain %u HP every 3 seconds for %u minutes.', power, minutes), xi.msg.channel.SYSTEM_3, '')
end

return commandObj

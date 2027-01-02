-----------------------------------
-- func: refresh
-- desc: For every player from level 10. 1 MP every 3 seconds, a third of the Refresh spell, which replaces it.
--       It goes away with level sync, a change of job or a knockout, as the spell does.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = ''
}

local minutes  = 30
local minLevel = 10 -- below it, 1 MP fills the whole bar in a minute or two

commandObj.onTrigger = function(player)
    if player:isDead() then
        player:printToPlayer('You can\'t use !refresh while you are knocked out.', xi.msg.channel.SYSTEM_3, '')
        return
    end

    if player:getMainLvl() < minLevel then
        player:printToPlayer(string.format('You can use !refresh from level %u.', minLevel), xi.msg.channel.SYSTEM_3, '')
        return
    end

    if player:getMaxMP() == 0 then
        player:printToPlayer('Your job has no MP.', xi.msg.channel.SYSTEM_3, '')
        return
    end

    if not player:addStatusEffect(xi.effect.REFRESH, { power = 1, duration = minutes * 60, origin = player }) then
        player:printToPlayer('You already have a stronger Refresh.', xi.msg.channel.SYSTEM_3, '')
        return
    end

    player:printToPlayer(string.format('You regain 1 MP every 3 seconds for %u minutes.', minutes), xi.msg.channel.SYSTEM_3, '')
end

return commandObj

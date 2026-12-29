-----------------------------------
-- func: signet
-- desc: For every player. Gives the signet of their nation, as long as one from a city guard lasts.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = ''
}

commandObj.onTrigger = function(player)
    if player:isDead() then
        player:printToPlayer('You can\'t get signet while you are knocked out.', xi.msg.channel.SYSTEM_3, '')
        return
    end

    -- As in xi.conquest.bestowSignet, which needs the texts of a zone with a guard
    local hours = 3 + player:getRank(player:getNation()) + GetNationRank(player:getNation())

    player:delStatusEffectsByFlag(xi.effectFlag.INFLUENCE, true)
    player:addStatusEffect(xi.effect.SIGNET, { duration = hours * 3600, origin = player })
    player:printToPlayer(string.format('You received your nation\'s signet. It lasts %u hours.', hours), xi.msg.channel.SYSTEM_3, '')
end

return commandObj

-----------------------------------
-- func: pl
-- desc: For every player below level 10, outside the cities. A level 50 white mage comes and keeps you healed.
--       !pl off sends it away. "!pl go", "near", "home" and "look" are for the healers themselves,
--       "!pl raise" is for AI players with someone in the party to raise.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = 'sii'
}

commandObj.onTrigger = function(player, text, playerId, zoneId)
    text = text and text:lower()

    if text == 'go' then
        xi.powerLevel.onGo(player, playerId, zoneId)
    elseif text == 'near' then
        xi.powerLevel.onGo(player, playerId, zoneId, true)
    elseif text == 'home' then
        xi.powerLevel.onHome(player, playerId)
    elseif text == 'raise' then
        xi.powerLevel.onRaise(player, playerId)
    elseif text == 'look' then
        xi.powerLevel.onLook(player, playerId)
    else
        xi.powerLevel.onCommand(player, text)
    end
end

return commandObj

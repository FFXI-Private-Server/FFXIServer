-----------------------------------
-- func: linkshell
-- desc: For every player. A linkpearl for the linkshell for everybody, if you don't have one.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = ''
}

commandObj.onTrigger = function(player)
    xi.worldLinkshell.onCommand(player)
end

return commandObj

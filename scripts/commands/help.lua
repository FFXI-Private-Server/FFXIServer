-----------------------------------
-- func: help
-- desc: For every player. Lists the commands everybody can use (permission 0).
--       A new command with permission 0 has to be added here: scripts/tests/systems/help_command.lua checks that.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = ''
}

local function trustsOn()
    return xi.settings.main.ENABLE_TRUST_CASTING == 1 and xi.settings.main.ENABLE_TRUST_CUSTOM_ENGAGEMENT == 1
end

local commands =
{
    { name = 'help',        text = '!help - shows this list.' },
    { name = 'pl',          text = '!pl - below level 10, outside cities: a level 50 white mage comes and heals you. !pl off sends it away.' },
    { name = 'signet',      text = '!signet - gives you your nation\'s signet, anywhere. It lasts as long as one from a city guard.' },
    { name = 'ai',          text = '!ai bring - brings the AI players in this zone to you.' },
    { name = 'linkpearl',   text = '!linkpearl or !linkshell - a new FFXI-Online-Chat linkpearl, if you lost yours.' },
    { name = 'linkshell' }, -- in the line above
    { name = 'hardcore',    text = '!hardcore - what hardcore mode is doing for you, and how to turn it on. Once started, it stays on for good.' },
    { name = 'trustengage', text = '!trustengage - when your trusts start to fight.', shown = trustsOn },
    { name = 'build',       text = '!build - the version of the server.' },
}

commandObj.onTrigger = function(player)
    player:printToPlayer('Commands you can use:', xi.msg.channel.SYSTEM_3, '')

    for _, command in ipairs(commands) do
        if command.text and (not command.shown or command.shown()) then
            player:printToPlayer(command.text, xi.msg.channel.SYSTEM_3, '')
        end
    end
end

commandObj.commands = commands

return commandObj

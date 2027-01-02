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

local function isGM(player)
    return player:getGMLevel() > 0
end

-- One heading after another, so that the AI players have a place of their own
local commands =
{
    { heading = '-- Your character --' },
    { name = 'signet',      text = '!signet - gives you your nation\'s signet, anywhere. It lasts as long as one from a city guard.' },
    { name = 'regen',       text = '!regen - a little HP back every 3 seconds for 30 minutes: 1, from level 25 2, from level 50 3.' },
    { name = 'refresh',     text = '!refresh - from level 10: 1 MP back every 3 seconds for 30 minutes.' },
    { name = 'linkpearl',   text = '!linkpearl or !linkshell - a new FFXI-Online-Chat linkpearl, if you lost yours.' },
    { name = 'linkshell' }, -- in the line above
    { name = 'hardcore',    text = '!hardcore - what hardcore mode is doing for you, and how to turn it on. Once started, it stays on for good.' },
    { name = 'trustengage', text = '!trustengage - when your trusts start to fight.', shown = trustsOn },

    { heading = '-- AI players --' },
    { name = 'pl',          text = '!pl - below level 10, outside cities: a level 50 white mage comes and heals you. !pl off sends it away.' },
    { name = 'ai',          text = '!ai bring - brings the AI players in your party to you from any zone, and those in this zone. Once a minute.' },
    { name = 'ai',          text = '!ai bind - your party\'s AI white mages, black mages and summoners stay where they stand and keep casting.' },
    { name = 'ai',          text = '!ai unbind - lets them move again.' },

    { heading = '-- Server --' },
    { name = 'help',        text = '!help - shows this list.' },
    { name = 'build',       text = '!build - the version of the server.' },

    { heading = '-- GMs --', shown = isGM },
    { text = '!zone jail - takes you to Mordion Gaol. !zone jail 1 to !zone jail 32 - to that cell.', shown = isGM },
}

commandObj.onTrigger = function(player)
    for _, command in ipairs(commands) do
        local line = command.heading or command.text
        if line and (not command.shown or command.shown(player)) then
            player:printToPlayer(line, xi.msg.channel.SYSTEM_3, '')
        end
    end
end

commandObj.commands = commands

return commandObj

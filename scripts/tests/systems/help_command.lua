describe('!help', function()
    local help = require('scripts/commands/help')

    it('knows every command for everybody, and no other', function()
        local listed = {}
        for _, command in ipairs(help.commands) do
            if command.name then
                listed[command.name] = true
            end
        end

        local files = assert(io.popen('ls scripts/commands/*.lua'))
        for path in files:lines() do
            local name  = path:match('([%w_]+)%.lua$')
            local file  = assert(io.open(path))
            local level = tonumber(file:read('*a'):match('permission%s*=%s*(%d+)'))
            file:close()

            assert((level == 0) == (listed[name] == true), string.format('!%s has permission %s', name, tostring(level)))
        end

        files:close()
        assert(listed.hardcore, 'hardcore is missing') -- in modules/custom
    end)

    it('shows them', function()
        local lines   = {}
        local gmLevel = 0
        local player  =
        {
            printToPlayer = function(_, text)
                table.insert(lines, text)
            end,

            getGMLevel = function()
                return gmLevel
            end
        }
        help.onTrigger(player)
        help.onTrigger(xi.test.world:spawnPlayer())
        assert(#lines >= 7, 'too few lines')
        local all = table.concat(lines, '\n')
        assert(all:find('AI players %-%-.*!pl.*!ai bring.*!ai bind.*!ai unbind.*Server %-%-'), 'the AI commands are not together')
        assert(not all:find('!zone'), 'a player sees the GM commands')

        gmLevel = 5
        help.onTrigger(player)
        assert(table.concat(lines, '\n'):find('GMs %-%-.*!zone jail'), 'a GM does not see the GM commands')
        for _, line in ipairs(lines) do
            assert(#line <= 120, 'too long: ' .. line)
        end
    end)
end)

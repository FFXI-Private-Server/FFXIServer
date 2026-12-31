-----------------------------------
-- The memorial in Windurst Woods: everyone in place, and what they say.
-----------------------------------
describe('Memorial for Reho', function()
    ---@type CClientEntityPair
    local player

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WINDURST_WOODS })
    end)

    -- What was said to the player since the last clear, as "name: text".
    local function said()
        local out = {}
        for _, packet in pairs(player.packets:getIncoming()) do
            if packet.type == 0x017 then
                local text = ''
                for i = 8, packet.size - 1 do
                    local byte = packet.data[i]
                    if i == 23 then
                        text = string.format('%s: ', text)
                    end

                    if byte and byte ~= 0 then
                        text = string.format('%s%s', text, string.char(byte))
                    end
                end

                table.insert(out, text)
            end
        end

        return table.concat(out, '\n')
    end

    it('stands in Windurst Woods', function()
        for _, name in ipairs({ 'DE_Reho', 'DE_Tootsie Roll', 'DE_Memorial' }) do
            assert(player.entities:get(name), string.format('%s is missing', name))
        end
    end)

    it('has the flowers remember Reho', function()
        player.packets:clear()
        player.entities:gotoAndTrigger('DE_Memorial')
        assert(said():find('In loving memory of Reho.', 1, true), string.format('The flowers said: %s', said()))
    end)

    it('has both argue, whoever is asked', function()
        for name, first in pairs({ ['DE_Reho'] = 'Reho: I\'d say Silent Hill and Resident Evil', ['DE_Tootsie Roll'] = 'Tootsie Roll: Tell Reho' }) do
            local other = xi.test.world:spawnPlayer({ zone = xi.zone.WINDURST_WOODS })
            player = other
            player.packets:clear()
            player.entities:gotoAndTrigger(name)
            assert(said():find(first, 1, true), string.format('%s said: %s', name, said()))
        end
    end)
end)

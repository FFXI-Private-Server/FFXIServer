describe('All maps', function()
    it('gives a player every map', function()
        local player = xi.test.world:spawnPlayer()
        for _ = 1, 20 do
            xi.test.world:skipTime(1)
            xi.test.world:tickEntity(player)
        end

        assert(player:hasKeyItem(xi.keyItem.MAP_OF_THE_MAZE_OF_SHAKHRAMI), 'no map of the Maze of Shakhrami')
        assert(player:hasKeyItem(xi.keyItem.MAP_OF_AL_ZAHBI), 'no map of Al Zahbi')
        assert(#xi.allMaps.missing(player) == 0, string.format('%d missing', #xi.allMaps.missing(player)))
    end)
end)

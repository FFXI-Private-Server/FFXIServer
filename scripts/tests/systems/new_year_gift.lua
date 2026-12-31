describe('New Year gift', function()
    local gift = xi.newYearGift
    local year = gift.year

    ---@type CClientEntityPair
    local player

    before_each(function()
        gift.year = function() return 2027 end
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WAR, level = 5 })
        player:setCharVar('[World]pearlGiven', 1)
        player:setCharVar(gift.givenVar, 0)
        player:setGil(0)
        player:delItem(gift.item, player:getItemCount(gift.item))
    end)

    after_each(function()
        gift.year = year
    end)

    local function enter(zone)
        player:gotoZone(zone)
        for _ = 1, 10 do
            xi.test.world:skipTime(1)
            xi.test.world:tick()
        end
    end

    it('comes once', function()
        enter(xi.zone.EAST_RONFAURE)
        assert(player:getItemCount(gift.item) == 99, 'fireworks: ' .. player:getItemCount(gift.item))
        assert(player:getGil() == 10000, 'gil: ' .. player:getGil())

        enter(xi.zone.WEST_RONFAURE)
        assert(player:getItemCount(gift.item) == 99 and player:getGil() == 10000, 'it came twice')
    end)

    it('does not come on other days or to AI players', function()
        gift.year = function() return nil end
        enter(xi.zone.EAST_RONFAURE)
        assert(player:getGil() == 0, 'it came on another day')

        gift.year = function() return 2027 end
        player:setCharVar('AIPlayer', 1)
        enter(xi.zone.WEST_RONFAURE)
        assert(player:getGil() == 0, 'an AI player got it')
    end)

    it('is for December 31 and January 1', function()
        local function on(y, month, day, hour)
            return gift.yearFor(os.time({ year = y, month = month, day = day, hour = hour, min = hour == 23 and 59 or 0 }))
        end

        assert(on(2026, 12, 30, 23) == nil)
        assert(on(2026, 12, 31, 0) == 2027)
        assert(on(2027, 1, 1, 23) == 2027)
        assert(on(2027, 1, 2, 0) == nil)
    end)
end)

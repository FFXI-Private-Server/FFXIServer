describe('AI players\' fireworks', function()
    local item = xi.aiFireworks.item

    ---@type CClientEntityPair
    local player

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WAR, level = 5 })
        player:setCharVar('AIPlayer', 1)
        player:delItem(item, player:getItemCount(item))
    end)

    local function enter(zone)
        player:gotoZone(zone)
        for _ = 1, 10 do
            xi.test.world:skipTime(1)
            xi.test.world:tick()
        end
    end

    it('are filled up to one stack in each zone', function()
        local free = player:getFreeSlotsCount()

        enter(xi.zone.EAST_RONFAURE)
        assert(player:getItemCount(item) == 99, 'after the first zone: ' .. player:getItemCount(item))

        player:delItem(item, 10)
        enter(xi.zone.WEST_RONFAURE)
        assert(player:getItemCount(item) == 99, 'after using ten: ' .. player:getItemCount(item))

        enter(xi.zone.EAST_RONFAURE)
        assert(player:getItemCount(item) == 99, 'with a full stack: ' .. player:getItemCount(item))
        assert(player:getFreeSlotsCount() >= free - 1, 'more than one stack')
    end)

    it('fit into a full bag', function()
        player:changeContainerSize(xi.inv.INVENTORY, 30 - player:getContainerSize(xi.inv.INVENTORY))
        player:addItem({ id = xi.item.ONION_SWORD, quantity = player:getFreeSlotsCount(), silent = true })
        assert(player:getFreeSlotsCount() == 0, 'the bag is not full')

        enter(xi.zone.EAST_RONFAURE)
        assert(player:getItemCount(item) == 99, 'with a full bag: ' .. player:getItemCount(item))
        assert(player:getContainerSize(xi.inv.INVENTORY) == 35, 'bag size: ' .. player:getContainerSize(xi.inv.INVENTORY))
    end)

    it('are not for people', function()
        player:setCharVar('AIPlayer', 0)
        enter(xi.zone.EAST_RONFAURE)
        local gift = xi.newYearGift.year() and 99 or 0
        assert(player:getItemCount(item) <= gift, 'a person got them')
    end)
end)

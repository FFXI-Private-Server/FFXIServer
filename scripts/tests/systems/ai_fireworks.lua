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

    it('wait for room in a full bag', function()
        player:changeContainerSize(xi.inv.INVENTORY, 30 - player:getContainerSize(xi.inv.INVENTORY))
        player:addItem({ id = xi.item.ONION_SWORD, quantity = player:getFreeSlotsCount(), silent = true })

        enter(xi.zone.EAST_RONFAURE)
        assert(player:getItemCount(item) == 0, 'there was no room')

        player:delItem(xi.item.ONION_SWORD, 1)
        enter(xi.zone.WEST_RONFAURE)
        assert(player:getItemCount(item) == 99, 'with room: ' .. player:getItemCount(item))
    end)

    it('take back a bigger bag without losing anything', function()
        player:changeContainerSize(xi.inv.INVENTORY, 30 - player:getContainerSize(xi.inv.INVENTORY))
        local swords = player:getFreeSlotsCount() + 1
        player:changeContainerSize(xi.inv.INVENTORY, 5)
        for _ = 1, swords do
            player:addItem({ id = xi.item.ONION_SWORD, silent = true })
        end

        local has = player:getItemCount(xi.item.ONION_SWORD)
        enter(xi.zone.EAST_RONFAURE)
        assert(player:getItemCount(xi.item.ONION_SWORD) == has, 'a sword is gone')
        assert(player:getContainerSize(xi.inv.INVENTORY) == 35, 'it shrank with something in it')

        player:delItemAt(xi.item.ONION_SWORD, 1, xi.inv.INVENTORY, 31)
        enter(xi.zone.WEST_RONFAURE)
        assert(player:getContainerSize(xi.inv.INVENTORY) == 30, 'bag size: ' .. player:getContainerSize(xi.inv.INVENTORY))
        assert(player:getItemCount(xi.item.ONION_SWORD) == has - 1, 'another sword is gone')
    end)

    it('are not for people', function()
        player:setCharVar('AIPlayer', 0)
        enter(xi.zone.EAST_RONFAURE)
        local gift = xi.newYearGift.year() and 99 or 0
        assert(player:getItemCount(item) <= gift, 'a person got them')
    end)
end)

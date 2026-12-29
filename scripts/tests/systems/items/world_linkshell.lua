describe('World linkshell', function()
    ---@type CClientEntityPair
    local player

    local function count()
        return #player:findItems(xi.item.LINKSHELL, xi.inv.INVENTORY) + #player:findItems(xi.item.LINKPEARL, xi.inv.INVENTORY)
    end

    local function throwAway()
        for _, item in pairs(player:findItems(xi.item.LINKPEARL, xi.inv.INVENTORY)) do
            player.actions:linkshellActive(item:getSlotID(), 1, false)
            player.actions:dropItem(xi.inv.INVENTORY, item:getSlotID(), 1)
        end

        assert(count() == 0, 'still has one')
    end

    before_each(function()
        player = xi.test.world:spawnPlayer()

        -- Entering the zone gave it one, unless nobody has made the linkshell yet
        if count() == 0 then
            player:addItem(xi.item.NEW_LINKSHELL)
            player.actions:linkshellActive(assert(player:getItemInvSlot(xi.item.NEW_LINKSHELL, 1)), 1, true, 'FFXI9Online9Chat')
            player = xi.test.world:spawnPlayer()
        end
    end)

    it('gives a new player one and equips it', function()
        assert(count() == 1, 'expected one')
        assert(player:getLinkshellId(1) ~= 0, 'not equipped')
    end)

    it('leaves it off when the player took it off', function()
        player.actions:linkshellActive(assert(player:getItemInvSlot(xi.item.LINKPEARL, 1)), 1, false)
        assert(player:getLinkshellId(1) == 0, 'still equipped')
        xi.worldLinkshell.onGameIn(player)
        xi.test.world:skipTime(5)
        assert(player:getLinkshellId(1) == 0, 'equipped again')
    end)

    it('gives no second one', function()
        xi.worldLinkshell.onCommand(player)
        xi.worldLinkshell.onGameIn(player)
        xi.test.world:skipTime(5)
        assert(count() == 1, 'got a second one')
    end)

    it('only replaces a lost one when asked', function()
        throwAway()
        xi.worldLinkshell.onGameIn(player)
        xi.test.world:skipTime(5)
        assert(count() == 0, 'came back by itself')
        xi.worldLinkshell.onCommand(player)
        xi.worldLinkshell.onCommand(player)
        assert(count() == 1, 'expected exactly one')
    end)

    it('gives none to who has the linkshell itself', function()
        throwAway()
        player:addItem({ id = xi.item.LINKSHELL, exdata = { groupId = 7, flag = 1, name = 'FFXI9Online9Chat' } })
        player:setCharVar('[World]pearlGiven', 0)
        xi.worldLinkshell.onCommand(player)
        xi.worldLinkshell.onGameIn(player)
        xi.test.world:skipTime(5)
        assert(count() == 1, 'got a pearl too')
    end)

    it('gives the AI players none', function()
        throwAway()
        player:setCharVar('[World]pearlGiven', 0)
        player:setCharVar('AIPlayer', 1)
        xi.worldLinkshell.onGameIn(player)
        xi.test.world:skipTime(5)
        xi.worldLinkshell.onCommand(player)
        assert(count() == 0, 'an AI player got one')
    end)

    it('leaves a pearl from the owner where it is', function()
        local shell = player:getLinkshellId(1)
        player:setCharVar('[World]pearlGiven', 0)
        xi.worldLinkshell.onGameIn(player)
        xi.test.world:skipTime(5)
        assert(count() == 1 and player:getLinkshellId(1) == shell and player:getLinkshellId(2) == 0, 'changed what they wear')
    end)
end)

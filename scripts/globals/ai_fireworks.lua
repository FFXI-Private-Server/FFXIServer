-----------------------------------
-- The AI players set off a firework at each new level. They get a stack when they enter a zone, never more than one.
-----------------------------------
xi = xi or {}
xi.aiFireworks = xi.aiFireworks or {}

local fireworks = xi.aiFireworks

fireworks.item  = xi.item.TWINKLE_SHOWER
fireworks.count = 99

fireworks.bagSize = 35 -- Instead of 30

fireworks.onGameIn = function(player)
    if player:getCharVar('AIPlayer') ~= 1 and player:getName():sub(1, 4) ~= '[AI]' then
        return
    end

    -- When the bag has loaded
    player:timer(5000, function(playerArg)
        local left = playerArg:getItemCount(fireworks.item)

        if left >= fireworks.count then
            return
        end

        -- Most of them carry a full bag of loot: they get a bigger one, once
        if left == 0 and playerArg:getFreeSlotsCount() == 0 then
            if playerArg:getContainerSize(xi.inv.INVENTORY) >= fireworks.bagSize then
                return
            end

            playerArg:changeContainerSize(xi.inv.INVENTORY, fireworks.bagSize - playerArg:getContainerSize(xi.inv.INVENTORY))
        end

        -- addItem always starts a new stack, so what is left of the old one goes first
        if left > 0 and not playerArg:delItem(fireworks.item, left) then
            return
        end

        playerArg:addItem({ id = fireworks.item, quantity = fireworks.count, silent = true })
    end)
end

return fireworks

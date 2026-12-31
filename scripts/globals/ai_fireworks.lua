-----------------------------------
-- The AI players set off a firework at each new level. They get a stack when they enter a zone, never more than one.
-----------------------------------
xi = xi or {}
xi.aiFireworks = xi.aiFireworks or {}

local fireworks = xi.aiFireworks

fireworks.item  = xi.item.TWINKLE_SHOWER
fireworks.count = 99

fireworks.bagSize = 30

fireworks.onGameIn = function(player)
    if player:getCharVar('AIPlayer') ~= 1 and player:getName():sub(1, 4) ~= '[AI]' then
        return
    end

    -- When the bag has loaded
    player:timer(5000, function(playerArg)
        -- For an hour on December 31, 2026 some got a bigger bag. Back to 30 as soon as nothing is in the extra slots.
        local extra = playerArg:getContainerSize(xi.inv.INVENTORY) - fireworks.bagSize
        if extra > 0 then
            playerArg:delItem(fireworks.item, playerArg:getItemCount(fireworks.item))

            for slot = fireworks.bagSize + 1, fireworks.bagSize + extra do
                if playerArg:getStorageItem(xi.inv.INVENTORY, slot, 255) then
                    return
                end
            end

            playerArg:changeContainerSize(xi.inv.INVENTORY, -extra)
        end

        local left = playerArg:getItemCount(fireworks.item)

        if left >= fireworks.count or (left == 0 and playerArg:getFreeSlotsCount() == 0) then
            return
        end

        -- addItem always starts a new stack, so what is left of the old one goes first
        if left > 0 and not playerArg:delItem(fireworks.item, left) then
            return
        end

        playerArg:addItem({ id = fireworks.item, quantity = fireworks.count, silent = true })
    end)
end

return fireworks

describe('New Year\'s Ring', function()
    local ring = xi.newYearRing
    local isOpen = ring.isOpen

    ---@type CClientEntityPair
    local player

    local function season(isOn)
        ring.isOpen = function()
            return isOn
        end

        xi.server.onTimeServerTick()
    end

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.PORT_WINDURST, job = xi.job.WAR, level = 10 })
        player:setCharVar('[World]pearlGiven', 1)
        player:setCharVar(xi.newYearGift.givenVar, 2027)
        season(true)
    end)

    after_each(function()
        season(false)
        ring.isOpen = isOpen
    end)

    it('has its season from December 31 to January 5', function()
        local function on(month, day)
            return ring.isSeason(os.time({ year = 2027, month = month, day = day, hour = 12 }))
        end

        assert(on(12, 31) and on(1, 1) and on(1, 5), 'Off in the season')
        assert(not on(12, 30) and not on(1, 6), 'On outside of it')
    end)

    it('comes from the moogle, once', function()
        assert(ring.places[3].zone == xi.zone.PORT_WINDURST)
        local moogle = GetNPCByID(ring.moogles[3])
        assert(moogle and moogle:getStatus() == xi.status.NORMAL, 'No moogle')

        player.entities:gotoAndTrigger('DE_New_Year_Moogle')
        assert(player:getItemCount(xi.item.NEW_YEARS_RING) == 1, 'No ring')

        player.entities:gotoAndTrigger('DE_New_Year_Moogle')
        assert(player:getItemCount(xi.item.NEW_YEARS_RING) == 1, 'A second ring')

        season(false)
        assert(moogle:getStatus() == xi.status.DISAPPEAR, 'The moogle stays after New Year')
    end)

    it('doubles experience only when worn, in the season', function()
        assert(ring.multiplier(player) == 1, 'Works without the ring')

        player:addItem(xi.item.NEW_YEARS_RING)
        assert(ring.multiplier(player) == 1, 'Works from the bag')

        player:equipItem(xi.item.NEW_YEARS_RING, xi.inv.INVENTORY, xi.slot.RING1)
        assert(player:hasEquipped(xi.item.NEW_YEARS_RING), 'Can not be worn')
        assert(ring.multiplier(player) == 2, 'Does not work when worn')

        season(false)
        assert(ring.multiplier(player) == 1, 'Works on other days')
    end)

    it('counts for a monster', function()
        player:gotoZone(xi.zone.WEST_SARUTABARUTA)
        local mob  = player.entities:get('Tiny_Mandragora')
        local data = { baseExp = 100, highestMemberLevel = 10, memberLevel = 10, memberTNL = 1000, highestMemberTNL = 1000, partySize = 1, regionId = xi.region.SARUTABARUTA, mobDifficulty = xi.mobDifficulty.EVEN_MATCH, chainActive = false, chainNumber = 0 }

        local plain = xi.experiencePoints.calculate(player, mob, data).exp
        player:addItem(xi.item.NEW_YEARS_RING)
        player:equipItem(xi.item.NEW_YEARS_RING, xi.inv.INVENTORY, xi.slot.RING1)
        local worn = xi.experiencePoints.calculate(player, mob, data).exp

        assert(plain > 0 and math.abs(worn - 2 * plain) <= 1, string.format('%d without the ring, %d with it', plain, worn))
    end)
end)

-----------------------------------
-- Lottery NPCs, one in each starting city:
--   Northern San d'Oria : Vavegallet
--   Bastok Mines        : Valeri
--   Windurst Waters     : Shatoto
--
-- One free draw per character per real day. The timer is shared, so a draw at
-- one NPC counts for all three. It resets at midnight, server time.
-- A draw gives 5,000 to 10,000 gil, or a prize worth about that much.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('lottery_npcs')

-- Renamed on December 30, 2026, so everyone got a new draw when the prizes changed
local timerVar   = '[Lottery]Next'
local minGil     = 5000
local maxGil     = 10000
local itemChance = 50 -- Percent. The rest of the draws give gil.

-- { item, how many }. Things to have fun with. All but the costume pieces, which have no price,
-- went for 5,000 to 10,000 gil on the auction house when this was made.
local prizes =
{
    -- Fireworks, a stack of 99
    { 4168, 99 },    -- twinkle_shower (8700 gil)
    { 4169, 99 },    -- little_comet (8700 gil)
    { 4183, 99 },    -- konron_hassen (8000 gil)
    { 4215, 99 },    -- popstar (5000 gil)
    { 4251, 99 },    -- festive_fan (8700 gil)
    { 4252, 99 },    -- summer_fan (8000 gil)
    { 4257, 99 },    -- papillion (7000 gil)
    { 5769, 99 },    -- popper (7500 gil)
    { 5881, 99 },    -- shisai_kaboku (10000 gil)
    { 5882, 99 },    -- marine_bliss (10000 gil)
    { 5883, 99 },    -- falling_star (10000 gil)

    -- Decorations for your Mog House
    { 87, 1 },       -- kadomatsu (5000 gil)
    { 95, 1 },       -- water_barrel (5000 gil)
    { 98, 1 },       -- scimitar_cactus (10000 gil)
    { 99, 1 },       -- elshimo_palm (10000 gil)
    { 115, 1 },      -- bastokan_holiday_tree (10000 gil)
    { 116, 1 },      -- windurstian_holiday_tree (10000 gil)
    { 120, 1 },      -- freshwater_aquarium (10000 gil)
    { 121, 1 },      -- saltwater_aquarium (10000 gil)
    { 126, 1 },      -- falsiam_vase (10000 gil)
    { 133, 1 },      -- tea_set (10000 gil)
    { 147, 1 },      -- imperial_tapestry (10000 gil)
    { 186, 1 },      -- shield_plaque (10000 gil)
    { 189, 1 },      -- copy_of_autumns_end_in_gustaberg (10000 gil)
    { 201, 1 },      -- totem_pole (10000 gil)
    { 208, 1 },      -- ice_lamp (10000 gil)
    { 209, 1 },      -- wind_lamp (10000 gil)
    { 210, 1 },      -- earth_lamp (10000 gil)
    { 213, 1 },      -- light_lamp (10000 gil)
    { 214, 1 },      -- dark_lamp (10000 gil)
    { 221, 1 },      -- arcane_flowerpot (10000 gil)
    { 317, 1 },      -- bronze_rose (10000 gil)
    { 319, 1 },      -- shell_lamp (10000 gil)
    { 326, 1 },      -- yellow_hobby_bo (10000 gil)
    { 327, 1 },      -- red_hobby_bo (10000 gil)
    { 328, 1 },      -- black_hobby_bo (10000 gil)
    { 329, 1 },      -- blue_hobby_bo (10000 gil)
    { 343, 1 },      -- harp_stool (10000 gil)
    { 362, 1 },      -- fluoro-flora (10000 gil)
    { 363, 1 },      -- amigo_cactus (10000 gil)
    { 370, 1 },      -- windurstian_tea_set (10000 gil)
    { 371, 1 },      -- butterfly_cage (10000 gil)
    { 372, 1 },      -- cricket_cage (10000 gil)
    { 429, 1 },      -- red_storm_lantern (10000 gil)
    { 431, 1 },      -- green_storm_lantern (10000 gil)
    { 432, 1 },      -- yellow_storm_lantern (10000 gil)
    { 433, 1 },      -- white_storm_lantern (10000 gil)
    { 459, 1 },      -- candle_holder (10000 gil)
    { 460, 1 },      -- bakery_platter (10000 gil)
    { 3588, 1 },     -- pot_of_yellow_viola (10000 gil)
    { 3638, 1 },     -- plate_of_mock_hare (10000 gil)

    -- Food and drinks
    { 4281, 99 },    -- red_hot_cracker (7000 gil)
    { 4391, 99 },    -- bretzel (6000 gil)
    { 4510, 99 },    -- acorn_cookie (5000 gil)
    { 4520, 99 },    -- coin_cookie (10000 gil)
    { 4446, 12 },    -- pumpkin_pie (5000 gil)
    { 4320, 12 },    -- apple_pie_+1 (10000 gil)
    { 4381, 12 },    -- meat_mithkabob (5000 gil)
    { 4487, 12 },    -- colored_egg (5000 gil)
    { 4287, 1 },     -- opo-opo_tart (8000 gil)
    { 5144, 1 },     -- serving_of_crimson_jelly (10000 gil)
    { 4303, 1 },     -- flask_of_persikos_au_lait (5000 gil)
    { 4278, 1 },     -- shogun_rice_ball (10000 gil)
    { 5743, 1 },     -- marinara_pizza (5000 gil)
    { 5744, 1 },     -- marinara_pizza_+1 (10000 gil)
    { 5660, 1 },     -- stick_of_pepperoni (5000 gil)
    { 5149, 1 },     -- plate_of_sole_sushi (5000 gil)
    { 5163, 1 },     -- plate_of_sole_sushi_+1 (8400 gil)
    { 5178, 1 },     -- plate_of_dorado_sushi (6000 gil)
    { 5179, 1 },     -- plate_of_dorado_sushi_+1 (9000 gil)
    { 5174, 1 },     -- tavnazian_taco (5000 gil)
    { 5167, 1 },     -- coeurl_sub_+1 (10000 gil)
    { 4517, 1 },     -- serving_of_yellow_curry (10000 gil)
    { 4284, 1 },     -- bowl_of_tender_navarin (10000 gil)

    -- Potions
    { 4124, 1 },     -- max-potion (10000 gil)
    { 4137, 1 },     -- super_ether_+1 (6000 gil)
    { 4139, 1 },     -- super_ether_+3 (10000 gil)
    { 4143, 1 },     -- pro-ether_+3 (10000 gil)
    { 4145, 1 },     -- elixir (7900 gil)
    { 4199, 1 },     -- strength_potion (10000 gil)
    { 4201, 1 },     -- dexterity_potion (10000 gil)
    { 4203, 1 },     -- vitality_potion (10000 gil)
    { 4205, 1 },     -- agility_potion (5000 gil)
    { 4207, 1 },     -- intelligence_potion (10000 gil)
    { 4209, 1 },     -- mind_potion (10000 gil)
    { 4211, 1 },     -- charisma_potion (10000 gil)
    { 4164, 12 },    -- pinch_of_prism_powder (7000 gil)
    { 4165, 12 },    -- pot_of_silent_oil (6000 gil)

    -- Jewelry and accessories
    { 13322, 1 },    -- wing_earring (8000 gil)
    { 13379, 1 },    -- energy_earring (10000 gil)
    { 13445, 1 },    -- gold_ring (10000 gil)
    { 13446, 1 },    -- mythril_ring (5000 gil)
    { 13521, 1 },    -- reflex_ring (10000 gil)
    { 13522, 1 },    -- courage_ring (10000 gil)
    { 13523, 1 },    -- knowledge_ring (10000 gil)
    { 13524, 1 },    -- balance_ring (10000 gil)
    { 13525, 1 },    -- tranquility_ring (10000 gil)
    { 13526, 1 },    -- stamina_ring (10000 gil)
    { 13527, 1 },    -- energy_ring (10000 gil)
    { 13528, 1 },    -- hope_ring (10000 gil)
    { 13066, 1 },    -- red_choker (10000 gil)
    { 13072, 1 },    -- bird_whistle (10000 gil)
    { 13101, 1 },    -- green_scarf (5000 gil)
    { 13102, 1 },    -- paisley_scarf (9000 gil)
    { 13113, 1 },    -- black_silk_neckerchief (5000 gil)
    { 13114, 1 },    -- moon_amulet (5000 gil)
    { 13119, 1 },    -- tiger_stole (10000 gil)
    { 13205, 1 },    -- silver_obi (10000 gil)

    -- Rare costume pieces
    { 17566, 1 },    -- treat_staff
    { 18863, 1 },    -- dream_bell
    { 15204, 1 },    -- mandragora_beret
    { 15198, 1 },    -- sprout_beret
    { 15176, 1 },    -- pumpkin_head_ii
    { 15177, 1 },    -- horror_head_ii
    { 16182, 1 },    -- town_moogle_shield
}

-- A prize the player can take: of a rare item nobody can have a second one.
local function pickPrize(player)
    local possible = {}

    for _, prize in ipairs(prizes) do
        local item = GetReadOnlyItem(prize[1])

        if item and not (bit.band(item:getFlag(), xi.itemFlag.RARE) ~= 0 and player:hasItem(prize[1])) then
            table.insert(possible, prize)
        end
    end

    return possible[math.random(1, #possible)]
end

local lotteryNpcs =
{
    {
        zone = 'Northern_San_dOria',
        npc  = 'Vavegallet',
        name = 'Vavegallet',
        text = 'Step up, adventurer! The San d\'Oria lottery is free, one draw a day!',
    },
    {
        zone = 'Bastok_Mines',
        npc  = 'Valeri',
        name = 'Valeri',
        text = 'Welcome to the Bastok lottery. One free draw a day. Let us see what you dig up.',
    },
    {
        zone = 'Windurst_Waters',
        npc  = 'Shatoto',
        name = 'Shatoto',
        text = 'Feeling lucky? The Windurst lottery is free, one draw a day!',
    },
}

local function nextMidnight(now)
    local date = os.date('*t', now)

    return os.time({ year = date.year, month = date.month, day = date.day + 1, hour = 0 })
end

local function timeLeft(seconds)
    local minutes = math.ceil(seconds / 60)

    return string.format('%d h %d min', math.floor(minutes / 60), minutes % 60)
end

local function draw(player, entry)
    local function say(message)
        player:printToPlayer(message, xi.msg.channel.NS_SAY, entry.name)
    end

    local now      = GetSystemTime()
    local nextDraw = player:getCharVar(timerVar)

    if now < nextDraw then
        say(string.format('You have had your draw today. Come back in %s.', timeLeft(nextDraw - now)))
        return
    end

    say(entry.text)

    -- Checked before the draw, so a full inventory never costs a turn.
    if player:getFreeSlotsCount() == 0 then
        say('Your bags are full. Make some room, then come back for your draw.')
        return
    end

    -- Set the timer before paying out, so one turn can never pay twice.
    player:setCharVar(timerVar, nextMidnight(now))

    if math.random(1, 100) <= itemChance then
        say('You have won a prize! Have fun with it!')
        npcUtil.giveItem(player, { pickPrize(player) })
    else
        say('You have won some gil!')
        npcUtil.giveCurrency(player, 'gil', math.random(minGil, maxGil))
    end
end

for _, entry in ipairs(lotteryNpcs) do
    local path = string.format('xi.zones.%s.npcs.%s', entry.zone, entry.npc)

    xi.module.ensureTable(path)

    m:addOverride(path .. '.onTrigger', function(player, npc)
        draw(player, entry)
    end)
end

-- These NPCs have one idle line each and no other use. The server alternates idle
-- lines with scripts, so drop them, or every other click would skip the lottery.
m:addOverride('InteractionGlobal.loadDefaultActionsForZone', function(zoneId, shouldReloadRequires)
    super(zoneId, shouldReloadRequires)

    local handlers = InteractionGlobal.lookup.data[zoneId]
    for _, entry in ipairs(lotteryNpcs) do
        if handlers and InteractionGlobal.zones[zoneId] == entry.zone then
            handlers[entry.npc] = nil
        end
    end
end)

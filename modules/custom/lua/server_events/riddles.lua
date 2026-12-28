-----------------------------------
-- Scavenger hunt: twenty riddles, one after another. Each one points to a monster to defeat.
-- Prizes are handed over by the Event Moogle, so a full bag never loses one.
-----------------------------------
require('modules/module_utils')
local common = require('modules/custom/lua/server_events/common')
-----------------------------------
local m = Module:new('riddles')

local startedVar = '[Riddle]Started'
local solvedVar  = '[Riddle]Solved'
local prizesVar  = '[Riddle]Prizes' -- How many of the prizes below have been handed over.

-- { riddle, monster }
local riddles =
{
    { 'I walk sideways on the bank, at home in all three nations. My armor is my house.',                 'River Crab'         },
    { 'A little tree that never took root, I wander the highland, the canyon and the plateau.',           'Strolling Sapling'  },
    { 'Count me to fall asleep, but beware: I am not in a good mood.',                                    'Mad Sheep'          },
    { 'My neck reaches the treetops of the canyon. I am wild, and I like my leaves high.',                'Wild Dhalmel'       },
    { 'I knock and nobody is there. I came with the night to the lands beyond the cities.',               'Poltergeist'        },
    { 'Clear wings over burning dunes. A knight might ask me for a dance, by my name.',                   'Damselfly'          },
    { 'Parents threaten bad children with me. I float after dark, robed and hungry for the wounded.',     'Bogy'               },
    { 'Follow my light and you will be lost. I burn at night by the coast, and in caves at any hour.',      'Will-o-the-Wisp'    },
    { 'No hand holds me, still I strike. Look for my waltz on a cold island, or among old Horutoto.',     'Dancing Weapon'     },
    { 'I stand in a tower the giants took. Break me and no soup will spill, only spells.',                'Magic Pot'          },
    { 'Stripes on snow. I have the warmest coat on the glacier, and I am not giving it away.',            'Tundra Tiger'       },
    { 'The desert in the east is my garden. I wear my shell and dig where nothing grows.',                'Sand Beetle'        },
    { 'I tend a holy forest with very large hands. The flowers grow on me.',                              'Goobbue Gardener'   },
    { 'I drink once a year and carry a thousand needles. My name is Spanish, my home is sand.',           'Sabotender'         },
    { 'A lantern, a knife, a grudge. In the deep jungle I bother those who bothered us.',                 'Tonberry Harasser'  },
    { 'I run on one leg where the western sand is hottest. Everyone counts my needles.',                  'Cactuar'            },
    { 'Half rooster, half snake. Do not look into my eyes in Onzozo.',                                    'Cockatrice'         },
    { 'I left the sea and fly through the labyrinth. My shadow is wider than your party.',                'Flying Manta'       },
    { 'Pull me up from under the great tree and cover your ears. I am a root with a voice.',              'Mourioche'          },
    { 'The mountain of fire made me round and angry. Do not let me finish counting down.',                'Volcanic Bomb'      },
}

local prizes =
{
    { solved =  1, text = '1,000 gil',               gil = 1000,   items = {}                                             },
    { solved =  5, text = 'a Chocobo Beret',         gil = 5000,   items = { xi.item.CHOCOBO_BERET }                      },
    { solved = 10, text = 'a Moogle Cap',            gil = 10000,  items = { xi.item.MOOGLE_CAP }                         },
    { solved = 15, text = 'an Eerie Cloak',          gil = 25000,  items = { xi.item.EERIE_CLOAK }                        },
    { solved = 20, text = 'a Moogle Masque and Suit', gil = 100000, items = { xi.item.MOOGLE_MASQUE, xi.item.MOOGLE_SUIT } },
}

local pointsPerRiddle = 5

xi = xi or {}
xi.riddles = xi.riddles or {}
xi.riddles.list = riddles

local function currentRiddle(player)
    local number = player:getCharVar(solvedVar) + 1
    return riddles[number] and string.format('Riddle %d of %d: %s', number, #riddles, riddles[number][1]) or nil
end

-- Hands over every prize that is due. Returns what the moogle should say, as a list.
xi.riddles.talk = function(player)
    local lines  = {}
    local solved = player:getCharVar(solvedVar)

    player:setCharVar(startedVar, 1)

    for index = player:getCharVar(prizesVar) + 1, #prizes do
        local prize = prizes[index]

        if solved < prize.solved then
            table.insert(lines, string.format('Your next prize is %s, at %d solved.', prize.text, prize.solved))
            break
        end

        if not common.giveItems(player, prize.items) then
            break
        end

        player:setCharVar(prizesVar, index)
        common.giveGil(player, prize.gil)
        table.insert(lines, string.format('For %d solved you win %s, kupo!', prize.solved, prize.text))
    end

    table.insert(lines, currentRiddle(player) or 'You have solved every riddle I know, kupo!')

    return lines
end

m:addOverride('xi.mob.onMobDeathEx', function(mob, player, isKiller, isWeaponSkillKill)
    super(mob, player, isKiller, isWeaponSkillKill)

    if not player or player:getCharVar(startedVar) == 0 then
        return
    end

    local riddle = riddles[player:getCharVar(solvedVar) + 1]

    if not riddle or common.plainName(mob:getPacketName()) ~= common.plainName(riddle[2]) then
        return
    end

    player:incrementCharVar(solvedVar, 1)

    local solved = player:getCharVar(solvedVar)

    common.tell(player, string.format('You solved the riddle! The answer was: %s.', riddle[2]))
    common.givePoints(player, pointsPerRiddle)

    for _, prize in ipairs(prizes) do
        if prize.solved == solved then
            common.tell(player, 'A prize is waiting for you at the Event Moogle.')
        end
    end

    if solved == #riddles then
        common.announce(player, string.format('%s has solved all %d riddles of the scavenger hunt!', player:getName(), #riddles))
    else
        common.tell(player, currentRiddle(player))
    end
end)

return m

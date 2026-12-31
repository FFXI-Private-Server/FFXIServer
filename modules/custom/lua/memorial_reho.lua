-----------------------------------
-- A memorial by the fountain in Windurst Woods (G-11): Reho and Tootsie Roll, two red mages,
-- with flowers on the ground all around them.
-- They argue whether Silent Hill or Resident Evil is the better game, and the player decides.
-- The answer stays with the character, for a count later:
--   SELECT value, COUNT(*) FROM char_vars WHERE varname = '[Memorial]Better' GROUP BY value;
--   1 = Silent Hill, 2 = Resident Evil
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('memorial_reho')

xi = xi or {}
xi.memorial = xi.memorial or {}

local answerVar = '[Memorial]Better'
local busyVar   = '[Memorial]Talking'
local pause     = 2500 -- Milliseconds between two lines

local reho    = 'Reho'
local tootsie = 'Tootsie Roll'

local games =
{
    [1] =
    {
        name  = 'Silent Hill',
        lines =
        {
            { reho,    'Ha! You heard it, Tootsie. Silent Hill!' },
            { tootsie, 'Fine, fine. But I am still keeping my herbs.' },
        },
    },
    [2] =
    {
        name  = 'Resident Evil',
        lines =
        {
            { tootsie, 'Yes! Resident Evil! I knew I liked you!' },
            { reho,    'You will come around. The fog always gets you in the end.' },
        },
    },
}

local friends =
{
    {
        name     = reho,
        look     = '0x0100030148104820483048404850006000700000', -- Hume, warlock's attire
        x        = -24.3,
        z        = -69.6,
        rotation = 104,
        lines    =
        {
            { reho,    'I\'d say Silent Hill and Resident Evil was where our gaming interests really started peaking, and it just kept going from there.' },
            { reho,    'But Silent Hill is the better game. The fog, the radio static, that town!' },
            { tootsie, 'No way! Resident Evil! The mansion, the zombies, the dogs through the window!' },
            { reho,    'Zombies? Silent Hill gets in your head and stays there.' },
        },
    },
    {
        name     = tootsie,
        look     = '0x0100020548104820483048404850006000700000', -- Tarutaru, warlock's attire
        x        = -22.6,
        z        = -71.6,
        rotation = 93,
        lines    =
        {
            { tootsie, 'Tell Reho that Resident Evil is the better game!' },
            { reho,    'It is Silent Hill, and you know it. You played it with the lights on.' },
            { tootsie, 'And you jumped when the dogs came through the window!' },
            { reho,    'Everybody jumped at the dogs.' },
        },
    },
}

local stepHeight = 2.75
local bouquet    = 2409
local sunk       = 0.97 -- The bouquet is made to be held: this deep only the blossoms show, on the stone

local flowers =
{
    { x = -22.02, z = -72.28, rotation = 0 },
    { x = -21.55, z = -72.27, rotation = 77 },
    { x = -21.85, z = -71.59, rotation = 154 },
    { x = -21.72, z = -71.16, rotation = 231 },
    { x = -22.29, z = -70.51, rotation = 52 },
    { x = -22.55, z = -69.84, rotation = 129 },
    { x = -23.18, z = -69.47, rotation = 206 },
    { x = -23.73, z = -68.80, rotation = 27 },
    { x = -24.17, z = -68.86, rotation = 104 },
    { x = -24.80, z = -68.46, rotation = 181 },
    { x = -24.88, z = -68.92, rotation = 2 },
    { x = -25.35, z = -68.93, rotation = 79 },
    { x = -25.05, z = -69.61, rotation = 156 },
    { x = -25.18, z = -70.04, rotation = 233 },
    { x = -24.61, z = -70.69, rotation = 54 },
    { x = -24.35, z = -71.36, rotation = 131 },
    { x = -23.72, z = -71.73, rotation = 208 },
    { x = -23.17, z = -72.40, rotation = 29 },
    { x = -22.73, z = -72.34, rotation = 106 },
    { x = -22.10, z = -72.74, rotation = 183 },
}

-- Says the lines one after the other, then goes on with what comes next.
local function converse(player, lines, index, after)
    local line = lines[index]
    if not line then
        after(player)
        return
    end

    player:printToPlayer(line[2], xi.msg.channel.SAY, line[1])
    player:timer(pause, function(playerArg)
        converse(playerArg, lines, index + 1, after)
    end)
end

local function finish(player)
    player:setLocalVar(busyVar, 0)
end

local function choose(player, answer)
    player:setCharVar(answerVar, answer)
    converse(player, games[answer].lines, 1, finish)
end

local function ask(player)
    player:printToPlayer(string.format('You decide, %s!', player:getName()), xi.msg.channel.SAY, reho)
    player:printToPlayer('Yes, you decide! Which one is better?', xi.msg.channel.SAY, tootsie)
    player:customMenu({
        title   = 'Which is the better game?',
        options =
        {
            { games[1].name, function(playerArg)
                choose(playerArg, 1)
            end },
            { games[2].name, function(playerArg)
                choose(playerArg, 2)
            end },
            { 'I can\'t choose.', finish },
        },
        onCancelled = finish,
    })
end

local function talk(player, friend)
    -- A minute at most, so a menu that got lost never keeps them silent.
    local now = GetSystemTime()
    if player:getLocalVar(busyVar) > now then
        return
    end

    player:setLocalVar(busyVar, now + 60)

    local answer = player:getCharVar(answerVar)
    if answer == 0 then
        converse(player, friend.lines, 1, ask)
        return
    end

    converse(player,
        {
            { friend.name, string.format('You said %s is the better game. Still sure?', games[answer].name) },
        }, 1, ask)
end

xi.memorial.add = function(zone)
    for index, flower in ipairs(flowers) do
        local npc = zone:insertDynamicEntity({
            objtype      = xi.objType.NPC,
            name         = 'Memorial',
            packetName   = 'Memorial',
            look         = bouquet,
            x            = flower.x,
            y            = stepHeight + sunk,
            z            = flower.z,
            rotation     = flower.rotation,
            ignoreGround = true,
            onTrigger    = function(player)
                player:printToPlayer('In loving memory of Reho.', xi.msg.channel.NS_SAY, 'Memorial')
            end,
        })

        -- One name for them all, on a flower behind the two, and only that one can be clicked
        if index ~= 6 then
            npc:hideName(true)
            npc:setUntargetable(true)
        end
    end

    for _, friend in ipairs(friends) do
        zone:insertDynamicEntity({
            objtype    = xi.objType.NPC,
            name       = friend.name,
            packetName = friend.name,
            look       = friend.look,
            x          = friend.x,
            y          = stepHeight,
            z          = friend.z,
            rotation   = friend.rotation,
            onTrigger  = function(player)
                talk(player, friend)
            end,
        })
    end
end

m:addOverride('xi.zones.Windurst_Woods.Zone.onInitialize', function(zone)
    super(zone)
    xi.memorial.add(zone)
end)

return m

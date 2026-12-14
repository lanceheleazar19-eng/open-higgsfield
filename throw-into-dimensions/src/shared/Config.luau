-- Game data (GDD v1.3). Pure data: no Roblox types, so Lune tests can load it.
-- Values marked "tune" are estimates to validate with real players.

local Config = {}

Config.Version = "0.1.0-prototype"

-- ---------------------------------------------------------------- Rarities (GDD 6.2)
-- oneIn = base "1 in N" (luck divides N). Common/Uncommon split the remainder 2:1.
Config.Rarities = {
	{ id = "Common", oneIn = nil, income = 1, color = { 200, 205, 214 }, shape = "●" },
	{ id = "Uncommon", oneIn = nil, income = 3, color = { 98, 214, 92 }, shape = "▲" },
	{ id = "Rare", oneIn = 25, income = 10, color = { 64, 156, 255 }, shape = "◆" },
	{ id = "Epic", oneIn = 150, income = 40, color = { 178, 92, 255 }, shape = "⬟" },
	{ id = "Legendary", oneIn = 1500, income = 200, color = { 255, 196, 40 }, shape = "★" },
	{ id = "Mythic", oneIn = 25000, income = 1500, color = { 255, 70, 140 }, shape = "✦" },
}
Config.RarityIndex = {} :: { [string]: number }
for i, r in Config.Rarities do
	Config.RarityIndex[r.id] = i
end

-- ---------------------------------------------------------------- Sizes (GDD 6.3), rarest first
Config.Sizes = {
	{ id = "Titanic", oneIn = 50000, mult = 40, scale = { 8, 12 } },
	{ id = "Colossal", oneIn = 2500, mult = 12, scale = { 5, 7 } },
	{ id = "Giant", oneIn = 250, mult = 5, scale = { 3.2, 4.5 } },
	{ id = "Huge", oneIn = 30, mult = 2.5, scale = { 2.0, 2.8 } },
	{ id = "Big", oneIn = 6, mult = 1.5, scale = { 1.3, 1.7 } },
}
Config.NormalSize = { id = "Normal", mult = 1, scale = { 0.9, 1.1 } }
Config.PerfectSizeBonus = 1.5

-- ---------------------------------------------------------------- Mutations (GDD 6.4), rarest first
Config.Mutations = {
	{ id = "Rift", oneIn = 20000, mult = 25 },
	{ id = "Prism", oneIn = 2000, mult = 10 },
	{ id = "Inverted", oneIn = 400, mult = 5 },
	{ id = "Echo", oneIn = 120, mult = 3 },
	{ id = "Aureate", oneIn = 40, mult = 2 },
}

-- ---------------------------------------------------------------- Primordial Isle (D1)
Config.Dimension = {
	id = "PrimordialIsle",
	length = 1000, -- metres (1 metre = 1 stud along the track)
	incomeMult = 1,
	zones = {
		{ id = "AmberBeach", from = 0, to = 200, luck = 1, color = { 255, 176, 46 } },
		{ id = "FernJungle", from = 200, to = 400, luck = 1.5, color = { 107, 255, 122 } },
		{ id = "SteamRiver", from = 400, to = 600, luck = 2.5, color = { 95, 230, 255 } },
		{ id = "VolcanoSlopes", from = 600, to = 800, luck = 4, color = { 255, 90, 31 } },
		{ id = "OriginCrater", from = 800, to = 1000, luck = 6, color = { 199, 125, 255 } },
	},
	nextDimension = "BuccaneerSeas",
	nextKeyCost = 100000,
}

-- ---------------------------------------------------------------- Creatures C01-C10 (GDD 6.7)
-- height = metres at scale 1 (shown on the card and used for records); model = key in Generated/CreatureModels
Config.Creatures = {
	{ id = "Chomplet", rarity = "Common", height = 1.2, archetype = "Biped" },
	{ id = "Mossback", rarity = "Common", height = 0.9, archetype = "Quadruped" },
	{ id = "Pebblebeak", rarity = "Uncommon", height = 1.4, archetype = "Biped" },
	{ id = "Trikoko", rarity = "Uncommon", height = 1.6, archetype = "Quadruped" },
	{ id = "Ptero-Pip", rarity = "Rare", height = 1.1, archetype = "Flyer" },
	{ id = "Spinosnap", rarity = "Rare", height = 2.0, archetype = "Quadruped" },
	{ id = "Thunderhorn", rarity = "Epic", height = 2.4, archetype = "Quadruped" },
	{ id = "Prismaback", rarity = "Epic", height = 2.6, archetype = "Quadruped" },
	{ id = "Volcanorex", rarity = "Legendary", height = 6.5, archetype = "BigBiped" },
	{ id = "Brontowhisper", rarity = "Mythic", height = 12, archetype = "BigQuadruped" },
}
Config.CreatureById = {} :: { [string]: any }
Config.CreaturesByRarity = {} :: { [string]: { any } }
for i, c in Config.Creatures do
	c.index = i
	Config.CreatureById[c.id] = c
	Config.CreaturesByRarity[c.rarity] = Config.CreaturesByRarity[c.rarity] or {}
	table.insert(Config.CreaturesByRarity[c.rarity], c)
end

-- ---------------------------------------------------------------- Launch bar (GDD 3.2)
Config.Launch = {
	cyclesPerSecond = 1.0, -- needle 0 -> 100 % -> 0 (tune; GDD estimate 1.1)
	sweetMin = 0.70,
	sweetMax = 0.95,
	sweetWidthBase = 0.06,
	sweetWidthMax = 0.14,
	perfectDistanceBonus = 1.08,
	streakStep = 0.05, -- luck x(1 + 0.05 per perfect in a row)
	streakMax = 5,
	luckCap = 50,
	latencyTolerance = 0.5, -- seconds of release time we accept from the client
	minSecondsBetweenLaunches = 1.5,
	tutorialSweetWidth = 0.30,
	tutorialCreature = "Ptero-Pip",
}

-- ---------------------------------------------------------------- Upgrades (GDD 10.2)
Config.Upgrades = {
	{ id = "Motor", baseCost = 300, growth = 1.55, maxLevel = 70 },
	{ id = "Tuner", baseCost = 300, growth = 1.7, maxLevel = 50 },
	{ id = "Stabilizer", baseCost = 100, growth = 1.7, maxLevel = 20 },
}

Config.DisplaySlots = 6
Config.SaveIntervalSeconds = 60

return Config

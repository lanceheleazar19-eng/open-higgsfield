-- Game data (GDD v1.4). Pure data: no Roblox types, so Lune tests can load it.
-- Values marked "tune" are estimates to validate with real players.

local Config = {}

Config.Version = "0.4.1-prototype"

-- ---------------------------------------------------------------- Rarities (GDD 6.2)
-- oneIn = base "1 in N" (luck divides N). Common/Uncommon split the remainder 2:1.
Config.Rarities = {
	{ id = "Common", oneIn = nil, income = 1, color = { 200, 205, 214 }, shape = "●" },
	{ id = "Uncommon", oneIn = nil, income = 3, color = { 98, 214, 92 }, shape = "▲" },
	{ id = "Rare", oneIn = 25, income = 10, color = { 64, 156, 255 }, shape = "◆" },
	{ id = "Epic", oneIn = 150, income = 40, color = { 178, 92, 255 }, shape = "⬟" },
	{ id = "Legendary", oneIn = 1500, income = 200, color = { 255, 196, 40 }, shape = "★" },
	{ id = "Mythic", oneIn = 25000, income = 1500, color = { 255, 70, 140 }, shape = "✦" },
	-- Anomalies (GDD 6.6): fixed 1 in 1 000 000, checked first, luck does NOT affect it.
	{ id = "Anomaly", oneIn = 1000000, fixed = true, income = 50000, color = { 60, 255, 220 }, shape = "⌀" },
}

-- Pity (v0.3, transparent and shown in the Odds window): after this many launches in a row without
-- that rarity or better, the next roll is upgraded to it. Mythic and Anomaly have no pity.
Config.Pity = { Epic = 60, Legendary = 400 }

-- Precision target (skill challenge): a distance marked on the course. Land within the tolerance for
-- a BULLSEYE (Ether + bullseye streak). It asks for a controlled release instead of full power, so
-- it competes with PERFECT launches and makes the player choose. The target stays until it is hit
-- (or after `missesBeforeNew` misses), so the player can learn the timing.
Config.Target = {
	unlockLaunches = 5, -- after the first launches of the tutorial
	minFrac = 0.62, -- of the player's reach (full power without PERFECT = 1.0)
	maxFrac = 0.93,
	tolFrac = 0.035, -- tolerance = 3.5 % of the reach, at least `tolMin` metres
	tolMin = 8,
	missesBeforeNew = 8,
	-- reward = seconds of Sanctuary income (at least rewardMin) x the bullseye streak (capped).
	-- Balanced with a streak model: one launch cycle is ~13 s, so a player hitting 30 % of targets
	-- earns ~+35 % income and a 50 % hitter ~+80 % (it was +100 % / +220 % at 30 s and x5).
	rewardSeconds = 12,
	rewardMin = 80,
	streakCap = 3,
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
	index = 1,
	start = 0, -- metres where the course begins
	scale = 1, -- metres of throw per stud of course
	courseX = 0, -- where the course is built in the place (studs)
}

-- ---------------------------------------------------------------- Buccaneer Seas (D2, GDD 5.2-5.4)
-- Throws here run from 1,000 to 6,000 m (GDD 3.5), drawn on a 1,000-stud ocean course 5 m per stud.
Config.Seas = {
	id = "BuccaneerSeas",
	index = 2,
	length = 6000,
	start = 1000,
	scale = 5,
	courseX = 1400,
	incomeMult = 15,
	water = true, -- the landing is under the sea
	zones = {
		{ id = "CoralReef", from = 0, to = 2000, luck = 1, color = { 64, 224, 208 } },
		{ id = "TreasureCove", from = 2000, to = 3000, luck = 1.5, color = { 255, 201, 60 } },
		{ id = "ShipwreckGraveyard", from = 3000, to = 4000, luck = 2.5, color = { 160, 120, 80 } },
		{ id = "FogSea", from = 4000, to = 5000, luck = 4, color = { 150, 170, 200 } },
		{ id = "EyeOfTheMaelstrom", from = 5000, to = 6000, luck = 6, color = { 80, 140, 255 } },
	},
}
-- playable dimensions by index; Config.Dimension stays Primordial Isle for code that has no player
Config.DimDefs = { Config.Dimension, Config.Seas }
Config.DimDefById = { PrimordialIsle = Config.Dimension, BuccaneerSeas = Config.Seas }
function Config.dimDef(i: number?): any
	return Config.DimDefs[i or 1] or Config.Dimension
end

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
	-- A1 (GDD 6.6): Anomalies appear in every dimension
	{ id = "The Watcher", rarity = "Anomaly", height = 3.2, archetype = "Floater", dim = 0 },
	-- Buccaneer Seas C11-C20 (GDD 6.7)
	{ id = "Barnacrab", rarity = "Common", height = 0.7, archetype = "Crab", dim = 2 },
	{ id = "Puffcannon", rarity = "Common", height = 0.8, archetype = "Puffer", dim = 2 },
	{ id = "Gullbeard", rarity = "Uncommon", height = 1.1, archetype = "Flyer", dim = 2 },
	{ id = "Sharkhook", rarity = "Uncommon", height = 1.9, archetype = "Swimmer", dim = 2 },
	{ id = "Lanternjelly", rarity = "Rare", height = 1.4, archetype = "Jelly", dim = 2 },
	{ id = "Anchor Turtle", rarity = "Rare", height = 1.7, archetype = "Quadruped", dim = 2 },
	{ id = "Sirenfish", rarity = "Epic", height = 3.2, archetype = "Serpent", dim = 2 },
	{ id = "Bonewhale", rarity = "Epic", height = 14, archetype = "Whale", dim = 2 },
	{ id = "Inkmaw", rarity = "Legendary", height = 9, archetype = "Tentacles", dim = 2 },
	{ id = "Maelstrom Serpent", rarity = "Mythic", height = 24, archetype = "BigSerpent", dim = 2 },
}
Config.CreatureById = {} :: { [string]: any }
Config.CreaturesByRarity = {} :: { [string]: { any } }
-- per dimension (Anomalies, dim 0, belong to every dimension)
Config.CreaturesByDim = {} :: { [number]: { [string]: { any } } }
for i, c in Config.Creatures do
	c.index = i
	c.dim = c.dim or 1
	Config.CreatureById[c.id] = c
	Config.CreaturesByRarity[c.rarity] = Config.CreaturesByRarity[c.rarity] or {}
	table.insert(Config.CreaturesByRarity[c.rarity], c)
end
for d = 1, 2 do
	local by = {}
	for _, c in Config.Creatures do
		if c.dim == d or c.dim == 0 then
			by[c.rarity] = by[c.rarity] or {}
			table.insert(by[c.rarity], c)
		end
	end
	Config.CreaturesByDim[d] = by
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
	fallGuardY = 10, -- below this height in the lobby you are sent back to your pad
	minSecondsBetweenLaunches = 1.5,
	tutorialSweetWidth = 0.30,
	tutorialCreature = "Ptero-Pip",
}

-- ---------------------------------------------------------------- Strength and the Training Zone (GDD 8.1)
-- Distance comes only from Strength: max reach (m) = reachK * sqrt(Strength). 10 000 -> 250 m.
Config.Strength = {
	start = 10000,
	reachK = 2.5,
	launchReps = 5, -- passive training: every launch counts as 5 reps of your best equipment (x1)
}

Config.Training = {
	pumpMax = 20,
	pumpRegenSeconds = 30, -- +1 Pump every 30 s, and +1 per launch
	pumpedMult = 2,
	tiredMult = 0.25,
	period = 1.0, -- the rhythm ring closes once per second
	perfectWindow = 0.10, -- |phase - 1| <= 0.10 s -> Perfect
	goodWindow = 0.24,
	quality = { miss = 0.5, good = 1, perfect = 1.5 },
	maxRepsPerSecond = 1.5, -- server rate limit (GDD 17.3)
	latencyTolerance = 0.35,
	platesMax = 10,
	plateMult = 1.2,
	plateFirstMin = 100, -- first plate = max(100, 1.25 % of the equipment), then x1.6
	plateFirstFrac = 0.0125,
	plateGrowth = 1.6,
	flexEvery = 10, -- strength pose and confetti every 10 Perfects in a row
	-- v0.3: combo tiers multiply every rep (Perfects in a row), auto-train and the power challenge
	comboTiers = { { at = 0, mult = 1 }, { at = 5, mult = 1.5 }, { at = 15, mult = 2 }, { at = 30, mult = 3 } }, -- 30 = FRENZY
	frenzyAt = 30,
	autoMult = 0.4, -- auto reps (no input) count as Good x0.4
	autoPeriod = 1.4, -- seconds between auto reps
	challengeEvery = 25, -- every 25 reps: 3 s of fast taps
	challengeSeconds = 3,
	challengeMaxTaps = 30,
	challengeTapValue = 0.6, -- each tap = 0.6 Good reps
}

-- dim = dimension that must be unlocked (1 = Primordial Isle, always). str = Strength per rep.
Config.Equipment = {
	{ id = "PullupBar", dim = 1, cost = 0, str = 8, pose = "pullup" },
	{ id = "BoneKettlebell", dim = 1, cost = 1500, str = 25, pose = "kettlebell" },
	{ id = "AnchorHoist", dim = 2, cost = 60000, str = 180, pose = "pullup" },
	{ id = "DragonEggSquat", dim = 3, cost = 25e6, str = 3000, pose = "squat" },
	{ id = "ObeliskPull", dim = 4, cost = 2.5e9, str = 80000, pose = "pullup" },
	{ id = "TitanColumnPress", dim = 5, cost = 60e9, str = 850000, pose = "press" },
	{ id = "MeteorGravityRing", dim = 6, cost = 3e12, str = 10e6, pose = "press" },
}
Config.EquipmentById = {} :: { [string]: any }
for i, e in Config.Equipment do
	e.index = i
	Config.EquipmentById[e.id] = e
end

-- ---------------------------------------------------------------- Capsule Lab (GDD 8.3)
Config.Capsules = {
	{ id = "AmberPod", mk = "Mk I", dim = 1, cost = 0, caps = { Power = 12, Range = 4, Stability = 5 }, color = { 255, 159, 28 } },
	{ id = "TideRunner", mk = "Mk II", dim = 2, cost = 30000, caps = { Power = 22, Range = 8, Stability = 8 }, color = { 57, 200, 255 } },
	{ id = "DrakeShell", mk = "Mk III", dim = 3, cost = 18e6, caps = { Power = 30, Range = 12, Stability = 11 }, color = { 255, 80, 60 } },
	{ id = "ScarabVessel", mk = "Mk IV", dim = 4, cost = 1.5e9, caps = { Power = 38, Range = 15, Stability = 14 }, color = { 255, 201, 60 } },
	{ id = "AetherChariot", mk = "Mk V", dim = 5, cost = 30e9, caps = { Power = 45, Range = 18, Stability = 17 }, color = { 240, 240, 255 } },
	{ id = "NovaSeed", mk = "Mk VI", dim = 6, cost = 1.8e12, caps = { Power = 50, Range = 21, Stability = 20 }, color = { 199, 125, 255 } },
}
Config.CapsuleById = {} :: { [string]: any }
for i, c in Config.Capsules do
	c.index = i
	Config.CapsuleById[c.id] = c
end

-- The three capsule tracks. Levels are kept when you change capsule; the tier only raises the caps.
Config.Tracks = {
	{ id = "Power", baseCost = 300, growth = 1.7, maxLevel = 50 }, -- luck 1 + 0.12 (n - 1)
	{ id = "Range", baseCost = 1000, growth = 1.75, maxLevel = 21 }, -- overcharge cap 1.5 + 0.175 (n - 1)
	{ id = "Stability", baseCost = 100, growth = 1.7, maxLevel = 20 }, -- Perfect band 6 % -> 14 %
}

-- ---------------------------------------------------------------- Creature Sanctuary (GDD 8.2)
Config.Sanctuary = {
	slotsStart = 6,
	slotsMax = 30,
	slotBaseCost = 400,
	slotGrowth = 2.4,
	storage = 100,
	offlineRate = 0.25,
	offlineCapSeconds = 2 * 3600,
	offlineMinSeconds = 5 * 60,
	plots = 8,
}

-- ---------------------------------------------------------------- Dimensions and keys (GDD 4, 10)
-- Primordial Isle and Buccaneer Seas are playable; the portal sends you to any dimension you unlocked.
Config.Dimensions = {
	{ id = "PrimordialIsle", keyCost = 0, incomeMult = 1 },
	{ id = "BuccaneerSeas", keyCost = 100000, incomeMult = 15 },
	{ id = "Dragonhold", keyCost = 60e6, incomeMult = 200 },
	{ id = "PharaohsCurse", keyCost = 5e9, incomeMult = 3000 },
	{ id = "OlympusHeights", keyCost = 100e9, incomeMult = 50000 },
	{ id = "StarfallVoid", keyCost = 6e12, incomeMult = 800000 },
}
Config.PlayableDimensions = 2

Config.SaveIntervalSeconds = 60

return Config

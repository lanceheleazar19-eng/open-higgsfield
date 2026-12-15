-- Progression data (v0.3): tutorial quest chain, daily quests, achievements and cosmetics.
-- Pure data + pure functions (no Roblox types) so Lune tests can check them.
-- Every reward is guaranteed: nothing here depends on luck.

local Config = require(script.Parent.Config)

local Progress = {}

-- ---------------------------------------------------------------- metrics read from a profile
-- `d` is the saved profile (DataService.default shape). All metrics are numbers.
local function placedCount(d): number
	local n = 0
	for _, c in d.creatures or {} do
		if c.placed then
			n += 1
		end
	end
	return n
end

local function perSec(d): number
	local n = 0
	for _, c in d.creatures or {} do
		if c.placed then
			n += c.income or 0
		end
	end
	return n
end

local function platesTotal(d): number
	local n = 0
	for _, p in d.equipment or {} do
		n += p
	end
	return n
end

local function foundAtLeast(d, rarity: string): number
	local ri = Config.RarityIndex[rarity]
	local n = 0
	for id, count in (d.stats and d.stats.found) or {} do
		local i = Config.RarityIndex[id]
		if i and i >= ri then
			n += count
		end
	end
	return n
end

local function discovered(d): number
	local n = 0
	for species in d.bestiary or {} do
		local c = Config.CreatureById[species]
		if c and c.rarity ~= "Anomaly" then
			n += 1
		end
	end
	return n
end

-- species of one dimension found (Buccaneer Seas bestiary goals)
local function discoveredIn(d, dim: number): number
	local n = 0
	for species in d.bestiary or {} do
		local c = Config.CreatureById[species]
		if c and c.dim == dim then
			n += 1
		end
	end
	return n
end

-- bestiary entries: each species found + each size and mutation recorded for it (11 per species)
local function entries(d): number
	local n = 0
	for species, b in d.bestiary or {} do
		if Config.CreatureById[species] then
			n += 1
			for size in b.sizes or {} do
				if size ~= Config.NormalSize.id then -- LaunchService also records "Normal"
					n += 1
				end
			end
			for _ in b.mutations or {} do
				n += 1
			end
		end
	end
	return n
end
Progress.entriesMax = #Config.Creatures * (1 + #Config.Sizes + #Config.Mutations)

local function anySize(d, size: string): number
	for _, b in d.bestiary or {} do
		if b.sizes and b.sizes[size] then
			return 1
		end
	end
	return 0
end

local function anyMutation(d, mut: string): number
	for _, b in d.bestiary or {} do
		if b.mutations and b.mutations[mut] then
			return 1
		end
	end
	return 0
end

Progress.metrics = {
	launches = function(d)
		return d.launches or 0
	end,
	perfects = function(d)
		return d.perfects or 0
	end,
	reps = function(d)
		return d.reps or 0
	end,
	perfectReps = function(d)
		return (d.stats and d.stats.perfectReps) or 0
	end,
	bestCombo = function(d)
		return (d.stats and d.stats.bestCombo) or 0
	end,
	frenzies = function(d)
		return (d.stats and d.stats.frenzies) or 0
	end,
	bestDistance = function(d)
		return d.bestDistance or 0
	end,
	bestStreak = function(d)
		return d.bestStreak or 0
	end,
	placed = placedCount,
	perSec = perSec,
	power = function(d)
		return (d.tracks and d.tracks.Power) or 1
	end,
	plates = platesTotal,
	kettlebell = function(d)
		return if d.equipment and d.equipment.BoneKettlebell ~= nil then 1 else 0
	end,
	strength = function(d)
		return d.strength or 0
	end,
	discovered = discovered,
	seasDiscovered = function(d)
		return discoveredIn(d, 2)
	end,
	unlocked = function(d)
		return d.unlocked or 1
	end,
	anchorHoist = function(d)
		return if d.equipment and d.equipment.AnchorHoist ~= nil then 1 else 0
	end,
	entries = entries,
	bullseyes = function(d)
		return (d.stats and d.stats.bullseyes) or 0
	end,
	bullseyeStreak = function(d)
		return (d.stats and d.stats.bestBullseyeStreak) or 0
	end,
	etherEarned = function(d)
		return (d.stats and d.stats.etherEarned) or 0
	end,
	slots = function(d)
		return d.slots or Config.Sanctuary.slotsStart
	end,
} :: { [string]: (any) -> number }
for _, r in { "Rare", "Epic", "Legendary", "Mythic", "Anomaly" } do
	Progress.metrics["found" .. r] = function(d)
		return foundAtLeast(d, r)
	end
end
for _, s in Config.Sizes do
	Progress.metrics["size" .. s.id] = function(d)
		return anySize(d, s.id)
	end
end
for _, m in Config.Mutations do
	Progress.metrics["mut" .. m.id] = function(d)
		return anyMutation(d, m.id)
	end
end

function Progress.metric(d, name: string): number
	local f = Progress.metrics[name]
	return if f then f(d) else 0
end

-- an achievement is reached when its metric hits the target (Studio test panel: d.devAchReady)
function Progress.achieved(d, a): boolean
	return d.devAchReady == true or Progress.metric(d, a.metric) >= a.target
end

-- ---------------------------------------------------------------- tutorial chain (one at a time)
-- count = progress measured from when the quest started; otherwise the absolute value counts.
-- reward: ether, strength, luckBoost (launches with double luck)
Progress.Tutorial = {
	{ id = "t_launch", metric = "launches", target = 1, count = true, reward = { ether = 60 } },
	{ id = "t_perfect", metric = "perfects", target = 1, count = true, reward = { ether = 120 } },
	{ id = "t_reps", metric = "reps", target = 15, count = true, reward = { ether = 150, strength = 1500 } },
	{ id = "t_place", metric = "placed", target = 3, reward = { ether = 200 } },
	{ id = "t_power", metric = "power", target = 2, reward = { ether = 300 } },
	{ id = "t_dist300", metric = "bestDistance", target = 300, reward = { ether = 450 } },
	{ id = "t_kettlebell", metric = "kettlebell", target = 1, reward = { ether = 600, luckBoost = 5 } },
	{ id = "t_rare", metric = "foundRare", target = 2, count = true, reward = { ether = 800 } },
	{ id = "t_dist400", metric = "bestDistance", target = 400, reward = { ether = 1200 } },
	{ id = "t_plates", metric = "plates", target = 3, reward = { ether = 1600, strength = 6000 } },
	{ id = "t_combo", metric = "bestCombo", target = 15, reward = { ether = 2000 } },
	{ id = "t_epic", metric = "foundEpic", target = 1, count = true, reward = { ether = 2500, luckBoost = 5 } },
	{ id = "t_dist600", metric = "bestDistance", target = 600, reward = { ether = 5000 } },
	{ id = "t_slots", metric = "slots", target = 8, reward = { ether = 6000 } },
	{ id = "t_dist800", metric = "bestDistance", target = 800, reward = { ether = 12000, luckBoost = 10 } },
	{ id = "t_barrier", metric = "bestDistance", target = 1000, reward = { ether = 25000 } },
}
Progress.TutorialById = {}
for i, q in Progress.Tutorial do
	q.index = i
	Progress.TutorialById[q.id] = q
end

-- ---------------------------------------------------------------- challenges
-- 3 open challenges at a time, with NO time limit: progress is never lost, and a claimed challenge
-- is replaced by a new one (no pressure to log in every day). Picked deterministically from a
-- counter and the player's id.
-- event = what moves them (see ProgressService.event); mode add = sum, max = best value.
-- target(level) scales with the player's level (1 = new player .. 5 = near the Barrier).
Progress.Daily = {
	{ id = "d_launches", event = "launch", mode = "add", target = { 10, 15, 20, 25, 30 } },
	{ id = "d_perfects", event = "perfect", mode = "add", target = { 4, 6, 8, 10, 12 } },
	{ id = "d_reps", event = "rep", mode = "add", target = { 40, 60, 80, 100, 120 } },
	{ id = "d_perfectReps", event = "perfectRep", mode = "add", target = { 20, 30, 40, 50, 60 } },
	{ id = "d_combo", event = "combo", mode = "max", target = { 10, 15, 20, 25, 30 } },
	{ id = "d_streak", event = "streak", mode = "max", target = { 3, 3, 4, 5, 5 } },
	{ id = "d_rare", event = "findRare", mode = "add", target = { 2, 3, 3, 4, 5 } },
	{ id = "d_epic", event = "findEpic", mode = "add", target = { 1, 1, 1, 2, 2 } },
	{ id = "d_place", event = "place", mode = "add", target = { 3, 4, 5, 6, 8 } },
	{ id = "d_distance", event = "distance", mode = "max", target = { 250, 400, 600, 800, 1000 } },
	{ id = "d_ether", event = "ether", mode = "add", target = { 1000, 4000, 15000, 50000, 150000 } },
	{ id = "d_frenzy", event = "frenzy", mode = "add", target = { 1, 1, 2, 2, 3 } },
	{ id = "d_bullseye", event = "bullseye", mode = "add", target = { 1, 2, 2, 3, 3 } },
}
Progress.DailyById = {}
for i, q in Progress.Daily do
	q.index = i
	Progress.DailyById[q.id] = q
end
Progress.DailyCount = 3
-- every 3 challenges finished give a bonus: double luck for this many launches
Progress.DailyBonusEvery = 3
Progress.DailyBonusLuckLaunches = 10

-- player level 1..5 from the best distance (used to scale targets and rewards)
function Progress.level(d): number
	local b = d.bestDistance or 0
	if b >= 900 then
		return 5
	elseif b >= 650 then
		return 4
	elseif b >= 420 then
		return 3
	elseif b >= 220 then
		return 2
	end
	return 1
end

function Progress.dailyReward(level: number): number
	return ({ 400, 1500, 6000, 20000, 60000 })[level] or 400
end

-- deterministic pick of 3 distinct dailies for (day, userId); the distance one is never picked
-- if the player cannot reach that target yet
function Progress.pickDaily(day: number, userId: number, level: number, reach: number): { string }
	local pool = {}
	for _, q in Progress.Daily do
		local targetOk = q.id ~= "d_bullseye" or reach * 0.6 <= Config.Dimension.length - 80 -- see Formulas.targetPick
		if (q.id ~= "d_distance" or reach >= q.target[level]) and targetOk then
			table.insert(pool, q.id)
		end
	end
	local seed = (day * 2654435761 + userId * 40503) % 2147483647
	local out = {}
	for _ = 1, Progress.DailyCount do
		seed = (seed * 16807) % 2147483647
		local i = (seed % #pool) + 1
		table.insert(out, table.remove(pool, i))
	end
	return out
end

-- one new challenge for slot `seq`, never one already open
function Progress.pickChallenge(seq: number, userId: number, level: number, reach: number, open: { string }): string
	local pool = {}
	for _, id in Progress.pickDaily(seq, userId, level, reach) do
		if not table.find(open, id) then
			table.insert(pool, id)
		end
	end
	if #pool > 0 then
		return pool[1]
	end
	for _, q in Progress.Daily do
		if not table.find(open, q.id) and q.id ~= "d_distance" then
			return q.id
		end
	end
	return "d_launches"
end

-- ---------------------------------------------------------------- achievements (48)
-- Collection (bestiary entries) and skill (PERFECT launches) give long-term goals that do not
-- depend on luck alone; targets checked with tools/economy/sim.py (collection report).
-- unlock = cosmetic { kind = "trail" | "color" | "title", id }
Progress.Achievements = {
	{ id = "a_dist250", metric = "bestDistance", target = 250, ether = 150 },
	{ id = "a_dist500", metric = "bestDistance", target = 500, ether = 1500, unlock = { kind = "trail", id = "Ember" } },
	{ id = "a_dist750", metric = "bestDistance", target = 750, ether = 8000 },
	{ id = "a_barrier", metric = "bestDistance", target = 1000, ether = 30000, unlock = { kind = "title", id = "BarrierBreaker" } },
	{ id = "a_launch50", metric = "launches", target = 50, ether = 800 },
	{ id = "a_launch250", metric = "launches", target = 250, ether = 6000, unlock = { kind = "trail", id = "Comet" } },
	{ id = "a_launch1000", metric = "launches", target = 1000, ether = 40000 },
	{ id = "a_streak5", metric = "bestStreak", target = 5, ether = 1000, unlock = { kind = "title", id = "Sharpshooter" } },
	{ id = "a_streak10", metric = "bestStreak", target = 10, ether = 5000, unlock = { kind = "color", id = "Lava" } },
	{ id = "a_perfect50", metric = "perfects", target = 50, ether = 1500 },
	{ id = "a_perfect250", metric = "perfects", target = 250, ether = 12000, unlock = { kind = "title", id = "Ace" } },
	{ id = "a_perfect1000", metric = "perfects", target = 1000, ether = 60000 },
	{ id = "a_bullseye1", metric = "bullseyes", target = 1, ether = 500 },
	{ id = "a_bullseye25", metric = "bullseyes", target = 25, ether = 8000 },
	{ id = "a_bullseye100", metric = "bullseyes", target = 100, ether = 40000 },
	{ id = "a_bullseyeStreak3", metric = "bullseyeStreak", target = 3, ether = 6000, unlock = { kind = "title", id = "Marksman" } },
	{ id = "a_disc5", metric = "discovered", target = 5, ether = 800, unlock = { kind = "plot", id = "Blossom" } },
	{ id = "a_disc10", metric = "discovered", target = 10, ether = 20000, unlock = { kind = "title", id = "Naturalist" } },
	{ id = "a_entries15", metric = "entries", target = 15, ether = 600, unlock = { kind = "plot", id = "Dunes" } },
	{ id = "a_entries25", metric = "entries", target = 25, ether = 2500, unlock = { kind = "plot", id = "Frost" } },
	{ id = "a_entries35", metric = "entries", target = 35, ether = 10000, unlock = { kind = "title", id = "Collector" } },
	{ id = "a_entries45", metric = "entries", target = 45, ether = 30000 },
	{ id = "a_entries55", metric = "entries", target = 55, ether = 100000, unlock = { kind = "title", id = "Archivist" } },
	{ id = "a_rare", metric = "foundRare", target = 1, ether = 100 },
	{ id = "a_epic", metric = "foundEpic", target = 1, ether = 1000, unlock = { kind = "color", id = "Jungle" } },
	{ id = "a_legendary", metric = "foundLegendary", target = 1, ether = 5000, unlock = { kind = "trail", id = "Golden" } },
	{ id = "a_mythic", metric = "foundMythic", target = 1, ether = 50000, unlock = { kind = "trail", id = "Aurora" } },
	{ id = "a_anomaly", metric = "foundAnomaly", target = 1, ether = 200000, unlock = { kind = "trail", id = "Glitch" } },
	{ id = "a_sizeHuge", metric = "sizeHuge", target = 1, ether = 1500, unlock = { kind = "plot", id = "Ember" } },
	{ id = "a_sizeColossal", metric = "sizeColossal", target = 1, ether = 15000, unlock = { kind = "title", id = "GiantTamer" } },
	{ id = "a_mutAureate", metric = "mutAureate", target = 1, ether = 1500, unlock = { kind = "color", id = "Gold" } },
	{ id = "a_mutEcho", metric = "mutEcho", target = 1, ether = 3000, unlock = { kind = "color", id = "Ghost" } },
	{ id = "a_mutInverted", metric = "mutInverted", target = 1, ether = 8000, unlock = { kind = "color", id = "Negative" } },
	{ id = "a_mutPrism", metric = "mutPrism", target = 1, ether = 25000, unlock = { kind = "color", id = "Rainbow" } },
	{ id = "a_str50k", metric = "strength", target = 50000, ether = 2000 },
	{ id = "a_str150k", metric = "strength", target = 150000, ether = 15000, unlock = { kind = "title", id = "Titan" } },
	{ id = "a_reps500", metric = "reps", target = 500, ether = 2500 },
	{ id = "a_combo30", metric = "bestCombo", target = 30, ether = 4000, unlock = { kind = "trail", id = "Spark" } },
	{ id = "a_frenzy10", metric = "frenzies", target = 10, ether = 8000, unlock = { kind = "title", id = "Frenzied" } },
	{ id = "a_income100", metric = "perSec", target = 100, ether = 3000, unlock = { kind = "plot", id = "Lagoon" } },
	{ id = "a_income1000", metric = "perSec", target = 1000, ether = 25000, unlock = { kind = "color", id = "Void" } },
	{ id = "a_slots12", metric = "slots", target = 12, ether = 10000, unlock = { kind = "title", id = "Keeper" } },
	-- Buccaneer Seas: sailing in, its training, its depths and its full bestiary (x15 economy)
	{ id = "a_seas_key", metric = "unlocked", target = 2, ether = 15000, unlock = { kind = "plot", id = "Reef" } },
	{ id = "a_seas_hoist", metric = "anchorHoist", target = 1, ether = 30000, unlock = { kind = "color", id = "Driftwood" } },
	{ id = "a_seas_disc5", metric = "seasDiscovered", target = 5, ether = 60000, unlock = { kind = "trail", id = "Tide" } },
	{ id = "a_seas_eye", metric = "bestDistance", target = 5000, ether = 120000, unlock = { kind = "color", id = "Abyss" } },
	{ id = "a_seas_storm", metric = "bestDistance", target = 6000, ether = 250000, unlock = { kind = "title", id = "StormBreaker" } },
	{ id = "a_seas_disc10", metric = "seasDiscovered", target = 10, ether = 600000, unlock = { kind = "title", id = "Buccaneer" } },
}
Progress.AchievementById = {}
for i, a in Progress.Achievements do
	a.index = i
	Progress.AchievementById[a.id] = a
end

-- ---------------------------------------------------------------- cosmetics (earned, never bought)
Progress.Trails = {
	Default = { colors = nil, width = 1 },
	Ember = { colors = { { 255, 220, 120 }, { 255, 80, 20 } }, width = 1.2, particles = "ember" },
	Comet = { colors = { { 200, 240, 255 }, { 60, 120, 255 } }, width = 1.4, particles = "star" },
	Golden = { colors = { { 255, 250, 200 }, { 255, 190, 40 } }, width = 1.3, particles = "sparkle" },
	Spark = { colors = { { 255, 255, 255 }, { 60, 255, 220 } }, width = 1.1, particles = "spark" },
	Aurora = { colors = { { 120, 255, 220 }, { 180, 100, 255 } }, width = 1.6, particles = "aurora" },
	Glitch = { colors = { { 60, 255, 220 }, { 255, 40, 200 } }, width = 1.5, particles = "glitch" },
	Tide = { colors = { { 235, 252, 255 }, { 30, 190, 220 } }, width = 1.5, particles = "foam" },
}
Progress.TrailOrder = { "Default", "Ember", "Comet", "Golden", "Spark", "Aurora", "Glitch", "Tide" }

-- capsule paint: nil colour = the capsule's own colour; Rainbow cycles hue
Progress.Colors = {
	Default = nil,
	Jungle = { 70, 190, 80 },
	Lava = { 255, 90, 30 },
	Gold = { 255, 200, 60 },
	Ghost = { 170, 220, 255 },
	Negative = { 30, 30, 40 },
	Rainbow = "rainbow",
	Void = { 90, 20, 130 },
	Driftwood = { 156, 107, 62 },
	Abyss = { 16, 60, 110 },
}
Progress.ColorOrder = { "Default", "Jungle", "Lava", "Gold", "Ghost", "Negative", "Rainbow", "Void", "Driftwood", "Abyss" }

Progress.Titles = { "Rookie", "Sharpshooter", "Ace", "Marksman", "Collector", "Naturalist", "GiantTamer", "Titan", "Frenzied", "Keeper", "Archivist", "BarrierBreaker", "StormBreaker", "Buccaneer" }

-- plot ground themes: two lawn stripes and the glowing rim
Progress.PlotThemes = {
	Meadow = { a = { 114, 226, 74 }, b = { 92, 214, 58 }, rim = { 57, 230, 255 } },
	Blossom = { a = { 255, 182, 208 }, b = { 246, 160, 192 }, rim = { 255, 90, 160 } },
	Dunes = { a = { 242, 214, 146 }, b = { 230, 198, 126 }, rim = { 255, 150, 50 } },
	Frost = { a = { 232, 246, 255 }, b = { 212, 234, 252 }, rim = { 120, 200, 255 } },
	Lagoon = { a = { 96, 216, 192 }, b = { 76, 200, 176 }, rim = { 40, 140, 255 } },
	Ember = { a = { 96, 76, 74 }, b = { 80, 62, 60 }, rim = { 255, 110, 30 } },
	-- sand and shallow-water stripes, a gold rim and pirate dressing (a chest of gold, a cannon, barrels)
	Reef = { a = { 238, 214, 150 }, b = { 80, 206, 200 }, rim = { 255, 201, 60 }, pirate = true },
}
Progress.PlotOrder = { "Meadow", "Blossom", "Dunes", "Frost", "Lagoon", "Ember", "Reef" }

function Progress.defaultCosmetics()
	return {
		owned = { trail = { Default = true }, color = { Default = true }, title = { Rookie = true }, plot = { Meadow = true } },
		equipped = { trail = "Default", color = "Default", title = "Rookie", plot = "Meadow" },
	}
end

return Progress

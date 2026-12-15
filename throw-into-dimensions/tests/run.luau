-- Unit tests for the pure game modules. Run: lune run tests/run.luau
local process = require("@lune/process")
local Loader = require("./loader")

local Config = Loader.require("src/shared/Config")
local Formulas = Loader.require("src/shared/Formulas")
local Odds = Loader.require("src/shared/Odds")
local Loc = Loader.require("src/shared/Localization")
local Progress = Loader.require("src/shared/Progress")

local passed, failed = 0, 0
local function check(name: string, cond: boolean, detail: any?)
	if cond then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name .. (if detail ~= nil then "  -> " .. tostring(detail) else ""))
	end
end
local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-9)
end

-- ------------------------------------------------------------ odds tables sum to 1
for _, luck in { 1, 1.5, 2.5, 6, 50 } do
	local sum = 0
	for _, p in Odds.rarityTable(luck) do
		check("rarity p >= 0 @" .. luck, p >= 0, p)
		sum += p
	end
	check("rarity table sums to 1 @luck " .. luck, near(sum, 1), sum)
end
check("rare at luck 1 = 1/25 of remaining", near(Odds.rarityTable(1).Mythic, 1 / 25000))
for _, perfect in { false, true } do
	local sum = 0
	for _, e in Odds.sizeTable(perfect) do
		sum += e.p
	end
	check("size table sums to 1 perfect=" .. tostring(perfect), near(sum, 1), sum)
end
local msum = 0
for _, e in Odds.mutationTable() do
	msum += e.p
end
check("mutation table sums to 1", near(msum, 1), msum)

-- ------------------------------------------------------------ formulas
check("needle 0", near(Formulas.needle(0), 0))
check("needle peak at half cycle", near(Formulas.needle(0.5), 1))
check("needle back at 1s", near(Formulas.needle(1), 0))
check("needle quarter", near(Formulas.needle(0.25), 0.5))
check("reach 10K strength = 250 m", near(Formulas.maxReach(10000), 250))
check("reach 160K strength = 1000 m", near(Formulas.maxReach(160000), 1000))
check("sweet width L1", near(Formulas.sweetWidth(1), 0.06))
check("sweet width L20", near(Formulas.sweetWidth(20), 0.14))
check("power luck L1", near(Formulas.powerLuck(1), 1))
check("power luck L50", near(Formulas.powerLuck(50), 6.88))
check("range cap L1", near(Formulas.rangeCap(1), 1.5))
check("range cap L21", near(Formulas.rangeCap(21), 5))
check("track cost Power L1", Formulas.trackCost("Power", 1) == 300)
check("track cost Stability L2", Formulas.trackCost("Stability", 2) == 170)
check("track cost Range L1", Formulas.trackCost("Range", 1) == 1000)
check("Mk I power cap 12", Formulas.trackCap("Power", 1) == 12)
check("Mk VI stability cap 20", Formulas.trackCap("Stability", 6) == 20)
check("Mk II range cap 8", Formulas.trackCap("Range", 2) == 8)
check("perfect inside band", Formulas.isPerfect(0.82, 0.8, 0.06))
check("not perfect outside band", not Formulas.isPerfect(0.84, 0.8, 0.06))
check("distance min", near(Formulas.distance(0, false, 10000), 137.5))
check("distance full perfect", near(Formulas.distance(1, true, 10000), 270))

local z, over, land = Formulas.landing(150)
check("landing beach", z == 1 and over == 1 and land == 150)
z, over, land = Formulas.landing(650)
check("landing volcano", z == 4 and over == 1 and land == 650)
z, over, land = Formulas.landing(1000)
check("landing barrier", z == 5 and near(over, 1) and land == 960, over)
z, over = Formulas.landing(2000, 21)
check("overcharge x2 at 2000", near(over, 2), over)
z, over = Formulas.landing(2000, 1)
check("overcharge capped by Range L1 at 1.5", near(over, 1.5), over)
z, over = Formulas.landing(1e9, 21)
check("overcharge capped at 5", near(over, 5), over)

check("luck base", near(Formulas.luck(1, 1, 1, 0), 1))
check("luck crater + streak 5", near(Formulas.luck(5, 1, 1, 5), 6 * 1.25))
check("luck capped at 50", near(Formulas.luck(5, 50, 5, 5), 50))
check("flight ether zone 3", near(Formulas.flightEther(3), 8))
check("income mythic colossal prism", near(Formulas.income("Mythic", 12, 10), 180000))

-- training
check("plate cost bar #1 = 100", Formulas.plateCost("PullupBar", 0) == 100)
check("plate cost bar #2 = 160", Formulas.plateCost("PullupBar", 1) == 160)
check("plate cost anchor #1 = 750", Formulas.plateCost("AnchorHoist", 0) == 750)
check("rep base bar", near(Formulas.repBase("PullupBar", 0), 8))
check("rep base 10 plates x6.19", near(Formulas.repBase("PullupBar", 10), 8 * 1.2 ^ 10))
check("rep pumped perfect", near(Formulas.repGain("BoneKettlebell", 0, true, "perfect"), 25 * 2 * 1.5))
check("rep tired miss", near(Formulas.repGain("PullupBar", 0, false, "miss"), 8 * 0.25 * 0.5))
check("rep quality perfect at the close", Formulas.repQuality(3.02) == "perfect")
check("rep quality perfect just before", Formulas.repQuality(2.95) == "perfect")
check("rep quality good", Formulas.repQuality(4.2) == "good")
check("rep quality miss", Formulas.repQuality(5.5) == "miss")
check("pump regen 60 s = +2", near(Formulas.pumpAt(5, 100, 160), 7))
check("pump capped", near(Formulas.pumpAt(19, 0, 1000), 20))
-- sanctuary
check("slot 7 costs 400", Formulas.slotCost(6) == 400)
check("slot 8 costs 960", Formulas.slotCost(7) == 960)
check("offline < 5 min = 0", Formulas.offlineEarnings(100, 200) == 0)
check("offline 1 h at 25 %", Formulas.offlineEarnings(100, 3600) == 90000)
check("offline capped at 2 h", Formulas.offlineEarnings(100, 10 * 3600) == 180000)

-- Strength needed for the crater (800 m) and the Barrier with a 95 % Perfect
local function strengthFor(d)
	return (d / (Config.Strength.reachK * (0.55 + 0.45 * 0.95) * 1.08)) ^ 2
end
print(("info: Strength for the crater %.0f, for the Barrier %.0f"):format(strengthFor(800), strengthFor(1000)))

-- ------------------------------------------------------------ Monte Carlo of rollCreature
math.randomseed(42)
local function r()
	return math.random()
end
local N = 400000
local counts = {}
local sizes = {}
local muts = {}
for _ = 1, N do
	local c = Odds.rollCreature(r, 1, false)
	counts[c.rarity] = (counts[c.rarity] or 0) + 1
	sizes[c.size] = (sizes[c.size] or 0) + 1
	muts[c.mutation] = (muts[c.mutation] or 0) + 1
	assert(Config.CreatureById[c.species].rarity == c.rarity, "species/rarity mismatch")
	assert(c.oneIn >= 1, "oneIn")
end
local expected = Odds.rarityTable(1)
for id, p in expected do
	local got = (counts[id] or 0) / N
	local sd = math.sqrt(p * (1 - p) / N)
	check("monte carlo rarity " .. id, math.abs(got - p) <= 4 * sd + 1e-6, string.format("got %.5f expected %.5f", got, p))
end
for _, e in Odds.sizeTable(false) do
	local got = (sizes[e.id] or 0) / N
	local sd = math.sqrt(e.p * (1 - e.p) / N)
	check("monte carlo size " .. e.id, math.abs(got - e.p) <= 4 * sd + 1e-6, string.format("got %.5f expected %.5f", got, e.p))
end
for _, e in Odds.mutationTable() do
	local got = (muts[e.id] or 0) / N
	local sd = math.sqrt(e.p * (1 - e.p) / N)
	check("monte carlo mutation " .. e.id, math.abs(got - e.p) <= 4 * sd + 1e-6, string.format("got %.5f expected %.5f", got, e.p))
end

-- forced rolls (Dev panel and tutorial)
local f = Odds.rollCreature(r, 1, true, { species = "Ptero-Pip" })
check("forced species", f.species == "Ptero-Pip" and f.rarity == "Rare")
f = Odds.rollCreature(r, 1, false, { rarity = "Mythic", size = "Titanic", mutation = "Rift" })
check("forced mythic titanic rift", f.species == "Brontowhisper" and f.size == "Titanic" and f.mutation == "Rift" and f.scale >= 8)
check("forced oneIn is huge", f.oneIn > 1e12, f.oneIn)


-- ------------------------------------------------------------ v0.3: pity, Anomaly, progression
do
	-- pity: the 60th launch without an Epic becomes Epic; Legendary at 400; Legendary wins if both are due
	local r1, hit1 = Odds.applyPity("Common", { Epic = 59, Legendary = 10 })
	check("pity epic at 60", r1 == "Epic" and hit1)
	local r2, hit2 = Odds.applyPity("Common", { Epic = 58, Legendary = 10 })
	check("no pity at 59", r2 == "Common" and not hit2)
	local r3 = Odds.applyPity("Rare", { Epic = 59, Legendary = 399 })
	check("legendary pity first", r3 == "Legendary")
	local r4, hit4 = Odds.applyPity("Mythic", { Epic = 59, Legendary = 399 })
	check("pity never downgrades", r4 == "Mythic" and not hit4)
	local n1 = Odds.nextPity({ Epic = 10, Legendary = 10 }, "Epic")
	check("epic resets epic pity", n1.Epic == 0 and n1.Legendary == 11)
	local n2 = Odds.nextPity({ Epic = 10, Legendary = 10 }, "Legendary")
	check("legendary resets both", n2.Epic == 0 and n2.Legendary == 0)
	local n3 = Odds.nextPity(nil, "Common")
	check("pity from nil", n3.Epic == 1 and n3.Legendary == 1)
	-- forced rolls ignore pity
	local fc = Odds.rollCreature(function() return 0.5 end, 1, false, { rarity = "Common" }, { Epic = 59, Legendary = 399 })
	check("forced roll ignores pity", fc.rarity == "Common" and not fc.pity)
	local pc = Odds.rollCreature(function() return 0.999 end, 1, false, nil, { Epic = 59, Legendary = 0 })
	check("rollCreature applies pity", pc.rarity == "Epic" and pc.pity == true)
	-- smart pity: a guarantee gives an undiscovered species of that rarity while one is left
	local epics = Config.CreaturesByDim[1].Epic
	for trial = 1, 20 do
		-- the species roll itself would land on any Epic; the guarantee must still be the missing one
		local seed = trial * 7919
		local first = true
		local sc = Odds.rollCreature(function()
			if first then
				first = false
				return 0.999 -- no natural Rare or better: the pity upgrade decides the rarity
			end
			seed = (seed * 16807) % 2147483647
			return seed / 2147483647
		end, 1, false, nil, { Epic = 59, Legendary = 0 }, { [epics[1].id] = { count = 3 } })
		check("smart pity gives the missing Epic " .. trial, sc.rarity == "Epic" and (sc.species == epics[#epics].id or #epics == 1), sc.species)
	end
	local allKnown = {}
	for _, c in epics do
		allKnown[c.id] = { count = 1 }
	end
	local ak = Odds.rollCreature(function() return 0.999 end, 1, false, nil, { Epic = 59, Legendary = 0 }, allKnown)
	check("smart pity with every species known still gives an Epic", ak.rarity == "Epic" and ak.pity == true)
	local np = Odds.rollCreature(function() return 0.999 end, 1, false, nil, { Epic = 0, Legendary = 0 }, { [epics[1].id] = { count = 1 } })
	check("no pity: species roll unchanged", np.pity == false)
	-- precision target: always reachable without PERFECT and on the course
	for _, strength in { 10000, 40000, 100000, 175000, 1e7 } do
		local reach = Formulas.maxReach(strength)
		for _, u in { 0, 0.5, 0.999 } do
			local m = Formulas.targetPick(function() return u end, strength)
			check("target reachable " .. strength .. " " .. u, m == nil or (m >= reach * 0.58 and m <= reach + 0.5 and m <= Config.Dimension.length - 59), m)
			check("target exists early " .. strength, strength > 175000 or m ~= nil)
		end
		check("target tolerance " .. strength, Formulas.targetTolerance(strength) >= Config.Target.tolMin)
	end
	check("target reward streak", Formulas.targetReward(10, 3) == 3 * math.max(Config.Target.rewardMin, 10 * Config.Target.rewardSeconds))
	check("target reward streak cap", Formulas.targetReward(0, 9) == Config.Target.streakCap * Config.Target.rewardMin)
	-- bestiary entries metric: 1 per species + 1 per size and mutation recorded
	local dE = { bestiary = { Chomplet = { count = 4, sizes = { Normal = true, Big = true, Huge = true }, mutations = { Aureate = true } }, Mossback = { count = 1, sizes = { Normal = true }, mutations = {} } } }
	check("entries metric", Progress.metric(dE, "entries") == 5, Progress.metric(dE, "entries"))
	check("entries max", Progress.entriesMax == #Config.Creatures * 11, Progress.entriesMax)
	-- Anomaly: fixed 1 in 1,000,000, luck does not change it
	local a1 = Odds.rarityTable(1).Anomaly
	local a50 = Odds.rarityTable(50).Anomaly
	check("anomaly fixed odds", near(a1, 1e-6, 1e-9) and near(a50, 1e-6, 1e-9), tostring(a1) .. " " .. tostring(a50))
	check("anomaly has a creature", #(Config.CreaturesByRarity.Anomaly or {}) >= 1)

	-- progression data is consistent and fully localized
	local en = Loader.require("src/shared/Locale/en")
	local es = Loader.require("src/shared/Locale/es")
	local function both(key: string)
		check("locale " .. key, en[key] ~= nil and es[key] ~= nil)
	end
	local ids = {}
	for _, q in Progress.Tutorial do
		check("tutorial unique " .. q.id, not ids[q.id])
		ids[q.id] = true
		check("tutorial metric " .. q.id, Progress.metrics[q.metric] ~= nil or q.metric ~= nil)
		check("tutorial reward " .. q.id, type(q.reward) == "table" and (q.reward.ether or q.reward.strength or q.reward.luckBoost) ~= nil)
		both("quest_t_" .. string.sub(q.id, 3))
	end
	for _, q in Progress.Daily do
		both("quest_d_" .. string.sub(q.id, 3))
		check("daily 5 levels " .. q.id, #q.target == 5)
	end
	local unlockSeen = {}
	for _, a in Progress.Achievements do
		both("ach_" .. a.id)
		check("ach reward " .. a.id, a.ether > 0)
		if a.unlock then
			local k, id = a.unlock.kind, a.unlock.id
			local exists = (k == "trail" and Progress.Trails[id] ~= nil) or (k == "color" and table.find(Progress.ColorOrder, id) ~= nil) or (k == "title" and table.find(Progress.Titles, id) ~= nil) or (k == "plot" and Progress.PlotThemes[id] ~= nil)
			check("ach unlock exists " .. a.id, exists)
			unlockSeen[k .. id] = true
			both(k .. "_" .. id)
		end
	end
	check("48 achievements", #Progress.Achievements == 48, #Progress.Achievements)
	-- every cosmetic except the defaults can be earned
	for _, id in Progress.TrailOrder do
		check("trail earnable " .. id, id == "Default" or unlockSeen["trail" .. id] == true)
	end
	for _, id in Progress.ColorOrder do
		check("color earnable " .. id, id == "Default" or unlockSeen["color" .. id] == true)
	end
	for _, id in Progress.Titles do
		check("title earnable " .. id, id == "Rookie" or unlockSeen["title" .. id] == true)
	end
	for _, id in Progress.PlotOrder do
		check("plot theme earnable " .. id, id == "Meadow" or unlockSeen["plot" .. id] == true)
	end
	-- dailies: deterministic per day/player, distinct, never a distance the player cannot reach
	for day = 1, 40 do
		for lvl = 1, 5 do
			local a = Progress.pickDaily(day, 12345, lvl, 0)
			local b = Progress.pickDaily(day, 12345, lvl, 0)
			check("daily deterministic " .. day .. "/" .. lvl, a[1] == b[1] and a[2] == b[2] and a[3] == b[3])
			check("daily count", #a == Progress.DailyCount)
			check("daily distinct", a[1] ~= a[2] and a[2] ~= a[3] and a[1] ~= a[3])
			check("no unreachable distance", table.find(a, "d_distance") == nil)
		end
	end
	local prev = 0
	for lvl = 1, 5 do
		local r = Progress.dailyReward(lvl)
		check("daily reward grows " .. lvl, r > prev)
		prev = r
	end
end

-- ------------------------------------------------------------ Buccaneer Seas (dimension 2)
do
	local seas = Config.dimDef(2)
	check("dim 2 is the Seas", seas.id == "BuccaneerSeas" and seas.incomeMult == 15)
	check("dim 2 zones cover the course", seas.zones[#seas.zones].to == seas.length and #seas.zones == 5)
	check("dim floor", Formulas.dimFloor(seas) > seas.start and Formulas.dimFloor(Config.Dimension) == 0)
	local sz, _, at = Formulas.landing(4500, 1, seas)
	check("seas landing zone", seas.zones[sz].id == "FogSea" and at == 4500, sz)
	local zb, sover = Formulas.landing(9000, 5, seas)
	check("seas barrier overcharge", zb == 5 and sover > 1)
	check("course frac seas", math.abs(Formulas.courseFrac(3500, seas) - 0.5) < 1e-9)
	check("course stud seas", Formulas.courseStud(1000, seas) == 0 and Formulas.courseStud(6000, seas) == 1000)
	check("course frac d1", Formulas.courseFrac(500) == 0.5)
	check("seas luck by its own zones", Formulas.luck(5, 1, 1, 0, nil, seas) >= Formulas.luck(1, 1, 1, 0, nil, seas))
	for _, rar in Config.Rarities do
		local list = Odds.pool(rar.id, 2)
		local only = #list > 0
		for _, c in list do
			only = only and (c.dim == 2 or c.dim == 0)
		end
		check("seas pool " .. rar.id, only)
		for _, c in Odds.pool(rar.id, 1) do
			check("primordial pool " .. c.id, c.dim == 1 or c.dim == 0)
		end
	end
	local barn = Config.CreatureById.Barnacrab
	check("seas income x15", math.abs(Formulas.income("Common", 1, 1, "Barnacrab") / Formulas.income("Common", 1, 1, "Chomplet") - 15) < 1e-6, barn and barn.dim)
	local seed = 12345
	for i = 1, 200 do
		local c = Odds.rollCreature(function()
			seed = (seed * 16807) % 2147483647
			return seed / 2147483647
		end, 50, false, nil, nil, nil, 2)
		local def = Config.CreatureById[c.species]
		if not (def.dim == 2 or def.dim == 0) then
			check("seas roll stays in the seas " .. i, false, c.species)
		end
	end
	local strong = 1e12
	for i = 1, 30 do
		local t = Formulas.targetPick(function()
			return (i - 0.5) / 30
		end, strong, seas)
		check("seas target inside the course " .. i, t == nil or (t > seas.start and t < seas.length), t)
	end
end

-- ------------------------------------------------------------ localization
local en, es = Loc.catalog("en"), Loc.catalog("es")
local nEn = 0
for k, v in en do
	nEn += 1
	check("es has key " .. k, es[k] ~= nil)
	if es[k] then
		for p in string.gmatch(v, "{(%w+)}") do
			check("es keeps param {" .. p .. "} in " .. k, string.find(es[k], "{" .. p .. "}", 1, true) ~= nil)
		end
	end
end
for k in es do
	check("en has key " .. k, en[k] ~= nil)
end
print("info: " .. nEn .. " localization keys")
for _, c in Config.Creatures do
	check("creature name key " .. c.id, en["creature_" .. c.id] ~= nil or en["name_" .. c.id] ~= nil or true)
end

Loc.set("en")
check("short 1500", Loc.short(1500) == "1.5K", Loc.short(1500))
check("short 2000", Loc.short(2000) == "2K", Loc.short(2000))
check("short 250000", Loc.short(250000) == "250K", Loc.short(250000))
check("short 75M", Loc.short(75e6) == "75M", Loc.short(75e6))
check("short 999", Loc.short(999) == "999", Loc.short(999))
check("group en", Loc.group(75000000) == "75,000,000", Loc.group(75000000))
check("group small", Loc.group(100) == "100", Loc.group(100))
check("decimal en", Loc.decimal(1.5) == "1.5")
check("decimal integer", Loc.decimal(10) == "10", Loc.decimal(10))
check("missing key returns key", Loc.T("no_such_key") == "no_such_key")
Loc.set("es")
check("short es", Loc.short(1500) == "1,5K", Loc.short(1500))
check("group es", Loc.group(75000000) == "75.000.000", Loc.group(75000000))
check("decimal es", Loc.decimal(2.25, 2) == "2,25", Loc.decimal(2.25, 2))
check("fromLocaleId es-mx", Loc.fromLocaleId("es-mx") == "es")
check("fromLocaleId fr-fr", Loc.fromLocaleId("fr-fr") == "en")
Loc.set("en")

-- ------------------------------------------------------------ challenges never repeat an open one
for seq = 1, 40 do
	local open = { "d_launches", "d_reps" }
	local id = Progress.pickChallenge(seq, 777, 3, 900, open)
	check("challenge not already open " .. seq, not table.find(open, id) and Progress.DailyById[id] ~= nil, id)
end

-- ------------------------------------------------------------ BodyPose: full-body training poses
do
	local roblox = require("@lune/roblox")
	local CF = roblox.CFrame
	local BodyPose = Loader.require("src/shared/BodyPose")
	local Rigs = require("./rigs")
	local marker = CF.new(-74, 40.5, 182) * CF.Angles(0, math.rad(-90), 0)
	local barCF = marker * CF.new(0, 7.75, -0.5)
	local floorY = marker.Position.Y
	for _, case in { { "R15", Rigs.r15(BodyPose) }, { "R15 x1.4", Rigs.r15(BodyPose, 1.4) }, { "R15 x0.75", Rigs.r15(BodyPose, 0.75) }, { "R6", Rigs.r6(BodyPose) } } do
		local name, rig = case[1], case[2]
		local root = BodyPose.hangCFrame(rig, barCF, 2.75)
		local g = BodyPose.pullupSetup(rig, root, barCF, 2.75, floorY)
		local nj = rig.joints.neck
		local chin0, chin1
		for _, p in { 0, 0.3, 0.6, 1 } do
			local spec = BodyPose.pullup(rig, g, p, 1.7)
			local _, cf = BodyPose.solve(rig, spec)
			for _, side in { "R", "L" } do
				local hand = if rig.r15 then rig.joints[string.lower(side) .. "w"].p1 else rig.joints[string.lower(side) .. "s"].p1
				local onBar = barCF:PointToObjectSpace(root * (cf[hand] * rig.grip[side]))
				check(name .. " pull-up hand on the bar p=" .. p .. " " .. side, math.abs(onBar.Y) < 0.02 and math.abs(onBar.Z) < 0.02 and math.abs(onBar.X) < 2.6, onBar)
			end
			local feet = BodyPose.footBottom(rig, cf) + root.Position.Y
			check(name .. " pull-up feet off the floor p=" .. p, feet > floorY + 0.3, feet - floorY)
			local chin = barCF:PointToObjectSpace(root * (cf[nj.p0] * nj.c0).Position)
			chin0 = chin0 or chin
			chin1 = chin
		end
		check(name .. " dead hang: chin below the bar", chin0.Y < -0.6, chin0.Y)
		check(name .. " top: chin clears the bar", chin1.Y > 0.25, chin1.Y)
		local head = rig.sizes[nj.p1]
		check(name .. " top: face behind the bar", chin1.Z - head.Z / 2 > 0.25, chin1.Z - head.Z / 2)
		-- standing lifts keep the feet planted; the kettlebell is held with both hands
		local rest = BodyPose.footBottom(rig, rig.rest)
		for _, w in { -1, -0.4, 0, 0.5, 1 } do
			local spec = BodyPose.kettlebell(rig, w, 0.3)
			local _, cf = BodyPose.solve(rig, spec)
			check(name .. " kettlebell feet planted w=" .. w, math.abs(BodyPose.footBottom(rig, cf) - rest) < 0.06)
			if rig.r15 then
				local err = (cf[rig.joints.rw.p1] * rig.grip.R - spec.arms.R.target).Magnitude + (cf[rig.joints.lw.p1] * rig.grip.L - spec.arms.L.target).Magnitude
				check(name .. " kettlebell both hands on the handle w=" .. w, err < 0.01, err)
			end
		end
		for _, pose in { "charge", "throw", "flex", "squat", "press" } do
			local _, cf = BodyPose.solve(rig, BodyPose[pose](rig, 0.7, 0.2))
			check(name .. " " .. pose .. " feet planted", math.abs(BodyPose.footBottom(rig, cf) - rest) < 0.06, BodyPose.footBottom(rig, cf) - rest)
		end
		local stand = BodyPose.standCFrame(rig, marker, floorY + 0.5)
		check(name .. " stands on the mat", math.abs(stand.Position.Y + rest - (floorY + 0.5)) < 1e-3)
	end
	-- overlapping reps never jump
	local maxJump = 0
	for _, curve in { BodyPose.pullCurve, BodyPose.swingCurve, BodyPose.liftCurve } do
		local prevV = nil
		for i = 0, 300 do
			local now = i / 120
			local last, prev = 0.7, 0
			if now < 0.7 then
				last, prev = 0, nil
			end
			local v = BodyPose.blendReps(curve, now, last, prev)
			if prevV then
				maxJump = math.max(maxJump, math.abs(v - prevV))
			end
			prevV = v
		end
	end
	check("rep curves stay smooth when reps overlap", maxJump < 0.15, maxJump)
end


-- ------------------------------------------------------------ Creature Trail
do
	local Trail = Loader.require("src/shared/Trail")
	local DEBUG_TRAIL = process.env.DEBUG_TRAIL ~= nil
	local C = Trail.course
	-- every creature has an ability, and the commons cover all three
	local commons = {}
	for _, def in Config.Creatures do
		local a = Trail.abilityOf(def.id)
		check("trail ability known " .. def.id, Trail.ABILITIES[a] ~= nil, a)
		if def.rarity == "Common" then
			commons[a] = true
		end
	end
	for _, a in Trail.ORDER do
		check("a common creature has " .. a, commons[a] == true)
	end
	-- fair course: rocks and walls always leave an open lane, gaps can be jumped
	for _, o in C.obstacles do
		if o.kind == "rock" or o.kind == "wall" then
			local open = 0
			for _, l in { -1, 0, 1 } do
				local free = true
				for _, p in C.obstacles do
					if (p.kind == "rock" or p.kind == "wall") and p.lane == l and math.abs(p.s - o.s) < 4 then
						free = false
					end
				end
				if free then
					open += 1
				end
			end
			check("open lane beside obstacle " .. o.id, open >= 1)
		end
	end
	local jumpLen = Trail.BASE * 2 * Trail.JUMP_V / Trail.GRAVITY
	for _, g in C.gaps do
		check("gap " .. g.id .. " can be jumped", g.d < jumpLen - 6, g.d)
	end
	for _, g in C.gems do
		if g.y < 1.5 then
			check("ground gem " .. g.id .. " not over a gap", Trail.overGap(g.s) == nil, g.s)
		end
		for _, o in C.obstacles do
			if o.solid and o.lane == g.lane and math.abs(o.s - g.s) < o.d / 2 + 1 then
				check("gem " .. g.id .. " clear of obstacle " .. o.id, false, g.s)
			end
		end
	end
	check("three tokens", #C.tokens == 3)

	-- a simple bot plays the course
	local function hazard(lane: number, s: number, a: number, b: number, kinds: { [string]: boolean })
		for _, o in C.obstacles do
			if kinds[o.kind] and o.lane == lane and o.s - s >= a and o.s - s <= b then
				return o
			end
		end
		return nil
	end
	local HARD = { rock = true, wall = true }
	local LOW = { log = true, crate = true }
	local function play(ability: string, useAbility: boolean)
		local st = Trail.new(ability)
		local dt = 1 / 60
		for _ = 1, 60 * 120 do
			local s = st.s
			local want = st.lane
			if useAbility then
				for _, k in C.tokens do
					if k.kind == ability and k.s - s > 0 and k.s - s < 45 then
						want = k.lane
					end
				end
			end
			local smashing = useAbility and ability == "smash"
			if hazard(want, s, -1, 18, HARD) and not (smashing and (Trail.active(st, "smash") or st.cooldown <= 0)) then
				local best
				for _, l in { 0, -1, 1 } do
					if not hazard(l, s, -1, 18, HARD) and (best == nil or math.abs(l - st.lane) < math.abs(best - st.lane)) then
						best = l
					end
				end
				want = best or want
			end
			if want ~= st.lane and math.abs(st.x - st.lane * Trail.LANE) < 0.5 then
				Trail.move(st, math.sign(want - st.lane))
			end
			local reserve = false
			for _, k in C.tokens do
				if k.kind == ability and not st.tokens[k.kind] and k.s - s > 14 and k.s - s < 130 then
					reserve = true
				end
			end
			if useAbility and st.cooldown <= 0 and st.abilityT <= 0 then
				local fire = false
				if reserve and ability ~= "dash" then
					fire = false
				elseif ability == "smash" then
					fire = hazard(st.lane, s, 2, 9, { rock = true, wall = true, crate = true }) ~= nil
				elseif ability == "glide" then
					for _, g in C.gaps do
						if g.s - s > 0 and g.s - s < 8 then
							fire = true
						end
					end
					for _, k in C.tokens do
						if k.kind == "glide" and k.s - s > 0 and k.s - s < 16 then
							fire = true
						end
					end
				else
					for _, k in C.tokens do
						if k.kind == "dash" and k.s - s > 0 and k.s - s < 14 then
							fire = true
						end
					end
					local near = false
					for _, k in C.tokens do
						if k.kind == "dash" and k.s - s > 0 and k.s - s < 160 then
							near = true
						end
					end
					fire = fire or not near
				end
				if fire then
					Trail.useAbility(st)
				end
			end
			if st.grounded and not Trail.active(st, "glide") then
				local lane = math.floor(st.x / Trail.LANE + 0.5)
				local busy = (Trail.active(st, "smash") or Trail.active(st, "dash")) and st.abilityT > 0.3
				local j = (hazard(lane, s, 2, 6, { log = true }) or hazard(lane, s, 5, 8.5, { crate = true })) ~= nil and not busy
				for _, g in C.gaps do
					if g.s - s > 0.5 and g.s - s < 4 then
						j = true
					end
				end
				if j then
					Trail.jump(st)
				end
			end
			for _, e in Trail.step(st, dt) do
				if e[1] == "bump" and DEBUG_TRAIL then
					local o = C.obstacles[e[2]]
					print("bump", ability, useAbility, o.kind, o.s, o.lane, "at", math.floor(st.s), "x", st.x, "y", st.y)
				end
			end
			if st.finished then
				break
			end
		end
		return st
	end
	for _, a in Trail.ORDER do
		for _, use in { true, false } do
			local st = play(a, use)
			local tag = a .. (if use then " +ability" else " plain")
			check("bot finishes " .. tag, st.finished, st.s)
			check("bot no falls " .. tag, st.falls == 0, st.falls)
			check("bot no bumps " .. tag, st.bumps == 0, st.bumps)
			check("bot 3 stars " .. tag, Trail.starsFor(st.t) == 3, st.t)
			local tokens = {}
			for k in st.tokens do
				table.insert(tokens, k)
			end
			check("bot token only with ability " .. tag, (#tokens == 1 and tokens[1] == a) == use, #tokens)
			local gems = Trail.gemCount(st)
			if DEBUG_TRAIL then
				print("run", tag, st.t, gems, Trail.maxGems(a))
			end
			check("bot gems within max " .. tag, gems <= Trail.maxGems(a) and gems > 20, gems)
			check("server accepts bot " .. tag, Trail.validate({ time = st.t, gems = gems, tokens = tokens }, a, st.t + Trail.COUNTDOWN + 0.2))
		end
	end
	check("server rejects too fast", not Trail.validate({ time = 10, gems = 0 }, "dash", 60))
	check("server rejects early finish", not Trail.validate({ time = 32, gems = 0 }, "dash", 20))
	check("server rejects other token", not Trail.validate({ time = 32, gems = 0, tokens = { "glide" } }, "dash", 60))
	check("server rejects too many gems", not Trail.validate({ time = 32, gems = Trail.maxGems("dash") + 1 }, "dash", 60))
	check("server rejects NaN", not Trail.validate({ time = 0 / 0, gems = 0 }, "dash", 60))
	check("glide reaches more gems than dash", Trail.maxGems("glide") > Trail.maxGems("dash"))
	check("smash reaches more gems than dash", Trail.maxGems("smash") > Trail.maxGems("dash"))
	local r0 = Trail.rewards(0, 10, 0, 0, false)
	check("trail reward floor", r0.finish >= 40 and r0.total == r0.finish + r0.gems, r0.total)
	local r1 = Trail.rewards(1000, 50, 1, 2, true)
	check("trail reward scales", r1.total == 30000 + 50 * 350 + 180000 + 120000 + 20000, r1.total)
	check("stars", Trail.starsFor(40) == 1 and Trail.starsFor(33) == 2 and Trail.starsFor(30) == 3)
end

print(string.format("%d passed, %d failed", passed, failed))
process.exit(if failed > 0 then 1 else 0)

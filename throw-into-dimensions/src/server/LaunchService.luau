-- Launch, rolls and rewards. The server decides everything; the client only plays back the result (GDD 17.3).
local HttpService = game:GetService("HttpService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Odds = require(Shared.Odds)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local Sync = require(script.Parent.Sync)
local ProgressService = require(script.Parent.ProgressService)
local SanctuaryService = require(script.Parent.SanctuaryService)

local LaunchService = {}

local rng = Random.new()
local function roll(): number
	return rng:NextNumber()
end

local charges: { [Player]: any } = {}
local lastRelease: { [Player]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function recordBestiary(d, c): boolean
	local entry = d.bestiary[c.species]
	local isNew = entry == nil
	if not entry then
		entry = { count = 0, bestMetres = 0, sizes = {}, mutations = {} }
		d.bestiary[c.species] = entry
	end
	entry.count += 1
	entry.bestMetres = math.max(entry.bestMetres, c.metres)
	entry.sizes[c.size] = true
	if c.mutation ~= "None" then
		entry.mutations[c.mutation] = true
	end
	return isNew
end

local function onStartCharge(player: Player)
	local d = DataService.get(player)
	if not d or player:GetAttribute("Training") then
		return nil
	end
	local last = lastRelease[player]
	if last and now() - last < Config.Launch.minSecondsBetweenLaunches then
		return nil
	end
	local L = Config.Launch
	local width = Formulas.sweetWidth(d.tracks.Stability)
	if d.launches == 0 then
		width = L.tutorialSweetWidth
	end
	local lo, hi = L.sweetMin + width / 2, L.sweetMax - width / 2
	local center = if hi > lo then lo + (hi - lo) * rng:NextNumber() else (L.sweetMin + L.sweetMax) / 2
	local c = { id = HttpService:GenerateGUID(false), t0 = now(), center = center, width = width }
	charges[player] = c
	player:SetAttribute("Pose", "charge")
	return { id = c.id, t0 = c.t0, center = c.center, width = c.width, tutorial = d.launches == 0 }
end

local function onRelease(player: Player, id: string, clientTime: number)
	local d = DataService.get(player)
	local c = charges[player]
	if not d or not c or c.id ~= id or type(clientTime) ~= "number" then
		return nil
	end
	charges[player] = nil
	local t = now()
	-- accept the client's release time inside a small latency window, otherwise use the server time
	local releaseAt = t
	if clientTime >= c.t0 and clientTime <= t + 0.05 and clientTime >= t - Config.Launch.latencyTolerance then
		releaseAt = clientTime
	end
	lastRelease[player] = t
	local power = Formulas.needle(releaseAt - c.t0)
	local perfect = Formulas.isPerfect(power, c.center, c.width)
	local tutorial = d.launches == 0
	if tutorial then
		perfect = true
		power = math.max(power, c.center)
	end

	local distance = Formulas.distance(power, perfect, d.strength)
	local strengthBefore = d.strength
	-- the dimension you travelled to through the portal (only one you have unlocked)
	local dimIndex = math.clamp(d.dimension or 1, 1, math.min(d.unlocked, Config.PlayableDimensions))
	local dim = Config.dimDef(dimIndex)
	-- past the first world the portal itself carries the capsule to the start of the course
	distance = math.max(distance, Formulas.dimFloor(dim))
	local zone, overcharge, landAt = Formulas.landing(distance, d.tracks.Range, dim)
	if distance >= dim.length then
		d.barrier = d.barrier or {}
		d.barrier[tostring(dimIndex)] = true
	end
	if perfect then
		d.streak += 1
		d.perfects += 1
	else
		d.streak = 0
	end
	d.bestStreak = math.max(d.bestStreak, d.streak)
	ProgressService.ensure(d, player)
	local boost = ProgressService.consumeLuckBoost(d)
	local luck = Formulas.luck(zone, d.tracks.Power, overcharge, d.streak, nil, dim) * boost

	local force = Sync.devForce[player]
	if tutorial then
		force = { species = Config.Launch.tutorialCreature, size = "Normal", mutation = "None" }
	end
	local creature = Odds.rollCreature(roll, luck, perfect, force, if tutorial then nil else d.pity, d.bestiary, dimIndex)
	d.pity = Odds.nextPity(d.pity, creature.rarity)
	d.stats.found[creature.rarity] = (d.stats.found[creature.rarity] or 0) + 1
	if force and not tutorial then
		Sync.devForce[player] = nil
	end
	creature.income = Formulas.income(creature.rarity, creature.sizeMult, creature.mutationMult, creature.species, dim)
	creature.isNew = recordBestiary(d, creature)

	-- rewards: flight Ether, passive training (5 reps of your best equipment) and +1 Pump
	local flight = Formulas.flightEther(zone, dim)
	d.ether += flight
	local eq, plates = Sync.bestEquipment(d)
	local strengthGain = Config.Strength.launchReps * Formulas.repBase(eq, plates)
	local reachBefore = Formulas.maxReach(d.strength)
	d.strength += strengthGain
	Sync.pump(d)
	d.pump = math.min(Config.Training.pumpMax, d.pump + 1)
	d.launches += 1
	local wasBest = d.bestDistance
	d.bestDistance = math.max(d.bestDistance, distance)
	local comp = ProgressService.onLaunchResult(player, distance, wasBest)
	ProgressService.event(player, "launch", 1)
	if perfect then
		ProgressService.event(player, "perfect", 1)
	end
	ProgressService.event(player, "streak", d.streak)
	ProgressService.event(player, "distance", distance)
	ProgressService.event(player, "ether", flight)
	local ri0 = Config.RarityIndex[creature.rarity]
	if ri0 >= Config.RarityIndex.Rare then
		ProgressService.event(player, "findRare", 1)
	end
	if ri0 >= Config.RarityIndex.Epic then
		ProgressService.event(player, "findEpic", 1)
	end

	local stored = SanctuaryService.add(d, {
		species = creature.species,
		rarity = creature.rarity,
		size = creature.size,
		scale = creature.scale,
		metres = creature.metres,
		mutation = creature.mutation,
		income = creature.income,
		oneIn = creature.oneIn,
	})

	local ri = Config.RarityIndex[creature.rarity]
	if ri >= Config.RarityIndex.Epic or creature.size == "Colossal" or creature.size == "Titanic" or creature.mutationMult >= 10 then
		Net.get("Announce"):FireAllClients({
			player = player.DisplayName,
			userId = player.UserId,
			species = creature.species,
			rarity = creature.rarity,
			size = creature.size,
			mutation = creature.mutation,
			oneIn = creature.oneIn,
		})
	end
	player:SetAttribute("Pose", "throw")
	player:SetAttribute("PoseT", t)
	task.delay(1.2, function()
		if player.Parent and player:GetAttribute("Pose") == "throw" then
			player:SetAttribute("Pose", nil)
		end
	end)

	if stored == "placed" then
		ProgressService.event(player, "place", 1)
	end

	-- precision target (skill challenge)
	local target = nil
	if not tutorial and d.target then
		local tol = Formulas.targetTolerance(strengthBefore)
		local err = distance - d.target.m
		local hit = math.abs(err) <= tol and overcharge <= 1
		local st = d.stats
		target = { m = d.target.m, err = math.floor(err + 0.5), hit = hit, tol = math.floor(tol + 0.5) }
		if hit then
			st.bullseyes += 1
			st.bullseyeStreak += 1
			st.bestBullseyeStreak = math.max(st.bestBullseyeStreak, st.bullseyeStreak)
			local reward = Formulas.targetReward(Sync.incomePerSecond(d), st.bullseyeStreak)
			d.ether += reward
			target.reward, target.streak = reward, st.bullseyeStreak
			ProgressService.event(player, "bullseye", 1)
			ProgressService.event(player, "ether", reward)
			d.target = nil
		else
			st.bullseyeStreak = 0
			d.target.misses += 1
			if d.target.misses >= Config.Target.missesBeforeNew then
				d.target = nil
			end
		end
	end
	if not d.target and d.launches >= Config.Target.unlockLaunches then
		local m = Formulas.targetPick(roll, d.strength, dim)
		d.target = if m then { m = m, misses = 0 } else nil
	end
	if target then
		target.next = d.target and d.target.m
	end
	task.defer(Sync.push, player)
	task.defer(ProgressService.check, player)
	return {
		power = power,
		dim = dimIndex,
		perfect = perfect,
		streak = d.streak,
		distance = distance,
		zone = zone,
		overcharge = overcharge,
		landAt = landAt,
		luck = luck,
		flightEther = flight,
		strengthGain = strengthGain,
		reachBefore = reachBefore,
		reachAfter = Formulas.maxReach(d.strength),
		creature = creature,
		stored = stored,
		tutorial = tutorial,
		pad = player:GetAttribute("Pad"),
		capsule = d.capsule,
		record = comp.record,
		serverBest = comp.serverBest,
		boosted = boost > 1,
		target = target,
		luckLeft = d.boosts.luckLaunches,
		pity = d.pity,
	}
end

function LaunchService.cancel(player: Player)
	charges[player] = nil
	lastRelease[player] = nil
	if player:GetAttribute("Pose") == "charge" then
		player:SetAttribute("Pose", nil)
	end
end

-- v0.4.1: standing in the Throw Zone shows the "ready" pose (capsule held at the chest) to everyone
local function onThrowReady(player: Player, on: any)
	if type(on) ~= "boolean" then
		return
	end
	local pose = player:GetAttribute("Pose")
	if on and pose == nil and not player:GetAttribute("Training") and not charges[player] then
		player:SetAttribute("Pose", "ready")
	elseif not on and pose == "ready" then
		player:SetAttribute("Pose", nil)
	end
end

function LaunchService.start()
	Net.get("ThrowReady").OnServerEvent:Connect(onThrowReady)
	Net.get("StartCharge").OnServerInvoke = onStartCharge
	Net.get("Release").OnServerInvoke = onRelease
end

return LaunchService

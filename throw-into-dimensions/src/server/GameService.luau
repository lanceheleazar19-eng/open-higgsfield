-- Launch, rolls, economy, pads and the Studio test panel. The server decides everything;
-- the client only plays back the result (GDD 17.3).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Odds = require(Shared.Odds)
local Net = require(Shared.Net)
local MapData = require(Shared.Generated.MapData)

local DataService = require(script.Parent.DataService)

local GameService = {}

local rng = Random.new()
local function roll(): number
	return rng:NextNumber()
end

local charges: { [Player]: any } = {}
local lastRelease: { [Player]: number } = {}
local devForce: { [Player]: { [string]: string } } = {}
local padOwner: { [number]: Player } = {}

local PADS = {}
for _, m in MapData.markers do
	if m.kind == "pad" then
		table.insert(PADS, Vector3.new(m.pos[1], m.pos[2], m.pos[3]))
	end
end

local function now(): number
	return workspace:GetServerTimeNow()
end

-- ---------------------------------------------------------------- snapshot sent to the client
local function displayIncome(data): number
	local total = 0
	for _, c in data.display do
		total += c.income
	end
	return total
end

local function snapshot(player: Player)
	local d = DataService.get(player)
	if not d then
		return nil
	end
	return {
		ether = d.ether,
		perSec = displayIncome(d),
		upgrades = d.upgrades,
		launches = d.launches,
		perfects = d.perfects,
		streak = d.streak,
		bestDistance = d.bestDistance,
		bestiary = d.bestiary,
		display = d.display,
		settings = d.settings,
		pad = player:GetAttribute("Pad"),
		studio = RunService:IsStudio(),
		devForce = devForce[player],
	}
end

local function push(player: Player)
	local s = snapshot(player)
	if s then
		Net.get("Profile"):FireClient(player, s)
	end
	local d = DataService.get(player)
	if d then
		local slim = {}
		for _, c in d.display do
			table.insert(slim, { s = c.species, m = c.mutation, z = c.scale })
		end
		player:SetAttribute("Display", HttpService:JSONEncode(slim))
	end
end
GameService.push = push

-- ---------------------------------------------------------------- pads
local function assignPad(player: Player)
	for i = 1, #PADS do
		if not padOwner[i] then
			padOwner[i] = player
			player:SetAttribute("Pad", i)
			return i
		end
	end
	player:SetAttribute("Pad", 0) -- server full of pads: the player can still launch from pad 1's position
	return 0
end

local function padPosition(player: Player): Vector3
	local i = player:GetAttribute("Pad") or 1
	return PADS[math.max(1, i)] or PADS[1]
end

-- ---------------------------------------------------------------- display (auto: best incomes)
local function addToDisplay(d, c)
	table.insert(d.display, c)
	table.sort(d.display, function(a, b)
		return a.income > b.income
	end)
	while #d.display > Config.DisplaySlots do
		table.remove(d.display)
	end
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

-- ---------------------------------------------------------------- launch
local function onStartCharge(player: Player)
	local d = DataService.get(player)
	if not d then
		return nil
	end
	local last = lastRelease[player]
	if last and now() - last < Config.Launch.minSecondsBetweenLaunches then
		return nil
	end
	local L = Config.Launch
	local width = Formulas.sweetWidth(d.upgrades.Stabilizer)
	if d.launches == 0 then
		width = L.tutorialSweetWidth
	end
	local lo, hi = L.sweetMin + width / 2, L.sweetMax - width / 2
	local center = if hi > lo then lo + (hi - lo) * rng:NextNumber() else (L.sweetMin + L.sweetMax) / 2
	local c = { id = HttpService:GenerateGUID(false), t0 = now(), center = center, width = width }
	charges[player] = c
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

	local distance = Formulas.distance(power, perfect, d.upgrades.Motor)
	local zone, overcharge, landAt = Formulas.landing(distance)
	if perfect then
		d.streak += 1
		d.perfects += 1
	else
		d.streak = 0
	end
	d.bestStreak = math.max(d.bestStreak, d.streak)
	local luck = Formulas.luck(zone, d.upgrades.Tuner, overcharge, d.streak)

	local force = devForce[player]
	if tutorial then
		force = { species = Config.Launch.tutorialCreature, size = "Normal", mutation = "None" }
	end
	local creature = Odds.rollCreature(roll, luck, perfect, force)
	if force and not tutorial then
		devForce[player] = nil
	end
	creature.income = Formulas.income(creature.rarity, creature.sizeMult, creature.mutationMult)
	creature.isNew = recordBestiary(d, creature)

	local flight = Formulas.flightEther(zone)
	d.ether += flight
	d.launches += 1
	d.bestDistance = math.max(d.bestDistance, distance)
	addToDisplay(d, {
		species = creature.species,
		rarity = creature.rarity,
		size = creature.size,
		scale = creature.scale,
		metres = creature.metres,
		mutation = creature.mutation,
		income = creature.income,
	})

	local ri = Config.RarityIndex[creature.rarity]
	if ri >= Config.RarityIndex.Epic or creature.size == "Colossal" or creature.size == "Titanic" or creature.mutationMult >= 10 then
		Net.get("Announce"):FireAllClients({
			player = player.DisplayName,
			species = creature.species,
			rarity = creature.rarity,
			size = creature.size,
			mutation = creature.mutation,
			oneIn = creature.oneIn,
		})
	end

	task.defer(push, player)
	return {
		power = power,
		perfect = perfect,
		streak = d.streak,
		distance = distance,
		zone = zone,
		overcharge = overcharge,
		landAt = landAt,
		luck = luck,
		flightEther = flight,
		creature = creature,
		tutorial = tutorial,
		pad = player:GetAttribute("Pad"),
	}
end

-- ---------------------------------------------------------------- upgrades and settings
local function onBuyUpgrade(player: Player, id: string)
	local d = DataService.get(player)
	if not d or type(id) ~= "string" then
		return false
	end
	local def
	for _, u in Config.Upgrades do
		if u.id == id then
			def = u
		end
	end
	if not def then
		return false
	end
	local level = d.upgrades[id]
	if level >= def.maxLevel then
		return false
	end
	local cost = Formulas.upgradeCost(id, level)
	if d.ether < cost then
		return false
	end
	d.ether -= cost
	d.upgrades[id] = level + 1
	push(player)
	return true
end

local function onSetSetting(player: Player, k: string, v: any)
	local d = DataService.get(player)
	if not d then
		return false
	end
	if k == "lang" and (v == "auto" or v == "en" or v == "es") then
		d.settings.lang = v
	elseif k == "skipRepeats" and type(v) == "boolean" then
		d.settings.skipRepeats = v
	else
		return false
	end
	return true
end

-- ---------------------------------------------------------------- Studio test panel (never in live servers)
local function onDev(player: Player, action: string, arg: any)
	if not RunService:IsStudio() then
		return false
	end
	local d = DataService.get(player)
	if not d then
		return false
	end
	d.devTouched = true
	if action == "money" then
		d.ether += 1e6
	elseif action == "upgrades" then
		d.upgrades.Motor = 12
		d.upgrades.Tuner = 20
		d.upgrades.Stabilizer = 20
		d.launches = math.max(d.launches, 1)
	elseif action == "reset" then
		d = DataService.reset(player)
		devForce[player] = nil
	elseif action == "force" and type(arg) == "table" then
		local f = devForce[player] or {}
		for k, v in arg do
			if (k == "rarity" or k == "species" or k == "size" or k == "mutation") and type(v) == "string" then
				f[k] = v
				if k == "rarity" then
					f.species = nil
				elseif k == "species" then
					f.rarity = nil
				end
			end
		end
		devForce[player] = f
	elseif action == "clear" then
		devForce[player] = nil
	end
	push(player)
	return true
end

-- ---------------------------------------------------------------- players
local function placeAtPad(player: Player)
	local char = player.Character
	if not char then
		return
	end
	local pos = padPosition(player)
	char:PivotTo(CFrame.lookAt(pos + Vector3.new(0, 4, 14), pos + Vector3.new(0, 4, -20)))
end

local function onPlayerAdded(player: Player)
	assignPad(player)
	DataService.load(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.2)
		placeAtPad(player)
	end)
	if player.Character then
		placeAtPad(player)
	end
	push(player)
end

local function onPlayerRemoving(player: Player)
	for i, p in padOwner do
		if p == player then
			padOwner[i] = nil
		end
	end
	charges[player] = nil
	lastRelease[player] = nil
	devForce[player] = nil
	DataService.release(player)
end

local function buildServerGround()
	-- Collision under the Launch Plaza and the spawn. Everything visual is built by each client.
	local slab = Instance.new("Part")
	slab.Name = "PlazaCollision"
	slab.Anchored = true
	slab.Size = Vector3.new(200, 4, 130)
	slab.CFrame = CFrame.new(0, 1, 75)
	slab.Transparency = 1
	slab.Parent = workspace
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(0, 3.5, 118)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = workspace
end

function GameService.start()
	buildServerGround()
	Net.get("StartCharge").OnServerInvoke = onStartCharge
	Net.get("Release").OnServerInvoke = onRelease
	Net.get("BuyUpgrade").OnServerInvoke = onBuyUpgrade
	Net.get("SetSetting").OnServerInvoke = onSetSetting
	Net.get("Dev").OnServerInvoke = onDev
	Net.get("GetProfile").OnServerInvoke = function(player)
		return snapshot(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end
	-- income tick + fall guard
	task.spawn(function()
		while true do
			task.wait(1)
			for _, p in Players:GetPlayers() do
				local d = DataService.get(p)
				if d then
					local inc = displayIncome(d)
					if inc > 0 then
						d.ether += inc
						Net.get("Profile"):FireClient(p, { ether = d.ether, perSec = inc, partial = true })
					end
				end
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if root and (root :: BasePart).Position.Y < -30 then
					placeAtPad(p)
				end
			end
		end
	end)
end

return GameService

-- Profile snapshots for the client, replicated attributes for everyone, and shared helpers.
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)

local Sync = {}

Sync.devForce = {} :: { [Player]: { [string]: string } }
-- set by ProgressService (avoids a require cycle): extra fields for the snapshot
Sync.extra = nil :: ((any) -> any)?
Sync.claimable = nil :: ((any) -> number)?

function Sync.incomePerSecond(d): number
	local total = 0
	for _, c in d.creatures do
		if c.placed then
			total += c.income
		end
	end
	return total
end

-- The best equipment owned (used for passive training on every launch).
function Sync.bestEquipment(d): (string, number)
	local best, plates = "PullupBar", d.equipment.PullupBar or 0
	for _, e in Config.Equipment do
		if d.equipment[e.id] ~= nil and e.index > Config.EquipmentById[best].index then
			best, plates = e.id, d.equipment[e.id]
		end
	end
	return best, plates
end

function Sync.bestTier(d): number
	local best = 1
	for _, c in Config.Capsules do
		if d.capsules[c.id] then
			best = math.max(best, c.index)
		end
	end
	return best
end

-- Current Pump with regeneration (server unix time, so it also refills while offline).
function Sync.pump(d): number
	local now = os.time()
	d.pump = Formulas.pumpAt(d.pump, d.pumpT, now)
	d.pumpT = now
	return d.pump
end

function Sync.snapshot(player: Player)
	local d = DataService.get(player)
	if not d then
		return nil
	end
	return {
		ether = d.ether,
		perSec = Sync.incomePerSecond(d),
		strength = d.strength,
		reach = Formulas.maxReach(d.strength),
		pump = Sync.pump(d),
		equipment = d.equipment,
		capsules = d.capsules,
		capsule = d.capsule,
		bestTier = Sync.bestTier(d),
		tracks = d.tracks,
		unlocked = d.unlocked,
		dimension = d.dimension or 1,
		slots = d.slots,
		creatures = d.creatures,
		launches = d.launches,
		perfects = d.perfects,
		streak = d.streak,
		bestDistance = d.bestDistance,
		barrier = d.barrier or {},
		target = d.target and d.target.m,
		records = {
			bestStreak = d.bestStreak,
			bestCombo = d.stats and d.stats.bestCombo or 0,
			frenzies = d.stats and d.stats.frenzies or 0,
			bullseyes = d.stats and d.stats.bullseyes or 0,
			bestBullseyeStreak = d.stats and d.stats.bestBullseyeStreak or 0,
			etherEarned = d.stats and d.stats.etherEarned or 0,
		},
		targetTol = Formulas.targetTolerance(d.strength),
		reps = d.reps,
		bestiary = d.bestiary,
		trail = d.trail,
		settings = d.settings,
		pad = player:GetAttribute("Pad"),
		plot = player:GetAttribute("Plot"),
		offlinePending = d.offlinePending,
		studio = RunService:IsStudio(),
		devForce = Sync.devForce[player],
		progress = if Sync.extra then Sync.extra(d) else nil,
		claimable = if Sync.claimable then Sync.claimable(d) else 0,
	}
end

-- Everyone sees your plot creatures, capsule and Strength through attributes on your Player.
function Sync.attributes(player: Player)
	local d = DataService.get(player)
	if not d then
		return
	end
	local slim = {}
	for _, c in d.creatures do
		if c.placed then
			table.insert(slim, { u = c.uid, s = c.species, m = c.mutation, z = c.scale, r = c.rarity, i = c.income, sz = c.size, h = math.floor((c.metres or 0) * 10) / 10 })
		end
	end
	player:SetAttribute("Sanctuary", HttpService:JSONEncode(slim))
	player:SetAttribute("Capsule", d.capsule)
	player:SetAttribute("Dimension", d.dimension or 1)
	player:SetAttribute("Strength", d.strength)
	player:SetAttribute("BestDistance", d.bestDistance)
	player:SetAttribute("BullseyeBest", d.stats and d.stats.bestBullseyeStreak or 0)
	player:SetAttribute("PerSec", Sync.incomePerSecond(d))
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local str = ls:FindFirstChild("Strength") :: NumberValue
		local eth = ls:FindFirstChild("Ether") :: NumberValue
		str.Value = math.floor(d.strength)
		eth.Value = math.floor(d.ether)
	end
end

function Sync.push(player: Player)
	local s = Sync.snapshot(player)
	if s then
		Net.get("Profile"):FireClient(player, s)
	end
	Sync.attributes(player)
end

function Sync.partial(player: Player, fields)
	fields.partial = true
	Net.get("Profile"):FireClient(player, fields)
end

function Sync.toast(player: Player, key: string, params: any?)
	Net.get("Toast"):FireClient(player, key, params)
end

return Sync

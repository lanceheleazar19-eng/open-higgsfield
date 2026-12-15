-- Pure game formulas (GDD v1.4: 3.2, 3.5, 3.6, 6.5, 8.1-8.3). No Roblox APIs: tested with Lune.

local Config = require(script.Parent.Config)

local Formulas = {}

local L = Config.Launch
local TR = Config.Training

-- Needle position (0..1) for a time since the charge started: ping-pong 0 -> 1 -> 0.
function Formulas.needle(elapsed: number): number
	local period = 1 / L.cyclesPerSecond
	local u = (math.max(0, elapsed) % period) / period
	return if u < 0.5 then u * 2 else 2 - u * 2
end

-- ---------------------------------------------------------------- Strength -> distance (8.1.1)
function Formulas.maxReach(strength: number): number
	return Config.Strength.reachK * math.sqrt(math.max(0, strength))
end

function Formulas.distance(power: number, perfect: boolean, strength: number): number
	local d = Formulas.maxReach(strength) * (0.55 + 0.45 * power)
	if perfect then
		d *= L.perfectDistanceBonus
	end
	return d
end

-- ---------------------------------------------------------------- capsule tracks (8.3.2)
function Formulas.powerLuck(level: number): number
	return 1 + 0.12 * (level - 1)
end

function Formulas.rangeCap(level: number): number
	return 1.5 + 0.175 * (level - 1)
end

function Formulas.sweetWidth(stabilityLevel: number): number
	local u = math.clamp((stabilityLevel - 1) / 19, 0, 1)
	return L.sweetWidthBase + (L.sweetWidthMax - L.sweetWidthBase) * u
end

local trackById = {}
for _, t in Config.Tracks do
	trackById[t.id] = t
end

-- Cost of buying level -> level + 1.
function Formulas.trackCost(id: string, level: number): number
	local t = trackById[id]
	assert(t, "unknown track " .. tostring(id))
	return math.floor(t.baseCost * t.growth ^ (level - 1))
end

-- Highest level allowed for a track with the best capsule tier owned.
function Formulas.trackCap(id: string, bestTier: number): number
	local c = Config.Capsules[math.clamp(bestTier, 1, #Config.Capsules)]
	return math.min(c.caps[id], trackById[id].maxLevel)
end

function Formulas.isPerfect(power: number, sweetCenter: number, sweetWidth: number): boolean
	return math.abs(power - sweetCenter) <= sweetWidth / 2
end

-- ---------------------------------------------------------------- landing, overcharge and luck (3.5, 3.6)
-- Returns zone index (1..5), overcharge multiplier and the landing distance on the course.
function Formulas.landing(distance: number, rangeLevel: number?, dimDef: any?): (number, number, number)
	local dim = dimDef or Config.Dimension
	if distance >= dim.length then
		local over = math.min(Formulas.rangeCap(rangeLevel or 1), 1 + math.log(distance / dim.length, 2))
		return #dim.zones, over, dim.length - 40
	end
	for i, z in dim.zones do
		if distance >= z.from and distance < z.to then
			return i, 1, distance
		end
	end
	return 1, 1, distance
end

function Formulas.streakMult(streak: number): number
	return 1 + L.streakStep * math.min(streak, L.streakMax)
end

function Formulas.luck(zone: number, powerLevel: number, overcharge: number, streak: number, event: number?, dimDef: any?): number
	local z = (dimDef or Config.Dimension).zones[zone].luck
	local v = z * Formulas.powerLuck(powerLevel) * overcharge * Formulas.streakMult(streak) * (event or 1)
	return math.min(v, L.luckCap)
end

-- ---------------------------------------------------------------- precision target
-- rng() in [0,1). Returns a target distance (whole metres) that the player can reach without PERFECT,
-- always on the course (before the Barrier); nil once even the weakest launch flies past it.
function Formulas.targetPick(rng: () -> number, strength: number, dimDef: any?): number?
	local T = Config.Target
	local d = dimDef or Config.Dimension
	local reach = Formulas.maxReach(strength)
	local hi = math.min(reach * T.maxFrac, d.length - 60 * d.scale)
	local lo = math.max(reach * T.minFrac, reach * 0.6, d.start + 40 * d.scale)
	if hi - lo < 20 then
		lo = hi - 20
	end
	if lo < reach * 0.58 then
		return nil
	end
	return math.floor(lo + (hi - lo) * rng() + 0.5)
end

function Formulas.targetTolerance(strength: number): number
	return math.max(Config.Target.tolMin, Formulas.maxReach(strength) * Config.Target.tolFrac)
end

function Formulas.targetReward(perSec: number, streak: number): number
	local T = Config.Target
	return math.floor(math.max(T.rewardMin, perSec * T.rewardSeconds) * math.min(math.max(streak, 1), T.streakCap))
end

function Formulas.flightEther(zone: number, dimDef: any?): number
	return 2 * (dimDef or Config.Dimension).incomeMult * (1 + zone)
end

-- species = the creature's id: a creature earns at its own dimension's rate (Anomalies at the
-- rate of the dimension they were found in, passed as dimDef)
function Formulas.income(rarity: string, sizeMult: number, mutationMult: number, species: string?, dimDef: any?): number
	local r = Config.Rarities[Config.RarityIndex[rarity]]
	local c = species and Config.CreatureById[species]
	local d = if c and c.dim and c.dim > 0 then Config.dimDef(c.dim) else (dimDef or Config.Dimension)
	return r.income * sizeMult * mutationMult * d.incomeMult
end

-- where a distance falls on a dimension's course: 0..1 along it, and the course stud (metres along -Z)
-- the shortest landing in a dimension: a weak throw still splashes down just past its entry portal
function Formulas.dimFloor(dimDef: any?): number
	local d = dimDef or Config.Dimension
	return if d.start > 0 then d.start + 12 * d.scale else 0
end

function Formulas.courseFrac(distance: number, dimDef: any?): number
	local d = dimDef or Config.Dimension
	return math.clamp((distance - d.start) / (d.length - d.start), 0, 1)
end

function Formulas.courseStud(distance: number, dimDef: any?): number
	local d = dimDef or Config.Dimension
	return (distance - d.start) / d.scale
end

-- ---------------------------------------------------------------- training (8.1.2, 8.1.3)
function Formulas.plateCost(equipmentId: string, owned: number): number
	local e = Config.EquipmentById[equipmentId]
	local first = math.max(TR.plateFirstMin, e.cost * TR.plateFirstFrac)
	return math.floor(first * TR.plateGrowth ^ owned)
end

-- Strength per rep before Pump and timing.
function Formulas.repBase(equipmentId: string, plates: number): number
	return Config.EquipmentById[equipmentId].str * TR.plateMult ^ plates
end

-- quality: "miss" | "good" | "perfect"
function Formulas.repGain(equipmentId: string, plates: number, pumped: boolean, quality: string): number
	local q = TR.quality[quality] or 1
	local p = if pumped then TR.pumpedMult else TR.tiredMult
	return Formulas.repBase(equipmentId, plates) * p * q
end

-- Rhythm ring: a rep is judged by how far the press is from the end of the ring's 1 s cycle.
function Formulas.repQuality(sinceStart: number): string
	local period = TR.period
	local u = sinceStart % period
	local err = math.min(u, period - u) -- distance to the closing moment (0 or period)
	if err <= TR.perfectWindow then
		return "perfect"
	elseif err <= TR.goodWindow then
		return "good"
	end
	return "miss"
end

-- Pump after regenerating from lastTime to now (+1 every pumpRegenSeconds, capped).
function Formulas.pumpAt(pump: number, lastTime: number, now: number): number
	local regen = math.max(0, now - lastTime) / TR.pumpRegenSeconds
	return math.min(TR.pumpMax, pump + regen)
end

-- ---------------------------------------------------------------- sanctuary (8.2)
-- Cost of the next slot when you have `slots`.
function Formulas.slotCost(slots: number): number
	local S = Config.Sanctuary
	return math.floor(S.slotBaseCost * S.slotGrowth ^ (slots - S.slotsStart))
end

-- Ether earned while offline (server time only). Nothing below the minimum, capped hours, 25 %.
function Formulas.offlineEarnings(perSecond: number, seconds: number): number
	local S = Config.Sanctuary
	if seconds < S.offlineMinSeconds or perSecond <= 0 then
		return 0
	end
	return math.floor(perSecond * math.min(seconds, S.offlineCapSeconds) * S.offlineRate)
end

return Formulas

-- Pure game formulas (GDD 3.2, 3.5, 3.6, 6.5, 10.2). No Roblox APIs: tested with Lune.

local Config = require(script.Parent.Config)

local Formulas = {}

local L = Config.Launch

-- Needle position (0..1) for a time since the charge started: ping-pong 0 -> 1 -> 0.
function Formulas.needle(elapsed: number): number
	local period = 1 / L.cyclesPerSecond
	local u = (math.max(0, elapsed) % period) / period
	return if u < 0.5 then u * 2 else 2 - u * 2
end

function Formulas.motorMax(level: number): number
	return 250 * 1.18 ^ (level - 1)
end

function Formulas.tunerLuck(level: number): number
	return 1 + 0.08 * (level - 1)
end

function Formulas.sweetWidth(stabilizerLevel: number): number
	local u = math.clamp((stabilizerLevel - 1) / 19, 0, 1)
	return L.sweetWidthBase + (L.sweetWidthMax - L.sweetWidthBase) * u
end

function Formulas.upgradeCost(id: string, level: number): number
	for _, u in Config.Upgrades do
		if u.id == id then
			return math.floor(u.baseCost * u.growth ^ (level - 1))
		end
	end
	error("unknown upgrade " .. id)
end

function Formulas.isPerfect(power: number, sweetCenter: number, sweetWidth: number): boolean
	return math.abs(power - sweetCenter) <= sweetWidth / 2
end

function Formulas.distance(power: number, perfect: boolean, motorLevel: number): number
	local d = Formulas.motorMax(motorLevel) * (0.55 + 0.45 * power)
	if perfect then
		d *= L.perfectDistanceBonus
	end
	return d
end

-- Returns zone index (1..5), overcharge multiplier (1..5) and the landing distance on the track.
function Formulas.landing(distance: number): (number, number, number)
	local dim = Config.Dimension
	if distance >= dim.length then
		local over = 1 + math.min(4, math.log(distance / dim.length, 2))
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

function Formulas.luck(zone: number, tunerLevel: number, overcharge: number, streak: number, event: number?): number
	local z = Config.Dimension.zones[zone].luck
	local v = z * Formulas.tunerLuck(tunerLevel) * overcharge * Formulas.streakMult(streak) * (event or 1)
	return math.min(v, L.luckCap)
end

function Formulas.flightEther(zone: number): number
	return 2 * Config.Dimension.incomeMult * (1 + zone)
end

function Formulas.income(rarity: string, sizeMult: number, mutationMult: number): number
	local r = Config.Rarities[Config.RarityIndex[rarity]]
	return r.income * sizeMult * mutationMult * Config.Dimension.incomeMult
end

return Formulas

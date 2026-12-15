-- Server-authoritative rolls (GDD 6.2-6.5). Pure: rng is a function returning a number in [0, 1).
-- Rarity is rolled rarest-first and "your luck divides the 1 in N".

local Config = require(script.Parent.Config)

local Odds = {}

-- Probability of each rarity for a given luck: { [rarityId] = p }
function Odds.rarityTable(luck: number): { [string]: number }
	local t = {}
	local remaining = 1
	for i = #Config.Rarities, 1, -1 do
		local r = Config.Rarities[i]
		if r.oneIn then
			local p = math.min(1, (if r.fixed then 1 else luck) / r.oneIn) * remaining
			t[r.id] = p
			remaining -= p
		end
	end
	t.Uncommon = remaining / 3
	t.Common = remaining * 2 / 3
	return t
end

function Odds.rollRarity(rng: () -> number, luck: number): string
	for i = #Config.Rarities, 1, -1 do
		local r = Config.Rarities[i]
		if r.oneIn and rng() < (if r.fixed then 1 else luck) / r.oneIn then
			return r.id
		end
	end
	return if rng() < 1 / 3 then "Uncommon" else "Common"
end

-- Pity (Config.Pity): pity = { Epic = launches without Epic+, Legendary = launches without Legendary+ }.
-- Returns the (possibly upgraded) rarity and whether pity upgraded it.
function Odds.applyPity(rarity: string, pity: { [string]: number }?): (string, boolean)
	if not pity then
		return rarity, false
	end
	local ri = Config.RarityIndex[rarity]
	for _, id in { "Legendary", "Epic" } do
		local need = Config.Pity[id]
		if need and ri < Config.RarityIndex[id] and (pity[id] or 0) + 1 >= need then
			return id, true
		end
	end
	return rarity, false
end

-- Updates the pity counters after a roll (pure: returns a new table).
function Odds.nextPity(pity: { [string]: number }?, rarity: string): { [string]: number }
	local out = {}
	local ri = Config.RarityIndex[rarity]
	for id in Config.Pity do
		out[id] = if ri >= Config.RarityIndex[id] then 0 else ((pity and pity[id]) or 0) + 1
	end
	return out
end

local function pool(rarity: string, dim: number?): { any }
	local by = dim and Config.CreaturesByDim[dim]
	return (by and by[rarity]) or Config.CreaturesByDim[1][rarity] or Config.CreaturesByRarity[rarity]
end
Odds.pool = pool

function Odds.rollSpecies(rng: () -> number, rarity: string, dim: number?)
	local list = pool(rarity, dim)
	return list[math.clamp(math.floor(rng() * #list) + 1, 1, #list)]
end

-- Returns size entry and its probability (for the "1 in N" display).
function Odds.sizeTable(perfect: boolean): { { id: string, p: number, mult: number, scale: { number } } }
	local bonus = if perfect then Config.PerfectSizeBonus else 1
	local out = {}
	local remaining = 1
	for _, s in Config.Sizes do
		local p = math.min(1, bonus / s.oneIn) * remaining
		table.insert(out, { id = s.id, p = p, mult = s.mult, scale = s.scale })
		remaining -= p
	end
	local n = Config.NormalSize
	table.insert(out, { id = n.id, p = remaining, mult = n.mult, scale = n.scale })
	return out
end

function Odds.rollSize(rng: () -> number, perfect: boolean)
	local bonus = if perfect then Config.PerfectSizeBonus else 1
	local tbl = Odds.sizeTable(perfect)
	for i, s in Config.Sizes do
		if rng() < bonus / s.oneIn then
			local e = tbl[i]
			return e, rng()
		end
	end
	return tbl[#tbl], rng()
end

function Odds.mutationTable(): { { id: string, p: number, mult: number } }
	local out = {}
	local remaining = 1
	for _, m in Config.Mutations do
		local p = remaining / m.oneIn
		table.insert(out, { id = m.id, p = p, mult = m.mult })
		remaining -= p
	end
	table.insert(out, { id = "None", p = remaining, mult = 1 })
	return out
end

function Odds.rollMutation(rng: () -> number)
	local tbl = Odds.mutationTable()
	for i, m in Config.Mutations do
		if rng() < 1 / m.oneIn then
			return tbl[i]
		end
	end
	return tbl[#tbl]
end

-- Full roll for one launch. Returns a plain table the server stores and the client replays.
-- known = the player's bestiary ([species] = entry): a guaranteed (pity) creature is a species of
-- that rarity the player has not discovered yet when one is left, so a guarantee is never a repeat
-- while there is something new to give.
function Odds.rollCreature(rng: () -> number, luck: number, perfect: boolean, force: { [string]: string }?, pity: { [string]: number }?, known: { [string]: any }?, dim: number?)
	local rarity = (force and force.rarity) or Odds.rollRarity(rng, luck)
	local pityHit = false
	if not (force and (force.rarity or force.species)) then
		rarity, pityHit = Odds.applyPity(rarity, pity)
	end
	local species = Odds.rollSpecies(rng, rarity, dim)
	if pityHit and known then
		local missing = {}
		for _, c in pool(rarity, dim) do
			if known[c.id] == nil then
				table.insert(missing, c)
			end
		end
		if #missing > 0 then
			species = missing[math.clamp(math.floor(rng() * #missing) + 1, 1, #missing)]
		end
	end
	if force and force.species then
		species = Config.CreatureById[force.species]
		rarity = species.rarity
	end
	local size, u = Odds.rollSize(rng, perfect)
	if force and force.size then
		for _, e in Odds.sizeTable(perfect) do
			if e.id == force.size then
				size = e
			end
		end
	end
	local mutation = Odds.rollMutation(rng)
	if force and force.mutation then
		for _, e in Odds.mutationTable() do
			if e.id == force.mutation then
				mutation = e
			end
		end
	end
	local scale = size.scale[1] + (size.scale[2] - size.scale[1]) * u
	local pRarity = Odds.rarityTable(luck)[rarity]
	local pSpecies = pRarity / #pool(rarity, dim)
	local p = pSpecies * size.p * mutation.p
	return {
		species = species.id,
		rarity = rarity,
		size = size.id,
		sizeMult = size.mult,
		scale = math.floor(scale * 100 + 0.5) / 100,
		metres = math.floor(species.height * scale * 10 + 0.5) / 10,
		mutation = mutation.id,
		mutationMult = mutation.mult,
		oneIn = math.max(1, math.floor(1 / p + 0.5)),
		pity = pityHit,
	}
end

return Odds

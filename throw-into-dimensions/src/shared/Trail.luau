-- Creature Trail (Creature Adventures prototype, docs/DISENO-variedad.md).
-- A short obstacle run with one of your own creatures. The course is fixed so times compare.
-- Pure module: the course, the run simulation (no Roblox physics), the server checks and the
-- rewards. Client and server share it; tests/run.luau drives it with a bot.
--
-- Track space: s = distance along the trail (0 -> LENGTH), x = sideways (lanes -1, 0, 1),
-- y = height above the trail floor.

local Config = require(script.Parent.Config)

local Trail = {}

Trail.LENGTH = 1000
Trail.LANE = 6 -- studs between lanes
Trail.BASE = 34 -- running speed, the same for every creature and rarity
Trail.DASH_SPEED = 54
Trail.STUMBLE_SPEED = 15
Trail.STUMBLE_TIME = 0.6
Trail.LANE_SPEED = 42
Trail.JUMP_V = 30
Trail.GRAVITY = 95
Trail.GLIDE_H = 8
Trail.GLIDE_RISE = 30
Trail.FALL_PENALTY = 1.2 -- seconds added when you drop into a gap (then you carry on past it)
Trail.HALF_W = 1.4 -- the runner's hit box
Trail.HALF_D = 1.2
Trail.COUNTDOWN = 3

-- Three abilities. Every archetype has one; the run itself is the same for all.
Trail.ABILITIES = {
	dash = { time = 1.0, cooldown = 3.5 },
	smash = { time = 1.3, cooldown = 3.5 },
	glide = { time = 1.8, cooldown = 3.5 },
}
local BY_ARCHETYPE = {
	Biped = "dash",
	Swimmer = "dash",
	Serpent = "dash",
	BigSerpent = "dash",
	Tentacles = "dash",
	Quadruped = "smash",
	BigQuadruped = "smash",
	BigBiped = "smash",
	Crab = "smash",
	Whale = "smash",
	Flyer = "glide",
	Floater = "glide",
	Jelly = "glide",
	Puffer = "glide",
}
Trail.ORDER = { "dash", "smash", "glide" }

function Trail.abilityOf(species: string): string
	local def = Config.CreatureById[species]
	return (def and BY_ARCHETYPE[def.archetype]) or "dash"
end

-- star times (seconds). One star for finishing. A clean run without the ability makes three.
Trail.STARS = { 36, 31 }

function Trail.starsFor(time: number): number
	local n = 1
	for _, limit in Trail.STARS do
		if time <= limit then
			n += 1
		end
	end
	return n
end

-- ---------------------------------------------------------------- the course
local SIZES = {
	log = { d = 2, h = 1.6 },
	rock = { d = 3, h = 5.5, solid = true, breaks = true },
	crate = { d = 3, h = 2.6, solid = true, breaks = true, gems = 3 },
	wall = { d = 2, h = 7, solid = true, breaks = true },
}

local function build()
	local c = { length = Trail.LENGTH, obstacles = {}, gaps = {}, gems = {}, tokens = {}, decor = {} }
	local function ob(kind: string, s: number, lane: number)
		local z = SIZES[kind]
		local o = { id = #c.obstacles + 1, kind = kind, s = s, lane = lane, d = z.d, h = z.h, solid = z.solid == true, breaks = z.breaks == true, gems = z.gems or 0 }
		table.insert(c.obstacles, o)
		return o
	end
	local function row(kind: string, s: number, lanes: { number })
		for _, l in lanes do
			ob(kind, s, l)
		end
	end
	local function gem(s: number, lane: number, y: number?, high: boolean?)
		table.insert(c.gems, { id = #c.gems + 1, s = s, lane = lane, y = y or 1.2, high = high == true })
	end
	local function line(s0: number, s1: number, lane: number, step: number?)
		for s = s0, s1, step or 6 do
			gem(s, lane)
		end
	end
	local function high(s0: number, s1: number, lane: number)
		for s = s0, s1, 5 do
			gem(s, lane, Trail.GLIDE_H + 0.5, true)
		end
	end
	-- an arc of gems that follows a jump taken at s0
	local function arc(s0: number, lane: number)
		for k = 0, 4 do
			local t = (k + 0.5) / 5 * (2 * Trail.JUMP_V / Trail.GRAVITY)
			local y = Trail.JUMP_V * t - 0.5 * Trail.GRAVITY * t * t
			gem(s0 + Trail.BASE * t, lane, math.max(1.2, y))
		end
	end
	local function gap(s: number, d: number)
		table.insert(c.gaps, { id = #c.gaps + 1, s = s, d = d })
	end
	local function token(kind: string, s: number, lane: number, y: number, extra: any?)
		local t = { id = kind, kind = kind, s = s, lane = lane, y = y }
		if extra then
			for k, v in extra do
				t[k] = v
			end
		end
		table.insert(c.tokens, t)
	end
	local ALL = { -1, 0, 1 }

	-- warm-up and the first jump
	line(20, 68, 0)
	row("log", 90, ALL)
	arc(81, 0)
	-- slalom between rocks
	ob("rock", 118, -1)
	line(100, 130, 0)
	ob("rock", 150, 0)
	line(138, 166, 1)
	ob("rock", 182, 1)
	line(172, 202, 0)
	-- first gap, with a row of high gems for gliders
	gap(230, 10)
	arc(223, 0)
	high(224, 250, -1)
	-- crates (smash them for the gems inside) and logs
	ob("crate", 280, 0)
	row("log", 280, { -1, 1 })
	line(290, 310, -1)
	line(290, 310, 1)
	high(298, 330, 0)
	ob("crate", 322, -1)
	ob("crate", 338, 1)
	-- the cracked wall: smash it for the token behind
	local wall = ob("wall", 380, 1)
	token("smash", 389, 1, 1.5, { wall = wall.id })
	ob("rock", 396, 0)
	line(372, 402, -1)
	-- log row, then two rock pairs that send you across
	row("log", 430, ALL)
	arc(421, 1)
	line(444, 468, 1)
	row("rock", 466, { -1, 0 })
	row("rock", 500, { 0, 1 })
	line(478, 512, -1)
	-- the long gap
	gap(540, 12)
	arc(533, 1)
	high(528, 568, 0)
	-- the ledge: only a glide reaches the token above the rocks
	row("rock", 612, { -1, 1 })
	line(596, 626, 0)
	token("glide", 612, 0, Trail.GLIDE_H + 1)
	-- crate field
	ob("crate", 660, 0)
	line(648, 680, 1)
	row("crate", 692, { -1, 1 })
	line(686, 712, 0)
	ob("crate", 722, 0)
	row("log", 722, { -1, 1 })
	line(728, 742, -1)
	ob("crate", 752, 1)
	ob("rock", 752, -1)
	-- the swift gate: it lets you through only at a dash
	table.insert(c.decor, { kind = "gate", s = 800, lane = -1 })
	token("dash", 806, -1, 1.5)
	line(788, 818, 0)
	-- final stretch
	row("log", 850, ALL)
	arc(841, 0)
	gap(890, 10)
	arc(883, 0)
	high(884, 908, 1)
	ob("rock", 936, 0)
	line(922, 958, -1)
	line(922, 958, 1)
	line(964, 994, 0)
	table.sort(c.obstacles, function(a, b)
		return a.s < b.s
	end)
	for i, o in c.obstacles do
		o.id = i
	end
	for _, t in c.tokens do
		if t.wall then
			for _, o in c.obstacles do
				if o.kind == "wall" then
					t.wall = o.id
				end
			end
		end
	end
	return c
end

Trail.course = build()

-- gems a creature with this ability can reach: high rows need a glide, crates need a smash
function Trail.maxGems(ability: string): number
	local n = 0
	for _, g in Trail.course.gems do
		if not g.high or ability == "glide" then
			n += 1
		end
	end
	if ability == "smash" then
		for _, o in Trail.course.obstacles do
			n += o.gems
		end
	end
	return n
end

-- the fastest time the rules allow (dashing every time the ability is ready), with a margin
function Trail.minTime(ability: string): number
	local speed = Trail.BASE
	if ability == "dash" then
		local a = Trail.ABILITIES.dash
		speed += (Trail.DASH_SPEED - Trail.BASE) * a.time / (a.time + a.cooldown)
	end
	return Trail.LENGTH / speed * 0.95
end

-- ---------------------------------------------------------------- the run
function Trail.new(ability: string)
	return {
		ability = ability,
		s = 0,
		x = 0,
		lane = 0,
		y = 0,
		vy = 0,
		t = 0,
		abilityT = 0, -- time left on the active ability
		cooldown = 0,
		stumbleT = 0,
		falling = false,
		grounded = true,
		got = {}, -- gem ids
		crateGems = 0,
		broken = {}, -- obstacle ids
		hit = {}, -- obstacle ids already bumped
		tokens = {}, -- kind -> true
		bumps = 0,
		falls = 0,
		finished = false,
	}
end

function Trail.move(st, dir: number)
	if not st.finished then
		st.lane = math.clamp(st.lane + dir, -1, 1)
	end
end

function Trail.jump(st): boolean
	if st.finished or not st.grounded or st.falling then
		return false
	end
	st.vy = Trail.JUMP_V
	st.grounded = false
	return true
end

function Trail.useAbility(st): boolean
	if st.finished or st.cooldown > 0 or st.abilityT > 0 then
		return false
	end
	st.abilityT = Trail.ABILITIES[st.ability].time
	if st.ability == "glide" then
		st.grounded = false
		st.falling = false
		st.vy = 0
	end
	return true
end

function Trail.active(st, kind: string): boolean
	return st.ability == kind and st.abilityT > 0
end

function Trail.gemCount(st): number
	local n = st.crateGems
	for _ in st.got do
		n += 1
	end
	return n
end

local function overGap(s: number)
	for _, g in Trail.course.gaps do
		if s > g.s and s < g.s + g.d then
			return g
		end
	end
	return nil
end
Trail.overGap = overGap

local function blocked(lane: number, s: number, ahead: number): boolean
	for _, o in Trail.course.obstacles do
		if o.solid and o.lane == lane and o.s + o.d > s - 2 and o.s - o.d < s + ahead then
			return true
		end
	end
	return false
end
Trail.blocked = blocked

-- After bumping something solid you are nudged into the closest open lane.
local function nudge(st)
	local options = if st.lane == 0 then { -1, 1 } else { 0, -st.lane }
	for _, l in options do
		if not blocked(l, st.s, 8) then
			st.lane = l
			return
		end
	end
	st.lane = options[1]
end

-- Advance the run by dt. Returns a list of events for the client: { kind, id? }.
function Trail.step(st, dt: number)
	local ev = {}
	if st.finished then
		return ev
	end
	st.t += dt
	-- timers
	local wasActive = st.abilityT > 0
	st.abilityT = math.max(0, st.abilityT - dt)
	if wasActive and st.abilityT <= 0 then
		st.cooldown = Trail.ABILITIES[st.ability].cooldown
		table.insert(ev, { "abilityEnd" })
	elseif st.abilityT <= 0 then
		st.cooldown = math.max(0, st.cooldown - dt)
	end
	st.stumbleT = math.max(0, st.stumbleT - dt)
	-- forward
	local speed = if st.stumbleT > 0 then Trail.STUMBLE_SPEED elseif Trail.active(st, "dash") then Trail.DASH_SPEED else Trail.BASE
	st.s += speed * dt
	-- sideways
	local tx = st.lane * Trail.LANE
	local dx = tx - st.x
	local stepX = Trail.LANE_SPEED * dt
	st.x = if math.abs(dx) <= stepX then tx else st.x + math.sign(dx) * stepX
	-- up and down
	if Trail.active(st, "glide") then
		st.y = math.min(Trail.GLIDE_H, st.y + Trail.GLIDE_RISE * dt)
		st.vy = 0
	elseif not st.grounded then
		st.vy -= Trail.GRAVITY * dt
		st.y += st.vy * dt
		if st.y <= 0 then
			if st.falling or overGap(st.s) then
				st.falling = true
				if st.y < -4 then
					local g = overGap(st.s)
					local past = 0
					for _, gg in Trail.course.gaps do
						if gg.s < st.s + 1 then
							past = math.max(past, gg.s + gg.d)
						end
					end
					st.s = math.max(st.s, if g then g.s + g.d + 0.5 else past + 0.5)
					st.y, st.vy = 0, 0
					st.falling, st.grounded = false, true
					st.t += Trail.FALL_PENALTY
					st.stumbleT = 0.4
					st.falls += 1
					table.insert(ev, { "fall" })
				end
			else
				st.y, st.vy = 0, 0
				st.grounded = true
				table.insert(ev, { "land" })
			end
		end
	elseif overGap(st.s) then
		st.grounded = false -- ran off the edge
		st.vy = 0
	end
	-- obstacles
	for _, o in Trail.course.obstacles do
		if o.s - o.d > st.s + 3 then
			break
		end
		if not st.broken[o.id] and not st.hit[o.id] and math.abs(o.s - st.s) < o.d / 2 + Trail.HALF_D and math.abs(o.lane * Trail.LANE - st.x) < 2.4 + Trail.HALF_W and st.y < o.h then
			if o.breaks and Trail.active(st, "smash") then
				st.broken[o.id] = true
				st.crateGems += o.gems
				table.insert(ev, { "break", o.id })
			elseif o.kind == "log" and Trail.active(st, "dash") then
				st.hit[o.id] = true
				table.insert(ev, { "vault", o.id })
			else
				st.hit[o.id] = true
				st.stumbleT = Trail.STUMBLE_TIME
				st.bumps += 1
				if o.solid then
					nudge(st)
				end
				table.insert(ev, { "bump", o.id })
			end
		end
	end
	-- gems
	for _, g in Trail.course.gems do
		if not st.got[g.id] and math.abs(g.s - st.s) < 1.8 and math.abs(g.lane * Trail.LANE - st.x) < 2.4 and math.abs(g.y - (st.y + 1)) < 2.4 then
			st.got[g.id] = true
			table.insert(ev, { "gem", g.id })
		end
	end
	-- tokens
	for _, k in Trail.course.tokens do
		if not st.tokens[k.kind] and k.kind == st.ability and math.abs(k.s - st.s) < 2.2 and math.abs(k.lane * Trail.LANE - st.x) < 2.6 and math.abs(k.y - (st.y + 1)) < 2.8 then
			local ok = (k.kind == "smash" and st.broken[k.wall] == true) or (k.kind == "glide" and Trail.active(st, "glide")) or (k.kind == "dash" and Trail.active(st, "dash"))
			if ok then
				st.tokens[k.kind] = true
				table.insert(ev, { "token", k.kind })
			end
		end
	end
	if st.s >= Trail.LENGTH then
		st.finished = true
		table.insert(ev, { "finish" })
	end
	return ev
end

-- ---------------------------------------------------------------- server checks and rewards
-- result = { time, gems, tokens = { kind, ... } }. elapsed = server seconds since the run began.
function Trail.validate(result: any, ability: string, elapsed: number): (boolean, string?)
	if type(result) ~= "table" or type(result.time) ~= "number" or type(result.gems) ~= "number" then
		return false, "shape"
	end
	if result.time ~= result.time or result.time < Trail.minTime(ability) or result.time > 900 then
		return false, "time"
	end
	if elapsed + 2 < result.time + Trail.COUNTDOWN then
		return false, "clock"
	end
	if result.gems < 0 or result.gems > Trail.maxGems(ability) or math.floor(result.gems) ~= result.gems then
		return false, "gems"
	end
	if result.tokens ~= nil then
		if type(result.tokens) ~= "table" or #result.tokens > 1 then
			return false, "tokens"
		end
		for _, k in result.tokens do
			if k ~= ability then
				return false, "tokens"
			end
		end
	end
	return true
end

-- Every reward is fixed and shown before you run. It scales with your Ether per second so it
-- stays worth a run all game long.
function Trail.unit(perSec: number): number
	return math.max(2, perSec or 0)
end

function Trail.rates(perSec: number)
	local u = Trail.unit(perSec)
	return {
		finish = math.floor(math.max(40, u * 30)),
		gem = math.max(1, math.floor(u * 0.35 + 0.5)),
		token = math.floor(math.max(300, u * 180)),
		star = math.floor(math.max(100, u * 60)),
		best = math.floor(math.max(50, u * 20)),
	}
end

function Trail.rewards(perSec: number, gems: number, newTokens: number, newStars: number, improved: boolean)
	local r = Trail.rates(perSec)
	local out = {
		finish = r.finish,
		gems = r.gem * gems,
		tokens = r.token * newTokens,
		stars = r.star * newStars,
		best = if improved then r.best else 0,
	}
	out.total = out.finish + out.gems + out.tokens + out.stars + out.best
	return out
end

return Trail

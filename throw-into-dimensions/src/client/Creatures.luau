-- Spawns voxel creatures, animates them procedurally (Motor6D.Transform) and applies mutations.
-- Only near, visible creatures are animated (GDD 6.8).

local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Voxel = require(Shared.Voxel)
local Config = require(Shared.Config)
local Models = require(Shared.Generated.CreatureModels)
local FarModels = require(Shared.Generated.CreatureModelsFar)

local Creatures = {}

type Entry = {
	model: Model,
	motors: { [string]: Motor6D },
	archetype: string,
	species: string,
	phase: number,
	mode: string, -- "idle" | "roar" | "walk" | "hop"
	ghosts: { Model }?,
	prism: { { part: BasePart, h: number, s: number, v: number } }?,
	auraLight: PointLight?,
	modeStart: number?,
}

local live: { [Model]: Entry } = {}

-- Cinematic and Audio are loaded lazily (offline pose tools load this module without them)
local mods: any = nil
local function fx(): any
	if mods == nil then
		local okC, C = pcall(require, script.Parent.Cinematic)
		local okA, A = pcall(require, script.Parent.Audio)
		mods = { C = if okC then C else nil, A = if okA then A else nil }
	end
	return mods
end

-- height in studs as it is shown right now (models are rescaled in the reveal)
local function shownHeight(model: Model): number
	local h = (model:GetAttribute("Height") :: number?) or 3
	local ok, sc = pcall(function()
		return model:GetScale()
	end)
	return h * (if ok and type(sc) == "number" then sc else 1)
end

local DUST = Color3.fromRGB(196, 182, 156)

local function motorsOf(model: Model)
	local m = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			m[d.Name] = d
		end
	end
	return m
end

-- Build a creature model at a given visual scale. Not parented.
function Creatures.build(species: string, scale: number): Model
	local data = Models[species]
	assert(data, "no model for " .. species)
	local model = Voxel.build(data, scale, species)
	model:SetAttribute("Species", species)
	return model
end

-- Distance copy of a creature (voxels twice as big, one rig group, about a fifth of the Parts).
-- Used on plots seen from afar; nil if the species has none.
function Creatures.buildFar(species: string, scale: number): Model?
	local data = FarModels[species]
	if not data then
		return nil
	end
	local model = Voxel.build(data, scale, species)
	model:SetAttribute("Species", species)
	return model
end

-- Parent a registered creature together with its Echo ghosts (they live beside the model).
function Creatures.setParent(model: Model, parent: Instance?)
	model.Parent = parent
	local e = live[model]
	if e and e.ghosts then
		for _, g in e.ghosts do
			g.Parent = parent
		end
	end
end

function Creatures.register(model: Model, mode: string?)
	local species = model:GetAttribute("Species")
	local def = Config.CreatureById[species]
	live[model] = {
		model = model,
		motors = motorsOf(model),
		archetype = if def then def.archetype else "Capsule",
		species = species or "",
		phase = math.random() * 10,
		mode = mode or "idle",
	}
	model.Destroying:Connect(function()
		local e = live[model]
		if e and e.ghosts then
			for _, g in e.ghosts do
				g:Destroy()
			end
		end
		live[model] = nil
	end)
end

-- tools/voxel/pose_dump.luau reads the live entry to pose creatures offline
function Creatures._entry(model: Model): any
	return live[model]
end

function Creatures.setMode(model: Model, mode: string)
	local e = live[model]
	if e then
		local was = e.mode
		e.mode = mode
		e.modeStart = os.clock()
		-- a big creature's roar shakes the camera and lifts dust around its feet
		if mode == "roar" and was ~= "roar" then
			local hw = shownHeight(model)
			local f = fx()
			if hw >= 8 and f.C then
				local at = model:GetPivot().Position
				task.delay(0.3, function() -- after the wind-up
					if model.Parent then
						f.C.rumble(at, math.min(1.4, hw * 0.06), 0.8)
						f.C.dust(at, DUST, math.floor(10 + hw), hw * 0.14)
					end
				end)
			end
		end
	end
end

-- ---------------------------------------------------------------- rarity aura (Epic and above)
-- Epic: soft sparkles and a glow. Legendary: rising embers and a brighter glow.
-- Mythic: an aurora halo, glow and a light outline. Colour = rarity colour.
function Creatures.aura(model: Model, rarity: string)
	local ri = Config.RarityIndex[rarity] or 1
	if ri < Config.RarityIndex.Epic then
		return
	end
	local root = model.PrimaryPart :: BasePart
	local h = (model:GetAttribute("Height") :: number?) or 3
	local rc = Config.Rarities[ri].color
	local color = Color3.fromRGB(rc[1], rc[2], rc[3])
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = math.clamp(h * 2.2, 8, 40)
	light.Brightness = if ri >= 5 then 2.2 else 1.3
	light.Shadows = false
	light.Parent = root
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(0, h * 0.45, 0)
	a.Parent = root
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	pe.LightEmission = 0.8
	pe.Rate = if ri >= 5 then 14 else 7
	pe.Lifetime = NumberRange.new(1.2, 2.2)
	pe.Speed = NumberRange.new(0.6, 1.6)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = Vector3.new(0, if ri >= 5 then 2.5 else 0.6, 0)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12 * math.max(1, h * 0.25)), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.1, 1)
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.Parent = a
	if ri >= Config.RarityIndex.Legendary then
		local ember = Instance.new("ParticleEmitter")
		ember.Color = ColorSequence.new(Color3.fromRGB(255, 230, 150), color)
		ember.LightEmission = 1
		ember.Rate = 5
		ember.Lifetime = NumberRange.new(1.5, 2.5)
		ember.Speed = NumberRange.new(1, 2)
		ember.SpreadAngle = Vector2.new(25, 25)
		ember.EmissionDirection = Enum.NormalId.Top
		ember.Size = NumberSequence.new(0.18 * math.max(1, h * 0.2), 0)
		ember.Parent = a
	end
	if rarity == "Anomaly" then
		-- glitch outline that flickers between cyan and magenta
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 0.92
		hl.FillColor = Color3.fromRGB(255, 40, 200)
		hl.OutlineColor = color
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = model
		task.spawn(function()
			while hl.Parent do
				hl.OutlineColor = if math.random() < 0.5 then Color3.fromRGB(60, 255, 220) else Color3.fromRGB(255, 40, 200)
				hl.OutlineTransparency = if math.random() < 0.15 then 1 else 0.1
				task.wait(0.06 + math.random() * 0.25)
			end
		end)
	elseif ri >= Config.RarityIndex.Mythic then
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 1
		hl.OutlineColor = color
		hl.OutlineTransparency = 0.35
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = model
	end
	local e = live[model]
	if e then
		e.auraLight = light
	end
end

-- ---------------------------------------------------------------- mutations (GDD 6.4)
local function lum(c: Color3)
	return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
end

function Creatures.silhouette(model: Model, on: boolean)
	for _, p in Voxel.parts(model) do
		if on then
			if p:GetAttribute("C") == nil then
				p:SetAttribute("C", p.Color)
				p:SetAttribute("M", p.Material.Name)
			end
			p.Color = Color3.fromRGB(12, 10, 20)
			p.Material = Enum.Material.SmoothPlastic
		else
			local c = p:GetAttribute("C")
			if c then
				p.Color = c
				p.Material = (Enum.Material :: any)[p:GetAttribute("M")]
			end
		end
	end
end

function Creatures.applyMutation(model: Model, mutation: string)
	local e = live[model]
	local parts = Voxel.parts(model)
	local root = model.PrimaryPart :: BasePart
	if mutation == "Aureate" then
		for _, p in parts do
			if p.Material ~= Enum.Material.Neon and p.Material ~= Enum.Material.Glass then
				local l = lum(p.Color)
				p.Color = Color3.fromRGB(255, 196, 60):Lerp(Color3.fromRGB(255, 245, 190), l * 0.8)
				p.Material = Enum.Material.Metal
				p.Reflectance = 0.12
			end
		end
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = Color3.fromRGB(255, 230, 120)
		sp.Parent = root
	elseif mutation == "Inverted" then
		for _, p in parts do
			local c = p.Color
			p.Color = Color3.new(1 - c.R, 1 - c.G, 1 - c.B)
		end
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineColor = Color3.fromRGB(255, 255, 255)
		h.OutlineTransparency = 0
		h.Parent = model
	elseif mutation == "Prism" then
		if e then
			e.prism = {}
			for _, p in parts do
				local h, s, v = p.Color:ToHSV()
				table.insert(e.prism :: any, { part = p, h = h, s = math.max(s, 0.65), v = math.max(v, 0.75) })
			end
		end
	elseif mutation == "Echo" then
		if e then
			e.ghosts = {}
			for _ = 1, 2 do
				local g = model:Clone()
				for _, d in g:GetDescendants() do
					if d:IsA("BasePart") and d.Name == "V" then
						d.Material = Enum.Material.ForceField
						d.Color = Color3.fromRGB(150, 220, 255)
					elseif d:IsA("Highlight") or d:IsA("Sparkles") then
						d:Destroy()
					end
				end
				g.Parent = model.Parent
				table.insert(e.ghosts :: any, g)
			end
		end
	elseif mutation == "Rift" then
		-- body floats in pieces held by void cracks
		for name, m in motorsOf(model) do
			local off = m.C0.Position
			if off.Magnitude > 0.01 then
				m.C0 = m.C0 + off.Unit * (model:GetAttribute("Height") :: number) * 0.12
			end
			if name == "body" then
				m.C0 = m.C0 + Vector3.new(0, (model:GetAttribute("Height") :: number) * 0.15, 0)
			end
		end
		for _, p in parts do
			p.Color = p.Color:Lerp(Color3.fromRGB(30, 10, 40), 0.35)
		end
		local h = Instance.new("Highlight")
		h.FillColor = Color3.fromRGB(255, 40, 200)
		h.FillTransparency = 0.85
		h.OutlineColor = Color3.fromRGB(255, 60, 220)
		h.Parent = model
		local pe = Instance.new("ParticleEmitter")
		pe.Rate = 25
		pe.Lifetime = NumberRange.new(1, 2)
		pe.Speed = NumberRange.new(1, 3)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Color = ColorSequence.new(Color3.fromRGB(20, 0, 30), Color3.fromRGB(255, 40, 200))
		pe.Size = NumberSequence.new(0.6, 0)
		pe.Parent = root
	end
end

-- ---------------------------------------------------------------- procedural animation
local function rot(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

-- 0 -> 1 -> 0 bump over [a, b] of a repeating cycle (smooth in and out)
local function bump(x: number, a: number, b: number): number
	if x <= a or x >= b then
		return 0
	end
	return math.sin((x - a) / (b - a) * math.pi) ^ 2
end

-- ---------------------------------------------------------------- species style
-- The shared gaits are the base; every species bends them its own way:
--   gait (stride speed), bounce, sway (side roll), head and tail (motion size), lean (body pitch,
--   + = chest up), crouch (height of the body, share of its height), headPitch (resting head angle),
--   voice (pitch of its calls).
local STYLE = {
	Chomplet = { gait = 1.25, bounce = 1.9, sway = 0.7, head = 1.4, tail = 1.8, lean = 5, crouch = 0, headPitch = 6, voice = 1.45 },
	Mossback = { gait = 0.6, bounce = 0.5, sway = 1.7, head = 0.5, tail = 0.5, lean = 0, crouch = -0.03, headPitch = -9, voice = 0.75 },
	Pebblebeak = { gait = 1.15, bounce = 0.9, sway = 0.4, head = 1, tail = 1.3, lean = -8, crouch = 0, headPitch = 0, voice = 1.7, peck = true },
	Trikoko = { gait = 0.95, bounce = 0.8, sway = 0.9, head = 0.7, tail = 0.8, lean = -3, crouch = 0, headPitch = -10, voice = 0.95 },
	["Ptero-Pip"] = { gait = 1.1, bounce = 1, sway = 1, head = 1.2, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 1.9 },
	Spinosnap = { gait = 0.9, bounce = 0.5, sway = 0.6, head = 0.6, tail = 1.7, lean = -6, crouch = -0.04, headPitch = -6, voice = 0.85 },
	Thunderhorn = { gait = 0.85, bounce = 0.7, sway = 1.1, head = 0.8, tail = 0.9, lean = 0, crouch = 0, headPitch = -4, voice = 0.7 },
	Prismaback = { gait = 1, bounce = 0.9, sway = 0.8, head = 1.2, tail = 1, lean = 0, crouch = 0, headPitch = 2, voice = 1.2 },
	Volcanorex = { gait = 0.85, bounce = 1.1, sway = 1.4, head = 1.1, tail = 1.3, lean = 4, crouch = 0, headPitch = 4, voice = 0.55 },
	Brontowhisper = { gait = 0.8, bounce = 0.8, sway = 1.2, head = 0.6, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 0.45 },
	Barnacrab = { gait = 1, bounce = 1, sway = 1, head = 1, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 1.35 },
	Puffcannon = { gait = 1, bounce = 1, sway = 1, head = 1, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 1.75 },
	Gullbeard = { gait = 0.9, bounce = 1, sway = 1, head = 1.2, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 1.55 },
	Sharkhook = { gait = 1, bounce = 1, sway = 1, head = 1, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 1.05 },
	Lanternjelly = { gait = 1, bounce = 1, sway = 1, head = 1, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 1.5 },
	["Anchor Turtle"] = { gait = 0.55, bounce = 0.4, sway = 1.5, head = 0.5, tail = 0.6, lean = 0, crouch = -0.02, headPitch = -4, voice = 0.65 },
	Sirenfish = { gait = 1, bounce = 1, sway = 1, head = 1, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 1.25 },
	Bonewhale = { gait = 1, bounce = 1, sway = 1, head = 1, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 0.42 },
	Inkmaw = { gait = 1, bounce = 1, sway = 1, head = 1, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 0.62 },
	["Maelstrom Serpent"] = { gait = 1, bounce = 1, sway = 1, head = 1, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 0.36 },
}
local PLAIN = { gait = 1, bounce = 1, sway = 1, head = 1, tail = 1, lean = 0, crouch = 0, headPitch = 0, voice = 1 }
local function styleOf(species: string): any
	return STYLE[species] or PLAIN
end
Creatures.STYLE = STYLE

-- pitch multiplier of a species' calls (roars, chirps)
function Creatures.voice(species: string): number
	return styleOf(species).voice
end

local function put(m: { [string]: Motor6D }, name: string, cf: CFrame, k: number?)
	local mo = m[name]
	if mo then
		mo.Transform = mo.Transform:Lerp(cf, k or 0.35)
	end
end

-- Per-species personality for the big creatures: shape and motion, not only colour.
-- Positive pitch lifts the front of a part; runs after the generic rig and overrides it.
local function personality(e: Entry, m: { [string]: Motor6D }, tt: number, roar: boolean, walk: boolean)
	local sp = e.species
	local idle = not roar and not walk
	local h = (e.model:GetAttribute("Height") :: number?) or 3
	if sp == "Chomplet" then
		-- hyper: tail never stops, and every few seconds two excited hops with a snap of the jaws
		if idle then
			local c = tt % 4.6
			local hop = bump(c, 3.1, 3.5) + bump(c, 3.6, 4)
			put(m, "body", CFrame.new(0, hop * 0.14 * h, 0) * rot(6 * hop, 0, 0), 0.6)
			put(m, "armR", rot(-60 * hop, 0, 0), 0.6)
			put(m, "armL", rot(-60 * hop, 0, 0), 0.6)
			put(m, "jaw", rot(-22 * bump(c, 3.4, 3.7), 0, 0), 0.7)
			put(m, "tail", rot(8, math.sin(tt * 15) * 24, 0), 0.6)
		end
	elseif sp == "Mossback" then
		-- sleepy: a long yawn, then it nods off little by little and wakes with a start
		if idle then
			local c = tt % 11
			local yawn = bump(c, 0.8, 3.2)
			local nod = if c > 5 and c < 9.4 then ((c - 5) / 4.4) ^ 2 else 0
			local start = bump(c, 9.4, 9.9)
			put(m, "head", rot(26 * yawn - 26 * nod + 12 * start, math.sin(tt * 0.5) * 6 * (1 - nod), 0), 0.3)
			put(m, "body", CFrame.new(0, -0.02 * h * nod, 0) * rot(4 * yawn, 0, 0), 0.3)
		end
	elseif sp == "Pebblebeak" then
		-- curious bird: the head jumps between positions (never a smooth turn) and pecks at the ground
		if idle and not e.lookAt then
			local k = math.floor(tt / 0.85)
			local yaw = math.noise(k * 1.7, e.phase) * 90
			local roll = math.noise(k * 2.3, e.phase + 4) * 36
			local c = tt % 6.5
			local peck = bump(c, 4.6, 4.9) + bump(c, 5.0, 5.3)
			put(m, "head", rot(-40 * peck, yaw * (1 - peck), roll * (1 - peck)), 0.75)
			put(m, "body", rot(-12 * peck, 0, 0), 0.5)
		end
	elseif sp == "Trikoko" then
		-- stubborn: scrapes the ground with a front foot, snorts with a head shake, lowers its horns
		if idle then
			local c = tt % 7.5
			local scrape = bump(c, 3.8, 5.6)
			local shake = bump(c, 5.6, 6.3)
			put(m, "legFR", rot(math.sin(tt * 13) * 32 * scrape, 0, 0), 0.7)
			put(m, "head", rot(-18 * (scrape + shake * 0.6), math.sin(tt * 24) * 16 * shake, 0), 0.6)
			put(m, "body", rot(-4 * scrape, 0, 0), 0.4)
		end
	elseif sp == "Ptero-Pip" then
		-- preens on the ground: a big wing stretch, then the head tucked under one wing
		if idle then
			local c = tt % 9
			local stretch = bump(c, 2, 3)
			local preen = bump(c, 5, 7)
			put(m, "wingR", rot(0, 0, 34 + 60 * stretch + 30 * preen), 0.5)
			put(m, "wingL", rot(0, 0, -34 - 60 * stretch), 0.5)
			put(m, "head", rot(-14 * preen + math.sin(tt * 9) * 4 * preen, 70 * preen, 0), 0.5)
		end
	elseif sp == "Spinosnap" then
		-- predator: low and still, the tail lashes slowly, it sniffs, and snaps its jaws at nothing
		if idle then
			local c = tt % 6.2
			local sniff = bump(c, 1.5, 3)
			local snap = bump(c, 5.3, 5.6)
			put(m, "tail", rot(0, math.sin(tt * 0.9) * 26, 0), 0.4)
			put(m, "head", rot(math.sin(tt * 16) * 3 * sniff + 8 * snap, math.sin(tt * 0.6) * 10, 0), 0.5)
			put(m, "jaw", rot(-34 * snap, 0, 0), 0.8)
			put(m, "sail", rot(0, 0, math.sin(tt * 1.4) * 3), 0.4)
		end
	elseif sp == "Thunderhorn" then
		-- protector: the shield-frill crackles; every few seconds it lowers its head and flares the frill
		local guard = if idle then bump(tt % 7, 4.2, 6.4) else 0
		if m.frill then
			local flare = if roar then 16 + math.sin(tt * 22) * 4 else guard * 14
			m.frill.Transform = rot(flare + math.sin(tt * 3.1) * 1.5, 0, math.sin(tt * 17) * guard * 2)
		end
		if guard > 0 then
			if m.head then
				m.head.Transform = rot(-18 * guard, math.sin(tt * 0.9) * 10 * (1 - guard), 0)
			end
			if m.body then
				m.body.Transform = m.body.Transform * CFrame.new(0, -0.03 * guard * h, 0)
			end
			for _, s in { "R", "L" } do
				if m["legF" .. s] then
					m["legF" .. s].Transform = rot(-10 * guard, 0, 0)
				end
			end
		end
	elseif sp == "Prismaback" then
		-- shy: now and then it ducks its head and peeks out from behind its plates, which shimmer and rise
		local hide = if idle then bump(tt % 9, 5, 8.4) else 0
		local peek = math.sin(tt * 2.6) * hide
		if m.head then
			m.head.Transform = rot(-24 * hide + math.sin(tt * 1.3) * 4 * (1 - hide), 28 * peek, 0)
		end
		if m.plates then
			m.plates.Transform = CFrame.new(0, h * 0.04 * hide, 0) * rot(0, 0, math.sin(tt * 1.7) * (2 + 3 * hide))
		end
		if m.tail and hide > 0 then
			m.tail.Transform = rot(0, math.sin(tt * 1.2) * 6 + 18 * hide, 0)
		end
	elseif sp == "Volcanorex" then
		-- proud: chest out, a slow head toss and a ground-shaking stomp
		local toss = if idle then bump(tt % 8, 4.5, 6.5) else 0
		local stomp = if idle then bump(tt % 8, 6.6, 7.6) else 0
		if toss > 0 or stomp > 0 then
			if m.body then
				m.body.Transform = CFrame.new(0, -stomp * 0.03 * h, 0) * rot(7 * toss, 0, 0)
			end
			if m.head then
				m.head.Transform = rot(14 * toss, math.sin((tt % 8 - 4.5) * math.pi) * 22 * toss, 0)
			end
			if m.jaw then
				m.jaw.Transform = rot(-14 * toss, 0, 0)
			end
			if m.legR then
				m.legR.Transform = rot(-28 * stomp, 0, 0)
			end
			for _, s in { "R", "L" } do
				if m["arm" .. s] then
					m["arm" .. s].Transform = rot(-20 * toss, 0, 0)
				end
			end
		end
	elseif sp == "Anchor Turtle" then
		-- wise and unhurried: the anchor on its back swings with every step; it nods slowly, chewing on a thought
		local cyc = (e :: any).cyc
		put(m, "anchor", rot(0, 0, if cyc then math.sin(cyc) * 12 else math.sin(tt * 0.8) * 3), 0.4)
		if idle then
			local nod = bump(tt % 10, 6, 8.5)
			put(m, "head", rot(-10 * nod + math.sin(tt * 0.7) * 3, math.sin(tt * 0.4) * 10, 0), 0.3)
			put(m, "jaw", rot(-math.max(0, math.sin(tt * 3)) * 5 * nod, 0, 0), 0.4)
		end
	elseif sp == "Gullbeard" then
		-- a thief on the lookout: quick glances left and right, the head ducks when it struts
		if idle and not e.lookAt then
			local k = math.floor(tt / 0.7)
			put(m, "head", rot(math.sin(tt * 1.2) * 4, math.noise(k * 1.9, e.phase) * 80, 0), 0.75)
		end
	elseif sp == "Brontowhisper" then
		-- serene: slow wide neck sway, the head stays level, the aurora mane waves like a curtain
		local slow = tt * 0.45
		if m.neck and not roar then
			m.neck.Transform = rot(math.sin(slow * 0.7) * 5, math.sin(slow) * 14, math.sin(slow) * -3)
		end
		if m.head and not roar then
			m.head.Transform = rot(math.sin(slow * 0.7 + 1) * -4, math.sin(slow - 0.6) * -8, 0)
		end
		if m.mane then
			m.mane.Transform = rot(0, 0, math.sin(tt * 1.3) * 6 + math.sin(tt * 2.9) * 2)
		end
		if m.tail and idle then
			m.tail.Transform = rot(math.sin(slow * 1.3) * 3, math.sin(slow * 1.1 + 2) * 16, 0)
		end
	end
end

-- ---------------------------------------------------------------- v0.4.1 behaviour animation
-- Every rigged creature is animated joint by joint (never as one rigid block). Modes:
--   idle, walk, run, hop, roar, look (react to the player), sit, lie, sleep, eat, shake,
--   act (the species' own signature action, see ACTS)
-- Gaits by archetype: bipeds swing legs with counter-swinging arms; quadrupeds walk with diagonal
-- pairs and gallop with front/back pairs; the flyer flaps, glides and banks in the air.
-- Joints ease toward their pose (smooth transitions between modes).

-- signature action lengths (seconds); Sanctuary and Reveal read them
local ACTS = {
	Chomplet = 2.4,
	Mossback = 5,
	Pebblebeak = 3.4,
	Trikoko = 2.8,
	["Ptero-Pip"] = 4.6,
	Spinosnap = 3.2,
	Thunderhorn = 3,
	Prismaback = 3.4,
	Volcanorex = 3.8,
	Brontowhisper = 5.6,
	["The Watcher"] = 4.2,
}
Creatures.ACTS = ACTS

function Creatures.actLength(species: string): number
	return ACTS[species] or 0
end

function Creatures.lookAt(model: Model, pos: Vector3?)
	local e = live[model]
	if e then
		(e :: any).lookAt = pos
	end
end

local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- 0 -> 1 over [a, a+fade], 1 until b-fade, -> 0 at b (for phases inside an action)
local function window(s: number, a: number, b: number, fade: number?): number
	local f = fade or 0.25
	if s <= a or s >= b then
		return 0
	end
	return math.min(ease((s - a) / f), ease((b - s) / f))
end

local function set(m: { [string]: Motor6D }, name: string, cf: CFrame, k: number?)
	local mo = m[name]
	if mo then
		mo.Transform = mo.Transform:Lerp(cf, k or 0.35)
	end
end

-- small props created the first time an action needs them (parented to the model, destroyed with it)
local function prop(e: any, key: string, make: () -> Instance): any
	e.props = e.props or {}
	local p = e.props[key]
	if not p or not p.Parent then
		p = make()
		e.props[key] = p
	end
	return p
end

local function ball(name: string, size: number, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(size, size, size)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return p
end

local function partOf(m: { [string]: Motor6D }, name: string): BasePart?
	local mo = m[name]
	return mo and mo.Part1 :: BasePart?
end

-- head yaw toward a point (the player), clamped, in the model's frame
local function lookYaw(e: any): number
	local at = e.lookAt
	if not at then
		return 0
	end
	local piv = e.model:GetPivot()
	local rel = piv:PointToObjectSpace(at)
	-- the rigs face -Z
	local yaw = math.deg(math.atan2(-rel.X, -rel.Z))
	return math.clamp(yaw, -55, 55)
end

local function bipedGait(e: any, m, tt: number, h: number, mode: string)
	local run = mode == "run"
	local walk = mode == "walk" or run
	local wf, heavy = e.wf or 1, e.heavy or 0
	local st = styleOf(e.species)
	local f = (if run then 13 else 8) * wf * st.gait
	local amp = (if run then 42 else 26) * (1 - heavy * 0.25)
	local cyc = tt * f
	e.cyc = if walk then cyc else nil
	-- big bodies drop onto each step and sway more; small ones bounce
	local plant = (1 - math.abs(math.sin(cyc))) ^ 4
	local bob = if walk then math.abs(math.sin(cyc)) * (if run then 0.07 else 0.04) * h * st.bounce - plant * heavy * 0.03 * h else math.sin(tt * 2.2 * math.sqrt(wf)) * 0.012 * h
	local lean = (if run then -12 else 0) + st.lean
	local roll = if walk then math.sin(cyc) * (3 + heavy * 4) * st.sway else 0
	set(m, "body", CFrame.new(0, bob + st.crouch * h, 0) * rot(lean + plant * heavy * 3, 0, roll))
	for _, side in { "R", "L" } do
		local ph = if side == "R" then 0 else math.pi
		local swing = if walk then math.sin(cyc + ph) * amp else 0
		set(m, "leg" .. side, rot(swing, 0, 0), 0.6)
		set(m, "arm" .. side, rot(if walk then -swing * 0.7 else math.sin(tt * 2) * 8, 0, 0), 0.6)
	end
	-- head and tail follow the body a beat late (secondary motion)
	set(m, "tail", rot(math.sin(tt * 1.5) * 4 + plant * heavy * 6, (if walk then -math.sin(cyc - 0.8) * (14 + heavy * 6) else math.sin(tt * 2.2 * wf) * 12) * st.tail, 0))
	-- birds thrust the head forward with every step
	local thrust = if st.peck and walk then -math.max(0, math.sin(cyc * 2)) * 0.05 * h else 0
	set(m, "head", CFrame.new(0, 0, thrust) * rot(st.headPitch + (if walk then math.sin(cyc * 2 - 0.6) * (3 + heavy * 3) else math.sin(tt * 1.3) * 5) * st.head, lookYaw(e) + math.sin(tt * 0.9) * (if e.lookAt then 3 else 10) * st.head, 0))
	set(m, "jaw", rot(-math.max(0, math.sin(tt * 1.7)) * 6, 0, 0))
end

local function quadGait(e: any, m, tt: number, h: number, mode: string)
	local run = mode == "run"
	local walk = mode == "walk" or run
	local wf, heavy = e.wf or 1, e.heavy or 0
	local st = styleOf(e.species)
	local f = (if run then 12 else 7) * wf * st.gait
	local amp = (if run then 36 else 22) * (1 - heavy * 0.2)
	local cyc = tt * f
	e.cyc = if walk then cyc else nil
	local plant = (1 - math.abs(math.sin(cyc))) ^ 4
	local bob = if walk then math.abs(math.sin(cyc)) * (if run then 0.06 else 0.025) * h * st.bounce - plant * heavy * 0.025 * h else math.sin(tt * 2 * math.sqrt(wf)) * 0.01 * h
	local pitch = (if run then math.sin(cyc) * 5 else 0) + st.lean
	local roll = if walk and not run then math.sin(cyc) * (heavy * 4 + 1.5) * st.sway else 0
	set(m, "body", CFrame.new(0, bob + st.crouch * h, 0) * rot(pitch, 0, roll))
	for _, side in { "R", "L" } do
		local diag = if side == "R" then 0 else math.pi
		local fr, br
		if run then
			-- gallop: front pair together, back pair together, half a beat apart
			fr = math.sin(cyc + (if side == "R" then 0 else 0.4)) * amp
			br = math.sin(cyc + math.pi * 0.6 + (if side == "R" then 0 else 0.4)) * amp
		elseif walk then
			-- walk: diagonal pairs (front-right with back-left)
			fr = math.sin(cyc + diag) * amp
			br = math.sin(cyc + diag + math.pi) * amp
		else
			fr, br = 0, 0
		end
		set(m, "legF" .. side, rot(fr, 0, 0), 0.6)
		set(m, "legB" .. side, rot(br, 0, 0), 0.6)
	end
	set(m, "tail", rot(math.sin(tt * 1.5) * 4 + plant * heavy * 6, math.sin(if walk then cyc * 0.5 - 0.8 else tt * 2.2 * wf) * (12 + heavy * 6) * st.tail, 0))
	set(m, "neck", rot(if walk then math.sin(cyc * 2 - 0.4) * (3 + heavy * 3) else math.sin(tt * 1.1 * math.sqrt(wf)) * 4, math.sin(tt * 0.7) * 6 + lookYaw(e) * 0.4, 0))
	set(m, "head", rot(st.headPitch + (if walk then math.sin(cyc * 2 - 0.8) * 3 else math.sin(tt * 1.3) * 5) * st.head, lookYaw(e) * (if m.neck then 0.6 else 1) + math.sin(tt * 0.9) * (if e.lookAt then 3 else 10) * st.head, 0))
	set(m, "jaw", rot(-math.max(0, math.sin(tt * 1.7)) * 6, 0, 0))
end

local function flyerGait(e: any, m, tt: number, h: number, mode: string)
	local air = mode == "walk" or mode == "run"
	local glide = air and math.sin(tt * 0.7) > 0.55
	local fs = styleOf(e.species).gait
	local flap = if not air then 34 + math.sin(tt * 3) * 6 elseif glide then 8 + math.sin(tt * 2) * 3 else math.sin(tt * 14 * fs) * 48
	local y = if air then 1.3 * h + math.sin(tt * 3) * 0.08 * h else math.abs(math.sin(tt * 1.1)) * 0.01 * h
	local bank = if air then math.sin(tt * 0.8) * 14 else 0
	set(m, "body", CFrame.new(0, y, 0) * rot(if air then -6 + math.sin(tt * 14) * 2 else 0, 0, bank), 0.18)
	set(m, "wingR", rot(0, 0, flap), 0.7)
	set(m, "wingL", rot(0, 0, -flap), 0.7)
	-- long-winged birds bend the tips after the stroke and fold them on the ground
	local tip = if not air then -30 elseif glide then 4 else math.sin(tt * 14 * fs - 0.8) * 26
	set(m, "wingR2", rot(0, 0, tip), 0.7)
	set(m, "wingL2", rot(0, 0, -tip), 0.7)
	set(m, "tail", rot(math.sin(tt * 2) * 6, math.sin(tt * 1.4) * 8, 0))
	-- on the ground it pecks now and then
	local peck = if air then 0 else bump(tt % 5, 3.6, 4.2)
	set(m, "head", rot(-30 * peck + math.sin(tt * 1.3) * 5, lookYaw(e) + math.sin(tt * 0.9) * 8, 0))
end

-- resting poses: sit, lie, sleep, eat, shake, look, roar, hop
local function restPose(e: any, m, tt: number, s: number, h: number, mode: string, quad: boolean)
	if mode == "sit" then
		if quad then
			set(m, "body", CFrame.new(0, -0.12 * h, 0.04 * h) * rot(16, 0, 0), 0.2)
			set(m, "legBR", rot(70, 0, 0), 0.2)
			set(m, "legBL", rot(70, 0, 0), 0.2)
			set(m, "legFR", rot(-16, 0, 0), 0.2)
			set(m, "legFL", rot(-16, 0, 0), 0.2)
		else
			set(m, "body", CFrame.new(0, -0.16 * h, 0) * rot(-4, 0, 0), 0.2)
			set(m, "legR", rot(60, 0, 6), 0.2)
			set(m, "legL", rot(60, 0, -6), 0.2)
		end
		set(m, "head", rot(math.sin(tt * 1.3) * 4, lookYaw(e) + math.sin(tt * 0.7) * 12, 0))
		set(m, "tail", rot(0, math.sin(tt * 2.6) * 18, 0))
	elseif mode == "lie" or mode == "sleep" then
		local sleep = mode == "sleep"
		local breathe = math.sin(tt * (if sleep then 1.1 else 2)) * 0.012 * h
		set(m, "body", CFrame.new(0, -0.2 * h + breathe, 0) * rot(0, 0, if sleep then 6 else 0), 0.15)
		for _, side in { "R", "L" } do
			set(m, "legF" .. side, rot(-75, 0, 0), 0.15)
			set(m, "legB" .. side, rot(75, 0, 0), 0.15)
			set(m, "leg" .. side, rot(80, 0, 0), 0.15)
			set(m, "arm" .. side, rot(-20, 0, 0), 0.15)
		end
		set(m, "neck", rot(if sleep then -16 else -6, if sleep then 18 else 0, 0), 0.15)
		set(m, "head", rot(if sleep then -22 else math.sin(tt * 1.2) * 4, (if sleep then 14 else lookYaw(e)), if sleep then 10 else 0), 0.15)
		set(m, "tail", rot(0, if sleep then 28 else math.sin(tt * 1.6) * 10, 0), 0.15)
		set(m, "jaw", rot(0, 0, 0))
	elseif mode == "eat" then
		local chew = math.sin(tt * 11)
		set(m, "neck", rot(-26, 0, 0), 0.25)
		set(m, "head", rot((if m.neck then -18 else -36) + chew * 4, math.sin(tt * 0.8) * 6, 0), 0.4)
		set(m, "jaw", rot(-math.max(0, chew) * 14, 0, 0), 0.6)
		set(m, "tail", rot(0, math.sin(tt * 2.4) * 10, 0))
	elseif mode == "shake" then
		local fade = math.max(0, 1 - s / 1.2)
		set(m, "body", rot(0, 0, math.sin(tt * 30) * 10 * fade), 0.7)
		set(m, "head", rot(0, math.sin(tt * 30 + 1) * 24 * fade, 0), 0.7)
		set(m, "neck", rot(0, math.sin(tt * 30 + 0.5) * 12 * fade, 0), 0.7)
		set(m, "tail", rot(0, math.sin(tt * 30 + 2) * 20 * fade, 0), 0.7)
	elseif mode == "look" then
		-- curious: head tilted toward the player, a little hop of interest at the start
		local hop = bump(s, 0, 0.45)
		set(m, "body", CFrame.new(0, hop * 0.12 * h, 0), 0.5)
		set(m, "head", rot(8, lookYaw(e), math.sin(tt * 1.6) * 14), 0.3)
		set(m, "tail", rot(0, math.sin(tt * 9) * 18, 0), 0.5)
	elseif mode == "hop" then
		local air = math.abs(math.sin(tt * 6))
		set(m, "body", CFrame.new(0, air * 0.22 * h, 0), 0.7)
		for _, side in { "R", "L" } do
			set(m, "leg" .. side, rot(air * 30, 0, 0), 0.7)
			set(m, "legF" .. side, rot(-air * 25, 0, 0), 0.7)
			set(m, "legB" .. side, rot(air * 25, 0, 0), 0.7)
		end
	elseif mode == "roar" then
		-- wind-up: head drops and the body crouches, then it throws its head up and opens wide
		local wind = 1 - ease(s / 0.3)
		set(m, "body", CFrame.new(0, -wind * 0.05 * h, 0) * rot(-6 + wind * 10, 0, 0), 0.4)
		set(m, "head", rot(22 + math.sin(tt * 18) * 3 - wind * 36, 0, 0), 0.5)
		set(m, "neck", rot(12 - wind * 20, 0, 0), 0.5)
		set(m, "jaw", rot(-26 * (1 - wind), 0, 0), 0.6)
		set(m, "tail", rot(0, math.sin(tt * 9) * 18, 0), 0.6)
		for _, side in { "R", "L" } do
			set(m, "arm" .. side, rot(-30, 0, 0), 0.5)
		end
	end
end

-- ---------------------------------------------------------------- signature actions
local ACT_FN = {}

-- Chomplet: three quick snaps at the air with a happy tail wag, then a little hop
function ACT_FN.Chomplet(_e, m, _tt, s, h)
	local bite = bump(s, 0.2, 0.55) + bump(s, 0.75, 1.1) + bump(s, 1.3, 1.65)
	local hop = bump(s, 1.85, 2.3)
	set(m, "body", CFrame.new(0, hop * 0.2 * h, -bite * 0.05 * h) * rot(-bite * 6, 0, 0), 0.6)
	set(m, "head", rot(-10 * bite, 0, 0), 0.7)
	set(m, "jaw", rot(-30 * bite, 0, 0), 0.8)
	set(m, "tail", rot(10, math.sin(s * 30) * 28, 0), 0.8)
	for _, side in { "R", "L" } do
		set(m, "arm" .. side, rot(-25 * bite - 30 * hop, 0, 0), 0.6)
		set(m, "leg" .. side, rot(25 * hop, 0, 0), 0.6)
	end
end

-- Mossback: a long yawn, then it tucks its head and legs under its mossy shell for a nap
function ACT_FN.Mossback(_e, m, _tt, s, h)
	local yawn = window(s, 0.1, 1.8, 0.5)
	local hide = window(s, 2.1, 4.8, 0.45)
	set(m, "head", CFrame.new(0, -0.06 * h * hide, 0.14 * h * hide) * rot(30 * yawn - 10 * hide, 0, 0), 0.3)
	set(m, "body", CFrame.new(0, -0.18 * h * hide + yawn * 0.02 * h, 0) * rot(-4 * yawn, 0, 0), 0.25)
	for _, side in { "R", "L" } do
		set(m, "legF" .. side, rot(-70 * hide - 10 * yawn, 0, 0), 0.25)
		set(m, "legB" .. side, rot(70 * hide + 10 * yawn, 0, 0), 0.25)
	end
	set(m, "tail", CFrame.new(0, 0, -0.05 * h * hide) * rot(0, 0, 0), 0.25)
end

-- Pebblebeak: tosses its favourite pebble, catches it, then gives it a kick and trots after it
function ACT_FN.Pebblebeak(e, m, _tt, s, h)
	local stone = prop(e, "stone", function()
		local b = ball("Pebble", math.max(0.18 * h, 0.25), Color3.fromRGB(150, 158, 172))
		b.Parent = e.model
		return b
	end)
	local piv = e.model:GetPivot()
	local headP = partOf(m, "head")
	local front = piv * CFrame.new(0, 0.06 * h, -0.42 * h)
	local dip = bump(s, 0.1, 0.6) + bump(s, 1.5, 1.9)
	local pos
	if s >= 0.45 and s < 1.6 then
		local u = (s - 0.45) / 1.15
		local beak = if headP then headP.Position + piv.LookVector * 0.1 * h else front.Position
		pos = front.Position:Lerp(beak, ease(u)) + Vector3.new(0, math.sin(u * math.pi) * 0.9 * h, 0)
	elseif s >= 2.3 then
		-- kicked forward, rolls back by the end
		local u = (s - 2.3) / 1.1
		pos = (piv * CFrame.new(0, 0.06 * h + math.sin(math.min(u * 2, 1) * math.pi) * 0.25 * h, -0.42 * h - math.sin(u * math.pi) * 0.9 * h)).Position
	else
		pos = front.Position
	end
	stone.CFrame = CFrame.new(pos) * CFrame.Angles(s * 6, s * 4, 0)
	local up = window(s, 0.6, 1.5, 0.2)
	local kick = bump(s, 2.15, 2.5)
	set(m, "head", rot(-34 * dip + 26 * up, 0, 0), 0.6)
	set(m, "legR", rot(-45 * kick, 0, 0), 0.7)
	set(m, "legL", rot(10 * kick, 0, 0), 0.7)
	set(m, "tail", rot(0, math.sin(s * 14) * 16, 0), 0.6)
	set(m, "body", CFrame.new(0, up * 0.03 * h, 0), 0.4)
end

-- Trikoko: paws the ground with its head down, then a short proud charge and a head shake
function ACT_FN.Trikoko(_e, m, _tt, s, h)
	local paw = window(s, 0, 1.1, 0.2)
	local charge = window(s, 1.1, 1.9, 0.15)
	local shakeHead = window(s, 2, 2.7, 0.15)
	set(m, "head", rot(-18 * (paw + charge), math.sin(s * 30) * 18 * shakeHead, 0), 0.6)
	set(m, "legFR", rot(math.sin(s * 14) * 32 * paw + math.sin(s * 16) * 36 * charge, 0, 0), 0.7)
	set(m, "legFL", rot(math.sin(s * 16 + math.pi) * 36 * charge, 0, 0), 0.7)
	set(m, "legBR", rot(math.sin(s * 16 + 2) * 36 * charge, 0, 0), 0.7)
	set(m, "legBL", rot(math.sin(s * 16 + 5) * 36 * charge, 0, 0), 0.7)
	set(m, "body", CFrame.new(0, -0.03 * h * paw, -0.4 * h * charge) * rot(-5 * paw, 0, 0), 0.35)
	set(m, "tail", rot(10 * paw, math.sin(s * 12) * 14, 0), 0.6)
end

-- Ptero-Pip: takes off, does a loop around its spot and lands with a flare of its wings
function ACT_FN.PteroPip(_e, m, _tt, s, h)
	local up = window(s, 0.05, 4.4, 0.6)
	local a = math.max(0, s - 0.6) * 2.1
	local r = 0.9 * h * window(s, 0.5, 4, 0.5)
	local flare = bump(s, 3.9, 4.6)
	local flap = if s > 1.4 and s < 3.2 and math.sin(s * 2) > 0.3 then 10 else math.sin(s * 15) * 52
	set(m, "body", CFrame.new(math.cos(a) * r - r, up * 1.6 * h, math.sin(a) * r) * rot(-8 + 20 * flare, -math.deg(a) * 0.5 * up, 24 * up * (if r > 0.1 then 1 else 0)), 0.5)
	set(m, "wingR", rot(0, 0, flap - 30 * flare), 0.8)
	set(m, "wingL", rot(0, 0, -flap + 30 * flare), 0.8)
	set(m, "head", rot(10 * up, 0, 0), 0.4)
	set(m, "tail", rot(-10 * up, math.sin(s * 3) * 10, 0), 0.4)
end
ACT_FN["Ptero-Pip"] = ACT_FN.PteroPip

-- Spinosnap: crouches, lunges at the ground and comes up with a wriggling fish, then gulps it
function ACT_FN.Spinosnap(e, m, _tt, s, h)
	local crouch = window(s, 0, 1, 0.3)
	local dive = bump(s, 0.7, 1.15)
	local lift = window(s, 1.1, 2.5, 0.3)
	local gulp = bump(s, 2.3, 2.8)
	set(m, "body", CFrame.new(0, -0.05 * h * crouch, -0.08 * h * dive) * rot(-10 * crouch - 8 * dive, 0, 0), 0.5)
	set(m, "head", rot(-40 * dive - 18 * crouch + 26 * lift + 20 * gulp, 0, 0), 0.6)
	set(m, "jaw", rot(-30 * dive - 10 * lift * (1 - gulp) - 28 * gulp, 0, 0), 0.7)
	set(m, "tail", rot(0, math.sin(s * 8) * 16 * (crouch + lift), 0), 0.5)
	set(m, "sail", rot(0, 0, math.sin(s * 10) * 4 * lift), 0.5)
	local fish = prop(e, "fish", function()
		local f = Instance.new("Part")
		f.Name = "Fish"
		f.Size = Vector3.new(0.08, 0.14, 0.32) * math.max(h, 1.5)
		f.Color = Color3.fromRGB(255, 150, 60)
		f.Material = Enum.Material.SmoothPlastic
		f.Anchored, f.CanCollide, f.CanQuery, f.CanTouch, f.CastShadow = true, false, false, false, false
		f.Parent = e.model
		return f
	end)
	local jawP = partOf(m, "jaw") or partOf(m, "head")
	local holding = s > 1.05 and s < 2.55
	fish.Transparency = if holding then 0 else 1
	if jawP and holding then
		fish.CFrame = jawP.CFrame * CFrame.new(0, -0.02 * h, -0.12 * h) * CFrame.Angles(0, math.rad(90 + math.sin(s * 22) * 30), 0)
		fish.Size = Vector3.new(0.08, 0.14, 0.32) * math.max(h, 1.5) * (1 - gulp * 0.7)
	end
end

-- Thunderhorn: rears up and stomps; lightning crackles around its frill
function ACT_FN.Thunderhorn(e, m, _tt, s, h)
	local rear = window(s, 0, 0.7, 0.25)
	local stomp = bump(s, 0.6, 0.95)
	local zap = window(s, 0.75, 2.4, 0.1)
	set(m, "body", CFrame.new(0, -0.03 * h * stomp, 0) * rot(14 * rear - 6 * stomp, 0, 0), 0.6)
	set(m, "legFR", rot(34 * rear - 12 * stomp, 0, 0), 0.6)
	set(m, "legFL", rot(34 * rear - 12 * stomp, 0, 0), 0.6)
	set(m, "head", rot(-14 * zap + 10 * rear, math.sin(s * 20) * 4 * zap, 0), 0.6)
	set(m, "frill", rot(18 * zap + math.sin(s * 40) * 4 * zap, 0, 0), 0.7)
	local frillP = partOf(m, "frill") or partOf(m, "head")
	for i = 1, 4 do
		local bolt = prop(e, "bolt" .. i, function()
			local b = Instance.new("Part")
			b.Name = "Bolt"
			b.Material = Enum.Material.Neon
			b.Color = Color3.fromRGB(255, 240, 120)
			b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
			b.Parent = e.model
			return b
		end)
		local on = zap > 0.2 and math.random() < 0.6
		bolt.Transparency = if on then 0.05 else 1
		if on and frillP then
			local len = (0.2 + math.random() * 0.25) * h
			bolt.Size = Vector3.new(0.04 * h, len, 0.04 * h)
			bolt.CFrame = frillP.CFrame * CFrame.new((math.random() - 0.5) * 0.5 * h, (math.random() - 0.2) * 0.35 * h, (math.random() - 0.5) * 0.3 * h) * CFrame.Angles(math.random() * 6, 0, math.random() * 6)
		end
	end
end

-- Prismaback: lifts its head proudly and its crystal plates light up in waves of colour
function ACT_FN.Prismaback(e, m, _tt, s, h)
	local glow = window(s, 0.2, 3.2, 0.4)
	set(m, "head", rot(14 * glow, math.sin(s * 1.5) * 10, 0), 0.4)
	set(m, "plates", CFrame.new(0, 0.05 * h * glow, 0) * rot(0, 0, math.sin(s * 3) * 3 * glow), 0.4)
	set(m, "body", CFrame.new(0, 0.015 * h * glow, 0), 0.3)
	local plates = prop(e, "plates", function()
		local f = Instance.new("Folder")
		f.Name = "PlateGlow"
		local list = {}
		for _, d in e.model:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Group") == "plates" then
				table.insert(list, { part = d, mat = d.Material, color = d.Color })
			end
		end
		e.plateList = list
		f.Parent = e.model
		return f
	end)
	_ = plates
	for i, pl in e.plateList or {} do
		if glow > 0.05 then
			pl.part.Material = Enum.Material.Neon
			pl.part.Color = pl.color:Lerp(Color3.fromHSV((s * 0.35 + i * 0.07) % 1, 0.6, 1), glow * 0.8)
		else
			pl.part.Material = pl.mat
			pl.part.Color = pl.color
		end
	end
end

-- Volcanorex: a mighty roar, a ground-shaking stomp, then it spits a shower of embers
function ACT_FN.Volcanorex(e, m, _tt, s, h)
	local roar = window(s, 0, 1.5, 0.3)
	local stomp = bump(s, 1.5, 2)
	local spit = window(s, 2.1, 3.4, 0.2)
	set(m, "body", CFrame.new(0, -0.03 * h * stomp, -0.04 * h * spit) * rot(-6 * roar + 4 * stomp - 8 * spit, 0, 0), 0.5)
	set(m, "head", rot(24 * roar + math.sin(s * 18) * 3 * roar - 10 * spit, 0, 0), 0.5)
	set(m, "jaw", rot(-34 * roar - 30 * spit, 0, 0), 0.7)
	set(m, "legR", rot(-30 * stomp, 0, 0), 0.6)
	set(m, "tail", rot(6 * roar, math.sin(s * 9) * 20 * roar, 0), 0.5)
	for _, side in { "R", "L" } do
		set(m, "arm" .. side, rot(-34 * roar, 0, (if side == "R" then 1 else -1) * 16 * roar), 0.5)
	end
	local jawP = partOf(m, "jaw")
	if jawP then
		local em = prop(e, "embers", function()
			local a = Instance.new("Attachment")
			a.Name = "EmberMouth"
			a.Position = Vector3.new(0, 0, -0.12 * h)
			a.Parent = jawP
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "Embers"
			pe.Rate = 0
			pe.Lifetime = NumberRange.new(0.5, 1)
			pe.Speed = NumberRange.new(0.8 * h, 1.6 * h)
			pe.SpreadAngle = Vector2.new(22, 22)
			pe.EmissionDirection = Enum.NormalId.Front
			pe.Acceleration = Vector3.new(0, -0.6 * h, 0)
			pe.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 80, 20))
			pe.LightEmission = 1
			pe.Size = NumberSequence.new(0.07 * h, 0)
			pe.Parent = a
			return pe
		end)
		em.Rate = if spit > 0.3 then 90 else 0
	end
end

-- Brontowhisper: raises its long neck to the sky and an aurora ripples above it
function ACT_FN.Brontowhisper(e, m, _tt, s, h)
	local rise = window(s, 0, 5.4, 1.1)
	set(m, "neck", rot(26 * rise + math.sin(s * 0.8) * 3, math.sin(s * 0.5) * 6, 0), 0.15)
	set(m, "head", rot(-14 * rise, 0, 0), 0.15)
	set(m, "mane", rot(0, 0, math.sin(s * 1.6) * 9), 0.3)
	set(m, "tail", rot(4 * rise, math.sin(s * 0.9) * 12, 0), 0.2)
	local body = partOf(m, "body")
	if not body then
		return
	end
	local colors = { Color3.fromRGB(120, 255, 190), Color3.fromRGB(110, 200, 255), Color3.fromRGB(200, 140, 255) }
	for i = 1, 3 do
		local beam = prop(e, "aurora" .. i, function()
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(-0.45 * h, (0.75 + i * 0.12) * h, (i - 2) * 0.12 * h)
			a0.Parent = body
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0.45 * h, (0.75 + i * 0.12) * h, (i - 2) * 0.12 * h)
			a1.Parent = body
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.Color = ColorSequence.new(colors[i], colors[(i % 3) + 1])
			b.LightEmission = 1
			b.FaceCamera = true
			b.Width0, b.Width1 = 0.28 * h, 0.22 * h
			b.CurveSize0, b.CurveSize1 = 0.25 * h, -0.25 * h
			b.Segments = 16
			b.Parent = body
			return b
		end)
		local a = window(s, 1 + i * 0.25, 5 - i * 0.15, 0.6)
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 1 - a * 0.65), NumberSequenceKeypoint.new(1, 1) })
		beam.CurveSize0 = math.sin(s * 1.4 + i) * 0.3 * h
		beam.CurveSize1 = -math.sin(s * 1.1 + i) * 0.3 * h
	end
end

-- The Watcher: the orbit races, every eye snaps open, the iris stares and the whole thing glitches
ACT_FN["The Watcher"] = function(_e, m, tt, s, h)
	local surge = window(s, 0.1, 3.9, 0.4)
	local glitch = if surge > 0.5 and math.random() < 0.12 then 1 else 0
	set(m, "body", CFrame.new((math.random() - 0.5) * 0.08 * h * glitch, 0.25 * h * surge + math.sin(s * 3) * 0.04 * h, 0) * rot(0, 0, math.sin(s * 2) * 6), 0.4)
	if m.orbit then
		m.orbit.Transform = CFrame.Angles(0, tt * (0.7 + 6 * surge), math.sin(s * 2) * 0.3 * surge)
	end
	set(m, "iris", rot(math.sin(s * 7) * 8 * surge, math.sin(s * 5) * 14 * surge, 0), 0.6)
	for i = 1, 6 do
		-- a blink wave runs round the eyes
		local ph = (s * 2 - i * 0.18) % 1
		local a = if ph < 0.12 then math.sin(ph / 0.12 * math.pi) * 180 else 0
		set(m, "eye" .. i, CFrame.Angles(math.rad(a), 0, 0), 1)
	end
end

-- ---------------------------------------------------------------- Buccaneer Seas archetypes
-- Sea creatures do not walk on legs: the crab scuttles sideways, everything else floats a little
-- above the ground as if it were swimming, and long bodies bend joint by joint (a wave runs down
-- every chain, so nothing moves as one stiff block).
local SEA = {}

local function pace(mode: string): number
	return if mode == "run" then 2.1
		elseif mode == "walk" then 1.5
		elseif mode == "sleep" then 0.35
		elseif mode == "lie" or mode == "sit" then 0.6
		elseif mode == "roar" then 1.7
		else 1
end

local function resting(mode: string): boolean
	return mode == "sleep" or mode == "lie" or mode == "sit"
end

-- float height above the ground plus a slow swimming bob
local function hover(tt: number, h: number, lift: number, mode: string): number
	return (if resting(mode) then lift * 0.3 else lift) * h + math.sin(tt * 1.4) * 0.035 * h
end

-- the horizontal axis that lifts the tip of a limb pointing out at authoring angle a (rigs face -Z)
local function liftAxis(a: number): Vector3
	return Vector3.new(math.sin(a), 0, math.cos(a))
end

function SEA.Crab(e, m, tt, h, mode, _s)
	local walk = mode == "walk" or mode == "run"
	local cyc = tt * (if mode == "run" then 16 else 11)
	e.cyc = if walk then cyc else nil
	-- crabs walk sideways: the whole rig turns a quarter and scuttles
	local bob = if walk then math.abs(math.sin(cyc)) * 0.06 * h else math.sin(tt * 2.4) * 0.015 * h
	local low = if resting(mode) then -0.12 * h else 0
	set(m, "body", CFrame.new(0, bob + low, 0) * rot(0, if walk then 80 else 0, if walk then math.sin(cyc) * 4 else 0), 0.25)
	for i = 0, 2 do
		for _, sd in { "R", "L" } do
			local sx = if sd == "R" then 1 else -1
			local ph = i * 2.1 + (if sd == "R" then 0 else math.pi)
			local lift = if walk then math.max(0, math.sin(cyc + ph)) * 34 elseif resting(mode) then 20 else math.sin(tt * 1.5 + i) * 3
			local sw = if walk then math.cos(cyc + ph) * 18 else 0
			set(m, "leg" .. i .. sd, rot(sw, 0, sx * lift), 0.6)
		end
	end
	-- grumpy claws held up; the big one snaps at nothing every few seconds
	local c = tt % 5.2
	local snap = if mode == "idle" then bump(c, 3.6, 3.85) + bump(c, 4, 4.25) else 0
	local raise = if mode == "roar" or mode == "look" then 1 elseif resting(mode) then 0 else 0.35
	local eat = if mode == "eat" then math.max(0, math.sin(tt * 5)) else 0
	set(m, "clawR", rot(18 * raise + snap * 10 + eat * 30, -10 * raise - eat * 30, 0), 0.4)
	set(m, "clawL", rot(12 * raise + (if mode == "eat" then math.max(0, -math.sin(tt * 5)) * 30 else 0), 8 * raise, 0), 0.4)
	set(m, "pinchR", rot(-(snap * 30 + (if mode == "roar" then math.abs(math.sin(tt * 14)) * 30 else 0)), 0, 0), 0.7)
	set(m, "pinchL", rot(-math.abs(math.sin(tt * 1.7)) * 10, 0, 0), 0.5)
	-- the eye stalks look around on their own and droop when it sleeps
	local sleep = mode == "sleep"
	for k, sd in { "R", "L" } do
		local yaw = math.noise(math.floor(tt / 1.1) * 1.3, k * 3.1, e.phase) * 70
		set(m, "eye" .. sd, rot(if sleep then -60 else math.sin(tt * 1.9 + k) * 6, if sleep then 0 else yaw * (if e.lookAt then 0.3 else 1) + lookYaw(e) * 0.6, 0), 0.3)
	end
end

function SEA.Puffer(_e, m, tt, h, mode, s)
	local p = pace(mode)
	-- scared of everything: it puffs up when you come close, when it roars, and now and then for no reason
	local puff = if mode == "roar" or mode == "shake" or mode == "look" then ease(s / 0.2)
		elseif mode == "idle" then bump(tt % 7.5, 5.6, 6.8)
		else 0
	local swim = if mode == "walk" or mode == "run" then -8 else 0
	set(m, "body", CFrame.new(0, hover(tt, h, 0.3, mode) + puff * 0.05 * h, 0) * rot(math.sin(tt * 2.1) * 5 + swim, math.sin(tt * 0.9) * 8, math.sin(tt * 1.7) * 5 + math.sin(tt * 40) * 3 * puff), 0.3)
	local fl = math.sin(tt * 9 * p) * 35 * (1 + puff)
	set(m, "finR", rot(0, fl, 0), 0.7)
	set(m, "finL", rot(0, -fl, 0), 0.7)
	set(m, "tail", rot(0, math.sin(tt * 5 * p) * 22, 0), 0.6)
	local out = puff * 0.09 * h
	set(m, "spikesU", CFrame.new(0, out, 0), 0.6)
	set(m, "spikesD", CFrame.new(0, -out, 0), 0.6)
	set(m, "spikesR", CFrame.new(out, 0, 0), 0.6)
	set(m, "spikesL", CFrame.new(-out, 0, 0), 0.6)
	set(m, "hat", CFrame.new(0, puff * 0.07 * h, 0) * rot(-6 + math.sin(tt * 2.3) * 4, 0, math.sin(tt * 1.3) * 6 + puff * 16), 0.4)
	set(m, "cannonR", CFrame.new(), 0.3)
	set(m, "cannonL", CFrame.new(), 0.3)
end

function SEA.Swimmer(e, m, tt, h, mode, _s)
	local p = pace(mode)
	local f = 3.2 * p
	-- cocky: every few seconds a barrel roll, just to show off
	local c = tt % 9
	local roll = if mode == "idle" and c > 7.6 then ease((c - 7.6) / 0.9) * 360 else 0
	set(m, "body", CFrame.new(0, hover(tt, h, 0.25, mode), 0) * rot(math.sin(tt * 1.1) * 3, math.sin(tt * f) * 6 + lookYaw(e) * 0.4, roll + math.sin(tt * 0.8) * 5), 0.35)
	set(m, "mid", rot(0, math.sin(tt * f - 1) * 14, 0), 0.5)
	set(m, "tail", rot(0, math.sin(tt * f - 2) * 26, 0), 0.5)
	set(m, "finR", rot(math.sin(tt * f * 0.5) * 8, 0, -10 + math.sin(tt * f - 0.5) * 12), 0.5)
	set(m, "finL", rot(math.sin(tt * f * 0.5) * 8, 0, 10 - math.sin(tt * f - 0.5) * 12), 0.5)
	local bite = if mode == "roar" or mode == "eat" then math.abs(math.sin(tt * (if mode == "eat" then 6 else 12))) else math.max(0, math.sin(tt * 0.7)) * 0.3
	set(m, "jaw", rot(-22 * bite, 0, 0), 0.6)
end

function SEA.Jelly(_e, m, tt, h, mode, _s)
	local p = if mode == "sleep" then 0.4 else pace(mode) * 0.7
	local beat = tt * 1.7 * p
	local pulse = math.max(0, math.sin(beat)) ^ 2
	-- dreamy: drifts up with every pulse and turns slowly, never in a hurry
	set(m, "body", CFrame.new(0, hover(tt, h, 0.32, mode) + pulse * 0.05 * h, 0) * rot(math.sin(tt * 0.6) * 6, tt * 12 % 360, math.sin(tt * 0.5) * 5), 0.25)
	for i = 0, 5 do
		local a = i / 6 * 2 * math.pi + 0.3
		local ax = liftAxis(a)
		local drift = rot(math.sin(tt * 1.3 + i * 1.1) * 8, 0, math.cos(tt * 1.1 + i * 1.7) * 8)
		set(m, "tent" .. i .. "a", drift * CFrame.fromAxisAngle(ax, pulse * 0.35), 0.5)
		set(m, "tent" .. i .. "b", rot(math.sin(tt * 1.3 + i * 1.1 - 0.9) * 14, 0, math.cos(tt * 1.1 + i * 1.7 - 0.9) * 14) * CFrame.fromAxisAngle(ax, -pulse * 0.25), 0.5)
	end
end

function SEA.Serpent(e, m, tt, h, mode, _s)
	local p = pace(mode)
	local f = 2.2 * p
	set(m, "head", CFrame.new(0, hover(tt, h, 0.2, mode), 0) * rot(math.sin(tt * 0.9) * 5, math.sin(tt * f + 0.6) * 8 + lookYaw(e) * 0.6, math.sin(tt * 0.7) * 4), 0.3)
	for i = 1, 9 do
		set(m, "seg" .. i, rot(math.sin(tt * f * 0.7 - i * 0.6) * 4, math.sin(tt * f - i * 0.75) * (7 + i * 0.8), 0), 0.5)
	end
	local sing = if mode == "roar" then 1 elseif mode == "idle" then bump(tt % 8, 4.5, 7) else 0
	set(m, "jaw", rot(-16 * sing - math.max(0, math.sin(tt * 1.3)) * 3, 0, 0), 0.4)
end

function SEA.Whale(e, m, tt, h, mode, _s)
	local p = pace(mode) * math.max(e.wf or 1, 0.6)
	local cyc = tt * 1.3 * p
	set(m, "body", CFrame.new(0, hover(tt * 0.6, h, 0.12, mode) + math.sin(cyc) * 0.025 * h, 0) * rot(math.sin(cyc - 0.5) * 3, math.sin(tt * 0.3) * 4 + lookYaw(e) * 0.2, math.sin(tt * 0.45) * 3), 0.2)
	-- the tail beats up and down, each joint a beat after the last
	set(m, "tail1", rot(math.sin(cyc - 1) * 8, 0, 0), 0.35)
	set(m, "tail2", rot(math.sin(cyc - 1.8) * 12, 0, 0), 0.35)
	set(m, "fluke", rot(math.sin(cyc - 2.6) * 18, 0, 0), 0.35)
	set(m, "finR", rot(math.sin(cyc * 0.8) * 8, 0, -10 + math.sin(cyc - 0.4) * 14), 0.35)
	set(m, "finL", rot(math.sin(cyc * 0.8) * 8, 0, 10 - math.sin(cyc - 0.4) * 14), 0.35)
	-- melancholic: it opens its jaw for a long, slow song now and then
	local song = if mode == "roar" then 1 elseif mode == "idle" then bump(tt % 12, 8, 11.5) else 0
	set(m, "jaw", rot(-12 * song, 0, 0), 0.25)
end

function SEA.Tentacles(e, m, tt, h, mode, _s)
	local p = pace(mode)
	local roar = mode == "roar"
	set(m, "body", CFrame.new(0, math.sin(tt * 1.2 * p) * 0.03 * h + (if roar then 0.06 * h else 0), 0) * rot(math.sin(tt * 0.8) * 4 + (if roar then 8 else 0), math.sin(tt * 0.5) * 6 + lookYaw(e) * 0.5, math.sin(tt * 0.65) * 3), 0.25)
	-- theatrical brows: always raised a little, way up when it performs
	set(m, "brow", CFrame.new(0, (if roar then 0.02 else math.max(0, math.sin(tt * 0.9)) * 0.008) * h, 0) * rot(0, 0, math.sin(tt * 0.9) * 4), 0.4)
	local lift = if roar then 0.6 elseif mode == "sleep" then -0.15 else 0
	for i = 0, 7 do
		local ax = liftAxis(i / 8 * 2 * math.pi + math.pi / 8)
		-- every tentacle keeps its own rhythm; the wave runs from the base to the tip, which curls
		local ph = tt * (1.2 + (i % 3) * 0.17) * p + i * 0.83
		local tw = CFrame.fromAxisAngle(Vector3.yAxis, math.sin(tt * 0.9 + i * 2.1) * 0.12)
		set(m, "t" .. i .. "a", tw * CFrame.fromAxisAngle(ax, math.sin(ph) * 0.16 + lift * 0.7), 0.4)
		set(m, "t" .. i .. "b", CFrame.fromAxisAngle(ax, math.sin(ph - 0.9) * 0.3 + lift * 0.4), 0.4)
		set(m, "t" .. i .. "c", CFrame.fromAxisAngle(ax, math.sin(ph - 1.8) * 0.45 + 0.15 - (if roar then 0.5 else 0)), 0.4)
	end
end

function SEA.BigSerpent(e, m, tt, h, mode, _s)
	local p = pace(mode) * 0.7
	local roar = mode == "roar"
	set(m, "body", rot(0, math.sin(tt * 0.35) * 6, 0), 0.2)
	-- a slow wave climbs the neck segment by segment
	for i = 1, 8 do
		set(m, "seg" .. i, rot(math.sin(tt * 0.9 * p - i * 0.55) * 3.5 - (if roar then 2.5 else 0), math.sin(tt * 1.1 * p - i * 0.7) * 5, math.sin(tt * 0.7 * p - i * 0.5) * 2), 0.3)
	end
	set(m, "head", rot(if roar then 24 + math.sin(tt * 20) * 2 else math.sin(tt * 0.8) * 6, lookYaw(e) * 0.5 + math.sin(tt * 0.6) * 8, 0), 0.3)
	set(m, "jaw", rot(-(if roar then 32 else math.max(0, math.sin(tt * 0.7)) * 10), 0, 0), 0.4)
	for k = 1, 2 do
		set(m, "hump" .. k, CFrame.new(0, math.sin(tt * p - k * 1.4) * 0.025 * h, 0) * rot(0, math.sin(tt * 0.8 - k) * 6, 0), 0.3)
	end
	-- the whirlpool always turns; faster when it roars
	if m.pool then
		e.poolA = (e.poolA or 0) + (if roar then 0.16 else 0.05)
		m.pool.Transform = CFrame.Angles(0, e.poolA, 0)
	end
end

-- particles for the sea acts (one emitter per creature, made the first time it is needed)
local function emitter(e: any, key: string, part: BasePart?, color: Color3, size: number, light: number?): ParticleEmitter?
	if not part then
		return nil
	end
	return prop(e, key, function()
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(color)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(0.8, 1.6)
		pe.Speed = NumberRange.new(size * 2, size * 5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Drag = 3
		pe.LightEmission = light or 0
		pe.Rate = 0
		pe.Parent = part
		return pe
	end)
end

-- fires once per action (reset when the action ends)
local function once(e: any, key: string): boolean
	e.once = e.once or {}
	if e.once[key] then
		return false
	end
	e.once[key] = true
	return true
end

-- Barnacrab: a furious claw drum, then a stomp from side to side
ACT_FN.Barnacrab = function(e, m, tt, s, h)
	SEA.Crab(e, m, tt, h, "idle", s)
	local drum = window(s, 0.1, 1.6, 0.2)
	local stomp = window(s, 1.5, 2.5, 0.2)
	set(m, "body", CFrame.new(math.sin(s * 9) * 0.06 * h * stomp, math.abs(math.sin(s * 18)) * 0.04 * h * stomp, 0) * rot(0, 0, math.sin(s * 9) * 6 * stomp), 0.6)
	set(m, "clawR", rot(35 * drum + math.sin(s * 22) * 14 * drum, -12, 0), 0.7)
	set(m, "clawL", rot(30 * drum - math.sin(s * 22) * 14 * drum, 12, 0), 0.7)
	set(m, "pinchR", rot(-math.abs(math.sin(s * 22)) * 34 * drum, 0, 0), 0.8)
	set(m, "pinchL", rot(-math.abs(math.sin(s * 22 + 1)) * 30 * drum, 0, 0), 0.8)
end

-- Puffcannon: panics, blows up like a balloon and both cannons go off
ACT_FN.Puffcannon = function(e, m, tt, s, h)
	SEA.Puffer(e, m, tt, h, "roar", s)
	local puff = window(s, 0.1, 2.6, 0.25)
	local out = puff * 0.07 * h
	set(m, "spikesU", CFrame.new(0, out, 0), 0.7)
	set(m, "spikesD", CFrame.new(0, -out, 0), 0.7)
	set(m, "spikesR", CFrame.new(out, 0, 0), 0.7)
	set(m, "spikesL", CFrame.new(-out, 0, 0), 0.7)
	local kick = bump(s, 1.2, 1.5) + bump(s, 1.7, 2)
	set(m, "cannonR", CFrame.new(0, 0, 0.08 * h * bump(s, 1.2, 1.5)), 0.9)
	set(m, "cannonL", CFrame.new(0, 0, 0.08 * h * bump(s, 1.7, 2)), 0.9)
	set(m, "body", CFrame.new(0, 0.3 * h + puff * 0.08 * h, kick * 0.03 * h) * rot(-kick * 8, 0, math.sin(s * 30) * 4 * puff), 0.6)
	for k, side in { "R", "L" } do
		if s > 1.2 + (k - 1) * 0.5 and once(e, "boom" .. side) then
			local pe = emitter(e, "smoke" .. side, partOf(m, "cannon" .. side), Color3.fromRGB(235, 230, 220), 0.25 * h)
			if pe then
				pe:Emit(14)
			end
			local f = fx()
			if f.A then
				f.A.play("sonic_boom", { at = e.model.PrimaryPart, pitch = 1.8, volume = 0.35 })
			end
		end
	end
end

-- Gullbeard: flips its stolen coin high, spins, catches it and struts
ACT_FN.Gullbeard = function(e, m, tt, s, h)
	flyerGait(e, m, tt, h, "idle")
	local flick = bump(s, 0.3, 0.7)
	local spin = window(s, 0.6, 1.9, 0.3)
	local strut = window(s, 2, 3, 0.2)
	set(m, "head", rot(40 * flick - 10 * strut, math.sin(s * 10) * 20 * strut, 0), 0.7)
	set(m, "body", CFrame.new(0, spin * 0.15 * h, 0) * rot(-10 * strut, spin * (s - 0.6) / 1.3 * 360, 0), 0.6)
	set(m, "wingR", rot(0, 0, 60 * spin + 20 * strut), 0.6)
	set(m, "wingL", rot(0, 0, -60 * spin - 20 * strut), 0.6)
	set(m, "wingR2", rot(0, 0, 20 * spin), 0.6)
	set(m, "wingL2", rot(0, 0, -20 * spin), 0.6)
end

-- Sharkhook: a lunging chomp, then a showy barrel roll with a grin
ACT_FN.Sharkhook = function(e, m, tt, s, h)
	SEA.Swimmer(e, m, tt, h, "walk", s)
	local lunge = bump(s, 0.2, 0.9)
	local roll = window(s, 1.1, 2.4, 0.15)
	set(m, "body", CFrame.new(0, 0.25 * h + roll * 0.1 * h, -lunge * 0.3 * h) * rot(-lunge * 8, 0, (s - 1.1) / 1.3 * 360 * (if s > 1.1 and s < 2.4 then 1 else 0)), 0.6)
	set(m, "jaw", rot(-34 * lunge * math.abs(math.sin(s * 14)), 0, 0), 0.8)
end

-- Lanternjelly: three slow, dreamy pulses; its lantern glows brighter with each one
ACT_FN.Lanternjelly = function(e, m, tt, s, h)
	SEA.Jelly(e, m, tt, h, "walk", s)
	local body = partOf(m, "body")
	local light = body and prop(e, "lantern", function()
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 226, 122)
		l.Range = h * 3
		l.Brightness = 0
		l.Parent = body
		return l
	end)
	local glow = window(s, 0.2, 3.2, 0.5) * (0.6 + 0.4 * math.sin(s * 6))
	if light then
		light.Brightness = glow * 3
	end
	set(m, "body", CFrame.new(0, 0.32 * h + window(s, 0, 3.4, 0.8) * 0.25 * h, 0) * rot(0, s * 120, math.sin(s * 2) * 8), 0.4)
end

-- Anchor Turtle: rises on its back legs and swings the anchor round in a full circle
ACT_FN["Anchor Turtle"] = function(e, m, tt, s, h)
	quadGait(e, m, tt, h, "idle")
	local rear = window(s, 0.1, 3.4, 0.5)
	set(m, "body", CFrame.new(0, rear * 0.06 * h, -rear * 0.03 * h) * rot(18 * rear, 0, 0), 0.4)
	set(m, "legFR", rot(-40 * rear, 0, 0), 0.5)
	set(m, "legFL", rot(-40 * rear, 0, 0), 0.5)
	set(m, "neck", rot(10 * rear, 0, 0), 0.4)
	local sw = window(s, 0.6, 3, 0.3)
	set(m, "anchor", rot(0, 0, sw * math.clamp((s - 0.6) / 2.4, 0, 1) * 360), 0.8)
	set(m, "jaw", rot(-10 * rear, 0, 0), 0.4)
end

-- Sirenfish: rises up in a coil and sings; its pearl and notes shine
ACT_FN.Sirenfish = function(e, m, _tt, s, h)
	local rise = window(s, 0, 3.6, 0.7)
	local f = 3
	set(m, "head", CFrame.new(0, (0.2 + 0.35 * rise) * h, 0) * rot(18 * rise + math.sin(s * 1.5) * 4, math.sin(s * 1.2) * 14, 0), 0.35)
	for i = 1, 9 do
		set(m, "seg" .. i, rot(-6 * rise + math.sin(s * f - i * 0.6) * 5, math.sin(s * f - i * 0.75) * (10 + i) + 14 * rise, 0), 0.5)
	end
	set(m, "jaw", rot(-22 * rise * (0.7 + 0.3 * math.sin(s * 5)), 0, 0), 0.6)
	if s > 0.5 and once(e, "song") then
		local pe = emitter(e, "notes", partOf(m, "head"), Color3.fromRGB(159, 255, 240), 0.08 * h, 1)
		if pe then
			pe:Emit(18)
		end
	end
end

-- Bonewhale: rises, arches back in a slow breach, its crystals blaze, and it sinks again
ACT_FN.Bonewhale = function(e, m, tt, s, h)
	SEA.Whale(e, m, tt, h, "idle", s)
	local breach = window(s, 0.2, 4.2, 1.2)
	set(m, "body", CFrame.new(0, (0.12 + 0.45 * breach) * h, 0) * rot(26 * breach * math.sin(math.clamp((s - 0.2) / 4, 0, 1) * math.pi * 1.5 + 0.6), 0, math.sin(s * 0.9) * 6 * breach), 0.25)
	set(m, "fluke", rot(math.sin(s * 3) * 26 * breach, 0, 0), 0.4)
	set(m, "jaw", rot(-18 * breach, 0, 0), 0.3)
	local body = partOf(m, "body")
	local light = body and prop(e, "crystals", function()
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(95, 232, 255)
		l.Range = h * 1.4
		l.Brightness = 0
		l.Parent = body
		return l
	end)
	if light then
		light.Brightness = breach * 2.5
	end
end

-- Inkmaw: a grand bow with every tentacle raised like a curtain, then an explosion of ink
ACT_FN.Inkmaw = function(e, m, tt, s, h)
	SEA.Tentacles(e, m, tt, h, "idle", s)
	local raise = window(s, 0.2, 2.2, 0.4)
	local bow = window(s, 2.2, 3.6, 0.3)
	set(m, "body", CFrame.new(0, raise * 0.08 * h - bow * 0.04 * h, 0) * rot(-18 * bow + 6 * raise, math.sin(s * 2) * 8 * raise, 0), 0.35)
	set(m, "brow", CFrame.new(0, 0.025 * h * raise, 0), 0.5)
	for i = 0, 7 do
		local ax = liftAxis(i / 8 * 2 * math.pi + math.pi / 8)
		local wave = math.sin(s * 4 - i * 0.8) * 0.2 * raise
		set(m, "t" .. i .. "a", CFrame.fromAxisAngle(ax, raise * 0.9 - bow * 0.2 + wave), 0.5)
		set(m, "t" .. i .. "b", CFrame.fromAxisAngle(ax, raise * 0.5 + wave), 0.5)
		set(m, "t" .. i .. "c", CFrame.fromAxisAngle(ax, -raise * 0.4 + bow * 0.6 + wave), 0.5)
	end
	if s > 2.3 and once(e, "ink") then
		local pe = emitter(e, "ink", partOf(m, "body"), Color3.fromRGB(40, 18, 70), 0.35 * h)
		if pe then
			pe:Emit(40)
		end
		local f = fx()
		if f.A then
			f.A.play("land_water", { at = e.model.PrimaryPart, pitch = 0.7, volume = 0.7 })
		end
	end
end

-- Maelstrom Serpent: rears to its full height, roars, and the whirlpool races around it
ACT_FN["Maelstrom Serpent"] = function(e, m, tt, s, h)
	local rear = window(s, 0.2, 4.6, 0.8)
	SEA.BigSerpent(e, m, tt, h, if s > 1.4 and s < 3.6 then "roar" else "idle", s)
	set(m, "body", CFrame.new(0, rear * 0.05 * h, 0) * rot(-4 * rear, math.sin(s * 0.8) * 10 * rear, 0), 0.3)
	for i = 1, 8 do
		set(m, "seg" .. i, rot(2.5 * rear + math.sin(s * 2 - i * 0.6) * 3, math.sin(s * 1.6 - i * 0.7) * 7 * rear, 0), 0.35)
	end
	if m.pool then
		e.poolA = (e.poolA or 0) + 0.25 * rear
		m.pool.Transform = CFrame.Angles(0, e.poolA, 0)
	end
	if s > 1.4 and once(e, "spray") then
		local pe = emitter(e, "spray", partOf(m, "pool"), Color3.fromRGB(225, 250, 255), 0.06 * h)
		if pe then
			pe:Emit(40)
		end
		local f = fx()
		if f.C then
			f.C.rumble(e.model:GetPivot().Position, 0.5, 0.8)
		end
	end
end

for sp, len in { Barnacrab = 2.6, Puffcannon = 2.8, Gullbeard = 3, Sharkhook = 2.6, Lanternjelly = 3.4, ["Anchor Turtle"] = 3.6, Sirenfish = 3.6, Bonewhale = 4.4, Inkmaw = 4, ["Maelstrom Serpent"] = 4.8 } do
	ACTS[sp] = len
end

-- ---------------------------------------------------------------- eyes and footsteps
-- Eyes are the dark voxels of the head; a blink paints them with the head's own colour for a moment.
local EYE = Color3.fromRGB(27, 27, 34)
local function findEyes(e: any)
	e.eyeScan = true
	local eyes, counts, best, bestN = {}, {}, nil, 0
	for _, p in Voxel.parts(e.model) do
		local g = p:GetAttribute("Group")
		if g == "head" or g == "eyeR" or g == "eyeL" then
			local c = (p:GetAttribute("C") :: Color3?) or p.Color
			if math.abs(c.R - EYE.R) + math.abs(c.G - EYE.G) + math.abs(c.B - EYE.B) < 0.06 then
				table.insert(eyes, p)
			else
				local k = c:ToHex()
				counts[k] = (counts[k] or 0) + 1
				if counts[k] > bestN then
					best, bestN = p, counts[k]
				end
			end
		end
	end
	if #eyes > 0 and #eyes <= 16 and best then
		e.eyes = eyes
		e.skin = best
	end
end

local function setEyes(e: any, closed: boolean)
	if e.eyesClosed == closed then
		return
	end
	e.eyesClosed = closed
	if closed then
		e.eyeColors = {}
		for i, p in e.eyes do
			e.eyeColors[i] = p.Color
			p.Color = e.skin.Color:Lerp(Color3.new(0, 0, 0), 0.15)
		end
	elseif e.eyeColors then
		for i, p in e.eyes do
			p.Color = e.eyeColors[i] or p.Color
		end
	end
end

local function blink(e: any, t: number)
	if not e.eyeScan then
		findEyes(e)
	end
	if not e.eyes then
		return
	end
	local closed = e.mode == "sleep"
	if not closed then
		e.nextBlink = e.nextBlink or (t + 1 + math.random() * 3)
		if t >= e.nextBlink then
			e.blinkEnd = t + 0.12 + (e.heavy or 0) * 0.12 -- big creatures blink slowly
			e.nextBlink = t + (if math.random() < 0.2 then 0.35 else 2 + math.random() * 3.5)
		end
		closed = e.blinkEnd ~= nil and t < e.blinkEnd
	end
	setEyes(e, closed)
end

-- one foot lands: dust under it, and for the big ones a thud and a camera tremor that fade with distance
local function footfall(e: any, hw: number, left: boolean, t: number)
	if hw < 4.5 or (e.lastStep and t - e.lastStep < 0.12) then
		return
	end
	e.lastStep = t
	local f = fx()
	local pv = e.model:GetPivot()
	local pos = (pv * CFrame.new((if left then -1 else 1) * hw * 0.16, 0.1, 0)).Position
	local d = (workspace.CurrentCamera.CFrame.Position - pos).Magnitude
	local reach = 40 + hw * 6
	if d > reach then
		return
	end
	if f.C then
		f.C.dust(pos, DUST, math.floor(3 + hw * 0.5), hw * 0.1)
		if hw >= 10 then
			f.C.rumble(pos, math.min(0.9, (hw - 8) * 0.07), 0.22)
		end
	end
	if f.A and hw >= 7 then
		f.A.play("land_ground", { at = e.model.PrimaryPart, pitch = math.clamp(1.5 - hw * 0.045, 0.45, 1.1), volume = math.clamp((1 - d / reach) * hw / 18, 0.05, 0.55) })
	end
end

local function animate(e: Entry, t: number)
	local m = e.motors
	local tt = t + e.phase
	local h = (e.model:GetAttribute("Height") :: number?) or 3
	local hw = shownHeight(e.model)
	local ea = e :: any
	-- weight: the taller it stands, the slower and heavier it moves
	ea.wf = math.clamp((4 / math.max(hw, 0.5)) ^ 0.45, 0.4, 1.25)
	ea.heavy = math.clamp((hw - 5) / 15, 0, 1)
	ea.cyc = nil
	local mode = e.mode
	local s = os.clock() - (e.modeStart or 0)
	local arch = e.archetype
	local quad = arch == "Quadruped" or arch == "BigQuadruped"
	if mode == "act" and ACT_FN[e.species] and s < (ACTS[e.species] or 0) then
		ACT_FN[e.species](e, m, tt, s, h)
	elseif SEA[arch] then
		SEA[arch](ea, m, tt, h, if mode == "act" then "idle" else mode, s)
	elseif arch == "Floater" then
		if m.body then
			m.body.Transform = CFrame.new(0, math.sin(tt * 1.6) * 0.07 * h, 0) * rot(math.sin(tt * 0.8) * 6, 0, math.sin(tt * 1.1) * 4)
		end
		local roar = mode == "roar"
		if m.orbit then
			m.orbit.Transform = CFrame.Angles(0, tt * (if roar then 3 else 0.7), 0)
		end
		if m.iris then
			m.iris.Transform = if roar then rot(math.sin(tt * 23) * 6, math.cos(tt * 19) * 8, 0) else rot(math.sin(tt * 0.9) * 10, math.sin(tt * 0.55 + 1) * 16 + lookYaw(e), 0)
		end
		for i = 1, 6 do
			local eye = m["eye" .. i]
			if eye then
				local ph = (tt * 0.6 + i * 1.37) % 3.2
				local a = if ph < 0.32 then math.sin(ph / 0.32 * math.pi) * 180 else 0
				eye.Transform = CFrame.Angles(math.rad(a), 0, 0)
			end
		end
	else
		local moving = mode == "walk" or mode == "run" or mode == "idle" or mode == "act"
		if arch == "Flyer" then
			flyerGait(e, m, tt, h, if mode == "act" then "idle" else mode)
		elseif moving and quad then
			quadGait(e, m, tt, h, if mode == "act" then "idle" else mode)
		elseif moving then
			bipedGait(e, m, tt, h, if mode == "act" then "idle" else mode)
		else
			-- poses keep the gait's breathing underneath
			if quad then
				quadGait(e, m, tt, h, "idle")
			elseif arch ~= "Flyer" then
				bipedGait(e, m, tt, h, "idle")
			end
			restPose(e, m, tt, s, h, mode, quad)
		end
		if mode == "idle" or mode == "walk" or mode == "roar" then
			personality(e, m, tt, mode == "roar", mode == "walk")
		end
	end
	if ea.cyc then
		local up = math.sin(ea.cyc) >= 0
		if ea.stepSign ~= nil and up ~= ea.stepSign then
			footfall(ea, hw, up, t)
		end
		ea.stepSign = up
	else
		ea.stepSign = nil
	end
	if arch ~= "Floater" and arch ~= "Capsule" then
		blink(ea, t)
	end
	if m.core then
		m.core.Transform = CFrame.Angles(0, tt * 2.5, 0)
	end
	-- hide action props once the action is over
	local ep = (e :: any).props
	if mode ~= "act" then
		ea.once = nil
	end
	if ep and mode ~= "act" then
		local fish = ep.fish
		if fish then
			fish.Transparency = 1
		end
		for i = 1, 4 do
			local b = ep["bolt" .. i]
			if b then
				b.Transparency = 1
			end
		end
		if ep.embers then
			ep.embers.Rate = 0
		end
		for i = 1, 3 do
			local b = ep["aurora" .. i]
			if b then
				b.Transparency = NumberSequence.new(1)
			end
		end
		if (e :: any).plateList and not (e :: any).platesReset then
			for _, pl in (e :: any).plateList do
				pl.part.Material = pl.mat
				pl.part.Color = pl.color
			end
		end
		(e :: any).platesReset = true
	elseif ep then
		(e :: any).platesReset = false
	end
	local al = e.auraLight
	if al then
		al.Brightness = (if mode == "roar" or mode == "act" then 3 else 1.4) + math.sin(tt * 2) * 0.4
	end
	if e.prism then
		for _, pr in e.prism do
			local hue = (pr.h + t * 0.25 + pr.part.Position.Y * 0.04) % 1
			pr.part.Color = Color3.fromHSV(hue, pr.s, pr.v)
		end
	end
	if e.ghosts then
		local base = e.model:GetPivot()
		for i, g in e.ghosts do
			local lag = math.sin(t * 2 - i * 0.7)
			g:PivotTo(base * CFrame.new((if i == 1 then -1 else 1) * h * 0.35, h * 0.05 * lag, h * 0.25 * i))
		end
	end
end

local acc = 0
-- Motor6D.Transform must be written before the physics step (PreSimulation) to show the same frame.
RunService.PreSimulation:Connect(function(dt)
	acc += dt
	if acc < 1 / 30 then
		return
	end
	acc = 0
	local cam = workspace.CurrentCamera
	local camPos = cam.CFrame.Position
	local t = os.clock()
	for _, e in live do
		local root = e.model.PrimaryPart
		if root and e.model.Parent then
			local d = (root.Position - camPos).Magnitude
			local h = (e.model:GetAttribute("Height") :: number?) or 3
			if e.mode ~= "idle" or d < 140 + h * 10 then
				animate(e, t)
			end
		end
	end
end)

return Creatures

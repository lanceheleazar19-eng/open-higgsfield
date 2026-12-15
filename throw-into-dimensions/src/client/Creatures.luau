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

function Creatures.setMode(model: Model, mode: string)
	local e = live[model]
	if e then
		e.mode = mode
		e.modeStart = os.clock()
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

-- Per-species personality for the big creatures: shape and motion, not only colour.
-- Positive pitch lifts the front of a part; runs after the generic rig and overrides it.
local function personality(e: Entry, m: { [string]: Motor6D }, tt: number, roar: boolean, walk: boolean)
	local sp = e.species
	local idle = not roar and not walk
	if sp == "Thunderhorn" then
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
				m.body.Transform = m.body.Transform * CFrame.new(0, -0.03 * guard * ((e.model:GetAttribute("Height") :: number?) or 3), 0)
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
			local h = (e.model:GetAttribute("Height") :: number?) or 3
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
			local h = (e.model:GetAttribute("Height") :: number?) or 3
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

local function animate(e: Entry, t: number)
	local m = e.motors
	local p = e.phase
	local roar = e.mode == "roar"
	local walk = e.mode == "walk" or e.mode == "hop"
	local hop = e.mode == "hop"
	local tt = t + p
	local breathe = math.sin(tt * 2.2)
	local h = (e.model:GetAttribute("Height") :: number?) or 3
	if e.archetype == "Floater" and m.body then
		m.body.Transform = CFrame.new(0, math.sin(tt * 1.6) * 0.07 * h, 0) * rot(math.sin(tt * 0.8) * 6, 0, math.sin(tt * 1.1) * 4)
	elseif m.body then
		local bob = if hop then math.abs(math.sin(tt * 6)) * 0.22 * h elseif walk then math.abs(math.sin(tt * 8)) * 0.05 * h else breathe * 0.012 * h
		m.body.Transform = CFrame.new(0, bob, 0) * rot(if roar then -6 else 0, 0, 0)
	end
	if m.head then
		local pitch = if roar then 22 + math.sin(tt * 18) * 3 else math.sin(tt * 1.3) * 5
		m.head.Transform = rot(pitch, math.sin(tt * 0.9) * 10, 0)
	end
	if m.neck then
		m.neck.Transform = rot(if roar then 12 else math.sin(tt * 1.1) * 4, math.sin(tt * 0.7) * 6, 0)
	end
	if m.jaw then
		local open = if roar then 26 else math.max(0, math.sin(tt * 1.7)) * 8
		m.jaw.Transform = rot(-open, 0, 0)
	end
	if m.tail then
		m.tail.Transform = rot(math.sin(tt * 1.5) * 4, math.sin(tt * (if roar then 9 else 2.2)) * (if roar then 18 else 12), 0)
	end
	for _, side in { "R", "L" } do
		local s = if side == "R" then 1 else -1
		local w = m["wing" .. side]
		if w then
			w.Transform = rot(0, 0, s * math.sin(tt * (if roar then 14 else 6)) * (if roar then 35 else 22))
		end
		local swing = if walk then math.sin(tt * 8 + (if side == "R" then 0 else math.pi)) * 25 else 0
		if m["leg" .. side] then
			m["leg" .. side].Transform = rot(swing, 0, 0)
		end
		if m["legF" .. side] then
			m["legF" .. side].Transform = rot(swing, 0, 0)
		end
		if m["legB" .. side] then
			m["legB" .. side].Transform = rot(-swing, 0, 0)
		end
		if m["arm" .. side] then
			m["arm" .. side].Transform = rot(if roar then -30 else math.sin(tt * 2) * 8, 0, 0)
		end
	end
	if m.sail then
		m.sail.Transform = rot(0, 0, math.sin(tt * 1.4) * 2)
	end
	if m.core then
		m.core.Transform = CFrame.Angles(0, tt * 2.5, 0)
	end
	-- The Watcher: the orbit spins, the iris looks around, little eyes blink out of sync
	if m.orbit then
		m.orbit.Transform = CFrame.Angles(0, tt * (if roar then 3 else 0.7), 0)
	end
	if m.iris then
		local look = if roar then rot(math.sin(tt * 23) * 6, math.cos(tt * 19) * 8, 0) else rot(math.sin(tt * 0.9) * 10, math.sin(tt * 0.55 + 1) * 16, 0)
		m.iris.Transform = look
	end
	for i = 1, 6 do
		local eye = m["eye" .. i]
		if eye then
			local ph = (tt * 0.6 + i * 1.37) % 3.2
			local a = if ph < 0.32 then math.sin(ph / 0.32 * math.pi) * 180 else 0
			eye.Transform = CFrame.Angles(math.rad(a), 0, 0)
		end
	end
	personality(e, m, tt, roar, walk)
	local al = e.auraLight
	if al then
		al.Brightness = (if roar then 3 else 1.4) + math.sin(tt * 2) * 0.4
	end
	if e.prism then
		local k = 0
		for _, pr in e.prism do
			k += 1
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

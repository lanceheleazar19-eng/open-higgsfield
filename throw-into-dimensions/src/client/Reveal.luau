-- Tiered reveal (GDD 12.3): capsule opens -> rarity cinematic -> size steps -> mutation sweep ->
-- card with glyph-decoded name, "1 in N" counter and NEW badge. Then a beam sends it to your
-- Sanctuary plot (or to storage when every slot holds a stronger creature).

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Loc = require(Shared.Localization)

local CameraRig = require(script.Parent.CameraRig)
local Creatures = require(script.Parent.Creatures)
local Hud = require(script.Parent.Hud)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)
local State = require(script.Parent.State)

local T = Loc.T
local Reveal = {}

local GLYPHS = { "◆", "▲", "●", "■", "▼", "◀", "▶", "★", "✦", "⬟", "◉", "✚" } -- Primordial "footprint" glyphs

local canvas: Frame
local speedUp = 1

function Reveal.init(parent: Frame)
	canvas = parent
end

local function wait(seconds: number)
	local t = 0
	while t < seconds do
		t += RunService.RenderStepped:Wait() * speedUp
	end
end

local function neonPart(size: Vector3, color: Color3, cf: CFrame, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	if shape then
		p.Shape = shape
	end
	p.Parent = workspace
	return p
end

local function burst(pos: Vector3, color: Color3, count: number, speed: number, size: number?)
	local p = neonPart(Vector3.new(0.2, 0.2, 0.2), color, CFrame.new(pos))
	p.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.8, 1.6)
	pe.Speed = NumberRange.new(speed * 0.4, speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	pe.LightEmission = 0.8
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 0.8), NumberSequenceKeypoint.new(1, 0) })
	pe.Acceleration = Vector3.new(0, -14, 0)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-200, 200)
	pe.Shape = Enum.ParticleEmitterShape.Sphere
	pe.Parent = p
	pe:Emit(count)
	task.delay(3, function()
		p:Destroy()
	end)
end

local function setDark(amount: number, tint: Color3, seconds: number)
	local cc = Lighting:FindFirstChild("RevealGrade") :: ColorCorrectionEffect?
	if not cc then
		local n = Instance.new("ColorCorrectionEffect")
		n.Name = "RevealGrade"
		n.Parent = Lighting
		cc = n
	end
	UI.tween(cc :: ColorCorrectionEffect, seconds, { Brightness = -amount, TintColor = tint, Contrast = amount * 0.6 })
end

local function clearDark(seconds: number)
	local cc = Lighting:FindFirstChild("RevealGrade")
	if cc then
		UI.tween(cc, seconds, { Brightness = 0, TintColor = Color3.new(1, 1, 1), Contrast = 0 })
		task.delay(seconds + 0.1, function()
			cc:Destroy()
		end)
	end
end

-- ---------------------------------------------------------------- card UI
local function buildCard(c, rarityColor: Color3)
	local card = UI.frame(canvas, {
		size = UDim2.fromOffset(420, 300),
		pos = UDim2.new(1, -24, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Color3.fromRGB(30, 26, 52),
		radius = 26,
		strokeSize = 5,
		strokeColor = rarityColor,
		z = 30,
		name = "RevealCard",
	})
	UI.gradient(card, Color3.fromRGB(60, 50, 100), Color3.fromRGB(24, 20, 44))
	local rdef = Config.Rarities[Config.RarityIndex[c.rarity]]
	local badge = UI.frame(card, {
		size = UDim2.fromOffset(220, 44),
		pos = UDim2.new(0.5, 0, 0, -22),
		anchor = Vector2.new(0.5, 0),
		color = rarityColor,
		radius = 22,
		strokeSize = 4,
		z = 31,
	})
	UI.text(badge, {
		text = rdef.shape .. " " .. string.upper(T("rarity_" .. c.rarity)),
		font = UI.TITLE,
		size = UDim2.new(1, -16, 1, -8),
		pos = UDim2.fromOffset(8, 4),
		z = 32,
		max = 30,
	})
	local name = UI.text(card, {
		text = "",
		font = UI.TITLE,
		size = UDim2.new(1, -30, 0, 64),
		pos = UDim2.fromOffset(15, 34),
		z = 31,
		max = 56,
		strokeSize = 4,
	})
	local lines = {}
	for i = 1, 4 do
		lines[i] = UI.text(card, {
			text = "",
			size = UDim2.new(1, -40, 0, 30),
			pos = UDim2.fromOffset(20, 104 + (i - 1) * 34),
			alignX = Enum.TextXAlignment.Left,
			z = 31,
			max = 28,
		})
	end
	local odds = UI.text(card, {
		text = "",
		font = UI.TITLE,
		size = UDim2.new(1, -30, 0, 44),
		pos = UDim2.new(0, 15, 1, -54),
		color = UI.GOLD,
		z = 31,
		max = 40,
	})
	UI.pop(card, 0.5)
	return card, name, lines, odds
end

local function decode(label: TextLabel, final: string, seconds: number)
	local n = utf8.len(final) or #final
	local chars = {}
	for _, cp in utf8.codes(final) do
		table.insert(chars, utf8.char(cp))
	end
	local t = 0
	while t < seconds do
		t += RunService.RenderStepped:Wait() * speedUp
		local revealed = math.floor(n * t / seconds)
		local s = {}
		for i = 1, n do
			if i <= revealed then
				s[i] = chars[i]
			elseif chars[i] == " " then
				s[i] = " "
			else
				s[i] = GLYPHS[math.random(1, #GLYPHS)]
			end
		end
		label.Text = table.concat(s)
		if math.random() < 0.3 then
			Sfx.play("click", 1.6 + math.random() * 0.4, 0.15)
		end
	end
	label.Text = final
end

local function countOdds(label: TextLabel, n: number, seconds: number)
	local t = 0
	while t < seconds do
		t += RunService.RenderStepped:Wait() * speedUp
		local u = math.min(t / seconds, 1)
		local v = math.floor(n ^ (u ^ 0.6))
		label.Text = T("one_in", { n = Loc.group(math.max(1, v)) })
	end
	label.Text = T("one_in", { n = Loc.group(n) })
	if n >= 1000000 then
		task.spawn(function()
			for _ = 1, 12 do
				label.Rotation = math.random(-3, 3)
				task.wait(0.04)
			end
			label.Rotation = 0
		end)
	end
end

-- spinning light rays around the capsule
local function addRays(rays: { Part }, center: Vector3, tier: number)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local alive = false
		for i, r in rays do
			if r.Parent then
				alive = true
				local t = os.clock() - t0
				local a = i / #rays * math.pi * 2 + t * (0.6 + tier * 0.15)
				r.CFrame = CFrame.new(center) * CFrame.Angles(0, a, math.rad(35 + 10 * math.sin(t * 3 + i))) * CFrame.new(0, r.Size.Y / 2, 0)
			end
		end
		if not alive then
			conn:Disconnect()
		end
	end)
end

-- ---------------------------------------------------------------- the cinematic
local SIZE_STEPS = { "Big", "Huge", "Giant", "Colossal", "Titanic" }

function Reveal.play(cap: Model, landPos: Vector3, result)
	local c = result.creature
	local tier = Config.RarityIndex[c.rarity]
	local rarityColor = UI.rgb(Config.Rarities[tier].color)
	local profile = State.profile
	local skip = profile and profile.settings and profile.settings.skipRepeats and not c.isNew and tier <= 2 and c.size == "Normal" and c.mutation == "None"
	speedUp = if skip then 2.5 else 1

	local tapConn = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			speedUp = math.max(speedUp, 2)
		end
	end)

	local ground = landPos
	local data = require(Shared.Generated.CreatureModels)[c.species]
	local baseHeight = data.size[2] * data.voxel
	local finalScale = c.scale
	local hFinal = baseHeight * finalScale

	-- camera: low shot on the capsule
	CameraRig.orbit(ground, 16, 5, math.rad(25), if tier >= 5 then 0.5 else 0.25, 3)
	Hud.setFlightMode(false)
	Hud.setBarVisible(false)
	wait(0.35)

	local rays: { Part } = {}
	if tier >= 3 then
		-- Rare+: light cracks out of the capsule
		local n = if tier >= 5 then 10 else 6
		for _ = 1, n do
			local r = neonPart(Vector3.new(0.4, 30 + tier * 6, 0.4), if tier >= 5 then UI.GOLD else rarityColor, CFrame.new(ground))
			r.Transparency = 0.3
			table.insert(rays, r)
		end
		addRays(rays, ground, tier)
		Sfx.play("ping", 0.6 + tier * 0.1, 0.7)
	end
	if tier >= 4 then
		setDark(if tier >= 6 then 0.6 else 0.3, if tier >= 5 then Color3.fromRGB(255, 230, 190) else Color3.fromRGB(210, 180, 255), 0.6)
		-- expanding ring
		local ring = neonPart(Vector3.new(0.3, 4, 4), rarityColor, CFrame.new(ground + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
		ring.Transparency = 0.2
		UI.tween(ring, 1.2, { Size = Vector3.new(0.3, 60, 60), Transparency = 1 })
		task.delay(1.3, function()
			ring:Destroy()
		end)
	end
	if tier >= 5 then
		CameraRig.setOrbit(22, 8, 1.4, 5) -- 180° orbit while the music "drops"
		wait(1.2)
	end
	if tier >= 6 then
		-- Mythic eclipse: heartbeat x3, the capsule floats and breaks apart
		for _ = 1, 3 do
			CameraRig.kick(62)
			CameraRig.shake(0.4, 0.15)
			Sfx.play("boom", 0.5, 0.8)
			cap:PivotTo(cap:GetPivot() + Vector3.new(0, 1.2, 0))
			wait(0.55)
		end
	end

	-- capsule opens: shake then the top pops
	for _ = 1, 6 do
		cap:PivotTo(CFrame.new(ground + Vector3.new(0, if tier >= 6 then 3.6 else 0, 0)) * CFrame.Angles(math.rad(math.random(-8, 8)), math.rad(math.random(-30, 30)), math.rad(math.random(-8, 8))))
		wait(0.05)
	end
	Sfx.play("boom", 1.4, 0.6)
	burst(ground + Vector3.new(0, 2, 0), rarityColor, 30 + tier * 15, 18 + tier * 4)
	CameraRig.shake(0.8 + tier * 0.2, 0.3)
	cap:Destroy()
	for _, r in rays do
		UI.tween(r, 0.5, { Transparency = 1 })
		task.delay(0.6, function()
			r:Destroy()
		end)
	end

	-- the creature: starts tiny, pops to scale 1 (or appears as a silhouette for Rare+)
	local model = Creatures.build(c.species, 1)
	model:PivotTo(CFrame.new(ground) * CFrame.Angles(0, math.rad(200), 0))
	model.Parent = workspace
	Creatures.register(model, "idle")
	Creatures.aura(model, c.rarity)
	model:ScaleTo(0.05)
	local silhouette = tier >= 3
	if silhouette then
		Creatures.silhouette(model, true)
	end
	local t = 0
	while t < 0.4 do
		t += RunService.RenderStepped:Wait() * speedUp
		local u = math.min(t / 0.4, 1)
		local back = 1 + 2.2 * (u - 1) ^ 3 + 1.2 * (u - 1) ^ 2 -- easeOutBack
		model:ScaleTo(math.max(0.05, back))
	end
	model:ScaleTo(1)
	local h1 = baseHeight
	CameraRig.orbit(ground, 8 + h1 * 2.2, h1 * 0.7, math.rad(20), if tier >= 5 then 0.35 else 0.15, h1 * 0.5)

	-- card + glyph decoding
	local card, nameLabel, lines, oddsLabel = buildCard(c, rarityColor)
	local decodeTime = if tier >= 3 then 0.8 + tier * 0.1 else 0.35
	if silhouette then
		Creatures.setMode(model, "idle")
	end
	decode(nameLabel, c.species, decodeTime)
	if silhouette then
		Creatures.silhouette(model, false)
		burst(ground + Vector3.new(0, h1 * 0.6, 0), rarityColor, 40, 14)
		Sfx.play("ping", 1, 0.8)
	end
	if tier >= 5 then
		Creatures.setMode(model, "roar")
		CameraRig.shake(1.2, 0.8)
		Sfx.play("boom", 0.4, 1)
		local beam = neonPart(Vector3.new(400, 4, 4), rarityColor, CFrame.new(ground + Vector3.new(0, 200, 0)) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
		beam.Transparency = 0.3
		UI.tween(beam, 2.5, { Transparency = 1, Size = Vector3.new(400, 0.5, 0.5) })
		task.delay(2.6, function()
			beam:Destroy()
		end)
		for _ = 1, 3 do
			burst(ground + Vector3.new(math.random(-6, 6), h1 + 4, math.random(-6, 6)), UI.GOLD, 40, 25, 1.2)
			wait(0.25)
		end
		wait(0.8)
		Creatures.setMode(model, "idle")
	elseif tier >= 3 then
		Creatures.setMode(model, "roar")
		wait(0.6)
		Creatures.setMode(model, "idle")
	end

	lines[1].Text = T("rarity_" .. c.rarity) .. " · " .. T("size_Normal")
	lines[2].Text = T("height", { v = Loc.decimal(c.metres / c.scale, 1) })

	-- size steps: grow tier by tier with a holographic-ruler feel (GDD 12.3)
	if c.size ~= "Normal" then
		local sizes = {}
		for _, s in Config.Sizes do
			sizes[s.id] = s
		end
		for _, sid in SIZE_STEPS do
			local s = sizes[sid]
			local target = if sid == c.size then finalScale else (s.scale[1] + s.scale[2]) / 2
			local from = model:GetScale()
			local tt = 0
			Sfx.play("boom", 1.2 - (s.mult / 50), 0.8)
			CameraRig.shake(0.3 + math.log(s.mult + 1) * 0.3, 0.25)
			while tt < 0.45 do
				tt += RunService.RenderStepped:Wait() * speedUp
				local u = math.min(tt / 0.45, 1)
				model:ScaleTo(from + (target - from) * (1 - (1 - u) ^ 3))
			end
			local hh = baseHeight * target
			CameraRig.orbit(ground, 8 + hh * 2.1, hh * 0.75, math.rad(20 + 10 * target), 0.15, hh * 0.5)
			Hud.banner(string.upper(T("size_" .. sid)) .. "!", Color3.fromRGB(120, 255, 200), 0.8)
			lines[1].Text = T("rarity_" .. c.rarity) .. " · " .. T("size_" .. sid)
			lines[2].Text = T("height", { v = Loc.decimal(c.metres * target / finalScale, 1) })
			wait(0.55)
			if sid == c.size then
				break
			end
		end
		if c.size == "Colossal" or c.size == "Titanic" then
			CameraRig.orbit(ground, hFinal * 1.4, hFinal * 1.6, math.rad(30), 0.1, hFinal * 0.4) -- high angle to feel the scale
			wait(1)
		end
	end
	lines[2].Text = T("height", { v = Loc.decimal(c.metres, 1) })

	-- mutation sweep
	if c.mutation ~= "None" then
		local sweep = neonPart(Vector3.new(hFinal * 2 + 4, 0.4, hFinal * 2 + 4), Color3.new(1, 1, 1), CFrame.new(ground))
		sweep.Transparency = 0.2
		UI.tween(sweep, 0.7, { CFrame = CFrame.new(ground + Vector3.new(0, hFinal + 2, 0)), Transparency = 1 })
		task.delay(0.8, function()
			sweep:Destroy()
		end)
		wait(0.5)
		Creatures.applyMutation(model, c.mutation)
		Sfx.play("ping", 1.8, 0.9)
		Hud.banner(string.upper(T("mut_" .. c.mutation)) .. " ×" .. tostring(c.mutationMult), Color3.fromRGB(255, 140, 255), 1.4)
		wait(0.8)
	end
	lines[3].Text = (if c.mutation ~= "None" then T("mut_" .. c.mutation) .. " · " else "") .. T("income_card", { v = Loc.short(c.income) })
	if c.isNew then
		lines[4].Text = "⭐ " .. T("new_discovery")
		lines[4].TextColor3 = UI.GOLD
		UI.pop(lines[4], 0.3)
	end
	countOdds(oddsLabel, c.oneIn, if tier >= 4 then 1.2 else 0.6)
	clearDark(0.6)

	-- hold the card a moment (tap to continue)
	local hold = if skip then 0.4 else (if tier >= 5 then 2.8 else 1.8)
	wait(hold)
	tapConn:Disconnect()

	-- a beam of light sends the creature to your Sanctuary plot
	UI.tween(card, 0.3, { Position = UDim2.new(1, 460, 0.5, 0) })
	local beam = neonPart(Vector3.new(hFinal * 0.9 + 2, 400, hFinal * 0.9 + 2), rarityColor:Lerp(Color3.new(1, 1, 1), 0.5), CFrame.new(ground + Vector3.new(0, 200, 0)))
	beam.Transparency = 0.5
	UI.tween(beam, 0.7, { Size = Vector3.new(0.2, 400, 0.2), Transparency = 1 })
	task.delay(0.75, function()
		beam:Destroy()
	end)
	local from = model:GetScale()
	local fromPivot = model:GetPivot()
	t = 0
	while t < 0.45 do
		t += RunService.RenderStepped:Wait()
		local u = math.min(t / 0.45, 1)
		model:ScaleTo(math.max(0.02, from * (1 - u)))
		model:PivotTo(fromPivot + Vector3.new(0, u * u * hFinal * 3, 0))
	end
	burst(ground + Vector3.new(0, 1, 0), rarityColor, 20, 10)
	local storedKey = if result.stored == "placed" then "sent_plot" elseif result.stored == "released" then "sent_released" else "sent_storage"
	Hud.toast((if result.stored == "placed" then "🏡 " else "📦 ") .. T(storedKey, { creature = c.species }), 3)
	model:Destroy()
	task.delay(0.35, function()
		card:Destroy()
	end)
	speedUp = 1
end

return Reveal

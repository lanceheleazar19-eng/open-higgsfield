-- Flight (GDD 3.4, 12.2): pad -> portal -> over the real terrain of Primordial Isle -> landing.
-- The server already decided the distance; this client only plays it back.
-- Feel: slow lift-off then a hard boost through the portal, sonic-boom ring, speed lines and FOV
-- ramp, exhaust particles, terrain-following altitude (hills, river canyon, volcano), zone banners,
-- slow-motion final approach and an impact with dust or a splash. Barrier crash at 1000 m.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Loc = require(Shared.Localization)
local CourseData = require(Shared.Generated.CourseData)

local Audio = require(script.Parent.Audio)
local Creatures = require(script.Parent.Creatures)
local Hud = require(script.Parent.Hud)
local UI = require(script.Parent.UI)
local WorldFx = require(script.Parent.WorldFx)
local CameraRig = require(script.Parent.CameraRig)
local Cinematic = require(script.Parent.Cinematic)
local Impact = require(script.Parent.Impact)

local T = Loc.T
local Flight = {}

local CAPSULE_SCALE = 1.6

local function emitter(parent: Instance, props): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	for k, v in props do
		(pe :: any)[k] = v
	end
	pe.Parent = parent
	return pe
end

function Flight.makeCapsule(id: string?): Model
	local key = "Capsule" .. (id or "AmberPod")
	local cap = Creatures.build(key, CAPSULE_SCALE)
	cap.Name = "MyCapsule"
	cap:SetAttribute("Species", nil)
	Creatures.register(cap)
	local root = cap.PrimaryPart :: BasePart
	local def = Config.CapsuleById[id or "AmberPod"] or Config.Capsules[1]
	local tint = UI.rgb(def.color)
	local h = (cap:GetAttribute("Height") :: number?) or 3
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(-0.9, h * 0.5, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0.9, h * 0.5, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.7
	trail.LightEmission = 1
	trail.Color = ColorSequence.new(tint:Lerp(Color3.new(1, 1, 1), 0.3), Color3.fromRGB(150, 90, 255))
	trail.Transparency = NumberSequence.new(0.05, 1)
	trail.WidthScale = NumberSequence.new(1.3, 0.1)
	trail.Enabled = false
	trail.Parent = root
	-- exhaust at the base of the capsule (the capsule flies nose first)
	local base = Instance.new("Attachment")
	base.Name = "Exhaust"
	base.Position = Vector3.new(0, 0.2, 0)
	base.Parent = root
	emitter(base, {
		Name = "Fire",
		Rate = 0,
		Lifetime = NumberRange.new(0.25, 0.45),
		Speed = NumberRange.new(10, 18),
		SpreadAngle = Vector2.new(14, 14),
		EmissionDirection = Enum.NormalId.Bottom,
		Color = ColorSequence.new(Color3.fromRGB(255, 240, 180), tint),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0.2) }),
		Transparency = NumberSequence.new(0, 1),
	})
	emitter(base, {
		Name = "Smoke",
		Rate = 0,
		Lifetime = NumberRange.new(0.8, 1.4),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Bottom,
		Color = ColorSequence.new(Color3.fromRGB(240, 235, 255)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 4) }),
		Transparency = NumberSequence.new(0.4, 1),
	})
	emitter(root, {
		Name = "Sparks",
		Rate = 0,
		Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(4, 10),
		SpreadAngle = Vector2.new(180, 180),
		Color = ColorSequence.new(Color3.fromRGB(255, 230, 140)),
		LightEmission = 1,
		Size = NumberSequence.new(0.25, 0),
	})
	local light = Instance.new("PointLight")
	light.Color = tint
	light.Range = 16
	light.Brightness = 1
	light.Parent = root
	return cap
end

-- Cosmetics live in WorldFx so other players' capsules wear theirs too.
Flight.dress = WorldFx.dress

local function fx(cap: Model, name: string): ParticleEmitter?
	return (cap.PrimaryPart :: BasePart):FindFirstChild(name, true) :: ParticleEmitter?
end

-- Charge build-up (v0.3 feel spec): the capsule rises, shakes and spins faster, rings of energy
-- climb around it, the hum rises in pitch, and the sweet zone answers with a bright "ready" ping.
local chargeLoop: Sound? = nil
local nextRing = 0
local wasSweet = false
local chargeAura: Part? = nil

-- holdCF (v0.4.1): the capsule is in the thrower's hand; padCF is then the spot at their feet.
function Flight.charge(cap: Model, padCF: CFrame, power: number, inSweet: boolean?, holdCF: CFrame?)
	local t = os.clock()
	local jitter = power * power * 0.16
	if holdCF then
		cap:PivotTo(holdCF * CFrame.new(math.sin(t * 70) * jitter * 0.4, 0, math.cos(t * 63) * jitter * 0.4) * CFrame.Angles(0, t * (1 + power * 10), 0))
	else
		cap:PivotTo(padCF * CFrame.new(math.sin(t * 70) * jitter, 0.1 + power * 0.9, math.cos(t * 63) * jitter) * CFrame.Angles(0, t * (1 + power * 10), 0))
	end
	local root = cap.PrimaryPart :: BasePart
	local light = root:FindFirstChildOfClass("PointLight")
	if light then
		light.Brightness = 1 + power * 8 + (if inSweet then 4 else 0)
		light.Range = 16 + power * 16
	end
	local sparks = fx(cap, "Sparks")
	if sparks then
		sparks.Rate = power * 70 + (if inSweet then 60 else 0)
	end
	local smoke = fx(cap, "Smoke")
	if smoke then
		smoke.Rate = power * 25
	end
	-- the hum
	if not chargeLoop or not chargeLoop.Parent then
		chargeLoop = Audio.loop("charge_loop", 0.35)
	end
	if chargeLoop then
		chargeLoop.PlaybackSpeed = 0.8 + power * 0.9
		chargeLoop.Volume = 0.25 + power * 0.35
	end
	-- energy rings climbing the capsule, faster with more power
	if t >= nextRing then
		nextRing = t + 0.42 - power * 0.3
		local col = if inSweet then UI.GOLD else Color3.fromRGB(150, 220, 255):Lerp(Color3.fromRGB(255, 160, 60), power)
		local base = padCF.Position + Vector3.new(0, 0.3, 0)
		local r = Instance.new("Part")
		r.Shape = Enum.PartType.Cylinder
		r.Anchored, r.CanCollide, r.CanQuery, r.CastShadow = true, false, false, false
		r.Material = Enum.Material.Neon
		r.Color = col
		r.Transparency = 0.25
		r.Size = Vector3.new(0.25, 7 + power * 3, 7 + power * 3)
		r.CFrame = CFrame.new(base) * CFrame.Angles(0, 0, math.rad(90))
		r.Parent = workspace
		UI.tween(r, 0.55, { CFrame = CFrame.new(base + Vector3.new(0, 5 + power * 3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Size = Vector3.new(0.1, 2, 2), Transparency = 1 })
		task.delay(0.6, function()
			r:Destroy()
		end)
	end
	-- a glowing column at the pad that thickens with the power
	if not chargeAura or not chargeAura.Parent then
		local a = Instance.new("Part")
		a.Shape = Enum.PartType.Cylinder
		a.Anchored, a.CanCollide, a.CanQuery, a.CastShadow = true, false, false, false
		a.Material = Enum.Material.Neon
		a.Parent = workspace
		chargeAura = a
	end
	local aura = chargeAura :: Part
	aura.Color = if inSweet then UI.GOLD else Color3.fromRGB(120, 200, 255):Lerp(Color3.fromRGB(255, 120, 40), power)
	aura.Transparency = 0.82 - power * 0.18 + math.sin(t * 30) * 0.03
	aura.Size = Vector3.new(14, 4 + power * 3, 4 + power * 3)
	aura.CFrame = CFrame.new(padCF.Position + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(90))
	if inSweet and not wasSweet then
		Audio.play("charge_full", { volume = 0.7 })
	end
	wasSweet = inSweet == true
end

local function stopCharge()
	if chargeLoop then
		chargeLoop:Destroy()
		chargeLoop = nil
	end
	if chargeAura then
		chargeAura:Destroy()
		chargeAura = nil
	end
	wasSweet = false
end
Flight.stopCharge = stopCharge

-- Back to rest on the pad (charge cancelled).
function Flight.rest(cap: Model, padCF: CFrame)
	stopCharge()
	cap:PivotTo(padCF)
	for _, n in { "Sparks", "Smoke", "Fire" } do
		local e = fx(cap, n)
		if e then
			e.Rate = 0
		end
	end
end

local function flash(color: Color3, strength: number, seconds: number?)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.TintColor = color
	cc.Brightness = if UI.reduceFlashes then strength * 0.25 else strength
	cc.Parent = Lighting
	UI.tween(cc, seconds or 0.45, { Brightness = 0, TintColor = Color3.new(1, 1, 1) })
	task.delay((seconds or 0.45) + 0.05, function()
		cc:Destroy()
	end)
end

-- giant centre text that slams in and fades (PERFECT!, NEW RECORD!, dimension names)
local function slam(text: string, color: Color3, y: number, height: number, seconds: number)
	local canvas = Hud.canvas()
	local l = UI.text(canvas, {
		text = text,
		font = UI.TITLE,
		size = UDim2.fromOffset(1000, height),
		pos = UDim2.fromScale(0.5, y),
		anchor = Vector2.new(0.5, 0.5),
		color = color,
		max = height,
		strokeSize = 7,
		z = 40,
	})
	l.Rotation = math.random(-5, 5)
	UI.pop(l, 2.2)
	task.delay(seconds, function()
		UI.tween(l, 0.25, { TextTransparency = 1, Position = UDim2.fromScale(0.5, y - 0.05) })
		task.delay(0.3, function()
			l:Destroy()
		end)
	end)
end
Flight.slam = slam

local function puff(pos: Vector3, color: Color3, count: number, speed: number, size: number?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.CFrame = CFrame.new(pos)
	p.Parent = workspace
	local pe = emitter(p, {
		Rate = 0,
		Lifetime = NumberRange.new(0.6, 1.3),
		Speed = NumberRange.new(speed * 0.5, speed),
		SpreadAngle = Vector2.new(180, 60),
		Color = ColorSequence.new(color),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 2), NumberSequenceKeypoint.new(1, (size or 2) * 2.5) }),
		Transparency = NumberSequence.new(0.15, 1),
		Acceleration = Vector3.new(0, -12, 0),
	})
	pe:Emit(count)
	task.delay(2, function()
		p:Destroy()
	end)
end
Flight.puff = puff

-- expanding neon ring (sonic boom, launch shockwave, impact). The cylinder axis is its local X.
local function ring(cf: CFrame, color: Color3, from: number, to: number, seconds: number)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.2
	p.Size = Vector3.new(0.4, from, from)
	p.CFrame = cf
	p.Parent = workspace
	UI.tween(p, seconds, { Size = Vector3.new(0.2, to, to), Transparency = 1 })
	task.delay(seconds + 0.05, function()
		p:Destroy()
	end)
end
Flight.ring = ring

-- ---------------------------------------------------------------- speed lines overlay
local lines: { Frame } = {}
local linesGui: ScreenGui? = nil
local function ensureLines()
	if linesGui then
		return
	end
	local gui = UI.screen("SpeedLines", 4)
	linesGui = gui
	for i = 1, 28 do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.AnchorPoint = Vector2.new(0, 0.5)
		f.Size = UDim2.fromOffset(160, 3)
		f.BackgroundTransparency = 1
		f.Rotation = (i / 28) * 360 + math.random(-5, 5)
		f:SetAttribute("Phase", math.random())
		f.Parent = gui
		lines[i] = f
	end
end

local function updateLines(intensity: number, t: number)
	local vp = workspace.CurrentCamera.ViewportSize
	local cx, cy = vp.X / 2, vp.Y / 2
	local maxR = math.max(vp.X, vp.Y) * 0.6
	for _, f in lines do
		local ph = ((f:GetAttribute("Phase") :: number) + t * 2.2) % 1
		local r = maxR * (0.35 + ph * 0.75)
		local a = math.rad(f.Rotation)
		f.Position = UDim2.fromOffset(cx + math.cos(a) * r, cy + math.sin(a) * r)
		f.Size = UDim2.fromOffset(80 + intensity * 220, 2 + intensity * 2)
		f.BackgroundTransparency = 1 - intensity * 0.55 * (1 - ph)
	end
end

local function hideLines()
	for _, f in lines do
		f.BackgroundTransparency = 1
	end
end

-- ---------------------------------------------------------------- the flight path
-- Cruise altitude every 5 m: highest ground in the next 45 m + clearance, smoothed so it glides.
-- Over the sea (dim 2) it never drops near the waves and stays higher, to show islands and ships.
local function cruiseTable(d: number, dim: number?): { number }
	local n = math.floor(d / 5) + 2
	local raw = {}
	for i = 1, n do
		if dim == 2 then
			raw[i] = math.max(WorldFx.ceiling((i - 1) * 5, 45, dim), CourseData.seaLevel) + 14
		else
			raw[i] = WorldFx.ceiling((i - 1) * 5, 45) + 9
		end
	end
	local out = {}
	for i = 1, n do
		local s, c = 0, 0
		for k = i - 4, i + 4 do
			if raw[k] then
				s += raw[k]
				c += 1
			end
		end
		out[i] = math.max(raw[i], s / c)
	end
	return out
end

local function sample(tbl: { number }, m: number): number
	local f = m / 5 + 1
	local i = math.clamp(math.floor(f), 1, #tbl - 1)
	local u = math.clamp(f - i, 0, 1)
	return tbl[i] + (tbl[i + 1] - tbl[i]) * u
end

local function smoothstep(a: number, b: number, x: number): number
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

-- Plays the whole flight. Yields until the capsule has landed. Returns the landing position.
-- ---------------------------------------------------------------- zone gates
-- A cubic portal ring (16 neon blocks + a soft disc) stands where each zone begins; the capsule
-- flies through it and the ring bursts outwards. Built when the capsule approaches, gone after.
local function buildGate(center: Vector3, color: Color3, radius: number): Model
	local m = Instance.new("Model")
	m.Name = "ZoneGate"
	local n = 16
	for i = 1, n do
		local a = i / n * math.pi * 2
		local b = Instance.new("Part")
		b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
		b.Material = Enum.Material.Neon
		b.Color = if i % 2 == 0 then color else color:Lerp(Color3.new(1, 1, 1), 0.45)
		b.Name = "S" .. i
		b.Size = Vector3.new(radius * 0.42, radius * 0.42, radius * 0.42)
		b.CFrame = CFrame.new(center + Vector3.new(math.cos(a) * radius, math.sin(a) * radius, 0)) * CFrame.Angles(0, 0, a)
		b.Parent = m
	end
	local disc = Instance.new("Part")
	disc.Name = "Disc"
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch, disc.CastShadow = true, false, false, false, false
	disc.Material = Enum.Material.Neon
	disc.Color = color
	disc.Transparency = 0.82
	disc.Size = Vector3.new(0.2, radius * 1.9, radius * 1.9)
	disc.CFrame = CFrame.new(center) * CFrame.Angles(0, math.rad(90), 0)
	disc.Parent = m
	m.Parent = workspace
	return m
end

local function burstGate(g: Model, center: Vector3)
	for _, b in g:GetChildren() do
		if b:IsA("BasePart") then
			if b.Name == "Disc" then
				b.Transparency = 0.3
				UI.tween(b, 0.35, { Transparency = 1, Size = b.Size * Vector3.new(1, 1.6, 1.6) })
			else
				local out = (b.Position - center).Unit
				UI.tween(b, 0.5, { CFrame = b.CFrame + out * 14, Transparency = 1, Size = b.Size * 0.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			end
		end
	end
	task.delay(0.55, function()
		g:Destroy()
	end)
end

-- ---------------------------------------------------------------- Buccaneer Seas
-- Moments along the sea flyover, keyed to the course stud: the galleon fires a broadside at the
-- capsule, the storm over the Eye throws lightning, and the camera looks straight down into the
-- whirlpool as the capsule crosses it. Returns the per-frame function the flight calls.
function Flight.seaEvents(d: number)
	local galleon = WorldFx.marker("SeasGalleon")
	local whirl = WorldFx.marker("SeasWhirlpool")
	local fired = false
	local looked = false
	local nextBolt = 0
	local clock = 0
	local function cannonball(from: Vector3, to: Vector3, delay: number)
		task.delay(delay, function()
			puff(from, Color3.fromRGB(235, 235, 230), 18, 12, 3)
			puff(from, Color3.fromRGB(255, 190, 90), 6, 8, 1.5)
			Audio.play("cannon", { pitch = 0.9 + math.random() * 0.2, volume = 0.7 })
			CameraRig.shake(0.35, 0.2)
			local ball = Instance.new("Part")
			ball.Shape = Enum.PartType.Ball
			ball.Size = Vector3.new(1.6, 1.6, 1.6)
			ball.Color = Color3.fromRGB(30, 30, 34)
			ball.Material = Enum.Material.Metal
			ball.Anchored = true
			ball.CanCollide = false
			ball.CanQuery = false
			ball.Parent = workspace
			local k = 0
			local dur = 0.9
			while k < dur do
				k += RunService.RenderStepped:Wait()
				local u = math.min(k / dur, 1)
				ball.Position = from:Lerp(to, u) + Vector3.new(0, 22 * 4 * u * (1 - u), 0)
			end
			ball:Destroy()
			puff(to, Color3.fromRGB(230, 250, 255), 22, 18, 2)
			ring(CFrame.new(to + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(225, 250, 255), 2, 16, 0.5)
		end)
	end
	return function(m: number, p: Vector3, dt: number, slowMo: boolean, dir)
		clock += dt
		WorldFx.seaMood(m)
		if galleon and not fired and m > -galleon.Position.Z - 40 and m < -galleon.Position.Z + 20 then
			fired = true
			local side = Vector3.new(if p.X > galleon.Position.X then 1 else -1, 0, 0)
			for i = 0, 2 do
				local from = galleon.Position + side * 9 + Vector3.new(0, -2, -10 + i * 9)
				local to = Vector3.new(p.X + (i - 1) * 7, CourseData.seaLevel, p.Z - 30 - i * 12)
				cannonball(from, to, i * 0.18)
			end
		end
		if m > 780 and clock > nextBolt then
			nextBolt = clock + 0.9 + math.random() * 1.1
			WorldFx.lightning()
			flash(Color3.fromRGB(220, 230, 255), 0.35, 0.25)
			Audio.play("thunder", { pitch = 0.9 + math.random() * 0.2, volume = 0.6 })
			CameraRig.shake(0.3, 0.2)
		end
		if whirl and not looked and not slowMo and d > -whirl.Position.Z - 20 and m > -whirl.Position.Z - 70 then
			looked = true
			dir:set({ { kind = "top", seconds = 1.2, cut = true }, { kind = "chase", seconds = 99 } })
		end
	end
end

-- Underwater look: a cool tint and a little blur; Flight.surface() takes it away.
local underFx: { Instance } = {}
function Flight.surface()
	for _, e in underFx do
		e:Destroy()
	end
	table.clear(underFx)
end

local function underwater()
	Flight.surface()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Underwater"
	cc.TintColor = Color3.fromRGB(150, 220, 255)
	cc.Saturation = 0.1
	cc.Brightness = -0.03
	cc.Contrast = 0.05
	cc.Parent = Lighting
	local blur = Instance.new("BlurEffect")
	blur.Size = if UI.cinematic then 3 else 0
	blur.Parent = Lighting
	table.insert(underFx, cc)
	table.insert(underFx, blur)
end

-- bubbles are small glassy balls that wobble up and fade; cheap enough to spawn a few dozen
local function bubble(pos: Vector3, size: number, life: number)
	local b = Instance.new("Part")
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.one * size
	b.Material = Enum.Material.Glass
	b.Color = Color3.fromRGB(220, 248, 255)
	b.Transparency = 0.35
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CastShadow = false
	b.Position = pos
	b.Parent = workspace
	local rise = 5 + math.random() * 6
	local ph = math.random() * 6
	task.spawn(function()
		local k = 0
		while k < life and b.Parent do
			local dt = RunService.RenderStepped:Wait()
			k += dt
			local y = b.Position.Y + rise * dt
			if y > CourseData.seaLevel - 0.3 then
				break
			end
			b.Position = Vector3.new(pos.X + math.sin(k * 5 + ph) * 0.5, y, pos.Z + math.cos(k * 4 + ph) * 0.4)
			b.Transparency = 0.35 + 0.65 * (k / life)
		end
		b:Destroy()
	end)
end

-- The splash and the dive: a white column and foam rings at the surface in slow motion, then the
-- camera goes under with the capsule through bubbles, sun shafts and a passing school of fish,
-- down to the seabed where it lands in a cloud of sand (Impact).
function Flight.dive(cap: Model, surface: Vector3, bed: Vector3, power: number, color: Color3, dimId: string, quick: boolean)
	local trail = cap.PrimaryPart and cap.PrimaryPart:FindFirstChildOfClass("Trail")
	if trail then
		trail.Enabled = false
	end
	local up = Vector3.new(0, 1, 0)
	-- 1. the splash
	Audio.play("splash_big", { volume = 1 })
	Audio.play("sonic_boom", { pitch = 0.45, volume = 0.4 })
	CameraRig.shake(1.1 + power, 0.45)
	CameraRig.kick(84)
	Cinematic.slowmo(0.3, 0.35, 0.3)
	local col = Instance.new("Part")
	col.Shape = Enum.PartType.Cylinder
	col.Anchored = true
	col.CanCollide = false
	col.CanQuery = false
	col.CastShadow = false
	col.Material = Enum.Material.SmoothPlastic
	col.Color = Color3.fromRGB(235, 252, 255)
	col.Transparency = 0.1
	col.Size = Vector3.new(2, 4, 4)
	col.CFrame = CFrame.new(surface) * CFrame.Angles(0, 0, math.rad(90))
	col.Parent = workspace
	local tall = 18 + power * 14
	UI.tween(col, 0.7, { Size = Vector3.new(tall, 3, 3), CFrame = CFrame.new(surface + up * (tall / 2)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(0.75, function()
		col:Destroy()
	end)
	local flat = CFrame.new(surface + up * 0.2) * CFrame.Angles(0, 0, math.rad(90))
	ring(flat, Color3.fromRGB(225, 250, 255), 3, 40 + power * 24, 0.9)
	task.delay(0.12, function()
		ring(flat, Color3.new(1, 1, 1), 2, 24 + power * 14, 0.7)
	end)
	puff(surface + up, Color3.fromRGB(235, 252, 255), 46, 30, 2.4)
	Cinematic.dust(surface + up * 0.5, Color3.fromRGB(235, 250, 255), 30, 1.8)
	local side = Vector3.new(1, 0, 0.35).Unit
	local camA = surface + side * 22 + up * 3.5 + Vector3.new(0, 0, 6)
	local k = 0
	while k < 0.5 do
		local dt = RunService.RenderStepped:Wait()
		k += dt * Cinematic.scale
		local u = math.min(k / 0.5, 1)
		cap:PivotTo(CFrame.new(surface - up * (u * 3)) * CFrame.Angles(0, u * 2, 0))
		CameraRig.raw(CFrame.lookAt(camA, surface + up * (4 + u * 4)))
	end
	-- 2. under the waves
	underwater()
	Audio.play("sea_reveal", { volume = 0.7 })
	Audio.play("bubbles", { volume = 0.8 })
	Cinematic.grade("neutral", 0.2)
	for _ = 1, 26 do
		bubble(surface - up * (1 + math.random() * 3) + Vector3.new(math.random() * 6 - 3, 0, math.random() * 6 - 3), 0.4 + math.random() * 0.9, 1.6)
	end
	-- sun shafts slanting down from the surface
	local shafts = {}
	for i = 1, 5 do
		local sh = Instance.new("Part")
		sh.Anchored = true
		sh.CanCollide = false
		sh.CanQuery = false
		sh.CastShadow = false
		sh.Material = Enum.Material.Neon
		sh.Color = Color3.fromRGB(190, 245, 255)
		sh.Transparency = 1
		local len = math.max(surface.Y - bed.Y, 8) + 6
		sh.Size = Vector3.new(2 + i % 2 * 2, len, 0.3)
		local off = Vector3.new(-14 + i * 6, 0, -10 + (i * 7) % 18)
		sh.CFrame = CFrame.new(surface + off - up * (len / 2 - 1)) * CFrame.Angles(0.3, 0, 0.25)
		sh.Parent = workspace
		UI.tween(sh, 0.5, { Transparency = 0.86 })
		shafts[i] = sh
	end
	-- a small school of reef fish crossing in front of the lens
	local fish = {}
	for i = 1, 6 do
		local ok, f = pcall(Creatures.build, "Reeffin", 1.2)
		if ok and f then
			f.Parent = workspace
			fish[i] = { model = f, off = Vector3.new(-26 - i * 2.5, -2 - (i % 3) * 1.6, 8 + (i % 2) * 3), ph = i }
		end
	end
	local depth = math.max(surface.Y - bed.Y, 4)
	local dur = 1.1 + math.min(depth, 40) * 0.03
	local from = surface - up * 3
	local to = bed + up * 1.2 + Vector3.new(0, 0, -3)
	local camOff = Vector3.new(7, 2.5, 11)
	local spin = 2
	local nextBubble = 0
	k = 0
	while k < dur do
		local dt = RunService.RenderStepped:Wait()
		k += dt * Cinematic.scale
		local u = math.min(k / dur, 1)
		local e = 1 - (1 - u) ^ 2 -- water drag: it slows as it sinks
		local pos = from:Lerp(to, e) + Vector3.new(math.sin(u * 5) * 0.6, 0, 0)
		spin += dt * 5 * (1 - u)
		cap:PivotTo(CFrame.new(pos) * CFrame.Angles(0.25 * (1 - u), spin, 0))
		local camPos = pos + camOff:Lerp(Vector3.new(10, 1.2, 8), u)
		CameraRig.raw(CFrame.lookAt(camPos, pos - up * (1.5 * u)))
		nextBubble -= dt
		if nextBubble <= 0 then
			nextBubble = 0.035
			bubble(pos + Vector3.new(math.random() * 1.6 - 0.8, 1.2, math.random() * 1.6 - 0.8), 0.3 + math.random() * 0.6, 1.3)
		end
		for _, fi in fish do
			local fp = from:Lerp(to, e * 0.85) + fi.off + Vector3.new(u * 44, math.sin(k * 3 + fi.ph) * 0.4, 0)
			fi.model:PivotTo(CFrame.lookAt(fp, fp + Vector3.new(1, 0, 0)))
		end
	end
	for _, fi in fish do
		fi.model:Destroy()
	end
	-- 3. the seabed: a crater in the sand, a cloud of silt and a ring of bubbles
	cap:PivotTo(CFrame.new(bed + up * 0.3))
	for _ = 1, 22 do
		local a = math.random() * math.pi * 2
		bubble(bed + Vector3.new(math.cos(a) * 3, 0.8, math.sin(a) * 3), 0.4 + math.random() * 0.8, 1.8)
	end
	Cinematic.dust(bed + up * 0.8, Color3.fromRGB(196, 206, 180), 34, 2.6)
	Impact.play(bed, color, power * 0.85, false, dimId, quick)
	for _, sh in shafts do
		UI.tween(sh, 0.4, { Transparency = 1 })
		task.delay(0.45, function()
			sh:Destroy()
		end)
	end
end

function Flight.play(cap: Model, padCF: CFrame, result): Vector3
	ensureLines()
	local root = cap.PrimaryPart :: BasePart
	local trail = root:FindFirstChildOfClass("Trail") :: Trail
	local fire, smoke, sparks = fx(cap, "Fire"), fx(cap, "Smoke"), fx(cap, "Sparks")
	local portal = WorldFx.portalPos()
	-- each dimension has its own course: positions below are course studs, the HUD shows metres
	local dimDef = Config.dimDef(result.dim)
	local dimI = dimDef.index or 1
	local seasCourse = (CourseData :: any).seas
	local seas = dimI == 2 and seasCourse ~= nil
	local function toStud(metres: number): number
		return (metres - dimDef.start) / dimDef.scale
	end
	local function toMetres(stud: number): number
		return dimDef.start + stud * dimDef.scale
	end
	local barrierZ = if seas then seasCourse.barrierZ else CourseData.barrierZ
	local crash = result.overcharge > 1
	local landM = math.clamp(toStud(result.landAt), 8, -barrierZ - 4)
	local d = if crash then -barrierZ - 2 else landM
	local lx, ground, water = WorldFx.lineAt(landM, dimI)
	local groundY = if water then CourseData.seaLevel else ground
	local landPos = Vector3.new(lx, groundY, -landM)
	local seabed = Vector3.new(lx, ground, -landM)
	local cruise = cruiseTable(d + 20, dimI)
	local zones = dimDef.zones
	local function zoneOf(stud: number): number
		local metres = toMetres(stud)
		for i, z in zones do
			if metres < z.to then
				return i
			end
		end
		return #zones
	end

	stopCharge()
	if sparks then
		sparks.Rate = 0
	end
	local me = Players.LocalPlayer
	Flight.dress(cap, me:GetAttribute("Trail"), me:GetAttribute("CapColor"))
	trail.Enabled = true
	Audio.play("throw_swing", { volume = 0.8 })
	Audio.play("launch")
	CameraRig.kick(if result.perfect then 96 else 88)
	CameraRig.shake(0.8 + result.power * 0.8, 0.35)
	-- shockwave: two rings and a dust skirt, bigger with more power
	local shock = Color3.fromRGB(255, 230, 160)
	ring(CFrame.new(padCF.Position - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), shock, 4, 30 + result.power * 30, 0.5)
	task.delay(0.08, function()
		ring(CFrame.new(padCF.Position - Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(1, 1, 1), 2, 18 + result.power * 18, 0.4)
	end)
	puff(padCF.Position, Color3.fromRGB(240, 230, 220), 24 + math.floor(result.power * 20), 14 + result.power * 10, 2.5)
	Hud.resetLuck()
	local zl0 = zones[math.clamp(result.zone, 1, #zones)].luck
	local luckBase = result.luck / zl0 -- power, streak, overcharge and boosts; the zones multiply on top
	Hud.setLuckMult(luckBase, true)
	if result.perfect then
		flash(Color3.fromRGB(255, 220, 120), 0.5)
		slam(T("perfect"), UI.GOLD, 0.32, 120, 0.9)
		Audio.play("perfect")
		-- a short hit-stop: the world holds its breath for a moment
		local hold = 0
		while hold < 0.16 do
			hold += RunService.RenderStepped:Wait()
		end
	elseif result.power > 0.75 then
		Hud.banner(T("throw_great"), Color3.new(1, 1, 1), 1)
	elseif result.power > 0.45 then
		Hud.banner(T("throw_ok"), Color3.new(1, 1, 1), 1)
	else
		Hud.banner(T("throw_weak"), Color3.fromRGB(200, 200, 200), 1)
	end
	Hud.setFlightMode(true)
	Cinematic.bars(true, 0.25)
	Cinematic.grade("flight", 0.3)
	if result.boosted then
		Hud.toast(T("luck_boost_left", { n = result.luckLeft }), 2.5, Color3.fromRGB(40, 110, 60))
	end
	local seasFlight = (Config.dimDef(result.dim).index or 1) == 2
	Audio.music(if seasFlight then "seas" else "flight", 0.6, true)
	local wind = Audio.loop("wind_flight", 0.1)
	if seasFlight then
		Audio.ambience("amb_seas", 0.8) -- waves and gulls (the lobby loop puts its own back afterwards)
	end

	local spin = 0
	local last = padCF.Position
	local function place(pos: Vector3, vel: Vector3, dt: number, spinRate: number)
		spin += dt * spinRate
		local look = if vel.Magnitude > 0.001 then vel.Unit else Vector3.new(0, 0, -1)
		cap:PivotTo(CFrame.lookAt(pos, pos + look) * CFrame.Angles(-math.rad(90), 0, 0) * CFrame.Angles(0, spin, 0))
	end

	-- phase A: lift-off (slow, then accelerating) and into the portal
	local a = padCF.Position + Vector3.new(0, 2, 0)
	local mid = a:Lerp(portal, 0.5) + Vector3.new(0, 26, 0)
	local entry = portal + Vector3.new(0, 0, 6)
	local dur = 0.95
	local t = 0
	local dirA = Cinematic.director({ { kind = "side", seconds = 0.4, cut = true }, { kind = "chase", seconds = 99 } }, false, 0.7)
	while t < dur do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		local u = math.min(t / dur, 1)
		local e = u * u * (1.6 - 0.6 * u) -- ease-in: you feel it accelerate
		local v = 1 - e
		local p = a * v * v + mid * 2 * v * e + entry * e * e
		place(p, p - last, dt, 6 + u * 10)
		dirA:update(dt, p, if (p - last).Magnitude > 1e-3 then p - last else Vector3.new(0, 0, -1), 2)
		CameraRig.setFov(72 + u * 14)
		if fire then
			fire.Rate = 40 + u * 120
		end
		if smoke then
			smoke.Rate = 30
		end
		last = p
	end
	-- through the portal: flash, boom ring, the discs flare
	flash(Color3.fromRGB(200, 140, 255), 0.9, 0.7)
	Audio.play("portal_enter")
	CameraRig.kick(104)
	CameraRig.shake(1.4, 0.4)
	slam(T("dim_" .. dimDef.id), Color3.fromRGB(255, 230, 140), 0.24, 90, 1.1)
	ring(CFrame.new(portal) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(210, 160, 255), 10, 60, 0.6)
	if WorldFx.portalDiscs then
		for _, disc in WorldFx.portalDiscs do
			local was = disc.Transparency
			disc.Transparency = 0
			UI.tween(disc, 0.6, { Transparency = was })
		end
	end
	local startY = portal.Y
	if seas then
		-- out through the coral ship's wheel: it spins up, sea spray bursts and the ocean opens ahead
		local mk = WorldFx.marker("SeasPortal")
		local wheelC = if mk then mk.Position else Vector3.new(seasCourse.courseX, 30, 4)
		startY = wheelC.Y
		WorldFx.showSeas(true)
		WorldFx.seaMood(0)
		WorldFx.wheelSpin = 5
		task.spawn(function()
			local k = 0
			while k < 2.5 do
				k += task.wait()
				WorldFx.wheelSpin = 0.25 + 4.75 * (1 - math.min(k / 2.5, 1)) ^ 2
			end
		end)
		flash(Color3.fromRGB(120, 255, 230), 0.8, 0.7)
		ring(CFrame.new(wheelC) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(90, 250, 220), 14, 80, 0.8)
		task.delay(0.1, function()
			ring(CFrame.new(wheelC) * CFrame.Angles(0, math.rad(90), 0), Color3.new(1, 1, 1), 8, 50, 0.6)
		end)
		puff(wheelC - Vector3.new(0, 4, 2), Color3.fromRGB(235, 252, 255), 46, 26, 3)
		Audio.play("splash_big", { volume = 0.5, pitch = 1.3 })
		Audio.play("gull", { volume = 0.5 })
		last = Vector3.new(wheelC.X, startY, wheelC.Z + 2)
	end

	-- phase B: over the island. Fast start, slow end; total time grows with the distance.
	local flightTime = 2.2 + 4.2 * (d / 1000) ^ 0.65
	local peak = 8 + d * 0.035 + (if seas then 10 else 0)
	local zoneShown = 0
	local boomed = false
	local slowMo = false
	t = 0
	local prevM = 0
	local lineT = 0
	-- the path as a function of normalised time u (also used to place the zone gates ahead)
	local function pathAt(u: number): (Vector3, number, number)
		local s = 1 - (1 - u) ^ 2.3
		local m = d * s
		local x = WorldFx.lineAt(m, dimI)
		local cruiseY = sample(cruise, m) + peak * math.sin(math.pi * math.min(s * 1.05, 1)) * (1 - s * 0.5)
		local y = startY + (cruiseY - startY) * smoothstep(0, 0.12, s)
		if not crash then
			y += (groundY + 1.5 - y) * smoothstep(0.82, 1, s)
		end
		return Vector3.new(x + math.sin(u * math.pi * 4) * 1.5, y, -m), m, s
	end
	local gates = {}
	for zi = 2, #zones do
		local from = toStud(zones[zi].from)
		if from > 0 and from < d - 10 then
			local uz = 1 - (1 - from / d) ^ (1 / 2.3)
			table.insert(gates, { zi = zi, from = from, center = (pathAt(uz)), model = nil :: Model?, passed = false })
		end
	end
	-- the camera director: chase, side tracking, a fly-by past the lens, a top shot... (loops)
	local dirB = Cinematic.director(if seas
		then {
			-- the capsule bursts out of the wheel past the lens, then the ocean, islands and ships
			{ kind = "flyby", seconds = 1.0, cut = true },
			{ kind = "chase", seconds = 1.4, cut = true },
			{ kind = "side", seconds = 1.3 },
			{ kind = "top", seconds = 1.0 },
			{ kind = "chase", seconds = 1.2 },
			{ kind = "flyby", seconds = 0.9, cut = true },
			{ kind = "side", seconds = 1.1, cut = true },
		}
		else {
		{ kind = "chase", seconds = 1.5 },
		{ kind = "side", seconds = 1.2 },
		{ kind = "flyby", seconds = 0.9, cut = true },
		{ kind = "chase", seconds = 1.3, cut = true },
		{ kind = "top", seconds = 0.9 },
		{ kind = "chase", seconds = 1.2 },
		{ kind = "side", seconds = 1.0 },
	}, true, 0.8)
	local seaFx = if seas then Flight.seaEvents(d) else nil
	dirB:set(dirB.shots, true)
	while t < flightTime do
		local dt = RunService.RenderStepped:Wait()
		local u0 = t / flightTime
		-- final approach in slow motion (the last ~9 %): time runs at 35 %
		local scale = if u0 > 0.91 and not crash then 0.35 else 1
		if scale < 1 and not slowMo then
			slowMo = true
			Hud.banner(T("landing"), Color3.new(1, 1, 1), 0.9)
			Audio.play("throw_swing", { pitch = 0.6, volume = 0.6 })
			Audio.musicPitch(0.85)
			Cinematic.grade("slow", 0.2)
			-- the final approach is seen from the ground, looking up at the falling capsule
			dirB:set({ { kind = "low", seconds = 99, cut = true } })
		end
		t += dt * scale
		local u = math.min(t / flightTime, 1)
		local p, m, s = pathAt(u)
		local vel = p - last
		place(p, vel, dt, 14 * (1 - s) + 3)
		-- speed: metres per second of game time
		local mps = (m - prevM) / math.max(dt * scale, 1e-3)
		prevM = m
		local norm = math.clamp(mps / 260, 0, 1)
		dirB:update(dt * scale, p, if vel.Magnitude > 1e-3 then vel else Vector3.new(0, 0, -1), 2)
		CameraRig.setFov(if slowMo then 62 else 70 + norm * 32)
		-- zone gates: appear ahead, burst as the capsule flies through
		for _, g in gates do
			if not g.passed then
				if not g.model and m > g.from - 160 then
					g.model = buildGate(g.center, UI.rgb(zones[g.zi].color), 9)
				end
				if g.model then
					local ang = os.clock() * 1.5
					local cfRot = CFrame.new(g.center) * CFrame.Angles(0, 0, ang)
					for k = 1, 16 do
						local b = g.model:FindFirstChild("S" .. k) :: BasePart?
						if b then
							local ga = k / 16 * math.pi * 2
							b.CFrame = cfRot * CFrame.new(math.cos(ga) * 9, math.sin(ga) * 9, 0) * CFrame.Angles(0, 0, ga)
						end
					end
				end
				if m >= g.from then
					g.passed = true
					if g.model then
						burstGate(g.model, g.center)
					end
					CameraRig.kick(110)
					CameraRig.shake(0.9, 0.3)
					Audio.play("portal_enter", { pitch = 0.9 + g.zi * 0.08, volume = 0.7 })
				end
			end
		end
		lineT += dt * (0.5 + norm)
		updateLines(if slowMo then 0 else norm, lineT)
		if fire then
			fire.Rate = 20 + norm * 160
		end
		if smoke then
			smoke.Rate = 10 + norm * 30
		end
		if not boomed and norm > 0.6 then
			boomed = true
			ring(CFrame.lookAt(p, p + vel) * CFrame.Angles(0, math.rad(90), 0), Color3.new(1, 1, 1), 6, 46, 0.45)
			Audio.play("sonic_boom")
			CameraRig.shake(0.7, 0.25)
		end
		if wind then
			wind.Volume = if slowMo then 0.08 else 0.1 + norm * 0.5
			wind.PlaybackSpeed = 0.8 + norm * 0.5
		end
		Hud.setDistance(math.floor(toMetres(m)))
		Hud.setSpeed(mps * dimDef.scale * 3.6)
		if seaFx then
			seaFx(m, p, dt, slowMo, dirB)
		end
		local zi = zoneOf(m)
		if zi > zoneShown then
			zoneShown = zi
			local zc = zones[zi]
			-- one read-out per zone change: the ribbon under the luck number (no extra banner)
			Hud.setZone(T("zone_" .. zc.id), UI.rgb(zc.color))
			if zi > 1 then
				Audio.play("zone_cross", { pitch = 0.9 + zi * 0.06 })
				flash(UI.rgb(zc.color), 0.2, 0.4)
				ring(CFrame.lookAt(p, p + vel) * CFrame.Angles(0, math.rad(90), 0), UI.rgb(zc.color), 6, 40, 0.5)
				Hud.setLuckMult(luckBase * zc.luck, true)
			end
		end
		-- the luck multiplier keeps creeping up inside a zone, then jumps at the next border
		do
			local zc = zones[math.max(zoneShown, 1)]
			local nextL = if zones[zoneShown + 1] then zones[zoneShown + 1].luck else zc.luck
			local zFrom = math.max(zc.from, dimDef.start)
			local frac = math.clamp((toMetres(m) - zFrom) / (zc.to - zFrom), 0, 1)
			Hud.setLuckMult(luckBase * zc.luck * (nextL / zc.luck) ^ (frac * 0.35))
		end
		last = p
	end
	hideLines()
	for _, g in gates do
		if g.model and g.model.Parent and not g.passed then
			g.model:Destroy()
		end
	end
	Audio.musicPitch(1)
	if wind then
		wind:Destroy()
	end

	if crash then
		-- Barrier: crack, peek at the next world, bounce back to the Core with Overcharge (GDD 3.4)
		Audio.play("barrier_crash")
		CameraRig.shake(2.4, 0.6)
		flash(Color3.fromRGB(120, 240, 255), 0.9)
		local wallRoot = if seas then WorldFx.seas() else WorldFx.folder
		local wall = wallRoot and wallRoot:FindFirstChild("BarrierWall", true) :: BasePart?
		if wall then
			local was = wall.Transparency
			wall.Transparency = 0
			UI.tween(wall, 0.9, { Transparency = was })
		end
		ring(CFrame.new(last) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(150, 240, 255), 6, 90, 0.8)
		Hud.banner(T("barrier_hit"), Color3.fromRGB(120, 240, 255), 1.8)
		puff(last, Color3.fromRGB(150, 240, 255), 40, 30)
		local from = last
		local slow = 0
		while slow < 0.5 do
			slow += RunService.RenderStepped:Wait() * 0.4
			CameraRig.follow(from, Vector3.new(0, 0, -1), 30, 10)
		end
		Hud.banner(T("overcharge", { v = Loc.decimal(result.overcharge, 1) }), Color3.fromRGB(255, 120, 255), 1.6)
		t = 0
		local bounceDur = 1.1
		while t < bounceDur do
			local dt = RunService.RenderStepped:Wait()
			t += dt
			local u = math.min(t / bounceDur, 1)
			local p = from:Lerp(landPos + Vector3.new(0, 1.5, 0), u) + Vector3.new(0, 30 * 4 * u * (1 - u), 0)
			place(p, p - last, dt, 10)
			CameraRig.follow(p, p - last, 24, 9)
			last = p
		end
	end

	-- impact
	trail.Enabled = false
	if fire then
		fire.Rate = 0
	end
	if smoke then
		smoke.Rate = 0
	end
	CameraRig.setFov(70)
	local zc = zones[math.clamp(result.zone, 1, #zones)]
	-- the impact: crater, fragments, dust, shockwave, slow motion and the scenery reacting
	local tierNow = Config.RarityIndex[result.creature and result.creature.rarity or "Common"] or 1
	if seas and water then
		-- Buccaneer Seas: a big splash, the camera follows it under the waves and it hits the seabed
		Flight.dive(cap, landPos, seabed, result.power, UI.rgb(zc.color), dimDef.id, tierNow <= 2)
		landPos = seabed
	else
		cap:PivotTo(CFrame.new(landPos + Vector3.new(0, 0.3, 0)))
		Impact.play(landPos, UI.rgb(zc.color), result.power, water, dimDef.id, tierNow <= 2)
	end
	Hud.setDistance(math.floor(result.distance))
	Hud.setLuckMult(result.luck, true)
	if result.record then
		slam(T("new_record"), Color3.fromRGB(120, 255, 160), 0.3, 96, 1.1)
		Audio.play("record")
		local hold = 0
		while hold < 0.7 do
			hold += RunService.RenderStepped:Wait()
		end
	end
	local tg = result.target
	if tg then
		if tg.hit then
			slam(T("bullseye"), Color3.fromRGB(255, 90, 90), 0.25, 104, 1.0)
			Audio.play("perfect")
			ring(CFrame.new(landPos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 80, 80), 4, 46, 0.7)
			Hud.toast(T("bullseye_reward", { n = Loc.short(tg.reward or 0), s = tg.streak or 1 }), 3, Color3.fromRGB(150, 30, 50))
			local hold = 0
			while hold < 0.6 do
				hold += RunService.RenderStepped:Wait()
			end
		elseif math.abs(tg.err) <= tg.tol * 3 then
			Hud.toast(T(if tg.err > 0 then "target_long" else "target_short", { e = math.abs(tg.err) }), 2.2)
		end
	end
	if result.serverBest and #Players:GetPlayers() > 1 then
		Hud.toast(T("server_best", { player = Players.LocalPlayer.DisplayName, metres = Loc.group(math.floor(result.distance)) }), 3, Color3.fromRGB(110, 70, 20))
	end
	Cinematic.bars(false, 0.3)
	if seas then
		Flight.surface()
		WorldFx.seaMood(nil)
	end
	return landPos
end

return Flight

-- Flight (GDD 3.4, 12.2): pad -> portal -> over the real terrain of Primordial Isle -> landing.
-- The server already decided the distance; this client only plays it back.
-- Feel: slow lift-off then a hard boost through the portal, sonic-boom ring, speed lines and FOV
-- ramp, exhaust particles, terrain-following altitude (hills, river canyon, volcano), zone banners,
-- slow-motion final approach and an impact with dust or a splash. Barrier crash at 1000 m.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Loc = require(Shared.Localization)
local CourseData = require(Shared.Generated.CourseData)

local Creatures = require(script.Parent.Creatures)
local Hud = require(script.Parent.Hud)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)
local WorldFx = require(script.Parent.WorldFx)
local CameraRig = require(script.Parent.CameraRig)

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

local function fx(cap: Model, name: string): ParticleEmitter?
	return (cap.PrimaryPart :: BasePart):FindFirstChild(name, true) :: ParticleEmitter?
end

-- Capsule sits on its pad, shakes, glows and spits sparks as the power rises.
function Flight.charge(cap: Model, padCF: CFrame, power: number)
	local t = os.clock()
	local jitter = power * power * 0.12
	cap:PivotTo(padCF * CFrame.new(math.sin(t * 70) * jitter, 0.1 + power * 0.6, math.cos(t * 63) * jitter) * CFrame.Angles(0, t * (1 + power * 8), 0))
	local root = cap.PrimaryPart :: BasePart
	local light = root:FindFirstChildOfClass("PointLight")
	if light then
		light.Brightness = 1 + power * 7
		light.Range = 16 + power * 14
	end
	local sparks = fx(cap, "Sparks")
	if sparks then
		sparks.Rate = power * 60
	end
	local smoke = fx(cap, "Smoke")
	if smoke then
		smoke.Rate = power * 25
	end
end

-- Back to rest on the pad (charge cancelled).
function Flight.rest(cap: Model, padCF: CFrame)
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
	cc.Brightness = strength
	cc.Parent = Lighting
	UI.tween(cc, seconds or 0.45, { Brightness = 0, TintColor = Color3.new(1, 1, 1) })
	task.delay((seconds or 0.45) + 0.05, function()
		cc:Destroy()
	end)
end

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
local function cruiseTable(d: number): { number }
	local n = math.floor(d / 5) + 2
	local raw = {}
	for i = 1, n do
		raw[i] = WorldFx.ceiling((i - 1) * 5, 45) + 9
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
function Flight.play(cap: Model, padCF: CFrame, result): Vector3
	ensureLines()
	local root = cap.PrimaryPart :: BasePart
	local trail = root:FindFirstChildOfClass("Trail") :: Trail
	local fire, smoke, sparks = fx(cap, "Fire"), fx(cap, "Smoke"), fx(cap, "Sparks")
	local portal = WorldFx.portalPos()
	local barrierZ = CourseData.barrierZ
	local crash = result.overcharge > 1
	local landM = math.clamp(result.landAt, 8, -barrierZ - 4)
	local d = if crash then -barrierZ - 2 else landM
	local lx, ground, water = WorldFx.lineAt(landM)
	local groundY = if water then CourseData.seaLevel else ground
	local landPos = Vector3.new(lx, groundY, -landM)
	local cruise = cruiseTable(d + 20)
	local zones = Config.Dimension.zones

	if sparks then
		sparks.Rate = 0
	end
	trail.Enabled = true
	Sfx.play("whoosh", 0.8, 0.9)
	CameraRig.kick(88)
	CameraRig.shake(0.8, 0.3)
	ring(CFrame.new(padCF.Position - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 230, 160), 4, 34, 0.5)
	puff(padCF.Position, Color3.fromRGB(240, 230, 220), 24, 14, 2.5)
	if result.perfect then
		flash(Color3.fromRGB(255, 220, 120), 0.35)
		Hud.banner(T("perfect"), UI.GOLD, 1.2)
		Sfx.play("ping", 1.3, 0.8)
	elseif result.power > 0.75 then
		Hud.banner(T("throw_great"), Color3.new(1, 1, 1), 1)
	elseif result.power > 0.45 then
		Hud.banner(T("throw_ok"), Color3.new(1, 1, 1), 1)
	else
		Hud.banner(T("throw_weak"), Color3.fromRGB(200, 200, 200), 1)
	end
	Hud.setFlightMode(true)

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
	while t < dur do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		local u = math.min(t / dur, 1)
		local e = u * u * (1.6 - 0.6 * u) -- ease-in: you feel it accelerate
		local v = 1 - e
		local p = a * v * v + mid * 2 * v * e + entry * e * e
		place(p, p - last, dt, 6 + u * 10)
		CameraRig.follow(p, p - last, 20 - u * 4, 7)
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
	flash(Color3.fromRGB(200, 140, 255), 0.7, 0.6)
	Sfx.play("boom", 1.4, 0.7)
	Sfx.play("ping", 0.7, 0.6)
	CameraRig.shake(1.2, 0.35)
	ring(CFrame.new(portal) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(210, 160, 255), 10, 60, 0.6)
	if WorldFx.portalDiscs then
		for _, disc in WorldFx.portalDiscs do
			local was = disc.Transparency
			disc.Transparency = 0
			UI.tween(disc, 0.6, { Transparency = was })
		end
	end

	-- phase B: over the island. Fast start, slow end; total time grows with the distance.
	local flightTime = 2.2 + 4.2 * (d / 1000) ^ 0.65
	local peak = 8 + d * 0.035
	local zoneShown = 0
	local boomed = false
	local slowMo = false
	local startY = portal.Y
	t = 0
	local prevM = 0
	local lineT = 0
	while t < flightTime do
		local dt = RunService.RenderStepped:Wait()
		local u0 = t / flightTime
		-- final approach in slow motion (the last ~9 %): time runs at 35 %
		local scale = if u0 > 0.91 and not crash then 0.35 else 1
		if scale < 1 and not slowMo then
			slowMo = true
			Hud.banner(T("landing"), Color3.new(1, 1, 1), 0.9)
			Sfx.play("whoosh", 0.6, 0.6)
		end
		t += dt * scale
		local u = math.min(t / flightTime, 1)
		local s = 1 - (1 - u) ^ 2.3
		local m = d * s
		local x = WorldFx.lineAt(m)
		local cruiseY = sample(cruise, m) + peak * math.sin(math.pi * math.min(s * 1.05, 1)) * (1 - s * 0.5)
		local y = startY + (cruiseY - startY) * smoothstep(0, 0.12, s)
		if not crash then
			y += (groundY + 1.5 - y) * smoothstep(0.82, 1, s)
		end
		local p = Vector3.new(x + math.sin(u * math.pi * 4) * 1.5, y, -m)
		local vel = p - last
		place(p, vel, dt, 14 * (1 - s) + 3)
		-- speed: metres per second of game time
		local mps = (m - prevM) / math.max(dt * scale, 1e-3)
		prevM = m
		local norm = math.clamp(mps / 260, 0, 1)
		CameraRig.follow(p, vel, 22 + norm * 8, 7 + norm * 3)
		CameraRig.setFov(if slowMo then 62 else 70 + norm * 32)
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
			Sfx.play("boom", 1.6, 0.5)
			CameraRig.shake(0.7, 0.25)
		end
		Hud.setDistance(math.floor(m))
		Hud.setSpeed(mps * 3.6)
		local zi = WorldFx.zoneAt(m)
		if zi > zoneShown then
			zoneShown = zi
			local zc = zones[zi]
			Hud.banner(T("zone_banner", { zone = T("zone_" .. zc.id), v = Loc.decimal(zc.luck, 1) }), UI.rgb(zc.color), 1.3)
			if zi > 1 then
				Sfx.play("ping", 0.8 + zi * 0.1, 0.4)
				flash(UI.rgb(zc.color), 0.15, 0.4)
			end
		end
		last = p
	end
	hideLines()

	if crash then
		-- Barrier: crack, peek at the next world, bounce back to the Core with Overcharge (GDD 3.4)
		Sfx.play("boom", 0.6, 1)
		CameraRig.shake(2.4, 0.6)
		flash(Color3.fromRGB(120, 240, 255), 0.9)
		local wall = WorldFx.folder and WorldFx.folder:FindFirstChild("BarrierWall", true) :: BasePart?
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
	cap:PivotTo(CFrame.new(landPos + Vector3.new(0, 0.3, 0)))
	CameraRig.setFov(70)
	CameraRig.shake(1.4, 0.35)
	local zc = zones[math.clamp(result.zone, 1, #zones)]
	if water then
		Sfx.play("splash", 1, 0.9)
		puff(landPos, Color3.fromRGB(220, 245, 255), 40, 26, 2.2)
		ring(CFrame.new(landPos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(200, 240, 255), 3, 26, 0.7)
	else
		Sfx.play("boom", 1, 0.8)
		puff(landPos, UI.rgb(zc.color):Lerp(Color3.fromRGB(200, 180, 150), 0.5), 34, 20, 2.4)
		ring(CFrame.new(landPos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), UI.rgb(zc.color), 3, 30, 0.6)
	end
	Hud.setDistance(math.floor(result.distance))
	return landPos
end

return Flight

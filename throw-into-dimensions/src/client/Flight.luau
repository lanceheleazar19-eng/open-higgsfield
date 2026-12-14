-- Deterministic flight (GDD 3.4, 12.2): pad -> portal -> along the track -> landing (or Barrier crash).
-- Everything is local to this client; the server already decided the distance.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Loc = require(Shared.Localization)

local Creatures = require(script.Parent.Creatures)
local Hud = require(script.Parent.Hud)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)
local World = require(script.Parent.World)
local CameraRig = require(script.Parent.CameraRig)

local T = Loc.T
local Flight = {}

local CAPSULE_SCALE = 1.6

function Flight.makeCapsule(): Model
	local cap = Creatures.build("Capsule", CAPSULE_SCALE)
	cap.Name = "MyCapsule"
	cap:SetAttribute("Species", nil)
	Creatures.register(cap)
	local root = cap.PrimaryPart :: BasePart
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(-0.8, 1.5, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0.8, 1.5, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.6
	trail.LightEmission = 1
	trail.Color = ColorSequence.new(Color3.fromRGB(80, 230, 255), Color3.fromRGB(190, 90, 255))
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.Enabled = false
	trail.Parent = root
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(190, 120, 255)
	light.Range = 14
	light.Brightness = 1
	light.Parent = root
	return cap
end

-- Capsule sits on its pad and glows more while charging.
function Flight.charge(cap: Model, padPos: Vector3, power: number)
	local t = os.clock()
	local jitter = power * 0.08
	cap:PivotTo(CFrame.new(padPos + Vector3.new(math.sin(t * 60) * jitter, 0.1 + power * 0.4, 0)) * CFrame.Angles(0, t * (1 + power * 6), 0))
	local light = (cap.PrimaryPart :: BasePart):FindFirstChildOfClass("PointLight")
	if light then
		light.Brightness = 1 + power * 6
	end
end

local function bezier(a: Vector3, b: Vector3, c: Vector3, u: number): Vector3
	local v = 1 - u
	return a * v * v + b * 2 * v * u + c * u * u
end

local function flash(color: Color3, strength: number)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.TintColor = color
	cc.Brightness = strength
	cc.Parent = Lighting
	UI.tween(cc, 0.45, { Brightness = 0, TintColor = Color3.new(1, 1, 1) })
	task.delay(0.5, function()
		cc:Destroy()
	end)
end

local function puff(pos: Vector3, color: Color3, count: number, speed: number)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = CFrame.new(pos)
	p.Parent = workspace
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.Speed = NumberRange.new(speed * 0.5, speed)
	pe.SpreadAngle = Vector2.new(180, 60)
	pe.Color = ColorSequence.new(color)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5) })
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Acceleration = Vector3.new(0, -10, 0)
	pe.Parent = p
	pe:Emit(count)
	task.delay(2, function()
		p:Destroy()
	end)
end
Flight.puff = puff

-- Plays the whole flight. Yields until the capsule has landed. Returns the landing position.
function Flight.play(cap: Model, padPos: Vector3, result): Vector3
	local root = cap.PrimaryPart :: BasePart
	local trail = root:FindFirstChildOfClass("Trail") :: Trail
	local portal = World.portal or Vector3.new(0, 25, 0)
	local top = World.trackTop
	local landZ = -result.landAt
	local crash = result.overcharge > 1
	local finalZ = if crash then World.barrierZ + 2 else landZ
	local landPos = Vector3.new(0, top, landZ)

	trail.Enabled = true
	Sfx.play("whoosh", 0.9, 0.8)
	CameraRig.kick(85)
	CameraRig.shake(0.6, 0.25)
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
	local function place(pos: Vector3, vel: Vector3, dt: number)
		spin += dt * 9
		local look = if vel.Magnitude > 0.01 then vel.Unit else Vector3.new(0, 0, -1)
		cap:PivotTo(CFrame.lookAt(pos, pos + look) * CFrame.Angles(-math.rad(90), 0, 0) * CFrame.Angles(0, spin, 0))
		CameraRig.follow(pos, look)
	end

	-- phase A: pad -> portal
	local a, b = padPos + Vector3.new(0, 2, 0), Vector3.new(padPos.X * 0.4, portal.Y + 14, padPos.Z * 0.5)
	local dur = 0.75
	local t = 0
	local last = a
	while t < dur do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		local u = math.min(t / dur, 1)
		local p = bezier(a, b, portal, u)
		place(p, p - last, dt)
		last = p
	end
	-- through the portal
	flash(Color3.fromRGB(200, 140, 255), 0.5)
	Sfx.play("ping", 0.7, 0.6)
	CameraRig.shake(0.5, 0.2)

	-- phase B: along the track
	local d = if crash then -World.barrierZ else result.landAt
	local flightTime = 1.6 + 3.6 * (d / 1000) ^ 0.7
	local peak = 14 + d * 0.06
	local zoneShown = 1
	Hud.banner(T("zone_banner", {
		zone = T("zone_" .. Config.Dimension.zones[1].id),
		v = Loc.decimal(Config.Dimension.zones[1].luck, 1),
	}), UI.rgb(Config.Dimension.zones[1].color), 1.2)
	t = 0
	while t < flightTime do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		local u = math.min(t / flightTime, 1)
		local s = 1 - (1 - u) ^ 2.2
		local z = finalZ * s
		local baseY = portal.Y + (top + 1 - portal.Y) * s
		local y = baseY + peak * 4 * s * (1 - s) * (1 - s * 0.35)
		local p = Vector3.new(math.sin(u * math.pi * 3) * 2, y, z)
		place(p, p - last, dt)
		last = p
		local metres = -z
		Hud.setDistance(math.floor(metres))
		local zi = World.zoneAt(metres)
		if zi > zoneShown then
			zoneShown = zi
			local zc = Config.Dimension.zones[zi]
			Hud.banner(T("zone_banner", { zone = T("zone_" .. zc.id), v = Loc.decimal(zc.luck, 1) }), UI.rgb(zc.color), 1.3)
			Sfx.play("ping", 0.8 + zi * 0.1, 0.4)
		end
	end

	if crash then
		-- Barrier: crack, peek at the next world, bounce back to the Core with Overcharge (GDD 3.4)
		Sfx.play("boom", 0.6, 1)
		CameraRig.shake(2.2, 0.6)
		flash(Color3.fromRGB(120, 240, 255), 0.8)
		local wall = World.barrier
		if wall then
			wall.Transparency = 0.6
			UI.tween(wall, 0.8, { Transparency = 0 })
		end
		Hud.banner(T("barrier_hit"), Color3.fromRGB(120, 240, 255), 1.8)
		puff(last, Color3.fromRGB(150, 240, 255), 40, 30)
		local from = last
		local slow = 0
		while slow < 0.5 do
			slow += RunService.RenderStepped:Wait() * 0.4
			CameraRig.follow(from, Vector3.new(0, 0, -1))
		end
		Hud.banner(T("overcharge", { v = Loc.decimal(result.overcharge, 1) }), Color3.fromRGB(255, 120, 255), 1.6)
		t = 0
		local bounceDur = 0.9
		while t < bounceDur do
			local dt = RunService.RenderStepped:Wait()
			t += dt
			local u = math.min(t / bounceDur, 1)
			local p = from:Lerp(landPos + Vector3.new(0, 1, 0), u) + Vector3.new(0, 20 * 4 * u * (1 - u), 0)
			place(p, p - last, dt)
			last = p
		end
	end

	-- landing
	trail.Enabled = false
	cap:PivotTo(CFrame.new(landPos))
	Sfx.play("boom", 1, 0.7)
	CameraRig.shake(1.2, 0.3)
	local zc = Config.Dimension.zones[result.zone]
	puff(landPos, UI.rgb(zc.color):Lerp(Color3.new(1, 1, 1), 0.5), 30, 20)
	Hud.setDistance(math.floor(result.distance))
	return landPos
end

return Flight

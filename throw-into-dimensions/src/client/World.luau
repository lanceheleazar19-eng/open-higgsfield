-- Builds Primordial Isle on the client from the generated voxel data, plus lighting and living
-- effects: portal vortex, waterfalls, steam, lava smoke, crystals, the Barrier.
-- The map is decoration (each client builds its own copy); the server only owns the spawn collision.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Voxel = require(Shared.Voxel)
local MapData = require(Shared.Generated.MapData)
local PropModels = require(Shared.Generated.PropModels)

local World = {}

World.pads = {} :: { Vector3 }
World.pedestals = {} :: { [number]: { Vector3 } } -- pad index -> slot positions
World.zones = {}
World.distanceMarkers = {}
World.portal = nil :: Vector3?
World.barrierZ = MapData.barrierZ
World.trackTop = MapData.trackTop
World.folder = nil :: Folder?

local MAT = {
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Neon = Enum.Material.Neon,
	Glass = Enum.Material.Glass,
	Metal = Enum.Material.Metal,
}

local function v3(t)
	return Vector3.new(t[1], t[2], t[3])
end

local function lighting()
	Lighting.ClockTime = 15.2
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 2.6
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.Ambient = Color3.fromRGB(90, 85, 110)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 135, 150)
	Lighting.ExposureCompensation = 0.15
	Lighting.GlobalShadows = true
	for _, c in Lighting:GetChildren() do
		if c:IsA("PostEffect") or c:IsA("Atmosphere") or c:IsA("Sky") then
			c:Destroy()
		end
	end
	local atm = Instance.new("Atmosphere")
	atm.Density = 0.28
	atm.Offset = 0.15
	atm.Color = Color3.fromRGB(255, 226, 190) -- warm dawn haze (GDD 5.4)
	atm.Decay = Color3.fromRGB(120, 160, 220)
	atm.Glare = 0.2
	atm.Haze = 1.2
	atm.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.7
	bloom.Size = 28
	bloom.Threshold = 0.92
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Grade"
	cc.Saturation = 0.18
	cc.Contrast = 0.06
	cc.TintColor = Color3.fromRGB(255, 250, 240)
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.06
	rays.Spread = 0.8
	rays.Parent = Lighting
end

local function particles(parent: Instance, props)
	local p = Instance.new("ParticleEmitter")
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function anchorPart(folder, pos: Vector3, size: Vector3?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = size or Vector3.new(1, 1, 1)
	p.CFrame = CFrame.new(pos)
	p.Parent = folder
	return p
end

local animated = {} -- functions(dt, t)

local function buildPortal(folder, center: Vector3, radius: number)
	-- Swirling vortex: stacked neon discs that spin at different speeds + sparks.
	local discs = {}
	local colors = {
		Color3.fromRGB(150, 70, 255),
		Color3.fromRGB(80, 220, 255),
		Color3.fromRGB(255, 120, 230),
		Color3.fromRGB(255, 255, 255),
	}
	for i = 1, 4 do
		local d = Instance.new("Part")
		d.Shape = Enum.PartType.Cylinder
		d.Anchored = true
		d.CanCollide = false
		d.CanQuery = false
		d.Material = Enum.Material.Neon
		d.Color = colors[i]
		d.Transparency = 0.15 + i * 0.12
		local r = radius * (1 - (i - 1) * 0.22)
		d.Size = Vector3.new(0.3 + i * 0.05, r * 2, r * 2)
		d.Parent = folder
		discs[i] = d
	end
	-- spiral arms: thin neon bars on the disc
	local arms = {}
	for i = 1, 6 do
		local a = Instance.new("Part")
		a.Anchored = true
		a.CanCollide = false
		a.CanQuery = false
		a.Material = Enum.Material.Neon
		a.Color = Color3.fromRGB(230, 200, 255)
		a.Size = Vector3.new(radius * 0.9, 1.2, 0.6)
		a.Parent = folder
		arms[i] = a
	end
	local glow = anchorPart(folder, center)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(190, 120, 255)
	light.Range = 60
	light.Brightness = 3
	light.Parent = glow
	particles(glow, {
		Rate = 40,
		Lifetime = NumberRange.new(1, 2),
		Speed = NumberRange.new(4, 10),
		SpreadAngle = Vector2.new(180, 180),
		Color = ColorSequence.new(Color3.fromRGB(200, 140, 255), Color3.fromRGB(90, 230, 255)),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new(0.2, 1),
	})
	table.insert(animated, function(_, t)
		for i, d in discs do
			local dir = if i % 2 == 0 then -1 else 1
			d.CFrame = CFrame.new(center + Vector3.new(0, 0, 0.3 * i)) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(t * dir * (0.8 + i * 0.5), 0, 0)
		end
		for i, a in arms do
			local ang = t * 1.6 + i * math.pi / 3
			local r = radius * 0.45 * (0.7 + 0.3 * math.sin(t * 2 + i))
			local p = center + Vector3.new(math.cos(ang) * r, math.sin(ang) * r, -0.2)
			a.CFrame = CFrame.new(p) * CFrame.Angles(0, 0, ang + math.pi / 2.6)
		end
	end)
	World.portalParts = discs
end

local function buildBarrier(folder, m)
	local wall = Instance.new("Part")
	wall.Name = "Barrier"
	wall.Anchored = true
	wall.CanCollide = false
	wall.CanQuery = false
	wall.Material = Enum.Material.ForceField
	wall.Color = Color3.fromRGB(60, 230, 255)
	wall.Size = Vector3.new(m.width, m.height, 2)
	wall.CFrame = CFrame.new(v3(m.pos))
	wall.Parent = folder
	World.barrier = wall
	local grid = wall:Clone()
	grid.Material = Enum.Material.Neon
	grid.Transparency = 0.93
	grid.Size = Vector3.new(m.width, m.height, 0.3)
	grid.Parent = folder
	table.insert(animated, function(_, t)
		grid.Transparency = 0.9 + 0.05 * math.sin(t * 2)
	end)
end

local function buildMarkers(folder)
	for _, m in MapData.markers do
		local pos = v3(m.pos)
		if m.kind == "pad" then
			table.insert(World.pads, pos)
		elseif m.kind == "pedestal" then
			World.pedestals[m.pad] = World.pedestals[m.pad] or {}
			World.pedestals[m.pad][m.slot] = pos
		elseif m.kind == "portal" then
			World.portal = pos
			buildPortal(folder, pos, m.radius)
		elseif m.kind == "zone" then
			World.zones[m.zone] = { name = m.name, pos = pos }
		elseif m.kind == "distance" then
			table.insert(World.distanceMarkers, { pos = pos, metres = m.metres })
		elseif m.kind == "barrier" then
			buildBarrier(folder, m)
		elseif m.kind == "steam" then
			particles(anchorPart(folder, pos), {
				Rate = 6,
				Lifetime = NumberRange.new(2.5, 4),
				Speed = NumberRange.new(6, 10),
				SpreadAngle = Vector2.new(12, 12),
				Color = ColorSequence.new(Color3.fromRGB(240, 250, 255)),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) }),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
				Acceleration = Vector3.new(0, 2, 0),
			})
		elseif m.kind == "waterfall" then
			particles(anchorPart(folder, pos, Vector3.new(10, 1, 10)), {
				Rate = 30,
				Lifetime = NumberRange.new(0.8, 1.4),
				Speed = NumberRange.new(5, 9),
				SpreadAngle = Vector2.new(60, 60),
				Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 4) }),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
			})
		elseif m.kind == "smoke" then
			particles(anchorPart(folder, pos, Vector3.new(8, 1, 8)), {
				Rate = 5,
				Lifetime = NumberRange.new(6, 9),
				Speed = NumberRange.new(5, 8),
				SpreadAngle = Vector2.new(15, 15),
				Color = ColorSequence.new(Color3.fromRGB(90, 85, 90), Color3.fromRGB(160, 150, 150)),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 8), NumberSequenceKeypoint.new(1, 26) }),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
				Acceleration = Vector3.new(3, 1, 0),
			})
		elseif m.kind == "lavalight" or m.kind == "ember" or m.kind == "crater" then
			local a = anchorPart(folder, pos)
			local l = Instance.new("PointLight")
			l.Color = if m.kind == "crater" then Color3.fromRGB(200, 120, 255) else Color3.fromRGB(255, 120, 40)
			l.Range = 40
			l.Brightness = 2.5
			l.Parent = a
			particles(a, {
				Rate = if m.kind == "crater" then 20 else 10,
				Lifetime = NumberRange.new(1.5, 3),
				Speed = NumberRange.new(2, 6),
				SpreadAngle = Vector2.new(40, 40),
				Color = ColorSequence.new(l.Color),
				LightEmission = 1,
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) }),
				Acceleration = Vector3.new(0, 4, 0),
			})
		end
	end
end

local function buildTerrain(folder)
	local palette = MapData.palette
	local n = 0
	for entry in string.gmatch(MapData.boxes, "[^;]+") do
		local v = string.split(entry, ",")
		local pal = palette[tonumber(v[1]) :: number]
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = true
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = Vector3.new(tonumber(v[5]) :: number, tonumber(v[6]) :: number, tonumber(v[7]) :: number)
		p.CFrame = CFrame.new(tonumber(v[2]) :: number, tonumber(v[3]) :: number, tonumber(v[4]) :: number)
		p.Color = Color3.fromRGB(pal[1], pal[2], pal[3])
		p.Material = MAT[pal[4]] or Enum.Material.SmoothPlastic
		p.Transparency = pal[5]
		if pal[4] == "Glass" then
			p.CanCollide = false
			p.Reflectance = 0.15
		end
		p.Parent = folder
		n += 1
		if n % 400 == 0 then
			task.wait()
		end
	end
end

local function buildProps(folder)
	local templates = {}
	local n = 0
	for entry in string.gmatch(MapData.props, "[^;]+") do
		local v = string.split(entry, ",")
		local name = v[1]
		local t = templates[name]
		if not t then
			local collide = name == "LaunchPad" or name == "Pedestal"
			t = Voxel.buildStatic(PropModels[name], 1, name, collide)
			templates[name] = t
		end
		local m = t:Clone()
		local cf = CFrame.new(tonumber(v[2]) :: number, tonumber(v[3]) :: number, tonumber(v[4]) :: number)
			* CFrame.Angles(0, math.rad(tonumber(v[5]) :: number), 0)
		m:PivotTo(cf)
		m.Parent = folder
		n += 1
		if n % 25 == 0 then
			task.wait()
		end
	end
end

-- Builds everything; onProgress(0..1) for the loading screen.
function World.build(onProgress: ((number) -> ())?)
	local folder = Instance.new("Folder")
	folder.Name = "PrimordialIsle"
	folder.Parent = workspace
	World.folder = folder
	lighting()
	if onProgress then
		onProgress(0.05)
	end
	buildMarkers(folder)
	buildTerrain(folder)
	if onProgress then
		onProgress(0.5)
	end
	buildProps(folder)
	if onProgress then
		onProgress(1)
	end
	local t0 = os.clock()
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		for _, fn in animated do
			fn(dt, t)
		end
	end)
end

function World.padCFrame(i: number): CFrame
	local p = World.pads[math.clamp(i, 1, #World.pads)]
	return CFrame.lookAt(p, p + Vector3.new(0, 0, -1))
end

function World.zoneAt(metres: number): number
	return math.clamp(math.floor(metres / 200) + 1, 1, 5)
end

function World.addAnimation(fn)
	table.insert(animated, fn)
end

return World

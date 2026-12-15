--[[
	Builds the playable place: build/ThrowIntoDimensions.rbxl

	1. `rojo build default.project.json -o build/scripts.rbxlx` (scripts and modules)
	2. `python3 tools/world/worldgen.py` (build/world.json)
	3. `lune run tools/world/build_place.luau` (this file)

	It adds the static world to the place so it is visible and editable in Studio's edit mode:
	terrain blocks, props, signs, markers, particle effects, lighting, sky and clouds.
	Terrain water is filled by the server at start (Lune cannot write terrain voxels).
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Instance = roblox.Instance
local Vector3 = roblox.Vector3
local Vector2 = roblox.Vector2
local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local Enum = roblox.Enum
local UDim2 = roblox.UDim2
local NumberRange = roblox.NumberRange
local NumberSequence = roblox.NumberSequence
local NumberSequenceKeypoint = roblox.NumberSequenceKeypoint
local ColorSequence = roblox.ColorSequence

local root = process.args[1] or "."
local game = roblox.deserializePlace(fs.readFile(root .. "/build/scripts.rbxlx"))
local scene = serde.decode("json", fs.readFile(root .. "/build/world.json"))

local workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local function hex(h: string): any
	return Color3.fromRGB(tonumber(h:sub(2, 3), 16), tonumber(h:sub(4, 5), 16), tonumber(h:sub(6, 7), 16))
end

local function material(name: string): any
	local ok, m = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok and m then m else Enum.Material.SmoothPlastic
end

local worldFolder = Instance.new("Folder")
worldFolder.Name = "World"
worldFolder.Parent = workspace

local folders = {}
local function folder(path: string): any
	if folders[path] then
		return folders[path]
	end
	local parent = worldFolder
	local acc = ""
	for _, seg in string.split(path, "/") do
		acc = if acc == "" then seg else acc .. "/" .. seg
		if not folders[acc] then
			local f = Instance.new("Folder")
			f.Name = seg
			f.Parent = parent
			folders[acc] = f
		end
		parent = folders[acc]
	end
	return parent
end

local partCount = 0
local function part(props): any
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	for k, v in props do
		(p :: any)[k] = v
	end
	partCount += 1
	return p
end

local function applyPaint(p: any, pal)
	p.Color = Color3.fromRGB(pal[1], pal[2], pal[3])
	p.Material = material(pal[4])
	p.Transparency = pal[5]
	if pal[4] == "Plastic" then
		-- the classic Roblox block look: studs on top, inlets below
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Inlet
	end
	if pal[4] == "Neon" then
		p.CastShadow = false
	elseif pal[4] == "Glass" then
		p.CastShadow = false
		p.Reflectance = 0.1
	end
end

-- ------------------------------------------------------------------ terrain and authored boxes
for _, b in scene.boxes do
	local pal = scene.palette[b[7] + 1]
	local grp = scene.groups[b[8] + 1]
	local p = part({
		Name = "B",
		Size = Vector3.new(b[4], b[5], b[6]),
		CFrame = CFrame.new(b[1], b[2], b[3]),
		CanCollide = b[9] == 1,
	})
	applyPaint(p, pal)
	if pal[5] >= 1 then
		p.CanQuery = false
	end
	if p.Size.X * p.Size.Y * p.Size.Z < 8 then
		p.CastShadow = false
	end
	p.Parent = folder(grp)
end

-- ------------------------------------------------------------------ props
local yawCF = function(x, y, z, yaw)
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0)
end

for _, pr in scene.props do
	local name, x, y, z, yaw, scale, gi = pr[1], pr[2], pr[3], pr[4], pr[5], pr[6], pr[7]
	local md = scene.models[name]
	local grp = scene.groups[gi + 1]
	local s = md.voxel * scale
	local base = yawCF(x, y, z, yaw)
	local model = Instance.new("Model")
	model.Name = name
	local collide = string.sub(grp, 1, 5) == "Lobby"
	for _, b in md.boxes do
		local pal = md.palette[b[1] + 1]
		local p = part({
			Name = "V",
			Size = Vector3.new(b[5] * s, b[6] * s, b[7] * s),
			CFrame = base * CFrame.new(b[2] * s, b[3] * s, b[4] * s),
			CanCollide = collide,
			CanQuery = collide,
		})
		applyPaint(p, pal)
		if p.Size.Magnitude < 2.5 then
			p.CastShadow = false
		end
		p.Parent = model
	end
	model.Parent = folder(grp)
end

-- ------------------------------------------------------------------ markers (invisible anchors used by the scripts)
local markers = folder("Markers")
local bounds = folder("Bounds")
for _, m in scene.markers do
	local cf = yawCF(m.pos[1], m.pos[2], m.pos[3], m.yaw)
	if m.attrs.wall then
		local w = part({
			Name = "Wall",
			Size = Vector3.new(m.attrs.wall, 30, 2),
			CFrame = cf,
			Transparency = 1,
			CanQuery = false,
			CastShadow = false,
		})
		w.Parent = bounds
		continue
	end
	local p = part({
		Name = m.name,
		Size = Vector3.new(1, 1, 1),
		CFrame = cf,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	})
	for k, v in m.attrs do
		p:SetAttribute(k, v)
	end
	p.Parent = markers
end

-- ------------------------------------------------------------------ signs (SurfaceGui text, localized at runtime by LocKey)
local function surfaceText(p: any, face: any, text: string, color: any, key: string?, ppStud: number)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign" .. face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = ppStud
	gui.LightInfluence = 0
	gui.Brightness = 1.4
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.FontFace = roblox.Font.fromEnum(Enum.Font.FredokaOne)
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromRGB(20, 14, 40)
	if key then
		t:SetAttribute("LocKey", key)
	end
	t.Parent = gui
	gui.Parent = p
	return gui
end

for _, s in scene.signs do
	local p = part({
		Name = s.name or "Sign",
		Size = Vector3.new(s.w, s.h, 0.4),
		CFrame = yawCF(s.pos[1], s.pos[2], s.pos[3], s.yaw),
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	})
	if s.bg then
		p.Color = hex(s.bg)
		p.Material = Enum.Material.SmoothPlastic
	else
		p.Transparency = 1
	end
	surfaceText(p, Enum.NormalId.Front, s.text, hex(s.color), s.key, 24)
	if s.double then
		surfaceText(p, Enum.NormalId.Back, s.text, hex(s.color), s.key, 24)
	end
	p.Parent = folder(s.group)
end

-- leaderboards: a dark board in each frame; the server fills the rows
for _, m in scene.markers do
	if string.sub(m.name, 1, 5) == "Board" and m.attrs.w then
		local p = part({
			Name = m.name .. "Panel",
			Size = Vector3.new(m.attrs.w, m.attrs.h, 0.6),
			CFrame = yawCF(m.pos[1], m.pos[2], m.pos[3], m.yaw),
			Color = Color3.fromRGB(26, 22, 44),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = true,
		})
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Board"
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui:SetAttribute("LocKey", m.attrs.key)
		gui.Parent = p
		p.Parent = folder("Lobby/Leaderboards")
	end
end

-- ------------------------------------------------------------------ effects
local baseFx = folder("Effects")
local fxFolder = baseFx

local function seq(a, b)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function anchor(name, pos, size)
	local p = part({
		Name = name,
		Size = size or Vector3.new(1, 1, 1),
		CFrame = CFrame.new(pos),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	})
	p.Parent = fxFolder
	return p
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local function light(parent, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	return l
end

local function waterfall(f)
	local x, y, z = f.pos[1], f.pos[2], f.pos[3]
	local h, w = f.height or 20, f.width or 8
	local yaw = math.rad(f.yaw or 0)
	local base = CFrame.new(x, y - h / 2, z) * CFrame.Angles(0, yaw, 0)
	local sheet = part({
		Name = "Waterfall",
		Size = Vector3.new(w, h, 2.5),
		CFrame = base,
		Color = Color3.fromRGB(150, 230, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.35,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	})
	sheet.Parent = fxFolder
	for i = -1, 1, 2 do
		local streak = part({
			Name = "Streak",
			Size = Vector3.new(w * 0.22, h, 0.6),
			CFrame = base * CFrame.new(i * w * 0.22, 0, -1.4),
			Color = Color3.fromRGB(235, 252, 255),
			Material = Enum.Material.Neon,
			Transparency = 0.55,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		})
		streak.Parent = fxFolder
	end
	local lip = anchor("FallLip", Vector3.new(x, y, z), Vector3.new(w, 1, 2))
	lip.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	emitter(lip, {
		EmissionDirection = Enum.NormalId.Bottom,
		Rate = 30,
		Lifetime = NumberRange.new(h / 45, h / 30),
		Speed = NumberRange.new(12, 18),
		Acceleration = Vector3.new(0, -30, 0),
		Size = seq(1.4, 2.6),
		Transparency = seq(0.2, 0.9),
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		SpreadAngle = Vector2.new(3, 3),
	})
	local foam = anchor("FallFoam", Vector3.new(x, y - h + 1, z), Vector3.new(w, 1, 4))
	foam.CFrame = CFrame.new(x, y - h + 1, z) * CFrame.Angles(0, yaw, 0)
	emitter(foam, {
		Rate = 24,
		Lifetime = NumberRange.new(1.2, 2.2),
		Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(50, 50),
		Size = seq(3, 8),
		Transparency = seq(0.35, 1),
		Color = ColorSequence.new(Color3.fromRGB(245, 252, 255)),
		Acceleration = Vector3.new(0, -2, 0),
	})
end

-- Buccaneer Seas: the whirlpool is four rings of foam and water sloping into a dark eye; the client
-- spins each ring at its own speed (WorldFx). Rings are Models so one PivotTo turns a whole ring.
local function whirlpool(f)
	local x, y, z = f.pos[1], f.pos[2], f.pos[3]
	local R = f.radius or 130
	local holder = Instance.new("Model")
	holder.Name = "Whirlpool"
	for k = 1, 4 do
		local ring = Instance.new("Model")
		ring.Name = "Ring" .. k
		local r = R * (k / 4)
		local n = 10 + k * 4
		local drop = (4 - k) * 3.2
		local slope = math.atan2(3.2, R / 4)
		for i = 1, n do
			local a = i / n * math.pi * 2
			local len = 2 * math.pi * r / n + 1
			local foam = (i + k) % 3 == 0
			local seg = part({
				Name = "Swirl",
				Size = Vector3.new(len, 0.6, R / 4 + 2),
				CFrame = CFrame.new(x + math.cos(a) * r, y - drop, z + math.sin(a) * r)
					* CFrame.Angles(0, -a + math.pi / 2, 0)
					* CFrame.Angles(-slope, 0, 0),
				Color = if foam then Color3.fromRGB(235, 252, 255) else Color3.fromRGB(30, 140, 175):Lerp(Color3.fromRGB(10, 40, 70), (4 - k) / 4),
				Material = if foam then Enum.Material.Neon else Enum.Material.Glass,
				Transparency = if foam then 0.45 else 0.3,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
			})
			seg.Parent = ring
		end
		ring.Parent = holder
	end
	local eye = part({
		Name = "Eye",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, R * 0.4, R * 0.4),
		CFrame = CFrame.new(x, y - 13, z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(8, 22, 44),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	})
	eye.Parent = holder
	local spray = anchor("WhirlSpray", Vector3.new(x, y + 1, z), Vector3.new(R * 1.6, 1, R * 1.6))
	spray.Parent = holder
	emitter(spray, {
		Rate = 14,
		Lifetime = NumberRange.new(2, 3.5),
		Speed = NumberRange.new(3, 7),
		SpreadAngle = Vector2.new(30, 30),
		Size = seq(3, 9),
		Transparency = seq(0.4, 1),
		Color = ColorSequence.new(Color3.fromRGB(240, 252, 255)),
		Acceleration = Vector3.new(0, -3, 0),
	})
	holder.Parent = fxFolder
end

local function waterspout(f)
	local x, y, z = f.pos[1], f.pos[2], f.pos[3]
	local h = f.height or 140
	local holder = Instance.new("Model")
	holder.Name = "Waterspout"
	for i, d in { 16, 9 } do
		local c = part({
			Name = if i == 1 then "Spout" else "Core",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(h, d, d),
			CFrame = CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2),
			Color = if i == 1 then Color3.fromRGB(120, 210, 230) else Color3.fromRGB(225, 250, 255),
			Material = if i == 1 then Enum.Material.Glass else Enum.Material.Neon,
			Transparency = if i == 1 then 0.45 else 0.7,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		})
		c.Parent = holder
	end
	local base = anchor("SpoutBase", Vector3.new(x, y + 1, z), Vector3.new(22, 1, 22))
	base.Parent = holder
	emitter(base, {
		Rate = 18,
		Lifetime = NumberRange.new(1.5, 2.5),
		Speed = NumberRange.new(8, 16),
		SpreadAngle = Vector2.new(70, 70),
		Size = seq(4, 10),
		Transparency = seq(0.35, 1),
		Color = ColorSequence.new(Color3.fromRGB(240, 252, 255)),
		Acceleration = Vector3.new(0, -10, 0),
		RotSpeed = NumberRange.new(-90, 90),
	})
	holder.Parent = fxFolder
end

for _, f in scene.fx do
	local pos = Vector3.new(f.pos[1], f.pos[2], f.pos[3])
	local k = f.kind
	fxFolder = if f.group then folder(f.group) else baseFx
	if k == "whirlpool" then
		whirlpool(f)
	elseif k == "waterspout" then
		waterspout(f)
	elseif k == "storm" then
		local sz = f.size or 500
		local a = anchor("Storm", pos, Vector3.new(sz, 4, sz))
		emitter(a, {
			Rate = 5,
			Lifetime = NumberRange.new(14, 20),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(8, 8),
			Size = seq(60, 110),
			Transparency = seq(0.25, 1),
			Color = ColorSequence.new(Color3.fromRGB(56, 62, 82), Color3.fromRGB(92, 98, 120)),
			RotSpeed = NumberRange.new(-6, 6),
		})
		emitter(a, {
			Name = "Rain",
			Rate = 60,
			Lifetime = NumberRange.new(2.5, 3.2),
			Speed = NumberRange.new(60, 70),
			EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(4, 4),
			Size = seq(0.35, 0.3),
			Transparency = seq(0.35, 0.6),
			Color = ColorSequence.new(Color3.fromRGB(200, 225, 255)),
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = NumberSequence.new(4),
		})
		local l = light(a, Color3.fromRGB(200, 220, 255), 400, 0)
		l.Name = "Lightning"
	elseif k == "fog_bank" then
		local sz = f.size or 400
		local a = anchor("FogBank", pos, Vector3.new(sz, 10, sz))
		emitter(a, {
			Rate = 6,
			Lifetime = NumberRange.new(12, 18),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(20, 20),
			Size = seq(40, 70),
			Transparency = seq(0.55, 1),
			Color = ColorSequence.new(Color3.fromRGB(190, 200, 215)),
			RotSpeed = NumberRange.new(-4, 4),
		})
	elseif k == "ghost_light" then
		local a = anchor("GhostLight", pos)
		light(a, Color3.fromRGB(150, 255, 140), 26, 1.6)
		emitter(a, {
			Rate = 3,
			Lifetime = NumberRange.new(2, 4),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Size = seq(0.6, 0),
			LightEmission = 1,
			Color = ColorSequence.new(Color3.fromRGB(170, 255, 160)),
		})
	elseif k == "waterfall" then
		waterfall(f)
	elseif k == "fall_small" then
		waterfall({ pos = f.pos, height = f.height, width = 3, yaw = 90 })
	elseif k == "steam" then
		local a = anchor("Steam", pos, Vector3.new(4, 1, 4))
		emitter(a, {
			Rate = if f.big then 10 else 5,
			Lifetime = NumberRange.new(3, 5),
			Speed = NumberRange.new(4, 8),
			SpreadAngle = Vector2.new(14, 14),
			Size = if f.big then seq(4, 14) else seq(2, 9),
			Transparency = seq(0.45, 1),
			Color = ColorSequence.new(Color3.fromRGB(245, 250, 255)),
			Acceleration = Vector3.new(1, 2, 0),
		})
	elseif k == "volcano_smoke" then
		local a = anchor("VolcanoSmoke", pos, Vector3.new(30, 2, 30))
		emitter(a, {
			Rate = 7,
			Lifetime = NumberRange.new(12, 18),
			Speed = NumberRange.new(10, 16),
			SpreadAngle = Vector2.new(12, 12),
			Size = seq(22, 70),
			Transparency = seq(0.15, 1),
			Color = ColorSequence.new(Color3.fromRGB(70, 62, 66), Color3.fromRGB(150, 140, 140)),
			Acceleration = Vector3.new(4, 1.5, 0),
			RotSpeed = NumberRange.new(-10, 10),
		})
		emitter(a, {
			Rate = 20,
			Lifetime = NumberRange.new(2, 4),
			Speed = NumberRange.new(14, 26),
			SpreadAngle = Vector2.new(30, 30),
			Size = seq(1.2, 0),
			LightEmission = 1,
			Color = ColorSequence.new(Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 70, 20)),
			Acceleration = Vector3.new(0, -12, 0),
		})
	elseif k == "lava_glow" then
		local a = anchor("LavaGlow", pos)
		light(a, Color3.fromRGB(255, 110, 40), f.range or 30, f.brightness or 2)
		emitter(a, {
			Rate = 6,
			Lifetime = NumberRange.new(1.5, 3),
			Speed = NumberRange.new(2, 6),
			SpreadAngle = Vector2.new(40, 40),
			Size = seq(0.6, 0),
			LightEmission = 1,
			Color = ColorSequence.new(Color3.fromRGB(255, 160, 60)),
			Acceleration = Vector3.new(0, 4, 0),
		})
	elseif k == "vent" then
		local a = anchor("Vent", pos, Vector3.new(3, 1, 3))
		emitter(a, {
			Rate = 4,
			Lifetime = NumberRange.new(4, 7),
			Speed = NumberRange.new(4, 7),
			SpreadAngle = Vector2.new(10, 10),
			Size = seq(3, 12),
			Transparency = seq(0.3, 1),
			Color = ColorSequence.new(Color3.fromRGB(80, 74, 78)),
			Acceleration = Vector3.new(2, 1, 0),
		})
		light(a, Color3.fromRGB(255, 100, 30), 14, 1.5)
	elseif k == "amber_glow" then
		light(anchor("AmberGlow", pos), Color3.fromRGB(255, 180, 60), 18, 1.5)
	elseif k == "crystal_glow" then
		local a = anchor("CrystalGlow", pos)
		light(a, Color3.fromRGB(200, 120, 255), 26, 2)
		emitter(a, {
			Rate = 4,
			Lifetime = NumberRange.new(2, 4),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Size = seq(0.5, 0),
			LightEmission = 1,
			Color = ColorSequence.new(Color3.fromRGB(230, 170, 255)),
		})
	elseif k == "fireflies" then
		local a = anchor("Fireflies", pos, Vector3.new(30, 8, 30))
		emitter(a, {
			Rate = 4,
			Lifetime = NumberRange.new(4, 7),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Size = seq(0.35, 0.2),
			LightEmission = 1,
			Color = ColorSequence.new(Color3.fromRGB(220, 255, 120)),
		})
	elseif k == "plaza_glow" then
		local a = anchor("PlazaGlow", pos, Vector3.new(80, 1, 80))
		emitter(a, {
			Rate = 10,
			Lifetime = NumberRange.new(3, 5),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(10, 10),
			Size = seq(0.4, 0),
			LightEmission = 1,
			Color = ColorSequence.new(Color3.fromRGB(120, 230, 255), Color3.fromRGB(255, 220, 120)),
		})
	end
end

-- Barrier at 1000 m (ForceField wall with a faint neon grid)
for _, m in scene.markers do
	if m.name == "Barrier" or m.name == "SeasBarrier" then
		local barrierFolder = if m.name == "SeasBarrier" then "Seas/Barrier" else "Course/Barrier"
		local wall = part({
			Name = "BarrierWall",
			Size = Vector3.new(m.attrs.width, m.attrs.height, 2),
			CFrame = CFrame.new(m.pos[1], m.pos[2], m.pos[3]),
			Color = Color3.fromRGB(60, 230, 255),
			Material = Enum.Material.ForceField,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		})
		wall.Parent = folder(barrierFolder)
		local grid = part({
			Name = "BarrierGrid",
			Size = Vector3.new(m.attrs.width, m.attrs.height, 0.3),
			CFrame = CFrame.new(m.pos[1], m.pos[2], m.pos[3]),
			Color = Color3.fromRGB(90, 240, 255),
			Material = Enum.Material.Neon,
			Transparency = 0.92,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		})
		grid.Parent = folder(barrierFolder)
	end
end

-- ------------------------------------------------------------------ lighting, sky, clouds, water look
for _, c in Lighting:GetChildren() do
	c:Destroy()
end
Lighting.Technology = Enum.Technology.Future
Lighting.ClockTime = 15.9 -- warm late afternoon: long shadows, golden light
Lighting.GeographicLatitude = 28
Lighting.Brightness = 3
Lighting.Ambient = Color3.fromRGB(78, 74, 98)
Lighting.OutdoorAmbient = Color3.fromRGB(132, 128, 148)
Lighting.EnvironmentDiffuseScale = 0.8
Lighting.EnvironmentSpecularScale = 0.6
Lighting.ShadowSoftness = 0.25
Lighting.GlobalShadows = true
Lighting.ExposureCompensation = 0.1

local atm = Instance.new("Atmosphere")
atm.Density = 0.24
atm.Offset = 0.22
atm.Color = Color3.fromRGB(255, 226, 196)
atm.Decay = Color3.fromRGB(110, 150, 210)
atm.Glare = 0
atm.Haze = 0.5
atm.Parent = Lighting

local sky = Instance.new("Sky")
sky.SunAngularSize = 16
sky.MoonAngularSize = 9
sky.StarCount = 1500
sky.CelestialBodiesShown = true
sky.Parent = Lighting

local bloom = Instance.new("BloomEffect")
-- soft bloom only on truly bright things (neon): creatures and colours stay crisp
bloom.Intensity = 0.35
bloom.Size = 18
bloom.Threshold = 1.5
bloom.Parent = Lighting

local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "Grade"
cc.Saturation = 0.3
cc.Contrast = 0.1
cc.Brightness = 0.02
cc.TintColor = Color3.fromRGB(255, 247, 236)
cc.Parent = Lighting

local rays = Instance.new("SunRaysEffect")
rays.Intensity = 0.07
rays.Spread = 0.7
rays.Parent = Lighting

local terrain = workspace:FindFirstChildOfClass("Terrain")
if terrain then
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.72
	clouds.Color = Color3.fromRGB(255, 252, 248)
	clouds.Parent = terrain
	terrain.WaterColor = Color3.fromRGB(26, 176, 205)
	terrain.WaterTransparency = 0.55
	terrain.WaterReflectance = 0.75
	terrain.WaterWaveSize = 0.2
	terrain.WaterWaveSpeed = 10
end

workspace.StreamingEnabled = false

fs.writeFile(root .. "/build/ThrowIntoDimensions.rbxl", roblox.serializePlace(game))
print(("place written: %d parts, %d props, %d markers, %d effects"):format(partCount, #scene.props, #scene.markers, #scene.fx))

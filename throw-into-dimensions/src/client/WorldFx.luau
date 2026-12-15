-- The static world is prebuilt in the place (tools/world). This module finds its markers and adds the
-- living parts: the portal vortex, localized signs, plot owner signs, capsules on every pad and in the
-- Capsule Lab showcase, and pterosaurs circling in the sky.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Loc = require(Shared.Localization)
local CourseData = require(Shared.Generated.CourseData)
local Progress = require(Shared.Progress)

local Creatures = require(script.Parent.Creatures)
local State = require(script.Parent.State)

local T = Loc.T
local WorldFx = {}

WorldFx.folder = nil :: Folder?
WorldFx.markers = nil :: Folder?
WorldFx.fxFolder = nil :: Folder?
WorldFx.barrierZ = CourseData.barrierZ

local animated = {}

function WorldFx.marker(name: string): BasePart?
	return WorldFx.markers and WorldFx.markers:FindFirstChild(name) :: BasePart?
end

function WorldFx.padCFrame(i: number): CFrame
	local m = WorldFx.marker("Pad" .. math.clamp(i, 1, 8))
	return if m then m.CFrame else CFrame.new(0, 27, 90)
end

function WorldFx.standCFrame(i: number): CFrame
	local m = WorldFx.marker("PadStand" .. math.clamp(i, 1, 8))
	return if m then m.CFrame else CFrame.new(0, 27, 100)
end

function WorldFx.portalPos(): Vector3
	local m = WorldFx.marker("Portal")
	return if m then m.Position else Vector3.new(0, 48, 30)
end

-- Ground under the flight line (from CourseData.profile): returns x, ground height, water flag.
function WorldFx.lineAt(metres: number): (number, number, boolean, number)
	local prof = CourseData.profile
	local i = math.clamp(math.floor(metres / 5) + 1, 1, #prof - 1)
	local a, b = prof[i], prof[i + 1]
	local u = math.clamp((metres - a[1]) / 5, 0, 1)
	local x = a[2] + (b[2] - a[2]) * u
	local land = if u < 0.5 then a[4] else b[4]
	local water = (if u < 0.5 then a[5] else b[5]) == 1
	local high = math.max(a[3], b[3])
	return x, land, water, high
end

-- Highest ground in the next `ahead` metres (used to keep the capsule above hills and the volcano).
function WorldFx.ceiling(metres: number, ahead: number): number
	local prof = CourseData.profile
	local best = -20
	local i0 = math.clamp(math.floor(metres / 5) + 1, 1, #prof)
	local i1 = math.clamp(math.floor((metres + ahead) / 5) + 1, 1, #prof)
	for i = i0, i1 do
		best = math.max(best, prof[i][3])
	end
	return best
end

function WorldFx.zoneAt(metres: number): number
	return math.clamp(math.floor(metres / 200) + 1, 1, 5)
end

function WorldFx.addAnimation(fn)
	table.insert(animated, fn)
end

-- ---------------------------------------------------------------- portal vortex
local function neon(size: Vector3, color: Color3, transparency: number, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	p.Size = size
	if shape then
		p.Shape = shape
	end
	return p
end

local function buildPortal(folder: Instance)
	local marker = WorldFx.marker("Portal")
	if not marker then
		return
	end
	local center = marker.Position
	local radius = (marker:GetAttribute("radius") :: number?) or 17
	local colors = { Color3.fromRGB(150, 70, 255), Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 120, 230), Color3.fromRGB(255, 255, 255) }
	local discs = {}
	for i = 1, 4 do
		local r = radius * (1 - (i - 1) * 0.22)
		local d = neon(Vector3.new(0.3 + i * 0.05, r * 2, r * 2), colors[i], 0.15 + i * 0.12, Enum.PartType.Cylinder)
		d.Parent = folder
		discs[i] = d
	end
	local arms = {}
	for i = 1, 6 do
		local a = neon(Vector3.new(radius * 0.9, 1.2, 0.6), Color3.fromRGB(230, 200, 255), 0)
		a.Parent = folder
		arms[i] = a
	end
	-- two floating halo rings above the portal (lobby reference)
	local halos = {}
	for i = 1, 2 do
		local ring = {}
		for k = 1, 16 do
			local seg = neon(Vector3.new(4.2, 1, 1.4), if i == 1 then Color3.fromRGB(120, 230, 255) else Color3.fromRGB(200, 140, 255), 0.1)
			seg.Parent = folder
			ring[k] = seg
		end
		halos[i] = ring
	end
	local glow = Instance.new("Part")
	glow.Anchored = true
	glow.CanCollide = false
	glow.CanQuery = false
	glow.Transparency = 1
	glow.Size = Vector3.one
	glow.CFrame = CFrame.new(center)
	glow.Parent = folder
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(190, 120, 255)
	light.Range = 60
	light.Brightness = 3
	light.Parent = glow
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 40
	pe.Lifetime = NumberRange.new(1, 2)
	pe.Speed = NumberRange.new(4, 10)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Color = ColorSequence.new(Color3.fromRGB(200, 140, 255), Color3.fromRGB(90, 230, 255))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Parent = glow
	table.insert(animated, function(_, t)
		for i, d in discs do
			local dir = if i % 2 == 0 then -1 else 1
			d.CFrame = CFrame.new(center + Vector3.new(0, 0, 0.3 * i)) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(t * dir * (0.8 + i * 0.5), 0, 0)
		end
		for i, a in arms do
			local ang = t * 1.6 + i * math.pi / 3
			local r = radius * 0.45 * (0.7 + 0.3 * math.sin(t * 2 + i))
			a.CFrame = CFrame.new(center + Vector3.new(math.cos(ang) * r, math.sin(ang) * r, -0.2)) * CFrame.Angles(0, 0, ang + math.pi / 2.6)
		end
		for i, ring in halos do
			local y = center.Y + radius + 8 + i * 5 + math.sin(t * 1.2 + i) * 1.2
			local rr = radius * (0.75 - i * 0.12)
			local spin = t * (if i == 1 then 0.5 else -0.7)
			for k, seg in ring do
				local a = spin + k / #ring * math.pi * 2
				seg.CFrame = CFrame.new(center.X + math.cos(a) * rr, y, center.Z + math.sin(a) * rr * 0.35) * CFrame.Angles(0, -a, 0)
			end
		end
		light.Brightness = 2.5 + math.sin(t * 3) * 0.8
	end)
	WorldFx.portalDiscs = discs
end

-- ---------------------------------------------------------------- signs
-- Leaderboard panels: the server fills the rows; each client draws the localized title.
local function boardTitles()
	for _, d in WorldFx.folder:GetDescendants() do
		if d:IsA("SurfaceGui") and d.Name == "Board" and d:GetAttribute("LocKey") and not d:FindFirstChild("Title") then
			local l = Instance.new("TextLabel")
			l.Name = "Title"
			l.BackgroundColor3 = Color3.fromRGB(123, 92, 255)
			l.BackgroundTransparency = 0.1
			l.Size = UDim2.new(1, -40, 0, 100)
			l.Position = UDim2.fromOffset(20, 16)
			l.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
			l.TextScaled = true
			l.TextColor3 = Color3.fromRGB(255, 214, 90)
			l.TextStrokeTransparency = 0
			l:SetAttribute("LocKey", d:GetAttribute("LocKey"))
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 16)
			c.Parent = l
			l.Parent = d
		end
	end
end

local function localizeSigns()
	for _, d in WorldFx.folder:GetDescendants() do
		if d:IsA("TextLabel") then
			local key = d:GetAttribute("LocKey")
			if key and not d:GetAttribute("Owner") then
				d.Text = T(key)
			end
		end
	end
end

local function plotSigns()
	local owners = {}
	for _, p in Players:GetPlayers() do
		local n = p:GetAttribute("Plot")
		if n and n > 0 then
			owners[n] = p
		end
	end
	for n = 1, 8 do
		local sign = WorldFx.folder:FindFirstChild("PlotSign" .. n, true)
		if sign then
			local p = owners[n]
			for _, gui in sign:GetChildren() do
				local label = gui:FindFirstChild("Text") :: TextLabel?
				if label then
					label.Text = if p then T("plot_owner", { name = p.DisplayName }) else T("plot_free")
					label.TextColor3 = if p == Players.LocalPlayer then Color3.fromRGB(255, 214, 90) else Color3.new(1, 1, 1)
				end
			end
		end
	end
end

-- Plot themes (earned in Style): each plot's lawn stripes and glowing rim take its owner's theme.
local PLOT_KEYS = { ["72E24A"] = "a", ["5CD63A"] = "b", ["39E6FF"] = "rim" }
local function plotThemes()
	local lobby = WorldFx.folder and WorldFx.folder:FindFirstChild("Lobby")
	local plotsF = lobby and lobby:FindFirstChild("Plots")
	if not plotsF then
		return
	end
	local themes = {}
	for _, p in Players:GetPlayers() do
		local n = p:GetAttribute("Plot")
		if n and n > 0 then
			themes[n] = Progress.PlotThemes[p:GetAttribute("PlotTheme") or "Meadow"]
		end
	end
	for n = 1, 8 do
		local f = plotsF:FindFirstChild("Plot" .. n)
		if f then
			local th = themes[n] or Progress.PlotThemes.Meadow
			for _, d in f:GetDescendants() do
				if d:IsA("BasePart") then
					local key = d:GetAttribute("PlotKey")
					if key == nil then
						key = PLOT_KEYS[d.Color:ToHex():upper()] or false
						d:SetAttribute("PlotKey", key)
					end
					if key then
						local c = th[key]
						d.Color = Color3.fromRGB(c[1], c[2], c[3])
					end
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- capsules on pads (other players) and in the Lab
local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Cosmetics (v0.3 personalisation): trail colours/width and capsule paint. Used for your own capsule
-- and for other players' capsules (WorldFx), so everyone sees what you unlocked.
function WorldFx.dress(cap: Model, trailId: string?, colorId: string?)
	local root = cap.PrimaryPart
	if not root then
		return
	end
	local trail = root:FindFirstChildOfClass("Trail")
	local tdef = trailId and Progress.Trails[trailId]
	if trail and tdef and tdef.colors then
		trail.Color = ColorSequence.new(rgb(tdef.colors[1]), rgb(tdef.colors[2]))
		trail.WidthScale = NumberSequence.new(1.3 * tdef.width, 0.1)
		trail.Lifetime = 0.7 + (tdef.width - 1) * 0.6
	end
	local old = cap:FindFirstChild("Paint")
	if old then
		old:Destroy()
	end
	local cdef = colorId and Progress.Colors[colorId]
	if cdef then
		local hl = Instance.new("Highlight")
		hl.Name = "Paint"
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillTransparency = 0.45
		hl.OutlineTransparency = 0.6
		hl.OutlineColor = Color3.new(0, 0, 0)
		if cdef == "rainbow" then
			task.spawn(function()
				while hl.Parent do
					hl.FillColor = Color3.fromHSV((os.clock() * 0.25) % 1, 0.8, 1)
					task.wait(0.05)
				end
			end)
		else
			hl.FillColor = rgb(cdef :: any)
		end
		hl.Parent = cap
	end
end

local padCapsules: { [number]: { model: Model, id: string, player: Player? } } = {}

function WorldFx.buildCapsule(id: string, scale: number?): Model
	local key = "Capsule" .. (id or "AmberPod")
	local cap = Creatures.build(key, scale or 1.6)
	cap:SetAttribute("Species", nil)
	Creatures.register(cap)
	return cap
end

-- v0.4.1: other players carry their capsule in the right hand while they stand in the Throw Zone
-- (Pose "ready") or charge; it is gone the rest of the time.
local HELD = 0.5
local function heldCF(char: Model, cap: Model): CFrame?
	local hand = (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")) :: BasePart?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hand or not root then
		return nil
	end
	local p = if hand.Name == "Right Arm" then (hand.CFrame * CFrame.new(0, -1, 0)).Position else hand.Position
	local h = (cap:GetAttribute("Height") :: number?) or 3
	return CFrame.new(p) * (root.CFrame - root.Position) * CFrame.new(0, -h * HELD * 0.45, -0.3)
end

local function refreshPads()
	local seen = {}
	for _, p in Players:GetPlayers() do
		local pose = p:GetAttribute("Pose")
		local holding = pose == "ready" or pose == "charge"
		if p ~= Players.LocalPlayer and holding and p.Character then
			seen[p.UserId] = true
			local capId = p:GetAttribute("Capsule") or "AmberPod"
			local paint = p:GetAttribute("CapColor")
			local id = capId .. "|" .. tostring(paint)
			local cur = padCapsules[p.UserId]
			if not cur or cur.id ~= id or not cur.model.Parent then
				if cur then
					cur.model:Destroy()
				end
				local cap = WorldFx.buildCapsule(capId, 1.6 * HELD)
				WorldFx.dress(cap, p:GetAttribute("Trail"), paint)
				cap.Parent = WorldFx.fxFolder
				padCapsules[p.UserId] = { model = cap, id = id, player = p }
			end
		end
	end
	for key, cur in padCapsules do
		if not seen[key] then
			cur.model:Destroy()
			padCapsules[key] = nil
		end
	end
end

table.insert(animated, function()
	for _, cur in padCapsules do
		local char = cur.player and cur.player.Character
		local cf = char and heldCF(char, cur.model)
		if cf then
			cur.model:PivotTo(cf)
		end
	end
end)

-- v0.4.1: the pixel arrows on the Throw Zone light up row by row toward the portal
local function throwZoneArrows(world: Instance)
	local lobby = world:FindFirstChild("Lobby")
	local zone = lobby and lobby:FindFirstChild("ThrowZone")
	if not zone then
		return
	end
	local rows: { { BasePart } } = {}
	for i = 1, 3 do
		local f = zone:FindFirstChild("Arrow" .. i)
		local parts = {}
		if f then
			for _, d in f:GetChildren() do
				if d:IsA("BasePart") then
					table.insert(parts, d)
				end
			end
		end
		rows[i] = parts
	end
	local last = -1
	table.insert(animated, function(_, t)
		-- 10 updates a second is plenty for a chase light
		local step = math.floor(t * 10)
		if step == last then
			return
		end
		last = step
		for i, parts in rows do
			-- row 3 is nearest the portal: the light travels 1 -> 2 -> 3
			local phase = (t * 1.6 - (i - 1) / 3) % 1
			local a = 0.05 + 0.75 * math.clamp(phase * 1.4, 0, 1)
			for _, p in parts do
				p.Transparency = a
			end
		end
	end)
end

local labModels = {}
local function buildLabShowcase()
	for i, c in Config.Capsules do
		local m = WorldFx.marker("LabDisplay" .. i)
		if m then
			local cap = WorldFx.buildCapsule(c.id, 1.25)
			cap:PivotTo(m.CFrame)
			cap.Parent = WorldFx.fxFolder
			labModels[i] = { model = cap, base = m.CFrame }
		end
	end
	table.insert(animated, function(_, t)
		for i, e in labModels do
			e.model:PivotTo(e.base * CFrame.new(0, 0.6 + math.sin(t * 1.5 + i) * 0.4, 0) * CFrame.Angles(0, t * 0.8 + i, 0))
		end
	end)
end

function WorldFx.setLabLocked(unlocked: number)
	for i, e in labModels do
		local locked = Config.Capsules[i].dim > unlocked
		Creatures.silhouette(e.model, locked)
	end
end

-- ---------------------------------------------------------------- pterosaurs circling over the lobby and the course
local function flock()
	local spots = {
		{ c = Vector3.new(-40, 90, 120), r = 70, h = 1 },
		{ c = Vector3.new(60, 110, -150), r = 90, h = -1 },
		{ c = Vector3.new(-30, 120, -480), r = 110, h = 1 },
		{ c = Vector3.new(80, 160, -760), r = 120, h = -1 },
	}
	for i, s in spots do
		local m = Creatures.build("Ptero-Pip", 2.2)
		Creatures.register(m, "idle")
		m.Parent = WorldFx.fxFolder
		table.insert(animated, function(_, t)
			local a = t * 0.25 * s.h + i * 1.7
			local p = s.c + Vector3.new(math.cos(a) * s.r, math.sin(t * 0.6 + i) * 6, math.sin(a) * s.r)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a)) * s.h
			m:PivotTo(CFrame.lookAt(p, p + tangent) * CFrame.Angles(0, 0, -0.25 * s.h))
		end)
	end
end

-- ---------------------------------------------------------------- precision target marker
-- a red/white target disc on the course at the target distance, with a light beam seen from the pads
local targetModel: Model? = nil
local targetAt: number? = nil
local targetBeam: BasePart? = nil
local function setTarget(m: number?, tol: number?)
	if m == targetAt then
		return
	end
	targetAt = m
	if targetModel then
		targetModel:Destroy()
		targetModel = nil
	end
	if not m or not WorldFx.fxFolder then
		return
	end
	local x, ground, water = WorldFx.lineAt(m)
	local y = (if water then CourseData.seaLevel else ground) + 0.4
	local r = math.max(tol or 10, 6)
	local mdl = Instance.new("Model")
	mdl.Name = "PrecisionTarget"
	local colors = { Color3.fromRGB(235, 40, 60), Color3.new(1, 1, 1), Color3.fromRGB(235, 40, 60), Color3.fromRGB(255, 220, 60) }
	for i, c in colors do
		local d = neon(Vector3.new(0.4 + i * 0.05, r * 2 * (1 - (i - 1) * 0.25), r * 2 * (1 - (i - 1) * 0.25)), c, 0.15, Enum.PartType.Cylinder)
		d.Material = Enum.Material.SmoothPlastic
		d.CFrame = CFrame.new(x, y + i * 0.05, -m) * CFrame.Angles(0, 0, math.rad(90))
		d.Parent = mdl
	end
	local beam = neon(Vector3.new(3, 120, 3), Color3.fromRGB(255, 80, 90), 0.65)
	beam.CFrame = CFrame.new(x, y + 60, -m)
	beam.Parent = mdl
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 60)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 128, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 2000
	bb.Adornee = beam
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextStrokeTransparency = 0
	lbl.Text = Loc.group(m) .. " m"
	lbl.Parent = bb
	bb.Parent = beam
	mdl.Parent = WorldFx.fxFolder
	targetModel = mdl
	targetBeam = beam
end

function WorldFx.start()
	local folder = workspace:WaitForChild("World", 30) :: Folder
	WorldFx.folder = folder
	WorldFx.markers = folder:WaitForChild("Markers") :: Folder
	local fx = Instance.new("Folder")
	fx.Name = "ClientFx"
	fx.Parent = workspace
	WorldFx.fxFolder = fx
	buildPortal(fx)
	setTarget(State.profile and State.profile.target, State.profile and State.profile.targetTol)
	State.onChanged(function(p)
		setTarget(p and p.target, p and p.targetTol)
	end)
	WorldFx.addAnimation(function(_, t)
		if targetBeam and targetBeam.Parent then
			targetBeam.Transparency = 0.6 + 0.15 * math.sin(t * 3)
		end
	end)
	buildLabShowcase()
	throwZoneArrows(folder)
	flock()
	boardTitles()
	localizeSigns()
	plotSigns()
	plotThemes()
	Loc.onChanged(function()
		localizeSigns()
		plotSigns()
	end)
	local function watch(p: Player)
		p:GetAttributeChangedSignal("Plot"):Connect(function()
			plotSigns()
			plotThemes()
		end)
		p:GetAttributeChangedSignal("PlotTheme"):Connect(plotThemes)
		p:GetAttributeChangedSignal("Capsule"):Connect(refreshPads)
		p:GetAttributeChangedSignal("Pad"):Connect(refreshPads)
		p:GetAttributeChangedSignal("Pose"):Connect(refreshPads)
		p:GetAttributeChangedSignal("CapColor"):Connect(refreshPads)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(function(p)
		watch(p)
		task.wait(1)
		plotSigns()
		refreshPads()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(plotSigns)
		task.defer(plotThemes)
		task.defer(refreshPads)
	end)
	refreshPads()
	-- titles over every head, localized on each client (the server only stores the title id)
	task.spawn(function()
		while true do
			for _, p in Players:GetPlayers() do
				local head = p.Character and p.Character:FindFirstChild("Head")
				local tag = head and head:FindFirstChild("StrengthTag")
				local lbl = tag and tag:FindFirstChild("TitleLabel") :: TextLabel?
				if lbl then
					local id = p:GetAttribute("Title")
					lbl.Text = if id and id ~= "Rookie" then "« " .. T("title_" .. id) .. " »" else ""
				end
			end
			task.wait(1)
		end
	end)
	local t0 = os.clock()
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		for _, fn in animated do
			fn(dt, t)
		end
	end)
end

return WorldFx

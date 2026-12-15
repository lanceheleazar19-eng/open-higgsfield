-- Impact (v0.4.2): the capsule hits the ground. A temporary voxel crater built from a small pool
-- of reusable blocks, ground fragments thrown out on simple ballistic arcs (no physics cost),
-- dust, a double shockwave, a short slow motion with a low dramatic camera, and the scenery
-- around the hit (trees, rocks, props) leaning away and springing back as the wave passes.
-- Water hits get a splash column and foam ring instead of a crater.

local RunService = game:GetService("RunService")

local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Cinematic = require(script.Parent.Cinematic)
local UI = require(script.Parent.UI)

local Impact = {}

local folder: Folder? = nil
local pool: { Part } = {}
local active: { Part } = {}

local function host(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "ImpactFx"
	f.Parent = workspace
	folder = f
	return f
end

local function block(): Part
	local p = table.remove(pool)
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
	p.Shape = Enum.PartType.Block
	p.Material = Enum.Material.Plastic
	p.Transparency = 0
	p.Parent = host()
	table.insert(active, p)
	return p
end

local function free(p: Part)
	p.Parent = nil
	local i = table.find(active, p)
	if i then
		table.remove(active, i)
	end
	table.insert(pool, p)
end

local function ringPart(cf: CFrame, color: Color3, from: number, to: number, seconds: number, thick: number?)
	local r = block()
	r.Shape = Enum.PartType.Cylinder
	r.Material = Enum.Material.Neon
	r.Color = color
	r.Transparency = 0.2
	r.Size = Vector3.new(thick or 0.3, from, from)
	r.CFrame = cf
	UI.tween(r, seconds, { Size = Vector3.new(0.05, to, to), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(seconds + 0.05, function()
		free(r)
	end)
end

-- ---------------------------------------------------------------- scenery index
-- Prop models of the world with their rest pivot, indexed once (750 props: a linear scan is cheap).
local props: { { model: Model, pivot: CFrame } }? = nil
local function sceneryIndex()
	if props then
		return props
	end
	local list = {}
	local world = workspace:FindFirstChild("World")
	local function scan(f: Instance)
		for _, ch in f:GetChildren() do
			if ch:IsA("Model") then
				table.insert(list, { model = ch, pivot = ch:GetPivot() })
			elseif ch:IsA("Folder") and ch.Name ~= "Markers" and ch.Name ~= "Bounds" then
				scan(ch)
			end
		end
	end
	if world then
		scan(world)
	end
	props = list
	return list
end

-- Props within radius lean away from the hit as the wave reaches them, then spring back.
local function shakeScenery(pos: Vector3, radius: number, strength: number)
	local hit = {}
	for _, e in sceneryIndex() do
		local d = (e.pivot.Position - pos) * Vector3.new(1, 0, 1)
		local dist = d.Magnitude
		if dist < radius and dist > 0.5 and e.model.Parent then
			table.insert(hit, { e = e, dir = d.Unit, dist = dist })
		end
	end
	if #hit == 0 then
		return
	end
	local t = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		t += dt * Cinematic.scale
		local done = true
		for _, h in hit do
			local local_t = t - h.dist / 60 -- the wave travels outwards
			local k = 0
			if local_t > 0 and local_t < 1.2 then
				done = false
				-- damped spring: a strong lean, one overshoot, settle
				k = math.sin(local_t * 11) * math.exp(-local_t * 4) * strength * (1 - h.dist / radius)
			elseif local_t <= 0 then
				done = false
			end
			local axis = h.dir:Cross(Vector3.new(0, 1, 0))
			local base = h.e.pivot
			h.e.model:PivotTo(CFrame.new(base.Position) * CFrame.fromAxisAngle(axis, -math.rad(14) * k) * (base - base.Position))
		end
		if done then
			conn:Disconnect()
			for _, h in hit do
				if h.e.model.Parent then
					h.e.model:PivotTo(h.e.pivot)
				end
			end
		end
	end)
end

-- ---------------------------------------------------------------- crater and fragments
local craterParts: { Part } = {}

function Impact.clear(seconds: number?)
	local list = craterParts
	craterParts = {}
	for _, p in list do
		UI.tween(p, seconds or 0.6, { Transparency = 1, CFrame = p.CFrame - Vector3.new(0, 1.5, 0) })
	end
	task.delay((seconds or 0.6) + 0.05, function()
		for _, p in list do
			free(p)
		end
	end)
end

local function crater(pos: Vector3, theme, power: number)
	local r = 3 + power * 2.2
	-- scorched floor
	local floor = block()
	floor.Shape = Enum.PartType.Cylinder
	floor.Color = theme.soil:Lerp(Color3.new(0, 0, 0), 0.45)
	floor.Size = Vector3.new(0.3, r * 2, r * 2)
	floor.CFrame = CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90))
	table.insert(craterParts, floor)
	-- glowing embers at the centre that cool down
	local glow = block()
	glow.Shape = Enum.PartType.Cylinder
	glow.Material = Enum.Material.Neon
	glow.Color = theme.accent
	glow.Size = Vector3.new(0.32, r * 0.9, r * 0.9)
	glow.CFrame = floor.CFrame
	UI.tween(glow, 2.5, { Transparency = 1, Size = Vector3.new(0.32, r * 0.4, r * 0.4) })
	table.insert(craterParts, glow)
	-- the rim: blocks of soil and turf pushed up and tilted outwards (pop with overshoot)
	local n = 12 + math.floor(power * 6)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local sz = 1.1 + math.random() * 1.1 + power * 0.6
		local p = block()
		p.Shape = Enum.PartType.Block
		p.Color = if i % 3 == 0 then theme.rock elseif i % 2 == 0 then theme.soil else theme.ground
		p.Size = Vector3.new(sz, sz * 0.8, sz)
		local tilt = math.rad(30 + math.random() * 30)
		local final = CFrame.new(pos + dir * (r + sz * 0.2) + Vector3.new(0, sz * 0.25, 0)) * CFrame.fromAxisAngle(dir:Cross(Vector3.new(0, 1, 0)), -tilt) * CFrame.Angles(0, math.random() * 6.28, 0)
		p.CFrame = final - Vector3.new(0, sz, 0)
		UI.tween(p, 0.22, { CFrame = final }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		table.insert(craterParts, p)
	end
	return r
end

local function fragments(pos: Vector3, theme, power: number, count: number)
	local list = {}
	for i = 1, count do
		local p = block()
		p.Shape = Enum.PartType.Block
		p.Color = if i % 3 == 0 then theme.rock elseif i % 2 == 0 then theme.soil else theme.ground
		local s = 0.4 + math.random() * 0.7
		p.Size = Vector3.new(s, s, s)
		p.CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0))
		local a = math.random() * math.pi * 2
		local up = 22 + math.random() * 18 + power * 12
		local out = 8 + math.random() * 12 + power * 6
		table.insert(list, { p = p, v = Vector3.new(math.cos(a) * out, up, math.sin(a) * out), spin = Vector3.new(math.random() * 12, math.random() * 12, math.random() * 12), bounced = false, life = 1.6 + math.random() * 0.6 })
	end
	local t = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local sdt = dt * Cinematic.scale
		t += sdt
		for i = #list, 1, -1 do
			local f = list[i]
			f.v += Vector3.new(0, -70, 0) * sdt
			local cf = f.p.CFrame + f.v * sdt
			if cf.Position.Y < pos.Y + f.p.Size.Y * 0.5 and f.v.Y < 0 then
				if f.bounced then
					f.v = Vector3.zero
				else
					f.bounced = true
					f.v = Vector3.new(f.v.X * 0.4, -f.v.Y * 0.3, f.v.Z * 0.4)
				end
				cf = CFrame.new(cf.Position.X, pos.Y + f.p.Size.Y * 0.5, cf.Position.Z) * cf.Rotation
			end
			if f.v.Magnitude > 0 then
				cf *= CFrame.Angles(f.spin.X * sdt, f.spin.Y * sdt, f.spin.Z * sdt)
			end
			f.p.CFrame = cf
			if t > f.life then
				f.p.Transparency = math.min(1, (t - f.life) * 3)
				if t > f.life + 0.35 then
					free(f.p)
					table.remove(list, i)
				end
			end
		end
		if #list == 0 then
			conn:Disconnect()
		end
	end)
end

-- ---------------------------------------------------------------- the impact
-- pos = ground point; color = the zone colour; power 0..1; water = landed in the sea.
-- Returns after the dramatic part (about 0.9 s); the crater stays until Impact.clear().
function Impact.play(pos: Vector3, color: Color3, power: number, water: boolean?, dimId: string?, quick: boolean?)
	local theme = Cinematic.theme(dimId)
	power = math.clamp(power, 0, 1)
	if #craterParts > 0 then
		Impact.clear(0.2)
	end
	-- dramatic low camera beside the hit, then a slow motion beat
	local side = Vector3.new(1, 0, 0.35).Unit
	local camPos = pos + side * (16 + power * 6) + Vector3.new(0, 3.2, 8)
	CameraRig.raw(CFrame.lookAt(camPos, pos + Vector3.new(0, 2.5, 0)))
	-- common finds keep it short; the full slow beat is for the throws that matter
	local hold = if quick then 0.5 else 0.9
	Cinematic.slowmo(0.28, if quick then 0.18 else 0.4, 0.3)
	Cinematic.grade("impact", 0.08)
	CameraRig.shake(1 + power, 0.45)
	CameraRig.kick(84)
	if water then
		Audio.play("land_water")
		-- a white column and a foam ring
		local col = block()
		col.Shape = Enum.PartType.Cylinder
		col.Color = Color3.fromRGB(230, 250, 255)
		col.Transparency = 0.15
		col.Size = Vector3.new(2, 3, 3)
		col.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		UI.tween(col, 0.5, { Size = Vector3.new(14 + power * 8, 2, 2), CFrame = CFrame.new(pos + Vector3.new(0, 7 + power * 4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.55, function()
			free(col)
		end)
		ringPart(CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(220, 245, 255), 3, 30 + power * 20, 0.8)
		Cinematic.dust(pos, Color3.fromRGB(235, 250, 255), 40, 1.6)
	else
		Audio.play("land_ground")
		Audio.play("barrier_crash", { volume = 0.35, pitch = 0.6 })
		crater(pos, theme, power)
		fragments(pos, theme, power, 14 + math.floor(power * 10))
		ringPart(CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, 3, 34 + power * 26, 0.6)
		task.delay(0.07, function()
			ringPart(CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(1, 1, 1), 2, 22 + power * 16, 0.45, 0.2)
		end)
		Cinematic.dust(pos + Vector3.new(0, 0.5, 0), theme.soil:Lerp(Color3.fromRGB(230, 220, 200), 0.5), 36 + math.floor(power * 20), 1.8)
	end
	shakeScenery(pos, 34 + power * 16, 1)
	-- hold the slow beat, then push in a little as time comes back
	local t = 0
	local push = if UI.cinematic then 1 else 0
	while t < hold do
		local dt = RunService.RenderStepped:Wait()
		t += dt * Cinematic.scale
		local u = math.min(t / hold, 1) * push
		CameraRig.raw(CFrame.lookAt(camPos:Lerp(pos + side * 10 + Vector3.new(0, 4, 5), u * u * (3 - 2 * u)), pos + Vector3.new(0, 2, 0)))
	end
	Cinematic.grade("neutral", 0.5)
end

return Impact

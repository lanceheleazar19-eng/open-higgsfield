-- Creature Sanctuary on the plots (GDD 8.2): every player's placed creatures live on their plot.
-- Data comes from the replicated player attribute "Sanctuary" (JSON written by the server).
-- Creatures wander, idle, hop and roar inside the fence. Big ones are shown at a capped display
-- size with a "real size" tag. Your own creatures pop the Ether they earn.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Loc = require(Shared.Localization)
local Models = require(Shared.Generated.CreatureModels)

local Audio = require(script.Parent.Audio)
local Creatures = require(script.Parent.Creatures)
local WorldFx = require(script.Parent.WorldFx)

local T = Loc.T
local Sanctuary = {}

local DISPLAY_MAX_HEIGHT = 11 -- studs: colossal creatures are shrunk on the plot, the reveal shows the real size
local WANDER = 17 -- half-size of the area they walk in (plot is 44 x 44 with a fence)
local OTHERS_MAX = 14 -- creatures shown on other players' plots (yours shows all)
local LOD_RADIUS = 190
-- beyond FAR_IN studs a plot's creatures swap to their light distance copies; back under FAR_OUT
local FAR_IN, FAR_OUT = 85, 72

type Pet = {
	model: Model, -- the copy on display (near or far)
	near: Model,
	farModel: Model?,
	data: any,
	scale: number,
	uid: number,
	pos: Vector3,
	target: Vector3?,
	speed: number,
	wait: number,
	yaw: number,
	h: number,
	income: number,
	nextPop: number,
	rarity: string,
}
type Plot = { owner: Player, n: number, center: CFrame, pets: { [number]: Pet }, visible: boolean, far: boolean, folder: Folder }

local plots: { [Player]: Plot } = {}
local rng = Random.new()

local function baseHeight(species: string): number
	local d = Models[species]
	return if d then d.size[2] * d.voxel else 3
end

local function randomSpot(plot: Plot): Vector3
	local c = plot.center
	return (c * CFrame.new(rng:NextNumber(-WANDER, WANDER), 0, rng:NextNumber(-WANDER, WANDER))).Position
end

local function realSizeTag(model: Model, c, h: number)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(170, 34)
	bb.StudsOffset = Vector3.new(0, h + 2, 0)
	bb.MaxDistance = 90
	bb.AlwaysOnTop = false
	bb.Parent = model.PrimaryPart
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(255, 230, 140)
	l.TextStrokeTransparency = 0.2
	l.Text = "📏 " .. T("real_size", { v = Loc.decimal(c.h or 0, 1), size = T("size_" .. (c.sz or "Normal")) })
	l.Parent = bb
end

local lastTick = 0
local function etherPop(pet: Pet, amount: number)
	local root = pet.model.PrimaryPart
	if not root then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 34)
	bb.StudsOffset = Vector3.new(0, pet.h + 1.5, 0)
	bb.MaxDistance = 70
	bb.Parent = root
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.LuckiestGuy
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(190, 150, 255)
	l.TextStrokeTransparency = 0
	l.Text = "+" .. Loc.short(amount) .. " 💎"
	l.Parent = bb
	local me = game:GetService("Players").LocalPlayer.Character
	local hrp = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp and (hrp.Position - root.Position).Magnitude < 60 and os.clock() - lastTick > 0.12 then
		lastTick = os.clock()
		Audio.play("ether_tick", { pitch = 0.9 + math.random() * 0.4, volume = 0.35 })
		if math.random() < 0.08 then
			Audio.play(if pet.h > 4 then "creature_roar" elseif math.random() < 0.5 then "creature_chirp" else "creature_hop", { pitch = math.clamp(1.8 - pet.h * 0.12, 0.6, 1.6), volume = 0.3 })
		end
	end
	task.spawn(function()
		local t = 0
		while t < 1.2 and bb.Parent do
			t += RunService.RenderStepped:Wait()
			bb.StudsOffset = Vector3.new(0, pet.h + 1.5 + t * 2.5, 0)
			l.TextTransparency = math.max(0, (t - 0.6) / 0.6)
			l.TextStrokeTransparency = l.TextTransparency
		end
		bb:Destroy()
	end)
end

local function spawnPet(plot: Plot, c): Pet?
	if not Models[c.s] then
		return nil
	end
	local h1 = baseHeight(c.s)
	local scale = math.min(c.z or 1, DISPLAY_MAX_HEIGHT / h1)
	local m = Creatures.build(c.s, scale)
	m.Name = c.s
	local pos = randomSpot(plot)
	local yaw = rng:NextNumber(0, math.pi * 2)
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, 0))
	m.Parent = plot.folder
	Creatures.register(m, "idle")
	if c.m and c.m ~= "None" then
		Creatures.applyMutation(m, c.m)
	end
	Creatures.aura(m, c.r)
	local h = h1 * scale
	if (c.z or 1) > scale + 0.01 then
		realSizeTag(m, c, h)
	end
	local def = Config.CreatureById[c.s]
	return {
		model = m,
		near = m,
		farModel = nil,
		data = c,
		scale = scale,
		uid = c.u,
		pos = pos,
		target = nil,
		speed = math.clamp(2 + h * 0.5, 2.5, 7) * (if def and def.archetype == "Flyer" then 1.4 else 1),
		wait = rng:NextNumber(0.5, 4),
		yaw = yaw,
		h = h,
		income = c.i or 0,
		nextPop = os.clock() + rng:NextNumber(3, 8),
		rarity = c.r or "Common",
	}
end

-- Swap a pet between its full model and its light distance copy (built the first time it is needed).
-- The far copy keeps the mutation but has no aura: from that distance only the shape and colours read.
local function setFar(pet: Pet, plot: Plot, on: boolean)
	local want = pet.near
	if on then
		if not pet.farModel then
			local f = Creatures.buildFar(pet.data.s, pet.scale)
			if not f then
				return
			end
			f.Name = pet.data.s
			f:PivotTo(pet.model:GetPivot())
			f.Parent = plot.folder
			Creatures.register(f, "idle")
			if pet.data.m and pet.data.m ~= "None" then
				Creatures.applyMutation(f, pet.data.m)
			end
			pet.farModel = f
		end
		want = pet.farModel :: Model
	end
	if want == pet.model then
		return
	end
	want:PivotTo(pet.model:GetPivot())
	Creatures.setParent(want, plot.folder)
	Creatures.setParent(pet.model, nil)
	pet.model = want
end

local function decode(p: Player): { any }
	local raw = p:GetAttribute("Sanctuary")
	if type(raw) ~= "string" then
		return {}
	end
	local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok or type(list) ~= "table" then
		return {}
	end
	return list
end

local function clear(p: Player)
	local plot = plots[p]
	if plot then
		for _, pet in plot.pets do -- the copy not on display sits outside the folder
			pet.near:Destroy()
			if pet.farModel then
				pet.farModel:Destroy()
			end
		end
		plot.folder:Destroy()
		plots[p] = nil
	end
end

-- Keep existing creatures (by uid) and only add/remove what changed, so they do not jump around.
local function refresh(p: Player)
	local n = p:GetAttribute("Plot")
	if type(n) ~= "number" or n < 1 then
		clear(p)
		return
	end
	local marker = WorldFx.marker("Plot" .. n)
	if not marker then
		return
	end
	local plot = plots[p]
	if plot and plot.n ~= n then
		clear(p)
		plot = nil
	end
	if not plot then
		local f = Instance.new("Folder")
		f.Name = "Plot" .. n .. "_" .. p.Name
		f.Parent = WorldFx.fxFolder
		plot = { owner = p, n = n, center = marker.CFrame, pets = {}, visible = true, far = false, folder = f }
		plots[p] = plot
	end
	local list = decode(p)
	table.sort(list, function(a, b)
		return (a.i or 0) > (b.i or 0)
	end)
	local limit = if p == Players.LocalPlayer then #list else math.min(#list, OTHERS_MAX)
	local keep = {}
	for i = 1, limit do
		keep[list[i].u] = list[i]
	end
	for uid, pet in plot.pets do
		if not keep[uid] then
			pet.near:Destroy()
			if pet.farModel then
				pet.farModel:Destroy()
			end
			plot.pets[uid] = nil
		end
	end
	for uid, c in keep do
		if not plot.pets[uid] then
			local pet = spawnPet(plot, c)
			if pet then
				plot.pets[uid] = pet
				if plot.far then
					setFar(pet, plot, true)
				end
			end
		end
	end
end

function Sanctuary.plotCFrame(p: Player): CFrame?
	local n = p:GetAttribute("Plot")
	if type(n) ~= "number" or n < 1 then
		return nil
	end
	local m = WorldFx.marker("Plot" .. n)
	return m and m.CFrame
end

local function step(dt: number)
	local cam = workspace.CurrentCamera
	local camPos = cam.CFrame.Position
	local now = os.clock()
	local me = Players.LocalPlayer
	for owner, plot in plots do
		local dist = (plot.center.Position - camPos).Magnitude
		local vis = dist < LOD_RADIUS
		if vis ~= plot.visible then
			plot.visible = vis
			plot.folder.Parent = if vis then WorldFx.fxFolder else nil
		end
		local far = if plot.far then dist > FAR_OUT else dist > FAR_IN
		if far ~= plot.far then
			plot.far = far
			for _, pet in plot.pets do
				setFar(pet, plot, far)
			end
		end
		if not vis then
			continue
		end
		for _, pet in plot.pets do
			if pet.target then
				local to = pet.target - pet.pos
				local d = Vector3.new(to.X, 0, to.Z).Magnitude
				if d < 0.6 then
					pet.target = nil
					pet.wait = rng:NextNumber(1.5, 5)
					local ri = Config.RarityIndex[pet.rarity] or 1
					local roll = rng:NextNumber()
					if ri >= Config.RarityIndex.Epic and roll < 0.25 then
						Creatures.setMode(pet.model, "roar")
						pet.wait = 1.6
					elseif ri <= Config.RarityIndex.Uncommon and roll < 0.3 then
						Creatures.setMode(pet.model, "hop")
						pet.wait = 1.4
					else
						Creatures.setMode(pet.model, "idle")
					end
				else
					local dir = Vector3.new(to.X, 0, to.Z).Unit
					pet.pos += dir * math.min(d, pet.speed * dt)
					local want = math.atan2(-dir.X, -dir.Z)
					local diff = (want - pet.yaw + math.pi) % (math.pi * 2) - math.pi
					pet.yaw += diff * math.min(1, dt * 5)
					pet.model:PivotTo(CFrame.new(pet.pos) * CFrame.Angles(0, pet.yaw + math.pi, 0))
				end
			else
				pet.wait -= dt
				if pet.wait <= 0 then
					pet.target = randomSpot(plot)
					Creatures.setMode(pet.model, "walk")
				end
			end
			if owner == me and pet.income > 0 and now >= pet.nextPop then
				local interval = rng:NextNumber(5, 9)
				pet.nextPop = now + interval
				etherPop(pet, pet.income * interval)
			end
		end
	end
end

function Sanctuary.start()
	local function watch(p: Player)
		p:GetAttributeChangedSignal("Sanctuary"):Connect(function()
			refresh(p)
		end)
		p:GetAttributeChangedSignal("Plot"):Connect(function()
			refresh(p)
		end)
		refresh(p)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(clear)
	RunService.Heartbeat:Connect(step)
end

return Sanctuary

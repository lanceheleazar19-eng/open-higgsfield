-- Creature Trail (Creature Adventures prototype): run a sky trail with one of your creatures.
-- The trail is built only on this client, far from the lobby, and torn down after the run.
-- The rules (course, movement, gems, tokens) live in Shared/Trail, the same code the server
-- uses to check the result. Controls: move left/right, jump, ability (keys, swipes or buttons).
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Loc = require(Shared.Localization)
local Net = require(Shared.Net)
local Trail = require(Shared.Trail)
local Models = require(Shared.Generated.CreatureModels)

local UI = require(script.Parent.UI)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Audio = require(script.Parent.Audio)
local Creatures = require(script.Parent.Creatures)
local CameraRig = require(script.Parent.CameraRig)

local T = Loc.T
local player = Players.LocalPlayer

local TrailRun = {}
TrailRun.active = false

-- the trail starts here and runs along -Z, high above the sea west of the island
local ORIGIN = CFrame.new(-1500, 160, 320)
local RUNNER_HEIGHT = 4.2 -- every creature is shown at about this height on the trail
local STEP = 1 / 120

TrailRun.COLORS = {
	dash = Color3.fromRGB(60, 210, 255),
	smash = Color3.fromRGB(255, 140, 40),
	glide = Color3.fromRGB(110, 230, 120),
}
TrailRun.ICONS = { dash = "speed", smash = "strength", glide = "trail" }
local GEM = Color3.fromRGB(160, 100, 255)

local canvas: Frame
local run: any = nil -- the current run

local function P(s: number, x: number, y: number): CFrame
	return ORIGIN * CFrame.new(x, y, -s)
end

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function sign(parent: BasePart, text: string, color: Color3)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.PixelsPerStud = 24
		g.LightInfluence = 0
		g.Parent = parent
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = UI.FONT
		l.TextScaled = true
		l.TextColor3 = color
		l.TextStrokeTransparency = 0
		l.Text = text
		l.Parent = g
	end
end

-- ---------------------------------------------------------------- the trail scenery
local function solidStretches(): { { number } }
	local out = {}
	local s0 = -40
	local gaps = table.clone(Trail.course.gaps)
	table.sort(gaps, function(a, b)
		return a.s < b.s
	end)
	for _, g in gaps do
		table.insert(out, { s0, g.s })
		s0 = g.s + g.d
	end
	table.insert(out, { s0, Trail.LENGTH + 70 })
	return out
end

local function buildCourse(folder: Folder, lowDetail: boolean, ownedTokens: { [string]: boolean })
	local grassA, grassB = Color3.fromRGB(104, 196, 86), Color3.fromRGB(92, 182, 78)
	local dirt, rock = Color3.fromRGB(150, 104, 70), Color3.fromRGB(120, 112, 108)
	local k = 0
	for _, st in solidStretches() do
		local a, b = st[1], st[2]
		local len = b - a
		-- lane dividers and hedges run the length of each stretch
		for _, x in { -Trail.LANE / 2, Trail.LANE / 2 } do
			part(folder, Vector3.new(0.3, 0.1, len), P((a + b) / 2, x, 0.05), Color3.fromRGB(150, 220, 120))
		end
		for _, x in { -15.6, 15.6 } do
			part(folder, Vector3.new(1.4, 1.4, len), P((a + b) / 2, x, 0.7), Color3.fromRGB(60, 140, 60), Enum.Material.Grass)
		end
		local s = a
		while s < b - 0.01 do
			local e = math.min(b, s + 40)
			local l = e - s
			k += 1
			part(folder, Vector3.new(32, 1.6, l), P((s + e) / 2, 0, -0.8), if k % 2 == 0 then grassA else grassB, Enum.Material.Grass)
			part(folder, Vector3.new(29, 6, math.max(1, l - 1)), P((s + e) / 2, 0, -4.6), dirt, Enum.Material.Ground)
			if not lowDetail then
				part(folder, Vector3.new(18, 6, math.max(1, l - 6)), P((s + e) / 2, 0, -10), rock, Enum.Material.Slate)
			end
			s = e
		end
	end
	-- trees along the edges
	local step = if lowDetail then 70 else 36
	local side = 1
	for s = 10, Trail.LENGTH + 40, step do
		if not Trail.overGap(s) then
			side = -side
			local x = side * 12.5
			part(folder, Vector3.new(1.4, 6, 1.4), P(s, x, 3), Color3.fromRGB(120, 80, 50), Enum.Material.Wood)
			part(folder, Vector3.new(6, 4.4, 6), P(s, x, 7.4), Color3.fromRGB(70, 160, 70), Enum.Material.Grass)
			part(folder, Vector3.new(3.6, 2.4, 3.6), P(s, x, 10.4), Color3.fromRGB(90, 185, 80), Enum.Material.Grass)
		end
	end
	-- far islands and clouds give the run depth (few, big parts)
	if not lowDetail then
		local rng = Random.new(7)
		for i = 1, 8 do
			local s = i * 130 - 60
			local x = (if i % 2 == 0 then 1 else -1) * rng:NextNumber(70, 120)
			local y = rng:NextNumber(-30, 20)
			local w = rng:NextNumber(18, 34)
			part(folder, Vector3.new(w, 4, w * 0.8), P(s, x, y), grassA, Enum.Material.Grass)
			part(folder, Vector3.new(w * 0.8, 10, w * 0.6), P(s, x, y - 7), dirt, Enum.Material.Ground)
			local c = part(folder, Vector3.new(rng:NextNumber(40, 70), 3, rng:NextNumber(20, 30)), P(s + 40, -x * 0.7, -45), Color3.new(1, 1, 1))
			c.Transparency = 0.25
		end
	end
	-- start and finish arches
	for _, at in { { 6, "trail_title", Color3.fromRGB(255, 230, 140) }, { Trail.LENGTH, "trail_finish", Color3.new(1, 1, 1) } } do
		local s = at[1]
		for _, x in { -11, 11 } do
			part(folder, Vector3.new(1.4, 11, 1.4), P(s, x, 5.5), Color3.fromRGB(120, 80, 50), Enum.Material.Wood)
		end
		local beam = part(folder, Vector3.new(24, 3, 0.8), P(s, 0, 11.5), if s == 6 then Color3.fromRGB(123, 92, 255) else Color3.fromRGB(40, 40, 40))
		sign(beam, T(at[2]), at[3])
	end
	-- obstacles
	local obs = {}
	for _, o in Trail.course.obstacles do
		local x = o.lane * Trail.LANE
		local parts = {}
		if o.kind == "log" then
			table.insert(parts, part(folder, Vector3.new(5.2, 1.6, 1.6), P(o.s, x, 0.8), Color3.fromRGB(130, 86, 52), Enum.Material.Wood, Enum.PartType.Cylinder))
		elseif o.kind == "rock" then
			table.insert(parts, part(folder, Vector3.new(4.6, 4.6, 3), P(o.s, x, 2.3), Color3.fromRGB(128, 124, 120), Enum.Material.Slate))
			table.insert(parts, part(folder, Vector3.new(3.4, 0.9, 2.2), P(o.s, x, 5.05), Color3.fromRGB(150, 146, 140), Enum.Material.Slate))
		elseif o.kind == "crate" then
			table.insert(parts, part(folder, Vector3.new(4.2, 2.6, 3), P(o.s, x, 1.3), Color3.fromRGB(200, 150, 90), Enum.Material.WoodPlanks))
			for _, y in { 0.45, 2.15 } do
				table.insert(parts, part(folder, Vector3.new(4.3, 0.35, 3.1), P(o.s, x, y), Color3.fromRGB(120, 80, 45), Enum.Material.Wood))
			end
			table.insert(parts, part(folder, Vector3.new(0.8, 0.8, 0.8), P(o.s, x, 1.3) * CFrame.new(0, 0, 1.55) * CFrame.Angles(0, 0, math.rad(45)), GEM, Enum.Material.Neon))
		elseif o.kind == "wall" then
			table.insert(parts, part(folder, Vector3.new(5.6, 7, 2), P(o.s, x, 3.5), Color3.fromRGB(150, 140, 130), Enum.Material.Cobblestone))
			for i, a in { 30, -25, 35 } do
				table.insert(parts, part(folder, Vector3.new(0.35, 2.2, 0.2), P(o.s, x, 1.4 + i * 1.6) * CFrame.new((i - 2) * 0.5, 0, 1.05) * CFrame.Angles(0, 0, math.rad(a)), TrailRun.COLORS.smash, Enum.Material.Neon))
			end
		end
		obs[o.id] = { parts = parts, base = {} }
		for i, p in parts do
			obs[o.id].base[i] = p.CFrame
		end
	end
	-- the swift gate before the Dash token
	for _, d in Trail.course.decor do
		local x = d.lane * Trail.LANE
		for _, dx in { -3, 3 } do
			part(folder, Vector3.new(1.2, 8, 1.2), P(d.s, x + dx, 4), Color3.fromRGB(70, 90, 140), Enum.Material.Slate)
		end
		part(folder, Vector3.new(7.4, 1, 1.4), P(d.s, x, 8.5), Color3.fromRGB(70, 90, 140), Enum.Material.Slate)
		part(folder, Vector3.new(6, 0.3, 1.5), P(d.s, x, 7.8), TrailRun.COLORS.dash, Enum.Material.Neon)
	end
	-- gems and tokens
	local gems = {}
	for _, g in Trail.course.gems do
		local size = if g.high then 1.25 else 1
		local p = part(folder, Vector3.new(size, size, size), P(g.s, g.lane * Trail.LANE, g.y + 0.3), if g.high then Color3.fromRGB(255, 205, 80) else GEM, Enum.Material.Neon)
		gems[g.id] = p
	end
	local tokens = {}
	for _, tk in Trail.course.tokens do
		local p = part(folder, Vector3.new(0.6, 3.2, 3.2), P(tk.s, tk.lane * Trail.LANE, tk.y + 0.6), TrailRun.COLORS[tk.kind], Enum.Material.Neon, Enum.PartType.Cylinder)
		if ownedTokens[tk.kind] then
			p.Transparency = 0.55
		end
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(160, 36)
		bb.StudsOffset = Vector3.new(0, 3, 0)
		bb.MaxDistance = 160
		bb.Parent = p
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = UI.FONT
		l.TextScaled = true
		l.TextColor3 = TrailRun.COLORS[tk.kind]
		l.TextStrokeTransparency = 0
		l.Text = T("trail_ability_" .. tk.kind)
		l.Parent = bb
		tokens[tk.kind] = p
	end
	return obs, gems, tokens
end

-- ---------------------------------------------------------------- the runner's body
local function baseHeight(species: string): number
	local d = Models[species]
	return if d then d.size[2] * d.voxel else 3
end

local function setBody(on: boolean)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = on
	end
	pcall(function()
		local pm = player:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
		local c = pm and (require(pm) :: any):GetControls()
		if c then
			if on then
				c:Disable()
			else
				c:Enable()
			end
		end
	end)
end

-- ---------------------------------------------------------------- HUD of the run
local function buildGui(r)
	local root = Instance.new("Frame")
	root.Name = "TrailUI"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 20
	root.Parent = canvas
	r.gui = root
	local g = {}
	r.ui = g
	g.time = UI.text(root, { text = "0.0 s", size = UDim2.fromOffset(260, 64), pos = UDim2.new(0.5, 0, 0, 14), anchor = Vector2.new(0.5, 0), max = 56, z = 21, name = "Time" })
	g.gems = UI.text(root, { text = T("trail_gems", { n = 0 }), size = UDim2.fromOffset(200, 40), pos = UDim2.new(0.5, 0, 0, 78), anchor = Vector2.new(0.5, 0), max = 34, color = Color3.fromRGB(200, 170, 255), z = 21, name = "Gems" })
	local bar = UI.frame(root, { size = UDim2.fromOffset(380, 14), pos = UDim2.new(0.5, 0, 0, 124), anchor = Vector2.new(0.5, 0), color = Color3.fromRGB(30, 26, 52), z = 21, name = "Progress", strokeSize = 2 })
	g.fill = UI.frame(bar, { size = UDim2.fromScale(0, 1), color = UI.GOLD, z = 22, stroke = false })
	local best = (State.profile and State.profile.trail and State.profile.trail.best) or 0
	g.best = UI.text(root, {
		text = if best > 0 then T("trail_best", { v = Loc.decimal(best, 2) }) else T("trail_best_none"),
		size = UDim2.fromOffset(240, 34),
		pos = UDim2.new(1, -24, 0, 30),
		anchor = Vector2.new(1, 0),
		alignX = Enum.TextXAlignment.Right,
		max = 26,
		z = 21,
		name = "Best",
	})
	UI.button(root, {
		text = T("trail_leave"),
		size = UDim2.fromOffset(170, 50),
		pos = UDim2.fromOffset(24, 24),
		color = Color3.fromRGB(220, 90, 70),
		max = 24,
		z = 22,
		name = "Leave",
		onClick = function()
			TrailRun.stop(true)
		end,
	})
	-- ability button (bottom right) with a cooldown shade
	local ab = UI.button(root, {
		text = T("trail_ability_" .. r.ability),
		icon = TrailRun.ICONS[r.ability],
		size = UDim2.fromOffset(190, 74),
		pos = UDim2.new(1, -28, 1, -(if UI.isTouch then 176 else 28)),
		anchor = Vector2.new(1, 1),
		color = TrailRun.COLORS[r.ability],
		max = 26,
		z = 22,
		name = "Ability",
		onClick = function()
			TrailRun.ability()
		end,
	})
	local shade = Instance.new("Frame")
	shade.Name = "Cooldown"
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.45
	shade.BorderSizePixel = 0
	shade.AnchorPoint = Vector2.new(0, 1)
	shade.Position = UDim2.fromScale(0, 1)
	shade.Size = UDim2.fromScale(1, 0)
	shade.ZIndex = 30
	UI.corner(shade, 16)
	shade.Parent = UI.face(ab)
	g.shade = shade
	if UI.isTouch then
		UI.button(root, { text = T("trail_jump"), size = UDim2.fromOffset(190, 120), pos = UDim2.new(1, -28, 1, -28), anchor = Vector2.new(1, 1), color = UI.BRAND, max = 30, z = 22, name = "Jump", onClick = function()
			TrailRun.jump()
		end })
		UI.button(root, { text = "<", size = UDim2.fromOffset(120, 120), pos = UDim2.new(0, 28, 1, -28), anchor = Vector2.new(0, 1), color = Color3.fromRGB(70, 70, 110), max = 54, z = 22, name = "Left", onClick = function()
			TrailRun.move(-1)
		end })
		UI.button(root, { text = ">", size = UDim2.fromOffset(120, 120), pos = UDim2.new(0, 164, 1, -28), anchor = Vector2.new(0, 1), color = Color3.fromRGB(70, 70, 110), max = 54, z = 22, name = "Right", onClick = function()
			TrailRun.move(1)
		end })
	end
	g.hint = UI.text(root, {
		text = T(if UI.isTouch then "trail_hint_touch" else "trail_hint_pc"),
		size = UDim2.new(0.5, 0, 0, 30),
		pos = UDim2.new(0.5, 0, 1, -20),
		anchor = Vector2.new(0.5, 1),
		max = 22,
		color = Color3.fromRGB(230, 230, 240),
		z = 21,
		name = "Hint",
	})
	g.center = UI.text(root, { text = "", size = UDim2.fromOffset(520, 120), pos = UDim2.fromScale(0.5, 0.36), anchor = Vector2.new(0.5, 0.5), max = 96, z = 23, name = "Center" })
	g.pop = UI.text(root, { text = "", size = UDim2.fromOffset(560, 54), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), max = 40, z = 23, name = "Pop" })
end

local function popText(text: string, color: Color3?)
	if not run then
		return
	end
	local l = run.ui.pop
	l.Text = text
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextTransparency = 0
	UI.pop(l, 0.6)
	local id = (run.popId or 0) + 1
	run.popId = id
	task.delay(1.3, function()
		if run and run.popId == id then
			UI.tween(l, 0.3, { TextTransparency = 1 })
		end
	end)
end

-- ---------------------------------------------------------------- input
function TrailRun.move(dir: number)
	if run and run.state and run.live then
		Trail.move(run.state, dir)
	end
end

function TrailRun.jump()
	if run and run.state and run.live and Trail.jump(run.state) then
		Audio.play("creature_hop", { volume = 0.5, pitch = 1.1 })
	end
end

function TrailRun.ability()
	if not (run and run.state and run.live) then
		return
	end
	if Trail.useAbility(run.state) then
		local a = run.ability
		if a == "dash" then
			Audio.play("sonic_boom", { volume = 0.35, pitch = 1.3 })
			CameraRig.setFov(84)
		elseif a == "smash" then
			Audio.play("creature_roar", { volume = 0.5, pitch = Creatures.voice(run.species) })
			Creatures.setMode(run.model, "roar")
			task.delay(0.35, function()
				if run and run.model.Parent then
					Creatures.setMode(run.model, "run")
				end
			end)
		else
			Audio.play("zone_cross", { volume = 0.5, pitch = 0.8 })
		end
	end
end

local function bindInput(on: boolean)
	local names = { "TrailLeft", "TrailRight", "TrailJump", "TrailAbility" }
	if not on then
		for _, n in names do
			ContextActionService:UnbindAction(n)
		end
		if run and run.swipe then
			run.swipe:Disconnect()
		end
		return
	end
	local function act(fn)
		return function(_, st)
			if st == Enum.UserInputState.Begin then
				fn()
			end
			return Enum.ContextActionResult.Sink
		end
	end
	ContextActionService:BindActionAtPriority("TrailLeft", act(function()
		TrailRun.move(-1)
	end), false, 3000, Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.DPadLeft)
	ContextActionService:BindActionAtPriority("TrailRight", act(function()
		TrailRun.move(1)
	end), false, 3000, Enum.KeyCode.D, Enum.KeyCode.Right, Enum.KeyCode.DPadRight)
	ContextActionService:BindActionAtPriority("TrailJump", act(TrailRun.jump), false, 3000, Enum.KeyCode.Space, Enum.KeyCode.W, Enum.KeyCode.Up, Enum.KeyCode.ButtonA)
	ContextActionService:BindActionAtPriority("TrailAbility", act(TrailRun.ability), false, 3000, Enum.KeyCode.LeftShift, Enum.KeyCode.E, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonR2)
	run.swipe = UserInputService.TouchSwipe:Connect(function(dir, _, processed)
		if processed then
			return
		end
		if dir == Enum.SwipeDirection.Left then
			TrailRun.move(-1)
		elseif dir == Enum.SwipeDirection.Right then
			TrailRun.move(1)
		elseif dir == Enum.SwipeDirection.Up then
			TrailRun.jump()
		elseif dir == Enum.SwipeDirection.Down then
			TrailRun.ability()
		end
	end)
end

-- ---------------------------------------------------------------- events from the simulation
local function debris(at: CFrame, color: Color3, n: number)
	if not run then
		return
	end
	for _ = 1, n do
		local p = part(run.folder, Vector3.new(0.8, 0.8, 0.8), at, color, Enum.Material.Slate)
		local to = at * CFrame.new(math.random(-6, 6), math.random(2, 7), math.random(-8, 2)) * CFrame.Angles(math.random() * 3, math.random() * 3, 0)
		UI.tween(p, 0.5, { CFrame = to, Transparency = 1 })
		task.delay(0.55, function()
			p:Destroy()
		end)
	end
end

local function onEvent(e)
	local r = run
	local kind = e[1]
	if kind == "gem" then
		local p = r.gems[e[2]]
		if p then
			p.Transparency = 1
		end
		r.chain = (r.chain or 0) + 1
		Audio.play("ether_tick", { pitch = 1 + math.min(r.chain, 12) * 0.04, volume = 0.45 })
	elseif kind == "break" then
		local o = r.obs[e[2]]
		local def = Trail.course.obstacles[e[2]]
		if o then
			for _, p in o.parts do
				p.Transparency = 1
			end
			debris(o.base[1], o.parts[1].Color, 7)
		end
		Audio.play("land_ground", { volume = 0.6, pitch = 1.2 })
		CameraRig.shake(0.5, 0.25)
		if def and def.gems > 0 then
			popText(T("trail_plus_gems", { n = def.gems }), GEM)
			Audio.play("coin", { volume = 0.4 })
		elseif def and def.kind == "wall" then
			popText(T("trail_break"), TrailRun.COLORS.smash)
		end
	elseif kind == "bump" then
		r.chain = 0
		local o = r.obs[e[2]]
		if o then
			for i, p in o.parts do
				local base = o.base[i]
				p.CFrame = base * CFrame.Angles(0, 0, math.rad(8))
				UI.tween(p, 0.35, { CFrame = base }, Enum.EasingStyle.Elastic)
			end
		end
		Audio.play("rep_miss", { volume = 0.5 })
		CameraRig.shake(0.35, 0.2)
		r.wobble = os.clock()
	elseif kind == "vault" then
		Audio.play("creature_hop", { volume = 0.3, pitch = 1.4 })
	elseif kind == "fall" then
		r.chain = 0
		Audio.play("portal_enter", { volume = 0.35, pitch = 1.4 })
		popText("+" .. Loc.decimal(Trail.FALL_PENALTY, 1) .. " s", Color3.fromRGB(255, 160, 140))
	elseif kind == "token" then
		local p = r.tokens[e[2]]
		if p then
			p.Transparency = 1
			debris(p.CFrame, TrailRun.COLORS[e[2]], 10)
		end
		Audio.play("achievement", { volume = 0.7 })
		popText(T("trail_token_get", { a = T("trail_ability_" .. e[2]) }), TrailRun.COLORS[e[2]])
	elseif kind == "abilityEnd" then
		CameraRig.setFov(70)
	elseif kind == "finish" then
		TrailRun.finish()
	end
end

-- ---------------------------------------------------------------- per frame
local function frame(dt: number)
	local r = run
	if not r then
		return
	end
	local st = r.state
	if r.live then
		r.acc += math.min(dt, 0.1)
		while r.acc >= STEP and r.live do
			r.acc -= STEP
			for _, e in Trail.step(st, STEP) do
				onEvent(e)
				if not run then
					return
				end
			end
		end
		r.ui.time.Text = T("trail_time", { v = Loc.decimal(st.t, 1) })
		r.ui.gems.Text = T("trail_gems", { n = Trail.gemCount(st) })
		r.ui.fill.Size = UDim2.fromScale(math.clamp(st.s / Trail.LENGTH, 0, 1), 1)
		local a = Trail.ABILITIES[r.ability]
		local k = if st.abilityT > 0 then 0 else st.cooldown / a.cooldown
		r.ui.shade.Size = UDim2.fromScale(1, k)
	end
	-- runner
	local now = os.clock()
	local lean = math.clamp((st.lane * Trail.LANE - st.x) / Trail.LANE, -1, 1) * 0.3
	local wob = if r.wobble and now - r.wobble < 0.4 then math.sin((now - r.wobble) * 40) * 0.25 * (1 - (now - r.wobble) / 0.4) else 0
	local pitch = if st.grounded then 0 else math.clamp(st.vy / Trail.JUMP_V, -1, 1) * -0.25
	r.model:PivotTo(P(st.s, st.x, math.max(st.y, -30)) * CFrame.Angles(0, math.pi + wob, 0) * CFrame.Angles(pitch, 0, lean))
	r.shadow.CFrame = P(st.s, st.x, 0.06) * CFrame.Angles(0, 0, math.rad(90))
	r.shadow.Transparency = if Trail.overGap(st.s) or st.y < 0 then 1 else 0.55 + math.clamp(st.y / 10, 0, 0.4)
	-- gems spin (only the ones ahead in view)
	local spin = CFrame.Angles(0, now * 3, 0)
	for _, g in Trail.course.gems do
		if g.s > st.s - 4 and g.s < st.s + 120 then
			local p = r.gems[g.id]
			if p and p.Transparency < 1 then
				p.CFrame = P(g.s, g.lane * Trail.LANE, g.y + 0.3 + math.sin(now * 3 + g.id) * 0.2) * spin * CFrame.Angles(math.rad(45), 0, math.rad(45))
			end
		end
	end
	for kind, p in r.tokens do
		local tk
		for _, t in Trail.course.tokens do
			if t.kind == kind then
				tk = t
			end
		end
		if tk and p.Transparency < 1 then
			p.CFrame = P(tk.s, tk.lane * Trail.LANE, tk.y + 0.6 + math.sin(now * 2) * 0.3) * CFrame.Angles(0, now * 2, 0)
		end
	end
	-- camera behind and above, easing sideways
	r.camX += (st.x * 0.55 - r.camX) * (1 - math.exp(-6 * dt))
	local y = math.max(st.y, 0)
	r.camY += (y * 0.45 - r.camY) * (1 - math.exp(-5 * dt))
	if r.camOverride then
		CameraRig.raw(r.camOverride(now))
	else
		local eye = P(st.s - 15, r.camX, 8.5 + r.camY).Position
		local look = P(st.s + 14, r.camX * 0.7, 1.8 + r.camY).Position
		CameraRig.raw(CFrame.lookAt(eye, look))
	end
end

-- ---------------------------------------------------------------- results
local function serverBests(): { { name: string, best: number, me: boolean } }
	local list = {}
	for _, p in Players:GetPlayers() do
		local b = p:GetAttribute("TrailBest")
		if type(b) == "number" and b > 0 then
			table.insert(list, { name = p.DisplayName, best = b, me = p == player })
		end
	end
	table.sort(list, function(a, b)
		return a.best < b.best
	end)
	return list
end

local function showResults(res: any, st: any)
	local r = run
	if not r then
		return
	end
	-- the run controls step aside; the panel repeats the time
	for _, n in { "Time", "Gems", "Progress", "Ability", "Jump", "Left", "Right", "Hint", "Pop", "Center" } do
		local o = r.gui:FindFirstChild(n)
		if o then
			o.Visible = false
		end
	end
	local panel = UI.frame(r.gui, { size = UDim2.fromOffset(600, 520), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), color = UI.PANEL, z = 40, name = "Results" })
	UI.pop(panel, 0.7)
	local function line(y: number, left: string, right: string?, color: Color3?, size: number?)
		UI.text(panel, { text = left, size = UDim2.new(0.62, -24, 0, size or 32), pos = UDim2.fromOffset(28, y), alignX = Enum.TextXAlignment.Left, max = 26, z = 41, color = color })
		if right then
			UI.text(panel, { text = right, size = UDim2.new(0.38, -28, 0, size or 32), pos = UDim2.new(0.62, 0, 0, y), alignX = Enum.TextXAlignment.Right, max = 26, z = 41, color = color or Color3.fromRGB(200, 170, 255) })
		end
	end
	UI.text(panel, { text = T("trail_finish"), size = UDim2.new(1, -40, 0, 50), pos = UDim2.fromOffset(20, 14), max = 44, z = 41, color = UI.GOLD })
	UI.text(panel, { text = T("trail_time", { v = Loc.decimal(st.t, 2) }), size = UDim2.new(1, -40, 0, 56), pos = UDim2.fromOffset(20, 64), max = 52, z = 41 })
	local stars = if res then res.starCount else Trail.starsFor(st.t)
	for i = 1, 3 do
		local on = i <= stars
		local ic = UI.icon(panel, "star", { size = UDim2.fromOffset(46, 46), pos = UDim2.new(0.5, (i - 2) * 58, 0, 124), anchor = Vector2.new(0.5, 0), z = 41 })
		if not on then
			if ic:IsA("ImageLabel") then
				(ic :: ImageLabel).ImageTransparency = 0.7
			elseif ic:IsA("TextLabel") then
				(ic :: TextLabel).TextTransparency = 0.7
			end
		end
	end
	local y = 182
	if not res then
		line(y, T("trail_refused"), nil, Color3.fromRGB(255, 160, 140))
		y += 40
	else
		line(y, T("trail_r_finish"), T("reward_ether", { v = Loc.short(res.finish) }))
		y += 34
		line(y, T("trail_r_gems", { n = Trail.gemCount(st) }), T("reward_ether", { v = Loc.short(res.gems) }))
		y += 34
		if res.tokens > 0 then
			line(y, T("trail_r_tokens"), T("reward_ether", { v = Loc.short(res.tokens) }), TrailRun.COLORS[r.ability])
			y += 34
		end
		if res.stars > 0 then
			line(y, T("trail_r_stars", { n = res.newStars }), T("reward_ether", { v = Loc.short(res.stars) }), UI.GOLD)
			y += 34
		end
		if res.best > 0 then
			line(y, T("trail_r_best"), T("reward_ether", { v = Loc.short(res.best) }), UI.GOLD)
			y += 34
		end
		line(y + 4, T("trail_r_total"), T("reward_ether", { v = Loc.short(res.total) }), Color3.fromRGB(150, 255, 140), 38)
		y += 50
		if res.improved or res.first then
			r.ui.best.Text = T("trail_best", { v = Loc.decimal(res.bestTime, 2) })
		end
	end
	-- friendly board: everyone in this server who has run the trail
	local bests = serverBests()
	if #bests > 0 then
		line(y, T("trail_server_best"), nil, Color3.fromRGB(180, 220, 255))
		y += 34
		for i = 1, math.min(3, #bests) do
			local b = bests[i]
			line(y, i .. ". " .. b.name, T("trail_time", { v = Loc.decimal(b.best, 2) }), if b.me then UI.GOLD else Color3.new(1, 1, 1), 28)
			y += 28
		end
	end
	UI.button(panel, { text = T("trail_again"), size = UDim2.new(0.5, -36, 0, 58), pos = UDim2.new(0, 24, 1, -20), anchor = Vector2.new(0, 1), color = UI.GREEN, max = 26, z = 42, name = "Again", onClick = function()
		local species = r.species
		TrailRun.stop(false)
		TrailRun.start(species)
	end })
	UI.button(panel, { text = T("trail_back"), size = UDim2.new(0.5, -36, 0, 58), pos = UDim2.new(1, -24, 1, -20), anchor = Vector2.new(1, 1), color = Color3.fromRGB(105, 105, 125), max = 26, z = 42, name = "Back", onClick = function()
		TrailRun.stop(false)
	end })
end

function TrailRun.finish()
	local r = run
	if not r or not r.live then
		return
	end
	r.live = false
	local st = r.state
	local start = os.clock()
	local center = P(st.s, st.x, 2).Position
	r.camOverride = function(now)
		local a = math.pi * 0.15 + (now - start) * 0.35
		local eye = center + (ORIGIN.Rotation * Vector3.new(math.sin(a) * 13, 5, -math.cos(a) * 13))
		return CFrame.lookAt(eye, center)
	end
	r.ui.hint.Visible = false
	local tokens = {}
	for k in st.tokens do
		table.insert(tokens, k)
	end
	task.spawn(function()
		local res = Net.get("Trail"):InvokeServer("finish", { id = r.id, time = st.t, gems = Trail.gemCount(st), tokens = tokens })
		if run ~= r then
			return
		end
		if res and (res.improved or res.first) then
			Audio.play("record", { volume = 0.7 })
			popText(T("trail_new_best"), UI.GOLD)
		else
			Audio.play("quest_done", { volume = 0.6 })
		end
		showResults(res, st)
	end)
	CameraRig.setFov(70)
	Creatures.setMode(r.model, "roar")
end

-- ---------------------------------------------------------------- start and stop
function TrailRun.start(species: string)
	if run or State.busy then
		return
	end
	if not Models[species] then
		return
	end
	State.busy = true
	TrailRun.active = true
	local res = Net.get("Trail"):InvokeServer("start", species)
	if not res then
		State.busy = false
		TrailRun.active = false
		return
	end
	local p = State.profile or {}
	local owned = (p.trail and p.trail.tokens) or {}
	local low = p.settings and p.settings.quality == "low"
	local folder = Instance.new("Folder")
	folder.Name = "CreatureTrail"
	folder.Parent = workspace
	local obs, gems, tokens = buildCourse(folder, low == true, owned)
	local scale = math.clamp(RUNNER_HEIGHT / baseHeight(species), 0.2, 5)
	local model = Creatures.build(species, scale)
	Creatures.register(model, "idle")
	Creatures.setParent(model, folder)
	local shadow = part(folder, Vector3.new(0.1, 4, 4), CFrame.new(), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	run = {
		id = res.id,
		ability = res.ability,
		species = species,
		state = Trail.new(res.ability),
		folder = folder,
		model = model,
		shadow = shadow,
		obs = obs,
		gems = gems,
		tokens = tokens,
		acc = 0,
		camX = 0,
		camY = 0,
		live = false,
	}
	local r = run
	Hud.setHidden(true)
	setBody(true)
	buildGui(r)
	bindInput(true)
	Audio.music("flight", 1)
	Audio.ambience("wind_flight", 1)
	r.conn = RunService.RenderStepped:Connect(frame)
	-- countdown: the camera swoops down behind the runner
	local t0 = os.clock()
	r.camOverride = function(now)
		local k = math.clamp((now - t0) / Trail.COUNTDOWN, 0, 1)
		local e = 1 - (1 - k) ^ 3
		local eye = P(-55 + 40 * e, 0, 30 - 21.5 * e).Position
		return CFrame.lookAt(eye, P(6 + 8 * e, 0, 1.8).Position)
	end
	task.spawn(function()
		for n = Trail.COUNTDOWN, 1, -1 do
			if run ~= r then
				return
			end
			r.ui.center.Text = tostring(n)
			UI.pop(r.ui.center, 0.5)
			Audio.play("count_tick", { volume = 0.6 })
			task.wait(1)
		end
		if run ~= r then
			return
		end
		r.ui.center.Text = T("trail_go")
		UI.pop(r.ui.center, 0.5)
		Audio.play("perfect", { volume = 0.6 })
		r.camOverride = nil
		r.live = true
		Creatures.setMode(model, "run")
		task.delay(0.8, function()
			if run == r then
				UI.tween(r.ui.center, 0.3, { TextTransparency = 1 })
			end
		end)
		task.delay(5, function()
			if run == r and r.ui.hint.Visible then
				UI.tween(r.ui.hint, 0.6, { TextTransparency = 1 })
			end
		end)
	end)
end

function TrailRun.stop(cancel: boolean)
	local r = run
	if not r then
		return
	end
	run = nil
	if cancel then
		task.spawn(function()
			Net.get("Trail"):InvokeServer("cancel")
		end)
	end
	if r.conn then
		r.conn:Disconnect()
	end
	if r.swipe then
		r.swipe:Disconnect()
	end
	bindInput(false)
	r.gui:Destroy()
	r.folder:Destroy()
	CameraRig.reset()
	setBody(false)
	Hud.setHidden(false)
	State.busy = false
	TrailRun.active = false
end

-- UI snapshots (tools/ui/snap.luau): the run HUD and the results panel without a world
function TrailRun.preview(on: boolean, results: boolean?)
	if run and run.preview then
		run.gui:Destroy()
		run = nil
	end
	if not on then
		return
	end
	local st = Trail.new("dash")
	st.t, st.s = 30.42, 1000
	for i = 1, 40 do
		st.got[i] = true
	end
	run = { preview = true, ability = "dash", species = "Chomplet", state = st, ui = nil }
	buildGui(run)
	if not results then
		run.ui.time.Text = T("trail_time", { v = Loc.decimal(12.4, 1) })
		run.ui.gems.Text = T("trail_gems", { n = 18 })
		run.ui.fill.Size = UDim2.fromScale(0.42, 1)
		run.ui.shade.Size = UDim2.fromScale(1, 0.4)
		return
	end
	showResults({ finish = 102600, gems = 47880, tokens = 615600, stars = 205200, best = 68400, total = 1039680, starCount = 3, newStars = 1, newTokens = 1, improved = true, bestTime = 30.42 }, st)
end

function TrailRun.init(parent: Frame)
	canvas = parent
	player.CharacterAdded:Connect(function()
		TrailRun.stop(true)
	end)
end

return TrailRun

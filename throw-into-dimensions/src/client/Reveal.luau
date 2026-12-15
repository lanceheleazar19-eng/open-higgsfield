-- Reveal v3 (v0.3): a full-screen discovery on a private "Reveal Stage" where the creature is the
-- star. Built from the frame-by-frame study of the reference videos (docs/DISENO-v0.3.md §1-2.3):
--   1. odds counter "1 in 1 -> 1 in N" grows geometrically with tier words that recolour the stage,
--      while your capsule shakes harder and the name fills in letter by letter;
--   2. a rarity-specific moment (Legendary golden rays, Mythic eclipse + lasers + slash wipe,
--      Anomaly fake error/glitch) with its own music cue while the background music is ducked;
--   3. the capsule bursts, the creature pops in, rarity stamp;
--   4. size steps (BIG! HUGE! ...) and the mutation roulette;
--   5. result: three big lines (mutation, NAME, size/height/income), NEW!, odds; then a beam sends it home.
-- Tap = faster; SKIP jumps to the result (always for repeats and Common/Uncommon).

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Loc = require(Shared.Localization)

local Audio = require(script.Parent.Audio)
local CameraRig = require(script.Parent.CameraRig)
local Creatures = require(script.Parent.Creatures)
local Cinematic = require(script.Parent.Cinematic)
local Hud = require(script.Parent.Hud)
local UI = require(script.Parent.UI)
local State = require(script.Parent.State)

local T = Loc.T
local Reveal = {}

local STAGE = Vector3.new(0, 1600, 3200) -- far above and away from the world
local canvas: Frame
local speedUp = 1
local skipping = false

-- tier words of the odds counter (our own words; thresholds are "1 in N")
local TIERS = {
	{ at = 1, key = "", color = Color3.new(1, 1, 1) },
	{ at = 10, key = "tierw_nice", color = Color3.new(1, 1, 1) },
	{ at = 50, key = "tierw_lucky", color = Color3.fromRGB(110, 255, 120) },
	{ at = 250, key = "tierw_super", color = Color3.fromRGB(80, 170, 255) },
	{ at = 1500, key = "tierw_epic", color = Color3.fromRGB(190, 110, 255) },
	{ at = 10000, key = "tierw_legendary", color = Color3.fromRGB(255, 205, 60) },
	{ at = 100000, key = "tierw_mythic", color = Color3.fromRGB(255, 80, 160) },
	{ at = 1000000, key = "tierw_impossible", color = Color3.fromRGB(255, 255, 255) },
}
local function tierOf(n: number): number
	local k = 1
	for i, t in TIERS do
		if n >= t.at then
			k = i
		end
	end
	return k
end

local SIZE_STEPS = { "Big", "Huge", "Giant", "Colossal", "Titanic" }
local SIZE_COLORS = {
	Big = Color3.fromRGB(120, 255, 140),
	Huge = Color3.fromRGB(80, 200, 255),
	Giant = Color3.fromRGB(190, 120, 255),
	Colossal = Color3.fromRGB(255, 190, 50),
	Titanic = Color3.fromRGB(255, 70, 90),
}
local MUT_COLORS = {
	Aureate = Color3.fromRGB(255, 200, 60),
	Echo = Color3.fromRGB(150, 220, 255),
	Inverted = Color3.fromRGB(240, 240, 255),
	Prism = Color3.fromRGB(255, 120, 220),
	Rift = Color3.fromRGB(150, 40, 220),
}

function Reveal.init(parent: Frame)
	canvas = parent
end


-- ---------------------------------------------------------------- timing helpers
local function wait(seconds: number)
	local t = 0
	while t < seconds and not skipping do
		t += RunService.RenderStepped:Wait() * speedUp
	end
end

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

local function easeOutBack(u: number): number
	return 1 + 2.2 * (u - 1) ^ 3 + 1.2 * (u - 1) ^ 2
end

-- ---------------------------------------------------------------- 3D helpers
local stageFolder: Folder?

local function part(size: Vector3, color: Color3, cf: CFrame, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	if shape then
		p.Shape = shape
	end
	p.Parent = stageFolder or workspace
	return p
end

local function burst(pos: Vector3, color: Color3, count: number, speed: number, size: number?, gravity: number?)
	local p = part(Vector3.new(0.2, 0.2, 0.2), color, CFrame.new(pos))
	p.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.8, 1.8)
	pe.Speed = NumberRange.new(speed * 0.4, speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	pe.LightEmission = 0.7
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 0.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Acceleration = Vector3.new(0, -(gravity or 12), 0)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-260, 260)
	pe.Drag = 1.5
	pe.Parent = p
	pe:Emit(count)
	task.delay(3, function()
		p:Destroy()
	end)
end

local function ring(pos: Vector3, color: Color3, from: number, to: number, seconds: number)
	-- a flat neon disc lying on the stage floor that expands and fades (a cylinder's axis is X)
	local r = part(Vector3.new(0.3, from, from), color, CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Neon, Enum.PartType.Cylinder)
	r.Transparency = 0.15
	UI.tween(r, seconds, { Size = Vector3.new(0.15, to, to), Transparency = 1 })
	task.delay(seconds + 0.05, function()
		r:Destroy()
	end)
end

-- ---------------------------------------------------------------- the stage
type Stage = {
	folder: Folder,
	back: Part,
	gui: SurfaceGui,
	bgGrad: UIGradient,
	bg: Frame,
	rays: { Frame },
	glow: Frame,
	floor: Part,
	rim: Part,
	light: PointLight,
	conn: RBXScriptConnection?,
	rayColor: Color3,
	raySpeed: number,
}

-- v0.4.1 themed scene: cubic vegetation of the island (cloned from the world's own props) frames
-- the stage on both sides, over a stud ground, so the reveal never sits on a flat backdrop.
local SCENERY = {
	{ "Araucaria22", -30, -40, 1.1, 20 },
	{ "Palm11", 27, -34, 1.2, 200 },
	{ "Jungle14a", -21, -27, 1.0, 120 },
	{ "Broadleaf1", 20, -22, 1.0, 60 },
	{ "Cycad1", -15, -14, 0.9, 300 },
	{ "Mossy3", 14, -12, 1.0, 10 },
	{ "Bush1", -12, -5, 0.9, 80 },
	{ "Fern1", 11, -3, 1.0, 160 },
}
-- Buccaneer Seas: two sandbanks with palms, a cannon, treasure and coral either side of the water
local SEA_SCENERY = {
	{ "Palm14", -30, -40, 1.1, 20 },
	{ "Palm17", 28, -36, 1.1, 200 },
	{ "Cannon", -21, -24, 1.2, 150 },
	{ "ChestOpen", 19, -20, 1.3, 230 },
	{ "CoralBrainOrange", -15, -12, 1.0, 0 },
	{ "Barrel", 14, -10, 1.1, 60 },
	{ "CoralFanPink", -12, -4, 1.0, 80 },
	{ "GoldPile1", 12, -3, 1.0, 160 },
}
local SCENERY_BY_DIM = { PrimordialIsle = SCENERY, BuccaneerSeas = SEA_SCENERY }
local sceneryCache: { [string]: { [string]: Model } } = {}

local function findScenery(list): { [string]: Model }
	if sceneryCache[list] then
		return sceneryCache[list]
	end
	local cache = {}
	local want = {}
	for _, e in list do
		want[e[1]] = true
	end
	local world = workspace:FindFirstChild("World")
	local function scan(f: Instance)
		for _, ch in f:GetChildren() do
			if ch:IsA("Model") then
				if want[ch.Name] and not cache[ch.Name] then
					cache[ch.Name] = ch
				end
			elseif ch:IsA("Folder") then
				scan(ch)
			end
		end
	end
	if world then
		scan(world)
	end
	sceneryCache[list] = cache
	return cache
end

local function dressStage(folder: Folder, dimId: string?)
	local list = SCENERY_BY_DIM[dimId or "PrimordialIsle"] or SCENERY
	if list == SEA_SCENERY then
		local water = Instance.new("Part")
		water.Anchored = true
		water.CanCollide = false
		water.CanQuery = false
		water.CastShadow = false
		water.Material = Enum.Material.Glass
		water.Color = Color3.fromRGB(32, 170, 200)
		water.Transparency = 0.12
		water.Size = Vector3.new(220, 1, 140)
		water.CFrame = CFrame.new(STAGE + Vector3.new(0, -1.6, -30))
		water.Parent = folder
		for _, sx in { -1, 1 } do
			local bank = Instance.new("Part")
			bank.Anchored = true
			bank.CanCollide = false
			bank.CanQuery = false
			bank.CastShadow = false
			bank.Material = Enum.Material.Plastic
			bank.Color = Color3.fromRGB(232, 206, 140)
			bank.TopSurface = Enum.SurfaceType.Studs
			bank.Size = Vector3.new(48, 1, 50)
			bank.CFrame = CFrame.new(STAGE + Vector3.new(sx * 34, -1.25, -25))
			bank.Parent = folder
		end
	else
		local ground = Instance.new("Part")
		ground.Anchored = true
		ground.CanCollide = false
		ground.CanQuery = false
		ground.CastShadow = false
		ground.Material = Enum.Material.Plastic
		ground.Color = Color3.fromRGB(86, 168, 72)
		ground.Size = Vector3.new(160, 1, 110)
		ground.CFrame = CFrame.new(STAGE + Vector3.new(0, -1.25, -30))
		ground.TopSurface = Enum.SurfaceType.Studs
		ground.Parent = folder
	end
	for _, e in list do
		local src = findScenery(list)[e[1]]
		if src then
			local m = src:Clone()
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CastShadow = false
				end
			end
			pcall(function()
				m:ScaleTo(e[4])
			end)
			m:PivotTo(m:GetPivot() * CFrame.Angles(0, math.rad(e[5]), 0))
			local cf, size = m:GetBoundingBox()
			m:PivotTo(m:GetPivot() + (STAGE + Vector3.new(e[2], -0.75 + size.Y / 2, e[3]) - cf.Position))
			m.Parent = folder
		end
	end
end

local function buildStage(dimId: string?): Stage
	local folder = Instance.new("Folder")
	folder.Name = "RevealStage"
	folder.Parent = workspace
	stageFolder = folder
	local back = part(Vector3.new(700, 420, 1), Color3.new(0, 0, 0), CFrame.new(STAGE + Vector3.new(0, 40, -80)), Enum.Material.SmoothPlastic)
	back.Name = "Backdrop"
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- faces the camera (+Z)
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(1750, 1050)
	gui.Adornee = back
	gui.Parent = back
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BorderSizePixel = 0
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.Parent = gui
	local bgGrad = Instance.new("UIGradient")
	bgGrad.Rotation = 90
	bgGrad.Color = ColorSequence.new(Color3.fromRGB(40, 36, 70), Color3.fromRGB(12, 10, 24))
	bgGrad.Parent = bg
	-- rotating sun rays (thin long frames that fade towards both ends)
	local rays = {}
	for i = 1, 16 do
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.56)
		r.Size = UDim2.fromOffset(2600, 120)
		r.BorderSizePixel = 0
		r.BackgroundColor3 = Color3.new(1, 1, 1)
		r.BackgroundTransparency = 0
		r.Rotation = i * (180 / 16)
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.42, 0.55),
			NumberSequenceKeypoint.new(0.5, 0.35),
			NumberSequenceKeypoint.new(0.58, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = r
		r.Parent = bg
		table.insert(rays, r)
	end
	-- a coloured ring around the creature (effects frame the monster, they never cover it)
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.56)
	glow.Size = UDim2.fromOffset(820, 820)
	glow.BackgroundTransparency = 1
	glow.BorderSizePixel = 0
	local gc = Instance.new("UICorner")
	gc.CornerRadius = UDim.new(0.5, 0)
	gc.Parent = glow
	local gs = Instance.new("UIStroke")
	gs.Name = "Ring"
	gs.Thickness = 56
	gs.Transparency = 0.6
	gs.Color = Color3.new(1, 1, 1)
	gs.Parent = glow
	glow.Parent = bg
	-- floor disc with a glowing rim
	local floor = part(Vector3.new(1.2, 44, 44), Color3.fromRGB(30, 26, 50), CFrame.new(STAGE + Vector3.new(0, -0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	local rim = part(Vector3.new(1, 46, 46), Color3.fromRGB(120, 100, 255), CFrame.new(STAGE + Vector3.new(0, -0.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Neon, Enum.PartType.Cylinder)
	dressStage(folder, dimId)
	local lp = part(Vector3.new(0.5, 0.5, 0.5), Color3.new(1, 1, 1), CFrame.new(STAGE + Vector3.new(0, 18, 22)))
	lp.Transparency = 1
	local light = Instance.new("PointLight")
	light.Range = 60
	light.Brightness = 1.7
	light.Shadows = false
	light.Parent = lp
	-- a white key light in front of the creature that no rarity colour or grade touches:
	-- whatever the stage does, the creature is always readable
	local kp = part(Vector3.new(0.5, 0.5, 0.5), Color3.new(1, 1, 1), CFrame.new(STAGE + Vector3.new(8, 12, 30)))
	kp.Transparency = 1
	local key = Instance.new("PointLight")
	key.Name = "KeyLight"
	key.Range = 70
	key.Brightness = 1.1
	key.Color = Color3.fromRGB(255, 250, 240)
	key.Shadows = false
	key.Parent = kp
	local st: Stage = {
		folder = folder,
		back = back,
		gui = gui,
		bgGrad = bgGrad,
		bg = bg,
		rays = rays,
		glow = glow,
		floor = floor,
		rim = rim,
		light = light,
		conn = nil,
		rayColor = Color3.new(1, 1, 1),
		raySpeed = 6,
	}
	local angle = 0
	st.conn = RunService.RenderStepped:Connect(function(dt)
		angle += dt * st.raySpeed * speedUp
		for i, r in rays do
			r.Rotation = angle + i * (180 / 16)
			r.BackgroundColor3 = st.rayColor
		end
	end)
	return st
end

local function stageColors(st: Stage, top: Color3, bottom: Color3, rays: Color3, rayAlpha: number, seconds: number?)
	st.bgGrad.Color = ColorSequence.new(top, bottom)
	st.rayColor = rays
	rayAlpha = math.max(rayAlpha, 0.5) -- rays stay soft so the creature reads clearly
	for _, r in st.rays do
		if seconds and seconds > 0 then
			UI.tween(r, seconds, { BackgroundTransparency = rayAlpha })
		else
			r.BackgroundTransparency = rayAlpha
		end
	end
	(st.glow:FindFirstChild("Ring") :: UIStroke).Color = rays
	st.rim.Color = rays
	st.light.Color = rays:Lerp(Color3.new(1, 1, 1), 0.5)
end

local function destroyStage(st: Stage)
	if st.conn then
		st.conn:Disconnect()
	end
	st.folder:Destroy()
	stageFolder = nil
end

-- Clean everything a reveal may have left if its sequence stopped half-way.
function Reveal.abort()
	skipping = false
	speedUp = 1
	if stageFolder then
		stageFolder:Destroy()
		stageFolder = nil
	end
	if canvas then
		for _, g in canvas:GetChildren() do
			if g:IsA("GuiObject") and g.ZIndex >= 60 then
				g:Destroy()
			end
		end
	end
	local cc = Lighting:FindFirstChild("RevealGrade")
	if cc then
		cc:Destroy()
	end
	Cinematic.bars(false)
	Cinematic.grade("neutral", 0.2)
	Audio.unduck(0.5)
	Hud.setHidden(false)
end

-- ---------------------------------------------------------------- 2D overlay helpers
local function overlayFrame(color: Color3, alpha: number, z: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = alpha
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = canvas
	return f
end

local function flash(color: Color3?, seconds: number?)
	-- never a full white frame: the flash starts part-transparent (less overexposure)
	local f = overlayFrame(color or Color3.new(1, 1, 1), if UI.reduceFlashes then 0.8 else 0.35, 80)
	UI.tween(f, seconds or 0.35, { BackgroundTransparency = 1 })
	task.delay((seconds or 0.35) + 0.05, function()
		f:Destroy()
	end)
end

-- big slam text that flies in from the side
local function slam(text: string, color: Color3, y: number, size: number, fromLeft: boolean?, hold: number?)
	local l = UI.text(canvas, {
		text = text,
		font = UI.TITLE,
		size = UDim2.fromOffset(1100, size),
		pos = UDim2.new(if fromLeft then -0.5 else 1.5, 0, y, 0),
		anchor = Vector2.new(0.5, 0.5),
		color = color,
		max = size,
		strokeSize = 7,
		z = 70,
	})
	l.Rotation = math.random(-6, 6)
	UI.tween(l, 0.18, { Position = UDim2.new(0.5, 0, y, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	task.delay((hold or 0.9) / speedUp, function()
		UI.tween(l, 0.2, { TextTransparency = 1, Position = UDim2.new(0.5, 0, y - 0.06, 0) })
		task.delay(0.22, function()
			l:Destroy()
		end)
	end)
	return l
end

-- ---------------------------------------------------------------- scale comparison
-- A frozen copy of your own avatar, scaled to its real size next to the creature.
local function avatarDouble(height: number): Model?
	local char = game:GetService("Players").LocalPlayer.Character
	if not char then
		return nil
	end
	local was = char.Archivable
	char.Archivable = true
	local ok, copy = pcall(function()
		return char:Clone()
	end)
	char.Archivable = was
	if not ok or not copy then
		return nil
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
		end
	end
	local hum = copy:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local cur = copy:GetExtentsSize().Y
	if cur > 0.1 then
		pcall(function()
			copy:ScaleTo(copy:GetScale() * height / cur)
		end)
	end
	return copy
end

-- ---------------------------------------------------------------- the sequence
-- ---------------------------------------------------------------- sea entrances
-- The three great creatures of Buccaneer Seas do not climb out of the capsule: the capsule sinks,
-- the stage floor turns to sea and they come up out of it. Bonewhale rises from the depths as a
-- glowing shadow and breaches; Inkmaw spreads ink, bursts out and sprays it; the Maelstrom Serpent
-- opens a whirlpool and spirals up out of its eye. Each takes about 2.5-3.5 s (tap speeds it up).
local BIG_ENTRANCE = { Bonewhale = 7.2, Inkmaw = 7, ["Maelstrom Serpent"] = 8 }

local function step(): number
	return RunService.RenderStepped:Wait() * speedUp
end

local function seaFloor(ctx, deep: Color3): Part
	ctx.st.floor.Transparency = 1
	ctx.st.rim.Transparency = 1
	local w = part(Vector3.new(0.5, 80, 80), deep, CFrame.new(STAGE + Vector3.new(0, -0.35, 0)) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Glass, Enum.PartType.Cylinder)
	w.Transparency = 1
	UI.tween(w, 0.4, { Transparency = 0.28 })
	return w
end

-- the capsule sinks under the new water with a swirl of bubbles
local function sinkCapsule(ctx, seconds: number)
	local t = 0
	while t < seconds and not skipping do
		t += step()
		local u = math.min(t / seconds, 1)
		ctx.cap:PivotTo(ctx.capCF * CFrame.new(0, -ctx.capH * 1.4 * u * u, 0) * CFrame.Angles(0, u * 3, 0))
	end
	ctx.cap:PivotTo(ctx.capCF * CFrame.new(0, -ctx.capH * 3, 0))
	burst(STAGE + Vector3.new(0, 0.3, 0), Color3.fromRGB(220, 248, 255), 26, 8, 0.5, -10)
end

local function lowCam(ctx, height: number, lookY: number, k: number?)
	local d = ctx.camDist * (k or 1)
	CameraRig.raw(CFrame.lookAt(STAGE + Vector3.new(ctx.h * 0.55, height, d), STAGE + Vector3.new(0, lookY, 0)))
end

local function splashAt(size: number)
	Audio.play("splash_big", { volume = 0.9, pitch = 0.9 })
	burst(STAGE + Vector3.new(0, 0.6, 0), Color3.fromRGB(235, 252, 255), math.floor(40 * size), 26 * size, 1.1, 30)
	ring(STAGE + Vector3.new(0, 0.1, 0), Color3.fromRGB(225, 250, 255), 4, 40 * size, 0.8)
	task.delay(0.12, function()
		ring(STAGE + Vector3.new(0, 0.1, 0), Color3.new(1, 1, 1), 2, 26 * size, 0.6)
	end)
	local col = part(Vector3.new(2, 6 * size, 6 * size), Color3.fromRGB(235, 252, 255), CFrame.new(STAGE) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	col.Transparency = 0.15
	local tall = 14 * size
	UI.tween(col, 0.7, { Size = Vector3.new(tall, 4 * size, 4 * size), CFrame = CFrame.new(STAGE + Vector3.new(0, tall / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1 })
	task.delay(0.75, function()
		col:Destroy()
	end)
end

local function stormBolt()
	local b = part(Vector3.new(0.35, 40, 0.35), Color3.fromRGB(210, 225, 255), CFrame.new(STAGE + Vector3.new(math.random(-16, 16), 20, -14 + math.random(-4, 4))) * CFrame.Angles(0, 0, math.rad(math.random(-18, 18))))
	Audio.play("thunder", { pitch = 0.9 + math.random() * 0.25, volume = 0.5 })
	task.delay(0.09, function()
		b:Destroy()
	end)
end

local ENTRANCES: { [string]: (any) -> () } = {}

ENTRANCES.Bonewhale = function(ctx)
	local m, h = ctx.model, ctx.h
	stageColors(ctx.st, Color3.fromRGB(20, 70, 110), Color3.fromRGB(2, 10, 24), Color3.fromRGB(120, 230, 255), 0.6, 0.3)
	seaFloor(ctx, Color3.fromRGB(20, 110, 150))
	local glow = part(Vector3.new(0.4, 0.4, 0.4), Color3.new(1, 1, 1), CFrame.new(STAGE - Vector3.new(0, h * 0.6, 0)))
	glow.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(140, 240, 255)
	light.Range = 30
	light.Brightness = 0
	light.Parent = glow
	m:PivotTo(CFrame.new(STAGE - Vector3.new(0, h * 1.8, 0)) * ctx.face * CFrame.Angles(0.5, 0, 0))
	lowCam(ctx, 1.4, -h * 0.25, 0.95)
	sinkCapsule(ctx, 0.45)
	-- a glowing shadow far below, rising, with bubbles streaming up
	Audio.play("whale_song", { volume = 0.9 })
	Audio.play("sea_reveal", { volume = 0.6 })
	local t = 0
	while t < 1.0 and not skipping do
		t += step()
		local u = math.min(t / 1.0, 1)
		light.Brightness = u * 3
		m:PivotTo(CFrame.new(STAGE - Vector3.new(0, h * (1.8 - 1.0 * u), 0)) * ctx.face * CFrame.Angles(0.5, 0, math.sin(t * 2) * 0.05))
		if math.random() < 0.25 then
			burst(STAGE + Vector3.new(math.random(-4, 4), 0.2, math.random(-4, 4)), Color3.fromRGB(200, 245, 255), 4, 4, 0.4, -12)
		end
	end
	-- the breach: front first, then the whole spectral body clears the water
	splashAt(1.3)
	CameraRig.shake(1.4, 0.5)
	burst(STAGE + Vector3.new(0, h * 0.5, 0), Color3.fromRGB(150, 240, 255), 40, 18, 0.8, 4)
	t = 0
	while t < 0.75 and not skipping do
		t += step()
		local u = math.min(t / 0.75, 1)
		local e = 1 - (1 - u) ^ 2
		m:PivotTo(CFrame.new(STAGE + Vector3.new(0, -h * 0.8 + h * 1.05 * e, 0)) * ctx.face * CFrame.Angles(0.5 - 0.15 * e, 0, 0))
		lowCam(ctx, 1.4 + u * h * 0.4, h * 0.3 * e, 0.95 + u * 0.15)
	end
	-- it settles back onto the surface
	t = 0
	while t < 0.6 and not skipping do
		t += step()
		local u = math.min(t / 0.6, 1)
		local y = h * 0.25 * (1 - easeOutBack(u))
		m:PivotTo(CFrame.new(STAGE + Vector3.new(0, y, 0)) * ctx.face * CFrame.Angles(0.35 * (1 - u), 0, 0))
		light.Brightness = 3 * (1 - u)
	end
	m:PivotTo(CFrame.new(STAGE) * ctx.face)
	ring(STAGE + Vector3.new(0, 0.1, 0), Color3.fromRGB(160, 240, 255), 6, 34, 0.7)
	glow:Destroy()
end

ENTRANCES.Inkmaw = function(ctx)
	local m, h = ctx.model, ctx.h
	stageColors(ctx.st, Color3.fromRGB(46, 22, 70), Color3.fromRGB(6, 2, 14), Color3.fromRGB(190, 120, 255), 0.6, 0.3)
	seaFloor(ctx, Color3.fromRGB(30, 90, 120))
	m:PivotTo(CFrame.new(STAGE - Vector3.new(0, h * 1.3, 0)) * ctx.face)
	lowCam(ctx, 1.6, 0, 1)
	sinkCapsule(ctx, 0.4)
	-- ink spreads over the water, the surface trembles
	local ink = part(Vector3.new(0.3, 2, 2), Color3.fromRGB(34, 12, 46), CFrame.new(STAGE + Vector3.new(0, -0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	ink.Transparency = 0.25
	UI.tween(ink, 0.8, { Size = Vector3.new(0.3, h * 4, h * 4) })
	Audio.play("bubbles", { volume = 0.8, pitch = 0.7 })
	Audio.play("sea_reveal", { volume = 0.6 })
	local t = 0
	while t < 0.8 and not skipping do
		t += step()
		CameraRig.raw(CFrame.lookAt(STAGE + Vector3.new(ctx.h * 0.55, 1.6, ctx.camDist), STAGE) * CFrame.Angles(0, 0, math.sin(t * 40) * 0.01 * t))
	end
	-- it bursts out with a theatrical wobble and sprays its ink
	splashAt(1.1)
	Creatures.setMode(m, "act")
	CameraRig.shake(1.2, 0.45)
	t = 0
	while t < 0.9 and not skipping do
		t += step()
		local u = math.min(t / 0.9, 1)
		local e = easeOutBack(u)
		m:PivotTo(CFrame.new(STAGE + Vector3.new(0, -h * 1.3 * (1 - e), 0)) * ctx.face * CFrame.Angles(0, 0, math.sin(t * 9) * 0.12 * (1 - u)))
		lowCam(ctx, 1.2 + u * 1.5, h * 0.4 * u, 1)
	end
	m:PivotTo(CFrame.new(STAGE) * ctx.face)
	burst(STAGE + Vector3.new(0, h * 0.6, 0), Color3.fromRGB(40, 14, 56), 60, 22, 1.6, 6)
	burst(STAGE + Vector3.new(0, h * 0.6, 0), Color3.fromRGB(120, 60, 170), 20, 14, 0.8, 6)
	Audio.play("creature_roar", { pitch = 0.62, volume = 0.75 })
	UI.tween(ink, 1.2, { Transparency = 1 })
	task.delay(1.3, function()
		ink:Destroy()
	end)
	local hold = 0
	while hold < 0.5 and not skipping do
		hold += step()
	end
	Creatures.setMode(m, "idle")
end

ENTRANCES["Maelstrom Serpent"] = function(ctx)
	local m, h = ctx.model, ctx.h
	stageColors(ctx.st, Color3.fromRGB(22, 32, 64), Color3.fromRGB(2, 4, 12), Color3.fromRGB(90, 150, 255), 0.6, 0.3)
	local sea = seaFloor(ctx, Color3.fromRGB(16, 70, 110))
	m:PivotTo(CFrame.new(STAGE - Vector3.new(0, h * 1.5, 0)) * ctx.face)
	-- the whirlpool: three rings of foam and dark water that spin faster towards the eye
	local rings = {}
	for k = 1, 3 do
		local r = h * (0.55 + k * 0.5)
		local n = 10 + k * 4
		local segs = {}
		for i = 1, n do
			local foam = (i + k) % 3 == 0
			local sp = part(Vector3.new(2 * math.pi * r / n + 0.6, 0.4, h * 0.45), if foam then Color3.fromRGB(235, 252, 255) else Color3.fromRGB(30, 120, 160):Lerp(Color3.fromRGB(8, 30, 60), (3 - k) / 3), CFrame.new(STAGE), if foam then Enum.Material.Neon else Enum.Material.Glass)
			sp.Transparency = 1
			segs[i] = sp
		end
		rings[k] = { r = r, segs = segs, speed = 2.6 / k, drop = (3 - k) * h * 0.12 }
	end
	local spinA = 0
	local grow = 0
	local spinning = true
	local conn = RunService.RenderStepped:Connect(function(dt)
		if not spinning then
			return
		end
		spinA += dt * speedUp
		for _, rg in rings do
			local n = #rg.segs
			for i, sp in rg.segs do
				local a = i / n * math.pi * 2 + spinA * rg.speed
				local r = rg.r * grow
				sp.CFrame = CFrame.new(STAGE + Vector3.new(math.cos(a) * r, -rg.drop * grow, math.sin(a) * r)) * CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(-0.25, 0, 0)
				sp.Transparency = if sp.Material == Enum.Material.Neon then 1 - 0.55 * grow else 1 - 0.7 * grow
			end
		end
	end)
	sinkCapsule(ctx, 0.4)
	Audio.play("whirlpool", { volume = 0.9 })
	Audio.play("thunder", { volume = 0.4, pitch = 0.8 })
	local t = 0
	while t < 0.9 and not skipping do
		t += step()
		local u = math.min(t / 0.9, 1)
		grow = 1 - (1 - u) ^ 2
		CameraRig.raw(CFrame.lookAt(STAGE + Vector3.new(h * 0.9, h * 1.4, ctx.camDist * 1.05), STAGE - Vector3.new(0, h * 0.2, 0)))
		if math.random() < 0.06 then
			stormBolt()
		end
	end
	grow = 1
	-- it spirals up out of the eye; the camera drops to the waterline looking up at it
	Audio.play("creature_roar", { pitch = 0.4, volume = 0.6 })
	t = 0
	local dur = 1.4
	while t < dur and not skipping do
		t += step()
		local u = math.min(t / dur, 1)
		local e = 1 - (1 - u) ^ 3
		m:PivotTo(CFrame.new(STAGE - Vector3.new(0, h * 1.5 * (1 - e), 0)) * ctx.face * CFrame.Angles(0, math.rad(540) * (1 - e), 0))
		local camH = h * 1.4 + (1.0 - h * 1.4) * e
		CameraRig.raw(CFrame.lookAt(STAGE + Vector3.new(h * 0.9 * (1 - e) + h * 0.5 * e, camH, ctx.camDist * (1.05 - 0.15 * e)), STAGE + Vector3.new(0, h * 0.55 * e - h * 0.2 * (1 - e), 0)))
		if math.random() < 0.08 then
			stormBolt()
		end
		if math.random() < 0.3 then
			burst(STAGE + Vector3.new(math.random(-5, 5), 0.4, math.random(-5, 5)), Color3.fromRGB(230, 250, 255), 5, 10, 0.6, 20)
		end
	end
	m:PivotTo(CFrame.new(STAGE) * ctx.face)
	-- the roar
	Creatures.setMode(m, "roar")
	Audio.play("creature_roar", { pitch = 0.35, volume = 1 })
	splashAt(1.6)
	CameraRig.shake(2, 0.7)
	flash(ctx.color, 0.35)
	for _ = 1, 3 do
		stormBolt()
	end
	local hold = 0
	while hold < 0.6 and not skipping do
		hold += step()
	end
	Creatures.setMode(m, "idle")
	-- the whirlpool keeps turning around it, then calms
	task.spawn(function()
		local k = 0
		while k < 2.5 and conn.Connected do
			k += RunService.RenderStepped:Wait()
			grow = 1 - k / 2.5 * 0.6
		end
		spinning = false
		conn:Disconnect()
		for _, rg in rings do
			for _, sp in rg.segs do
				sp:Destroy()
			end
		end
	end)
	sea.Transparency = 0.28
end

function Reveal.play(cap: Model?, _landPos: Vector3, result)
	local c = result.creature
	local tier = Config.RarityIndex[c.rarity]
	local rdef = Config.Rarities[tier]
	local rarityColor = UI.rgb(rdef.color)
	local profile = State.profile
	local seenBefore = not c.isNew
	local quick = profile and profile.settings and profile.settings.skipRepeats and seenBefore and tier <= 2 and c.size == "Normal" and c.mutation == "None"
	local canSkip = seenBefore or tier <= 2
	speedUp = if quick then 3 elseif not UI.cinematic then 1.6 else 1
	skipping = false
	local isAnomaly = c.rarity == "Anomaly"

	-- ---------- input: tap = faster, SKIP button
	local skipBtn = UI.button(canvas, {
		text = T("skip"),
		icon = "skip",
		size = UDim2.fromOffset(170, 56),
		pos = UDim2.new(1, -24, 1, -24),
		anchor = Vector2.new(1, 1),
		color = Color3.fromRGB(70, 60, 120),
		z = 85,
		onClick = function()
			skipping = true
		end,
	})
	skipBtn.Visible = false
	if canSkip then
		task.delay(0.4, function()
			if skipBtn.Parent then
				skipBtn.Visible = true
				UI.pop(skipBtn, 0.5)
			end
		end)
	end
	local atCard = false
	local tapConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if atCard then
			-- on the result card only Continue (or Space / Enter / gamepad A) moves on
			if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonA then
				skipping = true
			end
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.Space then
			speedUp = math.max(speedUp, 2.5)
		end
	end)

	-- ---------- 0) cut to the stage: white flash + black. The reveal is its own scene: no HUD.
	Hud.setFlightMode(false)
	Hud.setBarVisible(false)
	Hud.setHidden(true)
	if cap then
		cap:Destroy()
	end
	local black = overlayFrame(Color3.new(0, 0, 0), 1, 79)
	flash(Color3.new(1, 1, 1), 0.15)
	UI.tween(black, 0.18, { BackgroundTransparency = 0 })
	wait(0.2)
	local dimId = Config.dimDef(result.dim).id
	local st = buildStage(dimId)
	Cinematic.bars(true, 0.2)
	Cinematic.grade(if tier >= 7 then "anomaly" elseif tier == 6 then "mythic" elseif tier == 5 then "legendary" else "warm", 0.4)
	stageColors(st, Color3.fromRGB(40, 36, 70), Color3.fromRGB(10, 8, 22), Color3.fromRGB(120, 110, 170), 0.85)
	local data = require(Shared.Generated.CreatureModels)[c.species]
	local baseH = data.size[2] * data.voxel
	local presentH = if BIG_ENTRANCE[c.species] then BIG_ENTRANCE[c.species] elseif tier >= 5 then 6.2 else 5.2
	local s0 = presentH / baseH
	local camDist = presentH * 2.1 + 5
	local camBase = CFrame.lookAt(STAGE + Vector3.new(0, presentH * 0.55, camDist), STAGE + Vector3.new(0, presentH * 0.48, 0))
	CameraRig.raw(camBase)
	CameraRig.setFov(55)
	workspace.CurrentCamera.FieldOfView = 55
	-- the capsule on the stage
	local capId = (profile and profile.capsule) or "AmberPod"
	local stageCap = Creatures.build("Capsule" .. capId, 1.6)
	stageCap.Parent = stageFolder
	local capCF = CFrame.new(STAGE + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, math.rad(200), 0)
	stageCap:PivotTo(capCF)
	UI.tween(black, 0.25, { BackgroundTransparency = 1 })
	task.delay(0.3, function()
		black:Destroy()
	end)

	-- ---------- 1) the odds counter climb
	local top = Instance.new("Frame")
	top.BackgroundTransparency = 1
	top.Size = UDim2.fromScale(1, 1)
	top.ZIndex = 60
	top.Parent = canvas
	local word = UI.text(top, { text = "", font = UI.TITLE, size = UDim2.fromOffset(900, 54), pos = UDim2.new(0.5, 0, 0, 40), anchor = Vector2.new(0.5, 0), max = 54, strokeSize = 6, z = 61 })
	local odds = UI.text(top, { text = T("one_in", { n = "1" }), font = UI.TITLE, size = UDim2.fromOffset(1000, 92), pos = UDim2.new(0.5, 0, 0, 92), anchor = Vector2.new(0.5, 0), max = 92, strokeSize = 7, z = 61 })
	local nameL = UI.text(top, { text = "", font = UI.TITLE, size = UDim2.fromOffset(1100, 96), pos = UDim2.new(0.5, 0, 1, -130), anchor = Vector2.new(0.5, 1), max = 96, strokeSize = 7, z = 61 })
	-- letters of the name revealed in a shuffled order (hangman)
	local chars = {}
	for _, cp in utf8.codes(c.species) do
		table.insert(chars, utf8.char(cp))
	end
	local order = {}
	for i, ch in chars do
		if ch ~= " " and ch ~= "-" then
			table.insert(order, i)
		end
	end
	for i = #order, 2, -1 do
		local j = math.random(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local shown: { [number]: boolean } = {}
	local function renderName(frac: number)
		local n = math.floor(#order * frac)
		for k = 1, n do
			shown[order[k]] = true
		end
		local out = {}
		for i, ch in chars do
			out[i] = if ch == " " or ch == "-" or shown[i] then ch else "_"
		end
		nameL.Text = table.concat(out, " ")
	end
	renderName(0)

	local climb = ({ 0.9, 1.1, 1.8, 2.4, 3.0, 3.6, 2.2 })[tier] or 1.5
	if quick then
		climb = 0.5
	end
	local target = c.oneIn
	if tier <= 2 and not quick then
		Audio.duck(0.6, 0.3)
	elseif tier > 2 then
		Audio.music("reveal_build", 0.4, true)
	end
	local lastShown, lastTier, steps = 1, 1, 0
	local t = 0
	local nextTick = 0
	while t < climb and not skipping do
		local dt = RunService.RenderStepped:Wait() * speedUp
		t += dt
		local u = math.min(t / climb, 1)
		local v = math.max(1, math.floor(target ^ (u ^ 1.25) + 0.5))
		if v ~= lastShown and t >= nextTick then
			lastShown = v
			nextTick = t + 0.075
			steps += 1
			odds.Text = T("one_in", { n = Loc.group(v) })
			Audio.play("count_tick", { pitch = 0.9 + math.min(steps, 40) * 0.03, volume = 0.5 })
			UI.punch(odds, 0.06)
			local ti = tierOf(v)
			if ti > lastTier then
				lastTier = ti
				local tc = TIERS[ti]
				word.Text = T(tc.key)
				word.TextColor3 = tc.color
				odds.TextColor3 = tc.color
				UI.punch(word, 0.4)
				Audio.play("tier_up", { pitch = 0.9 + ti * 0.06 })
				stageColors(st, tc.color:Lerp(Color3.new(0, 0, 0), 0.45), Color3.fromRGB(8, 6, 18), tc.color, 0.55)
				ring(STAGE + Vector3.new(0, 2, 0), tc.color, 4, 40, 0.6)
				burst(STAGE + Vector3.new(0, 3, 0), tc.color, 12 + ti * 4, 16)
				CameraRig.shake(0.2 + ti * 0.05, 0.25)
				local tint = overlayFrame(tc.color, 0.55, 78)
				UI.tween(tint, 0.25, { BackgroundTransparency = 1 })
				task.delay(0.3, function()
					tint:Destroy()
				end)
			end
			Audio.musicPitch(1 + u * 0.18)
		end
		-- the capsule shakes harder as the odds climb, cracks of light leak out
		local shakeA = 2 + u * 14
		stageCap:PivotTo(capCF * CFrame.new(0, math.abs(math.sin(t * 30)) * u * 0.4, 0) * CFrame.Angles(math.rad(math.noise(t * 9, 1) * shakeA), math.rad(math.noise(t * 9, 2) * shakeA * 2), math.rad(math.noise(t * 9, 3) * shakeA)))
		renderName(math.min(u * 0.85, 0.85))
		local camK = 1 - u * 0.12
		CameraRig.raw(CFrame.lookAt(STAGE + Vector3.new(0, presentH * 0.55, camDist * camK), STAGE + Vector3.new(0, presentH * 0.4, 0)))
	end
	odds.Text = T("one_in", { n = Loc.group(target) })
	Audio.musicPitch(1)

	-- ---------- 2) the rarity moment
	local cueLen = 0
	if not skipping and not quick then
		if c.rarity == "Legendary" then
			Audio.duck(0, 0.2)
			Audio.music(nil, 0.3)
			wait(0.35)
			cueLen = Audio.cue("cue_legendary")
			stageColors(st, Color3.fromRGB(120, 80, 10), Color3.fromRGB(30, 18, 4), Color3.fromRGB(255, 210, 80), 0.25, 0.4)
			st.raySpeed = 18
			for i = 1, 7 do
				local x = (i - 4) * 4
				local beam = part(Vector3.new(1.2, 120, 1.2), Color3.fromRGB(255, 220, 120), CFrame.new(STAGE + Vector3.new(x, 60, -4 - math.abs(x) * 0.3)))
				beam.Transparency = 0.2
				UI.tween(beam, 1.6, { Transparency = 1, Size = Vector3.new(0.2, 120, 0.2) })
				task.delay(1.7, function()
					beam:Destroy()
				end)
				Audio.play("zone_cross", { pitch = 0.8 + i * 0.05, volume = 0.4 })
				wait(0.14)
			end
			wait(0.6)
		elseif c.rarity == "Mythic" then
			Audio.duck(0, 0.2)
			Audio.music(nil, 0.3)
			cueLen = Audio.cue("cue_mythic")
			-- the stage transforms: eclipse, black and pink, lasers and shards
			stageColors(st, Color3.fromRGB(30, 0, 20), Color3.fromRGB(0, 0, 0), Color3.fromRGB(255, 40, 140), 0.6, 0.3)
			st.raySpeed = -10
			local lasers = {}
			for i = 1, 8 do
				local lz = part(Vector3.new(160, 0.35, 0.35), Color3.fromRGB(255, 40, 120), CFrame.new(STAGE + Vector3.new(0, 4 + i * 1.6, -10 - i)) * CFrame.Angles(0, 0, math.rad(-40 + i * 11)))
				lz.Transparency = 0.1
				table.insert(lasers, lz)
			end
			local lasersOn = true
			task.spawn(function()
				local t0 = os.clock()
				while lasersOn do
					local tt = os.clock() - t0
					for i, lz in lasers do
						lz.CFrame = CFrame.new(STAGE + Vector3.new(0, 4 + i * 1.6, -10 - i)) * CFrame.Angles(0, 0, math.rad(-40 + i * 11 + math.sin(tt * 2 + i) * 25))
					end
					RunService.RenderStepped:Wait()
				end
			end)
			-- heartbeats
			for k = 1, 4 do
				CameraRig.kick(48)
				CameraRig.shake(0.5, 0.2)
				local h = overlayFrame(Color3.fromRGB(255, 0, 80), 0.75, 78)
				UI.tween(h, 0.3, { BackgroundTransparency = 1 })
				task.delay(0.32, function()
					h:Destroy()
				end)
				stageCap:PivotTo(capCF + Vector3.new(0, k * 0.8, 0))
				wait(({ 0.95, 0.7, 0.55, 0.45 })[k])
			end
			CameraRig.setFov(55)
			-- crystal shards fly past the camera
			for i = 1, 10 do
				local sh = part(Vector3.new(0.6, 2.6, 0.6), Color3.fromRGB(255, 120, 200), CFrame.new(STAGE + Vector3.new(-30, 2 + i, 6 - i)) * CFrame.Angles(0, 0, math.rad(60)), Enum.Material.Glass)
				UI.tween(sh, 0.5, { CFrame = CFrame.new(STAGE + Vector3.new(30, 6 + i * 0.5, 4 - i)) * CFrame.Angles(math.rad(200), 0, math.rad(120)) })
				task.delay(0.55, function()
					sh:Destroy()
				end)
				wait(0.06)
			end
			wait(0.5)
			lasersOn = false
			for _, lz in lasers do
				lz:Destroy()
			end
			-- the slash wipe
			local slashA = overlayFrame(Color3.new(0, 0, 0), 0, 77)
			local slashB = overlayFrame(Color3.new(0, 0, 0), 0, 77)
			slashA.Size = UDim2.fromScale(2, 1)
			slashB.Size = UDim2.fromScale(2, 1)
			slashA.AnchorPoint = Vector2.new(0.5, 1)
			slashB.AnchorPoint = Vector2.new(0.5, 0)
			slashA.Position = UDim2.fromScale(0.5, 0.5)
			slashB.Position = UDim2.fromScale(0.5, 0.5)
			slashA.Rotation = -14
			slashB.Rotation = -14
			wait(0.25)
			flash(Color3.new(1, 1, 1), 0.5)
			UI.tween(slashA, 0.45, { Position = UDim2.fromScale(0.5, -0.2) }, Enum.EasingStyle.Quint)
			UI.tween(slashB, 0.45, { Position = UDim2.fromScale(0.5, 1.2) }, Enum.EasingStyle.Quint)
			task.delay(0.5, function()
				slashA:Destroy()
				slashB:Destroy()
			end)
			stageColors(st, Color3.fromRGB(255, 120, 180), Color3.fromRGB(80, 10, 50), Color3.fromRGB(255, 220, 240), 0.2)
			st.raySpeed = 14
		elseif isAnomaly then
			-- false error: the sound cuts, the UI breaks, SIGNAL LOST, static
			Audio.duck(0, 0.05)
			Audio.music(nil, 0.1)
			Audio.play("signal_lost")
			cueLen = Audio.cue("cue_anomaly")
			local glitchOn = true
			local bars = {}
			for i = 1, 7 do
				local b = overlayFrame(if i % 2 == 0 then Color3.fromRGB(255, 40, 200) else Color3.fromRGB(60, 255, 220), 0.3, 82)
				b.Size = UDim2.new(1, 0, 0, math.random(6, 40))
				table.insert(bars, b)
			end
			local lost = UI.text(canvas, { text = T("signal_lost"), font = UI.TITLE, size = UDim2.fromOffset(900, 90), pos = UDim2.fromScale(0.5, 0.45), anchor = Vector2.new(0.5, 0.5), max = 90, strokeSize = 6, z = 83 })
			task.spawn(function()
				while glitchOn do
					for _, b in bars do
						b.Position = UDim2.new(math.random() * 0.2 - 0.1, 0, math.random(), 0)
						b.Visible = math.random() < 0.7
					end
					word.Position = UDim2.new(0.5, math.random(-30, 30), 0, 40 + math.random(-10, 10))
					odds.Position = UDim2.new(0.5, math.random(-40, 40), 0, 92 + math.random(-12, 12))
					odds.TextColor3 = if math.random() < 0.5 then Color3.fromRGB(60, 255, 220) else Color3.fromRGB(255, 40, 200)
					lost.Visible = math.random() < 0.8
					lost.Position = UDim2.new(0.5, math.random(-12, 12), 0.45, math.random(-6, 6))
					stageColors(st, Color3.fromHSV(math.random(), 0.6, math.random() * 0.4), Color3.new(0, 0, 0), Color3.fromHSV(math.random(), 0.8, 1), 0.4 + math.random() * 0.5)
					task.wait(0.05 + math.random() * 0.07)
				end
			end)
			for _ = 1, 6 do
				CameraRig.raw(camBase * CFrame.Angles(0, 0, math.rad(math.random(-14, 14))) * CFrame.new(math.random(-2, 2), math.random(-1, 1), 0))
				Audio.play("glitch", { pitch = 0.7 + math.random() * 0.6, volume = 0.5 })
				wait(0.3)
			end
			glitchOn = false
			for _, b in bars do
				b:Destroy()
			end
			lost:Destroy()
			word.Position = UDim2.new(0.5, 0, 0, 40)
			odds.Position = UDim2.new(0.5, 0, 0, 92)
			stageColors(st, Color3.fromRGB(10, 40, 40), Color3.fromRGB(0, 0, 0), Color3.fromRGB(60, 255, 220), 0.5)
			st.raySpeed = -30
		end
	end

	-- ---------- 3) the capsule opens and the creature emerges
	-- (a) the shell cracks and shakes, light leaks from the seam; (b) the lid is thrown open on its
	-- hinge with an overshoot; (c) a light column rises; (d) the creature climbs out as a dark
	-- silhouette, growing, then floods with colour. Anomalies break the rules: they appear elsewhere.
	local fast = skipping or quick
	local capH = (require(Shared.Generated.CreatureModels)["Capsule" .. capId].size[2]) * 0.2 * 1.6
	local lidMotor: Motor6D? = nil
	for _, d in stageCap:GetDescendants() do
		if d:IsA("Motor6D") and d.Name == "top" then
			lidMotor = d
		end
	end
	local seam = part(Vector3.new(0.25, capH * 0.95, capH * 0.95), rarityColor:Lerp(Color3.new(1, 1, 1), 0.4), CFrame.new(STAGE + Vector3.new(0, capH * 0.72, 0)) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Neon, Enum.PartType.Cylinder)
	seam.Transparency = 1
	if not fast and tier >= 3 then
		Audio.play("tier_up", { volume = 0.6, pitch = 0.7 })
		local tc = 0
		while tc < 0.32 and not skipping do
			tc += RunService.RenderStepped:Wait() * speedUp
			local k = tc / 0.32
			stageCap:PivotTo(capCF * CFrame.Angles(math.rad(math.noise(tc * 40, 1) * 10 * k), math.rad(math.noise(tc * 40, 2) * 14 * k), math.rad(math.noise(tc * 40, 3) * 10 * k)))
			seam.Transparency = 1 - k * 0.8
		end
	end
	stageCap:PivotTo(capCF)
	Audio.play("reveal_hit")
	Audio.play("stamp_" .. c.rarity)
	CameraRig.shake(0.6 + tier * 0.15, 0.35)
	flash(rarityColor:Lerp(Color3.new(1, 1, 1), 0.5), 0.3)
	ring(STAGE + Vector3.new(0, 0.5, 0), rarityColor, 4, 60, 0.7)
	UI.tween(seam, 0.4, { Transparency = 1, Size = Vector3.new(0.25, capH * 2.4, capH * 2.4) })
	-- the light column out of the open capsule
	local column = part(Vector3.new(60, capH * 0.7, capH * 0.7), rarityColor:Lerp(Color3.new(1, 1, 1), 0.55), CFrame.new(STAGE + Vector3.new(0, capH * 0.7 + 30, 0)) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Neon, Enum.PartType.Cylinder)
	column.Transparency = 0.35
	UI.tween(column, 1.1, { Transparency = 1, Size = Vector3.new(60, capH * 0.2, capH * 0.2) })
	burst(STAGE + Vector3.new(0, capH * 0.8, 0), rarityColor, 30 + tier * 12, 18 + tier * 3, 0.7)
	-- the lid flies open on its hinge (back edge) and falls behind
	local hinge = Vector3.new(0, -capH * 0.08, capH * 0.42)
	local function lidAt(angle: number, lift: number)
		if lidMotor then
			lidMotor.Transform = CFrame.new(hinge + Vector3.new(0, lift, 0)) * CFrame.Angles(math.rad(angle), 0, 0) * CFrame.new(-hinge)
		end
	end
	task.spawn(function()
		local tl = 0
		while tl < 0.9 and stageCap.Parent do
			tl += RunService.RenderStepped:Wait() * speedUp
			local u = math.min(tl / 0.32, 1)
			local open = 128 * easeOutBack(u)
			local fall = math.max(0, tl - 0.4)
			lidAt(open + fall * 90, capH * 0.35 * math.sin(math.min(u, 1) * math.pi) - fall * fall * capH * 2.5)
		end
	end)

	local model = Creatures.build(c.species, s0)
	local appearAt = STAGE
	if isAnomaly and not fast then
		appearAt = STAGE + Vector3.new(-presentH * 2.2, 0, 2) -- where the camera is not looking
	end
	local face = CFrame.Angles(0, math.rad(180 - 32), 0) -- 3/4 view
	model:PivotTo(CFrame.new(appearAt) * face)
	model.Parent = stageFolder
	Creatures.register(model, "idle")
	Creatures.aura(model, c.rarity)
	local entrance = if fast then nil else ENTRANCES[c.species]
	local emerge = not isAnomaly and not fast and not entrance
	if emerge then
		Creatures.silhouette(model, true)
	end
	model:ScaleTo(if entrance then s0 else s0 * 0.12)
	if tier == 2 then -- Uncommon: green swirl
		for k = 1, 3 do
			burst(STAGE + Vector3.new(math.cos(k * 2.1) * 3, 1 + k, math.sin(k * 2.1) * 3), Color3.fromRGB(110, 255, 120), 14, 6, 0.5, -2)
		end
	elseif tier == 3 then -- Rare: blue flash and crystals
		burst(STAGE + Vector3.new(0, presentH * 0.5, 0), Color3.fromRGB(160, 220, 255), 30, 26, 0.9, 20)
	end
	if tier <= 2 then
		stageColors(st, rarityColor:Lerp(Color3.new(0, 0, 0), 0.35), Color3.fromRGB(14, 12, 26), rarityColor, 0.6, 0.2)
	elseif tier <= 4 then
		stageColors(st, rarityColor:Lerp(Color3.new(0, 0, 0), 0.3), Color3.fromRGB(10, 8, 24), rarityColor, 0.4, 0.2)
	end
	-- the creature climbs out of the capsule growing, seen from a low angle, then gets its colours
	local riseT = if entrance then 0 elseif emerge then (if tier <= 2 then 0.5 else 0.75) else 0.42
	if entrance then
		entrance({ model = model, st = st, h = presentH, face = face, cap = stageCap, capCF = capCF, capH = capH, camDist = camDist, color = rarityColor, species = c.species })
		CameraRig.raw(camBase)
	end
	local t1 = 0
	while t1 < riseT do
		t1 += RunService.RenderStepped:Wait() * speedUp
		local u = math.min(t1 / riseT, 1)
		local grow = if emerge then 1 - (1 - u) ^ 3 else easeOutBack(u)
		model:ScaleTo(math.max(s0 * 0.12, s0 * grow))
		if emerge then
			local y = capH * 0.55 * (1 - u) ^ 2
			model:PivotTo(CFrame.new(appearAt + Vector3.new(0, y, 0)) * face)
			local hh = presentH * grow
			CameraRig.raw(CFrame.lookAt(STAGE + Vector3.new(presentH * 0.5, 0.8, camDist * (0.7 + 0.3 * u)), STAGE + Vector3.new(0, math.max(hh, capH) * 0.55, 0)))
		end
		-- the capsule base sinks into the floor as the creature leaves it
		stageCap:PivotTo(capCF * CFrame.new(0, -capH * u * 0.9, 0))
	end
	stageCap:Destroy()
	if emerge then
		Creatures.silhouette(model, false)
		flash(rarityColor, 0.3)
		burst(STAGE + Vector3.new(0, presentH * 0.5, 0), rarityColor:Lerp(Color3.new(1, 1, 1), 0.4), 24 + tier * 6, 14, 0.6)
		CameraRig.raw(camBase)
	end
	model:ScaleTo(s0)
	renderName(1)
	nameL.TextColor3 = rarityColor:Lerp(Color3.new(1, 1, 1), 0.25)
	UI.punch(nameL, 0.35)
	-- rarity stamp
	local stamp = slam(T("rarity_" .. c.rarity) .. "!", rarityColor, 0.3, if tier >= 5 then 110 else 84, true, 1.2)
	stamp.ZIndex = 72
	if result.creature.pity then
		slam(T("pity_hit"), UI.GOLD, 0.42, 48, false, 1.2)
	end
	if isAnomaly and not skipping and not quick then
		-- the camera turns to find it
		local t2 = 0
		local from = camBase
		local to = CFrame.lookAt(STAGE + Vector3.new(-presentH * 1.2, presentH * 0.55, camDist * 0.9), appearAt + Vector3.new(0, presentH * 0.45, 0))
		while t2 < 0.9 do
			t2 += RunService.RenderStepped:Wait() * speedUp
			local u = math.min(t2 / 0.9, 1)
			CameraRig.raw(from:Lerp(to, 1 - (1 - u) ^ 3))
		end
		camBase = to
	elseif tier == 4 and not skipping and not quick then
		-- Epic: violet lightning and a 90° orbit with a zoom
		stageColors(st, Color3.fromRGB(90, 30, 150), Color3.fromRGB(14, 6, 30), Color3.fromRGB(200, 120, 255), 0.35)
		local t2 = 0
		while t2 < 1.2 and not skipping do
			t2 += RunService.RenderStepped:Wait() * speedUp
			local u = math.min(t2 / 1.2, 1)
			local a = math.rad(lerp(-60, 0, 1 - (1 - u) ^ 3))
			local d = camDist * lerp(0.75, 1, u)
			CameraRig.raw(CFrame.lookAt(STAGE + Vector3.new(math.sin(a) * d, presentH * 0.55, math.cos(a) * d), STAGE + Vector3.new(0, presentH * 0.48, 0)))
			if math.random() < 0.08 then
				local bolt = part(Vector3.new(0.3, 30, 0.3), Color3.fromRGB(220, 160, 255), CFrame.new(STAGE + Vector3.new(math.random(-12, 12), 15, -8)) * CFrame.Angles(0, 0, math.rad(math.random(-20, 20))))
				task.delay(0.08, function()
					bolt:Destroy()
				end)
			end
		end
		CameraRig.raw(camBase)
	else
		CameraRig.raw(camBase)
	end
	if tier >= 3 then
		Creatures.setMode(model, "roar")
		Audio.play("creature_roar", { pitch = math.clamp(1.6 - baseH * 0.08, 0.6, 1.5) * Creatures.voice(c.species), volume = 0.7 })
	end
	if tier >= 5 and not skipping and not quick then
		-- Legendary+: golden sparks raining and a long beam
		for _ = 1, 3 do
			burst(STAGE + Vector3.new(math.random(-6, 6), presentH + 4, math.random(-4, 2)), if tier == 5 then UI.GOLD else rarityColor, 36, 22, 1, 10)
			wait(0.22)
		end
	end
	wait(if tier >= 3 then 0.7 else 0.25)
	Creatures.setMode(model, "idle")

	-- ---------- 4) size steps
	local scaleNow = s0
	if c.size ~= "Normal" then
		local maxShow = s0 * 2.6 -- the camera pulls back for the rest; the real size is in the text
		local finalShow = math.min(s0 * c.scale, maxShow)
		local list = {}
		for _, sid in SIZE_STEPS do
			table.insert(list, sid)
			if sid == c.size then
				break
			end
		end
		for k, sid in list do
			if skipping then
				break
			end
			local targetShow = s0 + (finalShow - s0) * (k / #list)
			slam(T("size_" .. sid) .. "!", SIZE_COLORS[sid], 0.62, 70 + k * 10, k % 2 == 1, 0.55)
			Audio.play("size_step", { pitch = 1.15 - k * 0.08 })
			CameraRig.shake(0.3 + k * 0.15, 0.3)
			ring(STAGE + Vector3.new(0, 0.5, 0), SIZE_COLORS[sid], 6, 50 + k * 10, 0.5)
			local from = scaleNow
			local tt = 0
			while tt < 0.4 do
				tt += RunService.RenderStepped:Wait() * speedUp
				local u = math.min(tt / 0.4, 1)
				local sc = from + (targetShow - from) * easeOutBack(u)
				model:ScaleTo(sc)
				local hh = presentH * sc / s0
				CameraRig.raw(CFrame.lookAt(STAGE + Vector3.new(0, hh * 0.55, hh * 2.0 + 5), STAGE + Vector3.new(0, hh * 0.46, 0)))
			end
			scaleNow = targetShow
			odds.Text = T("one_in", { n = Loc.group(c.oneIn) })
			wait(0.25)
		end
		model:ScaleTo(finalShow)
		scaleNow = finalShow
		local hh = presentH * finalShow / s0
		camBase = CFrame.lookAt(STAGE + Vector3.new(0, hh * 0.55, hh * 2.0 + 5), STAGE + Vector3.new(0, hh * 0.46, 0))
		CameraRig.raw(camBase)
	end

	-- ---------- 5) mutation roulette
	if c.mutation ~= "None" then
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 0.35
		hl.OutlineTransparency = 0
		hl.Parent = model
		local cycle = { "Aureate", "Echo", "Inverted", "Prism", "Rift" }
		local spins = if skipping then 0 else 14
		local idx = math.random(1, #cycle)
		for k = 1, spins do
			idx = idx % #cycle + 1
			local mc = MUT_COLORS[cycle[idx]]
			hl.FillColor = mc
			hl.OutlineColor = mc
			Audio.play("mutation_spin", { pitch = 1 + k * 0.02 })
			wait(0.05 + k * 0.018)
		end
		hl:Destroy()
		Creatures.applyMutation(model, c.mutation)
		Audio.play("mutation_land")
		flash(MUT_COLORS[c.mutation] or Color3.new(1, 1, 1), 0.4)
		burst(STAGE + Vector3.new(0, presentH * scaleNow / s0 * 0.5, 0), MUT_COLORS[c.mutation] or Color3.new(1, 1, 1), 50, 18, 0.9)
		slam(T("mut_" .. c.mutation) .. " ×" .. tostring(c.mutationMult), MUT_COLORS[c.mutation] or UI.GOLD, 0.5, 80, false, 1)
		wait(0.6)
	end

	-- ---------- 5b) scale: your avatar beside the big ones, filmed from its feet looking up
	local hNow = presentH * scaleNow / s0
	local metres = c.metres or 0
	local avatar: Model? = nil
	if metres >= 3 and not quick then
		avatar = avatarDouble(math.max(hNow * 1.8 / metres, 0.35))
	end
	if avatar then
		local aPos = STAGE + Vector3.new(hNow * 0.55 + 1.2, 0, hNow * 0.3 + 1.6)
		local _, aSize = avatar:GetBoundingBox()
		avatar:PivotTo(CFrame.lookAt(aPos + Vector3.new(0, aSize.Y / 2, 0), aPos + Vector3.new(0, aSize.Y / 2, 0) + Vector3.new(0.4, 0, 1)))
		avatar.Parent = stageFolder
		local tag = Instance.new("BillboardGui")
		tag.Size = UDim2.fromOffset(120, 40)
		tag.StudsOffsetWorldSpace = Vector3.new(0, aSize.Y / 2 + 0.8, 0)
		tag.AlwaysOnTop = true
		tag.Adornee = avatar.PrimaryPart or avatar:FindFirstChildWhichIsA("BasePart")
		tag.Parent = avatar
		local tl = Instance.new("TextLabel")
		tl.BackgroundTransparency = 1
		tl.Size = UDim2.fromScale(1, 1)
		tl.Font = UI.TITLE
		tl.TextScaled = true
		tl.TextColor3 = Color3.new(1, 1, 1)
		tl.TextStrokeTransparency = 0
		tl.Text = T("you")
		tl.Parent = tag
		if not skipping then
			if metres >= 6 then
				Creatures.setMode(model, "roar")
				Audio.play("creature_roar", { pitch = 0.55 * Creatures.voice(c.species), volume = 0.8 })
				burst(STAGE + Vector3.new(0, 0.5, 0), Color3.fromRGB(220, 210, 190), 30, 14, 1.2, -4)
			end
			local ts = 0
			local look = STAGE + Vector3.new(0, hNow * 0.72, 0)
			while ts < 1.6 and not skipping do
				ts += RunService.RenderStepped:Wait() * speedUp
				local u = math.min(ts / 1.6, 1)
				local from = aPos + Vector3.new(2.2, 0.5, 4.5)
				local to = aPos + Vector3.new(4.5, 1.2, 9)
				CameraRig.raw(CFrame.lookAt(from:Lerp(to, u * u * (3 - 2 * u)), look))
			end
			Creatures.setMode(model, "idle")
		end
	end

	-- ---------- 6) result
	skipping = false
	skipBtn:Destroy()
	Cinematic.bars(false, 0.3)
	-- the camera sweeps around the creature behind the card (a full slow orbit for Legendary+)
	local orbiting = true
	task.spawn(function()
		local t0 = os.clock()
		local center = STAGE + Vector3.new(if avatar then hNow * 0.25 else 0, 0, 0)
		local dist = hNow * 2.0 + 5 + (if avatar then 2 else 0)
		while orbiting and model.Parent do
			local tt = os.clock() - t0
			local a = if tier >= 5 then math.rad(-32) + tt * 0.3 else math.rad(-20) + math.sin(tt * 0.35) * 0.5
			CameraRig.raw(CFrame.lookAt(center + Vector3.new(math.sin(a) * dist, hNow * 0.58, math.cos(a) * dist), center + Vector3.new(0, hNow * 0.32, 0)))
			RunService.RenderStepped:Wait()
		end
	end)
	-- the creature shows its personality behind the result card (its signature action)
	if Creatures.actLength(c.species) > 0 then
		Creatures.setMode(model, "act")
		task.delay(Creatures.actLength(c.species), function()
			if model.Parent then
				Creatures.setMode(model, "idle")
			end
		end)
	end
	word.Text = ""
	nameL.Visible = false
	local panel = Instance.new("Frame")
	panel.BackgroundTransparency = 1
	panel.Size = UDim2.fromScale(1, 1)
	panel.ZIndex = 62
	panel.Parent = canvas
	-- result card: NAME (rarity colour) / RARITY · SIZE / +Ether/s (green) / height
	local y0 = 0.68
	-- the text always sits on a dark fade so bright stages never wash it out
	local shade = UI.frame(panel, { size = UDim2.fromScale(1, 1 - (y0 - 0.16)), pos = UDim2.fromScale(0, y0 - 0.16), color = Color3.fromRGB(8, 6, 18), round = false, stroke = false, z = 62 })
	local sg = Instance.new("UIGradient")
	sg.Rotation = 90
	sg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.45), NumberSequenceKeypoint.new(1, 0.25) })
	sg.Parent = shade
	if c.mutation ~= "None" then
		UI.text(panel, { text = T("mut_" .. c.mutation), font = UI.TITLE, size = UDim2.fromOffset(600, 44), pos = UDim2.new(0.5, 0, y0 - 0.1, 0), anchor = Vector2.new(0.5, 0.5), color = MUT_COLORS[c.mutation] or UI.GOLD, max = 44, strokeSize = 5, z = 63 })
	end
	local big = UI.text(panel, { text = c.species, font = UI.TITLE, size = UDim2.fromOffset(1100, 100), pos = UDim2.new(0.5, 0, y0, 0), anchor = Vector2.new(0.5, 0.5), color = rarityColor:Lerp(Color3.new(1, 1, 1), 0.15), max = 100, strokeSize = 8, z = 63 })
	UI.pop(big, 0.5)
	local line2 = T("rarity_" .. c.rarity) .. (if c.size ~= "Normal" then " · " .. T("size_" .. c.size) else "")
	UI.text(panel, { text = line2, font = UI.TITLE, size = UDim2.fromOffset(900, 46), pos = UDim2.new(0.5, 0, y0 + 0.085, 0), anchor = Vector2.new(0.5, 0.5), max = 46, strokeSize = 5, z = 63 })
	local inc = UI.text(panel, {
		text = T("income_card", { v = Loc.short(c.income) }),
		font = UI.TITLE,
		size = UDim2.fromOffset(900, 52),
		pos = UDim2.new(0.5, 0, y0 + 0.155, 0),
		anchor = Vector2.new(0.5, 0.5),
		color = Color3.fromRGB(120, 255, 120),
		max = 52,
		strokeSize = 6,
		z = 63,
	})
	UI.pop(inc, 0.6)
	UI.text(panel, {
		text = T("height", { v = Loc.decimal(c.metres, 1) }),
		size = UDim2.fromOffset(600, 30),
		pos = UDim2.new(0.5, 0, y0 + 0.215, 0),
		anchor = Vector2.new(0.5, 0.5),
		max = 28,
		strokeSize = 4,
		z = 63,
	})
	if c.isNew then
		local nb = UI.frame(panel, { size = UDim2.fromOffset(250, 56), pos = UDim2.new(0.5, 330, y0 - 0.09, 0), anchor = Vector2.new(0.5, 0.5), color = UI.GOLD, radius = 28, strokeSize = 4, z = 64 })
		nb.Rotation = 8
		UI.icon(nb, "star", { size = UDim2.fromOffset(44, 44), pos = UDim2.new(0, 8, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 65 })
		UI.text(nb, { text = T("new_discovery"), font = UI.TITLE, size = UDim2.new(1, -64, 1, -12), pos = UDim2.fromOffset(54, 6), max = 32, z = 65 })
		UI.pop(nb, 0.2)
		Audio.play("achievement", { volume = 0.6 })
	end
	odds.TextColor3 = rarityColor:Lerp(Color3.new(1, 1, 1), 0.3)
	UI.punch(odds, 0.3)
	local cont = UI.button(panel, {
		text = T("btn_continue"),
		size = UDim2.fromOffset(340, 84),
		pos = UDim2.new(0.5, 0, 1, -40),
		anchor = Vector2.new(0.5, 1),
		color = UI.GREEN,
		z = 66,
		onClick = function()
			skipping = true
		end,
	})
	UI.shine(cont, 1.6)
	-- the card stays until the player presses Continue (repeats close on their own; AFK safety at 20 s)
	speedUp = 1
	atCard = true
	wait(if quick then 0.6 elseif tier <= 2 then 7 else 20)
	skipping = false
	tapConn:Disconnect()

	-- ---------- 7) a beam sends it home
	orbiting = false
	Audio.play("beam_send")
	local hFinal = presentH * scaleNow / s0
	local beam = part(Vector3.new(hFinal * 0.9 + 2, 400, hFinal * 0.9 + 2), rarityColor:Lerp(Color3.new(1, 1, 1), 0.5), CFrame.new(STAGE + Vector3.new(0, 200, 0)))
	beam.Transparency = 0.4
	UI.tween(beam, 0.6, { Size = Vector3.new(0.2, 400, 0.2), Transparency = 1 })
	local fromScale = model:GetScale()
	local fromPivot = model:GetPivot()
	local t3 = 0
	while t3 < 0.4 do
		t3 += RunService.RenderStepped:Wait()
		local u = math.min(t3 / 0.4, 1)
		model:ScaleTo(math.max(0.02, fromScale * (1 - u)))
		model:PivotTo(fromPivot + Vector3.new(0, u * u * hFinal * 3, 0))
	end
	if not result.showcase then -- the Studio showcase plays reveals without adding anything
		local storedKey = if result.stored == "placed" then "sent_plot" elseif result.stored == "released" then "sent_released" else "sent_storage"
		Hud.toast(T(storedKey, { creature = c.species }), 3)
	end
	local fade = overlayFrame(Color3.new(0, 0, 0), 1, 79)
	UI.tween(fade, 0.2, { BackgroundTransparency = 0 })
	task.wait(0.22)
	model:Destroy()
	panel:Destroy()
	top:Destroy()
	destroyStage(st)
	local cc = Lighting:FindFirstChild("RevealGrade")
	if cc then
		cc:Destroy()
	end
	CameraRig.setFov(70)
	Cinematic.bars(false)
	Cinematic.grade("neutral", 0.3)
	Hud.setHidden(false)
	UI.tween(fade, 0.3, { BackgroundTransparency = 1 })
	task.delay(0.35, function()
		fade:Destroy()
	end)
	if cueLen > 0 then
		Audio.unduck(1.5)
	else
		Audio.unduck(0.6)
	end
	speedUp = 1
end

return Reveal

-- Cinematic toolkit (v0.4.2): one set of camera shots, a shot director, slow motion, letterbox
-- bars, colour grades, rumble and dust, shared by the launch, the flight, the impact and the
-- reveal. Everything is data-driven by the subject's size and the dimension theme, so the same
-- code frames a 1 m Chomplet and a 9 m Volcanorex, in any of the six dimensions.
-- Respects Settings: Cinematic effects (bars, grades, slow motion) and Reduce flashes / Shake.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)

local CameraRig = require(script.Parent.CameraRig)
local Graphics = require(script.Parent.Graphics)
local UI = require(script.Parent.UI)

local Cinematic = {}

-- ---------------------------------------------------------------- time scale (slow motion)
-- Sequences multiply their frame time by Cinematic.scale; slowmo() eases it back to 1.
Cinematic.scale = 1
local slowToken = 0
function Cinematic.slowmo(scale: number, seconds: number, recover: number?)
	if not UI.cinematic then
		scale = math.max(scale, 0.6) -- effects off: only a light hit-stop
	end
	slowToken += 1
	local my = slowToken
	Cinematic.scale = scale
	task.delay(seconds, function()
		if my ~= slowToken then
			return
		end
		local r = recover or 0.25
		local t = 0
		while t < r and my == slowToken do
			t += task.wait()
			Cinematic.scale = scale + (1 - scale) * math.min(t / r, 1)
		end
		if my == slowToken then
			Cinematic.scale = 1
		end
	end)
end

function Cinematic.resetTime()
	slowToken += 1
	Cinematic.scale = 1
end

-- ---------------------------------------------------------------- letterbox bars
local bars: { Frame } = {}
local function ensureBars()
	if #bars == 2 and bars[1].Parent then
		return
	end
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "CinemaBars"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 40 -- over the world, under the reveal cards and the HUD text
	gui.Parent = pg
	bars = {}
	for i = 1, 2 do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.new(0, 0, 0)
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.new(0, if i == 1 then 0 else 1)
		f.Position = UDim2.fromScale(0, if i == 1 then 0 else 1)
		f.Size = UDim2.fromScale(1, 0)
		f.Parent = gui
		bars[i] = f
	end
end

function Cinematic.bars(on: boolean, seconds: number?)
	if on and not UI.cinematic then
		return
	end
	ensureBars()
	for _, f in bars do
		TweenService:Create(f, TweenInfo.new(seconds or 0.35, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, if on then 0.085 else 0) }):Play()
	end
end

-- ---------------------------------------------------------------- colour grades
-- Small, stylised shifts: never towards white (no overexposure), always readable.
Cinematic.GRADES = {
	neutral = { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) },
	launch = { Brightness = 0, Contrast = 0.12, Saturation = 0.18, TintColor = Color3.fromRGB(255, 244, 230) },
	flight = { Brightness = 0, Contrast = 0.08, Saturation = 0.22, TintColor = Color3.new(1, 1, 1) },
	slow = { Brightness = -0.02, Contrast = 0.18, Saturation = -0.15, TintColor = Color3.fromRGB(232, 238, 255) },
	impact = { Brightness = 0, Contrast = 0.22, Saturation = 0.3, TintColor = Color3.fromRGB(255, 236, 220) },
	warm = { Brightness = 0, Contrast = 0.1, Saturation = 0.2, TintColor = Color3.fromRGB(255, 236, 214) },
	legendary = { Brightness = 0, Contrast = 0.15, Saturation = 0.3, TintColor = Color3.fromRGB(255, 238, 200) },
	mythic = { Brightness = 0, Contrast = 0.22, Saturation = 0.25, TintColor = Color3.fromRGB(255, 220, 240) },
	anomaly = { Brightness = 0, Contrast = 0.22, Saturation = -0.2, TintColor = Color3.fromRGB(210, 255, 245) },
}

local function gradeEffect(): ColorCorrectionEffect
	local cc = Lighting:FindFirstChild("CinemaGrade") :: ColorCorrectionEffect?
	if not cc then
		local n = Instance.new("ColorCorrectionEffect")
		n.Name = "CinemaGrade"
		n.Parent = Lighting
		cc = n
	end
	return cc :: ColorCorrectionEffect
end

function Cinematic.grade(name: string, seconds: number?)
	local g = Cinematic.GRADES[name] or Cinematic.GRADES.neutral
	if not UI.cinematic then
		g = Cinematic.GRADES.neutral
	end
	TweenService:Create(gradeEffect(), TweenInfo.new(seconds or 0.3, Enum.EasingStyle.Quad), g):Play()
end

-- ---------------------------------------------------------------- dimension themes
-- One entry per dimension: colours of the reveal stage and the impact, the props that dress the
-- scene (cloned from the world when they exist) and the grade. Only Primordial Isle is playable;
-- the others are ready for their worlds without new code.
Cinematic.DIMENSIONS = {
	PrimordialIsle = {
		ground = Color3.fromRGB(86, 168, 72),
		soil = Color3.fromRGB(150, 98, 56),
		rock = Color3.fromRGB(120, 112, 104),
		sky = { Color3.fromRGB(110, 200, 255), Color3.fromRGB(40, 36, 70) },
		accent = Color3.fromRGB(255, 176, 46),
		scenery = { "Araucaria22", "Palm11", "Jungle14a", "Broadleaf1", "Cycad1", "Mossy3", "Bush1", "Fern1" },
		grade = "warm",
	},
	BuccaneerSeas = {
		ground = Color3.fromRGB(232, 206, 140),
		soil = Color3.fromRGB(190, 150, 90),
		rock = Color3.fromRGB(110, 120, 130),
		sky = { Color3.fromRGB(90, 190, 240), Color3.fromRGB(20, 50, 90) },
		accent = Color3.fromRGB(57, 200, 255),
		scenery = { "Palm11", "Driftwood", "Shipwreck" },
		grade = "flight",
	},
	Dragonhold = {
		ground = Color3.fromRGB(90, 80, 84),
		soil = Color3.fromRGB(70, 50, 46),
		rock = Color3.fromRGB(60, 56, 60),
		sky = { Color3.fromRGB(255, 120, 70), Color3.fromRGB(40, 16, 20) },
		accent = Color3.fromRGB(255, 80, 60),
		scenery = { "Charred1", "Charred2", "Basalt3" },
		grade = "impact",
	},
	PharaohsCurse = {
		ground = Color3.fromRGB(236, 196, 120),
		soil = Color3.fromRGB(200, 150, 80),
		rock = Color3.fromRGB(180, 150, 100),
		sky = { Color3.fromRGB(255, 200, 120), Color3.fromRGB(70, 40, 30) },
		accent = Color3.fromRGB(255, 200, 60),
		scenery = {},
		grade = "warm",
	},
	OlympusHeights = {
		ground = Color3.fromRGB(235, 240, 250),
		soil = Color3.fromRGB(200, 205, 220),
		rock = Color3.fromRGB(170, 180, 200),
		sky = { Color3.fromRGB(170, 210, 255), Color3.fromRGB(60, 70, 120) },
		accent = Color3.fromRGB(255, 230, 140),
		scenery = {},
		grade = "legendary",
	},
	StarfallVoid = {
		ground = Color3.fromRGB(60, 40, 110),
		soil = Color3.fromRGB(40, 26, 80),
		rock = Color3.fromRGB(90, 70, 150),
		sky = { Color3.fromRGB(120, 70, 230), Color3.fromRGB(10, 6, 30) },
		accent = Color3.fromRGB(190, 120, 255),
		scenery = { "Crystals8", "CrystalsCyan" },
		grade = "mythic",
	},
}

function Cinematic.theme(dimId: string?)
	return Cinematic.DIMENSIONS[dimId or Config.Dimension.id] or Cinematic.DIMENSIONS.PrimordialIsle
end

-- ---------------------------------------------------------------- shots
-- Every shot is a pure function of the subject (position, forward direction, size) and time, so
-- the director can blend or cut between them. size = the subject's height in studs.
local UP = Vector3.new(0, 1, 0)

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

local SHOTS = {}
-- behind and above, looking ahead along the path
function SHOTS.chase(p: Vector3, fwd: Vector3, size: number, _t: number)
	local f = flat(fwd)
	return p - f * (size * 3 + 14) + UP * (size + 5), p + f * 16
end
-- tracking from the side at the subject's height
function SHOTS.side(p: Vector3, fwd: Vector3, size: number, t: number)
	local f = flat(fwd)
	local r = f:Cross(UP)
	return p + r * (size * 3 + 16) - f * 4 + UP * (size * 0.6 + 2 + math.sin(t * 0.8)), p + f * 6
end
-- ahead of the subject, low: it rushes towards and past the lens
function SHOTS.flyby(p: Vector3, fwd: Vector3, size: number, t: number)
	local f = flat(fwd)
	local r = f:Cross(UP)
	return p + f * (size * 2 + 26 - t * 30) + r * (size + 5) - UP * 2, p
end
-- straight down from above, rolling slowly
function SHOTS.top(p: Vector3, fwd: Vector3, size: number, _t: number)
	local f = flat(fwd)
	return p + UP * (size * 4 + 26) - f * 6, p + f * 4
end
-- low angle near the ground, looking up at the subject (heroic, makes things feel big)
function SHOTS.low(p: Vector3, fwd: Vector3, size: number, t: number)
	local f = flat(fwd)
	local r = f:Cross(UP)
	local a = 0.6 + t * 0.12
	local off = (r * math.cos(a) + f * math.sin(a)) * (size * 1.8 + 6)
	return p + off + UP * 0.6, p + UP * size * 0.65
end
-- orbit around the subject
function SHOTS.orbit(p: Vector3, _fwd: Vector3, size: number, t: number)
	local a = t * 0.45
	local d = size * 2.3 + 6
	return p + Vector3.new(math.sin(a) * d, size * 0.55 + 1.5, math.cos(a) * d), p + UP * size * 0.45
end
-- close-up at the subject's head height (front 3/4)
function SHOTS.closeup(p: Vector3, fwd: Vector3, size: number, t: number)
	local f = flat(fwd)
	local r = f:Cross(UP)
	return p + f * (size * 0.9 + 2.5) + r * (size * 0.5 + 1) + UP * (size * 0.85 + math.sin(t) * 0.1), p + UP * size * 0.75
end
-- over the right shoulder
function SHOTS.shoulder(p: Vector3, fwd: Vector3, size: number, _t: number)
	local f = flat(fwd)
	local r = f:Cross(UP)
	return p - f * (size * 1.4 + 6) + r * (size * 0.5 + 2.5) + UP * (size * 0.9 + 1.5), p + f * 30 + UP * size * 0.6
end
Cinematic.SHOTS = SHOTS

function Cinematic.frame(kind: string, p: Vector3, fwd: Vector3, size: number, t: number): CFrame
	local fn = SHOTS[kind] or SHOTS.chase
	local pos, focus = fn(p, fwd, size, t)
	return CFrame.lookAt(pos, focus)
end

-- ---------------------------------------------------------------- director
-- A shot list played in order (looping if asked). A shot either cuts (hard cut) or whips: the
-- previous shot keeps tracking the subject while it blends into the new one, so even a subject
-- moving at 200 studs/s never leaves the frame during a transition.
export type Shot = { kind: string, seconds: number, cut: boolean? }
local function smooth(u: number): number
	return u * u * (3 - 2 * u)
end
function Cinematic.director(shots: { Shot }, loop: boolean?, blend: number?)
	local calm = shots[1] and shots[1].kind or "chase"
	for _, s in shots do
		if s.kind == "chase" then
			calm = "chase"
		end
	end
	local d = { shots = shots, i = 1, t = 0, loop = loop == true, prev = nil :: string?, prevT = 0, blend = blend or 0.6 }
	function d.update(_self, dt: number, p: Vector3, fwd: Vector3, size: number): string
		if not UI.cinematic then
			-- cinematic effects off: one steady camera, no cuts or swings
			d.t += dt
			CameraRig.raw(Cinematic.frame(calm, p, fwd, size, d.t))
			return calm
		end
		local s = d.shots[d.i]
		if not s then
			return ""
		end
		d.t += dt
		d.prevT += dt
		if d.t > s.seconds and (d.loop or d.i < #d.shots) then
			d.prev = s.kind
			d.prevT = d.t
			d.t = 0
			d.i = if d.i >= #d.shots then 1 else d.i + 1
			s = d.shots[d.i]
			if s.cut then
				d.prev = nil
			end
		end
		local cf = Cinematic.frame(s.kind, p, fwd, size, d.t)
		if d.prev and d.t < d.blend then
			local from = Cinematic.frame(d.prev, p, fwd, size, d.prevT)
			cf = from:Lerp(cf, smooth(d.t / d.blend))
		end
		CameraRig.raw(cf)
		return s.kind
	end
	function d.set(_self, list: { Shot }, keepBlend: boolean?)
		local cur = d.shots[d.i]
		d.prev = if keepBlend and cur then cur.kind else nil
		d.prevT = d.t
		d.shots, d.i, d.t = list, 1, 0
	end
	return d
end

-- ---------------------------------------------------------------- rumble and dust
-- Distance-attenuated camera shake: footfalls of colossal creatures, impacts, stomps.
function Cinematic.rumble(pos: Vector3, strength: number, seconds: number?)
	local cam = workspace.CurrentCamera
	local d = (cam.CFrame.Position - pos).Magnitude
	local k = strength / (1 + (d / 30) ^ 2)
	if k > 0.05 then
		CameraRig.shake(k, seconds or 0.25)
	end
end

local dustHost: Part? = nil
local function ensureDust(): Part
	if dustHost and dustHost.Parent then
		return dustHost
	end
	local p = Instance.new("Part")
	p.Name = "CinemaDust"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Name = "Dust"
	e.Rate = 0
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Speed = NumberRange.new(4, 9)
	e.SpreadAngle = Vector2.new(80, 15)
	e.Drag = 4
	e.Acceleration = Vector3.new(0, 2, 0)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3) })
	e.Parent = p
	dustHost = p
	return p
end

-- One puff of dust (pooled emitter, no new instances per puff).
function Cinematic.dust(pos: Vector3, color: Color3, count: number, size: number?)
	if not Graphics.particles then
		return
	end
	local host = ensureDust()
	host.CFrame = CFrame.new(pos)
	local e = host:FindFirstChild("Dust") :: ParticleEmitter
	e.Color = ColorSequence.new(color)
	local s = size or 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s), NumberSequenceKeypoint.new(1, s * 3) })
	e:Emit(count)
end

return Cinematic

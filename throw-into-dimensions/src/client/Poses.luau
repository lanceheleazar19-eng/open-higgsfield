-- Avatar poses for EVERY character in the server, driven by replicated attributes on the Player:
--   Training = "pullup" | "kettlebell" | "squat" | "press"  (+ TrainT0, RepAt)
--   Pose     = "ready" | "charge" | "throw" | "flex"        (+ PoseT, local ChargeP)
-- Each client writes Motor6D.Transform in PreSimulation, blended over what the Animator produced
-- this frame, so the default walk/idle animations come back smoothly when a pose ends.
-- R15 is fully posed; R6 gets the same poses on its four limbs.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Poses = {}

type Angles = { number }
type Pose = { [string]: any }

local function rad3(a: Angles?): CFrame
	if not a then
		return CFrame.identity
	end
	return CFrame.Angles(math.rad(a[1] or 0), math.rad(a[2] or 0), math.rad(a[3] or 0))
end

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

-- 0..1..0 lift for a rep that happened `s` seconds ago (v0.3: explosive up, a held top with a small
-- overshoot so the effort reads, then a controlled way down)
local function repLift(s: number): number
	if s < 0 then
		return 0
	elseif s < 0.16 then
		local u = s / 0.16
		return 1 - (1 - u) ^ 3
	elseif s < 0.3 then
		return 1 + math.sin((s - 0.16) / 0.14 * math.pi) * 0.06
	elseif s < 0.75 then
		local u = (s - 0.3) / 0.45
		return 1 - u * u * (3 - 2 * u)
	end
	return 0
end

-- Each pose returns joint angles in degrees: rs/ls shoulders, re/le elbows, rh/lh hips, rk/lk knees,
-- waist, neck, and lift (studs the body rises above the root).
local POSES = {}

function POSES.pullup(lift: number, t: number): Pose
	-- dead hang breathes and swings a little; the pull tucks the knees (a small kip), the chin clears
	-- the bar at the top, the legs extend again on the way down
	local hang = math.clamp(1 - lift * 3, 0, 1)
	local swing = math.sin(t * 1.6) * 6 * hang
	local kip = math.sin(math.pi * math.clamp(lift, 0, 1)) * 22
	local breathe = math.sin(t * 2.4) * 2 * hang
	return {
		rs = { lerp(176, 146, lift), 0, lerp(-6, -26, lift) },
		ls = { lerp(176, 146, lift), 0, lerp(6, 26, lift) },
		re = { lerp(-3, -110, lift), 0, 0 },
		le = { lerp(-3, -110, lift), 0, 0 },
		rh = { lerp(-4, 30, lift) + kip * 0.6 + swing, 0, 0 },
		lh = { lerp(-4, 30, lift) + kip * 0.6 + swing, 0, 0 },
		rk = { lerp(-10, -55, lift) - kip, 0, 0 },
		lk = { lerp(-14, -65, lift) - kip, 0, 0 },
		waist = { breathe - swing * 0.4 + lift * 6, 0, 0 },
		neck = { lerp(-10, 18, lift), 0, 0 },
		lift = lift * 2.1,
	}
end

function POSES.kettlebell(lift: number, t: number): Pose
	-- swing: hinge at the bottom, arms forward at the top
	local hinge = 1 - lift
	return {
		rs = { lerp(-10, 85, lift), 0, -6 },
		ls = { lerp(-10, 85, lift), 0, 6 },
		re = { -8, 0, 0 },
		le = { -8, 0, 0 },
		rh = { lerp(-55, -5, lift), 0, 6 },
		lh = { lerp(-55, -5, lift), 0, -6 },
		rk = { lerp(-40, -4, lift), 0, 0 },
		lk = { lerp(-40, -4, lift), 0, 0 },
		waist = { lerp(38, 0, lift) + math.sin(t * 2) * 1.5, 0, 0 },
		neck = { lerp(-25, 0, lift), 0, 0 },
		lift = -hinge * 0.9,
	}
end

function POSES.squat(lift: number, t: number): Pose
	local down = 1 - lift
	return {
		rs = { 150, 0, -25 },
		ls = { 150, 0, 25 },
		re = { -110, 0, 0 },
		le = { -110, 0, 0 },
		rh = { lerp(-85, -5, lift), 0, 8 },
		lh = { lerp(-85, -5, lift), 0, -8 },
		rk = { lerp(-100, -5, lift), 0, 0 },
		lk = { lerp(-100, -5, lift), 0, 0 },
		waist = { lerp(18, 0, lift) + math.sin(t * 2) * 1, 0, 0 },
		lift = -down * 1.6,
	}
end

function POSES.press(lift: number, _t: number): Pose
	return {
		rs = { lerp(95, 170, lift), 0, lerp(-55, -10, lift) },
		ls = { lerp(95, 170, lift), 0, lerp(55, 10, lift) },
		re = { lerp(-120, -5, lift), 0, 0 },
		le = { lerp(-120, -5, lift), 0, 0 },
		rh = { -8, 0, 10 },
		lh = { -8, 0, -10 },
		rk = { -14, 0, 0 },
		lk = { -14, 0, 0 },
		neck = { -10, 0, 0 },
		lift = 0,
	}
end

-- v0.4.1: standing in the Throw Zone, the capsule held at the chest with both hands, breathing
function POSES.ready(_u: number, t: number): Pose
	local breathe = math.sin(t * 2.2)
	return {
		rs = { 62 + breathe * 3, 0, 22 },
		ls = { 62 + breathe * 3, 0, -22 },
		re = { -62, 0, 0 },
		le = { -62, 0, 0 },
		rh = { 4, 0, 6 },
		lh = { -4, 0, -6 },
		rk = { -6, 0, 0 },
		lk = { -6, 0, 0 },
		waist = { 2 + breathe, 0, 0 },
		neck = { -4, 0, 0 },
		lift = -0.05 + breathe * 0.03,
	}
end

-- wind-up that deepens with the power (u = power 0..1): the throwing arm goes back, the torso
-- coils, the back leg loads and the body sinks; at high power everything trembles with effort
function POSES.charge(u: number, t: number): Pose
	local p = math.clamp(u, 0, 1)
	local shake = math.sin(t * 40) * (0.5 + p * 2.5)
	return {
		rs = { lerp(30, -95, p) + shake, 0, lerp(10, -30, p) },
		ls = { lerp(55, 75, p), 0, lerp(-10, 30, p) },
		re = { lerp(-70, -55, p), 0, 0 },
		le = { lerp(-50, -15, p), 0, 0 },
		rh = { lerp(0, 24, p), 0, lerp(6, 16, p) },
		lh = { lerp(0, -34, p), 0, lerp(-6, -16, p) },
		rk = { lerp(-8, -42, p), 0, 0 },
		lk = { lerp(-8, -22, p), 0, 0 },
		waist = { lerp(0, -10, p), lerp(6, 40, p) + shake * 0.4, 0 },
		neck = { 0, lerp(-6, -34, p), 0 },
		lift = -0.1 - p * 0.55,
	}
end

function POSES.throw(u: number, _t: number): Pose
	-- u: 0 -> 1 over the throw: an explosive forward swing driven from the legs and hips, the back
	-- foot pushes, the torso uncoils past the target, then a follow-through and recovery
	local swing = math.min(u / 0.24, 1)
	local e = 1 - (1 - swing) ^ 3
	local rec = math.clamp((u - 0.55) / 0.45, 0, 1)
	local k = e * (1 - rec * 0.6)
	return {
		rs = { lerp(-95, 135, k), 0, lerp(-30, -6, k) },
		ls = { lerp(75, -40, k), 0, lerp(30, 12, k) },
		re = { lerp(-55, -8, k), 0, 0 },
		le = { lerp(-15, -40, k), 0, 0 },
		rh = { lerp(24, -36, k), 0, lerp(16, 6, k) },
		lh = { lerp(-34, 30, k), 0, lerp(-16, -6, k) },
		rk = { lerp(-42, -10, k), 0, 0 },
		lk = { lerp(-22, -40, k), 0, 0 },
		waist = { lerp(-10, 22, k), lerp(40, -32, k), 0 },
		neck = { lerp(0, -8, k), lerp(-34, 14, k), 0 },
		lift = lerp(-0.65, -0.2, k),
	}
end

function POSES.flex(_u: number, t: number): Pose
	local pump = math.sin(t * 6) * 4
	return {
		rs = { 0, 0, 95 + pump },
		ls = { 0, 0, -95 - pump },
		re = { 0, 0, 100 + pump },
		le = { 0, 0, -100 - pump },
		rh = { 0, 0, 10 },
		lh = { 0, 0, -10 },
		waist = { -6, 0, 0 },
		neck = { -12, 0, 0 },
		lift = 0,
	}
end

-- ---------------------------------------------------------------- rigs
type Rig = {
	r15: boolean,
	motors: { [string]: Motor6D },
	weight: number,
	held: Model?,
	heldPlates: number?,
	belt: Model?,
	beltN: number?,
}

local rigs: { [Model]: Rig } = {}

local R15 = {
	rs = "RightShoulder",
	ls = "LeftShoulder",
	re = "RightElbow",
	le = "LeftElbow",
	rh = "RightHip",
	lh = "LeftHip",
	rk = "RightKnee",
	lk = "LeftKnee",
	waist = "Waist",
	neck = "Neck",
	root = "Root",
}
local R6 = {
	rs = "Right Shoulder",
	ls = "Left Shoulder",
	rh = "Right Hip",
	lh = "Left Hip",
	neck = "Neck",
	root = "RootJoint",
}

local function rigOf(char: Model): Rig?
	local r = rigs[char]
	if r then
		return r
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return nil
	end
	local r15 = hum.RigType == Enum.HumanoidRigType.R15
	local map = if r15 then R15 else R6
	local motors = {}
	for key, name in map do
		local m = char:FindFirstChild(name, true)
		if m and m:IsA("Motor6D") then
			motors[key] = m
		end
	end
	if not motors.rs then
		return nil
	end
	r = { r15 = r15, motors = motors, weight = 0 }
	rigs[char] = r
	char.Destroying:Connect(function()
		rigs[char] = nil
	end)
	return r
end

-- a small bone kettlebell welded to the hands while training on the kettlebell station
local function holdKettlebell(char: Model, rig: Rig, on: boolean, plates: number)
	if on and rig.held and rig.heldPlates ~= plates then
		rig.held:Destroy()
		rig.held = nil
	end
	if on and not rig.held then
		local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
		if not hand then
			return
		end
		local m = Instance.new("Model")
		m.Name = "HeldKettlebell"
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		local d = 1.5 + math.min(plates, 12) * 0.13 -- the bell grows with your plates
		ball.Size = Vector3.new(d, d, d)
		ball.Color = Color3.fromRGB(70, 62, 58)
		ball.Material = Enum.Material.SmoothPlastic
		ball.CanCollide = false
		ball.CanQuery = false
		ball.Massless = true
		ball.Parent = m
		local handle = Instance.new("Part")
		handle.Size = Vector3.new(1.1, 0.3, 0.3)
		handle.Color = Color3.fromRGB(235, 225, 200)
		handle.Material = Enum.Material.SmoothPlastic
		handle.CanCollide = false
		handle.CanQuery = false
		handle.Massless = true
		handle.Parent = m
		local hcf = (hand :: BasePart).CFrame * CFrame.new(0, -0.9, 0)
		handle.CFrame = hcf
		ball.CFrame = hcf * CFrame.new(0, -0.1 - d / 2, 0)
		for _, p in { ball, handle } do
			local w = Instance.new("WeldConstraint")
			w.Part0 = hand :: BasePart
			w.Part1 = p
			w.Parent = p
		end
		m.Parent = char
		rig.held = m
		rig.heldPlates = plates
	elseif not on and rig.held then
		rig.held:Destroy()
		rig.held = nil
	end
end

-- weight progression on the pull-up bar: plates hang from a dip belt, one disc per plate (max 8)
local PLATE_COLORS = { Color3.fromRGB(220, 60, 50), Color3.fromRGB(50, 110, 220), Color3.fromRGB(240, 190, 40), Color3.fromRGB(60, 170, 80) }
local function holdPlates(char: Model, rig: Rig, plates: number)
	local n = math.min(plates, 8)
	if rig.belt and rig.beltN ~= n then
		rig.belt:Destroy()
		rig.belt = nil
	end
	if n <= 0 or rig.belt then
		return
	end
	local torso = (char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso")) :: BasePart?
	if not torso then
		return
	end
	local m = Instance.new("Model")
	m.Name = "DipBelt"
	local base = torso.CFrame * CFrame.new(0, -1.9, -0.7)
	local function piece(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?, mat: Enum.Material?)
		local p = Instance.new("Part")
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		if shape then
			p.Shape = shape
		end
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
		local w = Instance.new("WeldConstraint")
		w.Part0 = torso
		w.Part1 = p
		w.Parent = p
		p.Parent = m
	end
	piece(Vector3.new(0.12, 1.2, 0.12), torso.CFrame * CFrame.new(0, -1.3, -0.65), Color3.fromRGB(60, 60, 66), nil, Enum.Material.Metal) -- chain
	for i = 1, n do
		local dsz = 1.6 - (i - 1) * 0.06
		piece(Vector3.new(0.22, dsz, dsz), base * CFrame.new(0, 0, -0.05 + (i - 1) * 0.24) * CFrame.Angles(0, math.rad(90), 0), PLATE_COLORS[(i - 1) % 4 + 1], Enum.PartType.Cylinder)
	end
	m.Parent = char
	rig.belt, rig.beltN = m, n
end

local function setJoint(rig: Rig, key: string, a: Angles?, w: number)
	local m = rig.motors[key]
	if not m or not a then
		return
	end
	local cf
	if rig.r15 then
		cf = rad3(a)
	else
		-- R6 shoulders/hips swing forward around their local Z axis; outward around local X
		local fwd, side = a[1] or 0, a[3] or 0
		if key == "rs" or key == "rh" then
			cf = CFrame.Angles(math.rad(-side * 0.6), 0, math.rad(fwd))
		elseif key == "ls" or key == "lh" then
			cf = CFrame.Angles(math.rad(side * 0.6), 0, math.rad(-fwd))
		else
			cf = rad3(a)
		end
	end
	m.Transform = m.Transform:Lerp(cf, w)
end

local function apply(rig: Rig, pose: Pose, w: number)
	for _, key in { "rs", "ls", "re", "le", "rh", "lh", "rk", "lk", "waist", "neck" } do
		setJoint(rig, key, pose[key], w)
	end
	local root = rig.motors.root
	if root and pose.lift and pose.lift ~= 0 then
		local off = if rig.r15 then CFrame.new(0, pose.lift, 0) else CFrame.new(0, 0, pose.lift)
		root.Transform = root.Transform:Lerp(root.Transform * off, w)
	end
end

-- Which pose a player shows right now, and its progress value.
local function poseFor(player: Player, now: number): (string?, number)
	local pose = player:GetAttribute("Pose")
	local poseT = (player:GetAttribute("PoseT") :: number?) or 0
	if pose == "flex" and now - poseT < 1.5 then
		return "flex", (now - poseT) / 1.5
	end
	local training = player:GetAttribute("Training")
	if training and POSES[training] then
		local repAt = (player:GetAttribute("RepAt") :: number?) or 0
		return training, repLift(now - repAt)
	end
	if pose == "throw" and now - poseT < 0.9 then
		return "throw", (now - poseT) / 0.9
	end
	if pose == "charge" then
		-- the local player knows its exact power; everyone else sees a full wind-up
		local p = player:GetAttribute("ChargeP")
		return "charge", if type(p) == "number" then p else 0.85
	end
	if pose == "ready" then
		return "ready", 0
	end
	return nil, 0
end

local active: { [Model]: string } = {}

function Poses.start()
	RunService.PreSimulation:Connect(function(dt)
		local now = workspace:GetServerTimeNow()
		local t = os.clock()
		for _, player in Players:GetPlayers() do
			local char = player.Character
			if not char or not char.Parent then
				continue
			end
			local name, u = poseFor(player, now)
			local rig = rigOf(char)
			if not rig then
				continue
			end
			local target = if name then 1 else 0
			rig.weight += (target - rig.weight) * math.min(1, dt * 12)
			if name then
				active[char] = name
			end
			local plates = (player:GetAttribute("Plates") :: number?) or 0
			holdKettlebell(char, rig, name == "kettlebell", plates)
			holdPlates(char, rig, if name == "pullup" then plates else 0)
			if rig.weight > 0.01 then
				local last = active[char]
				if last and POSES[last] then
					apply(rig, POSES[last](u, t), rig.weight)
				end
			else
				active[char] = nil
			end
		end
	end)
end

-- Used by the training UI for the local "pump" camera nudge.
Poses.repLift = repLift

return Poses

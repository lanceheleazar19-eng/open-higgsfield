-- Avatar poses for EVERY character in the server, driven by replicated attributes on the Player:
--   Training = "pullup" | "kettlebell" | "squat" | "press"  (+ TrainT0, RepAt)
--   Pose     = "charge" | "throw" | "flex"                  (+ PoseT)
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

-- smooth 0..1..0 lift for a rep that happened `s` seconds ago
local function repLift(s: number): number
	if s < 0 then
		return 0
	elseif s < 0.22 then
		local u = s / 0.22
		return 1 - (1 - u) * (1 - u)
	elseif s < 0.7 then
		local u = (s - 0.22) / 0.48
		return 1 - u * u * (3 - 2 * u)
	end
	return 0
end

-- Each pose returns joint angles in degrees: rs/ls shoulders, re/le elbows, rh/lh hips, rk/lk knees,
-- waist, neck, and lift (studs the body rises above the root).
local POSES = {}

function POSES.pullup(lift: number, t: number): Pose
	local sway = math.sin(t * 1.3) * 2
	return {
		rs = { lerp(172, 150, lift), 0, lerp(-8, -22, lift) },
		ls = { lerp(172, 150, lift), 0, lerp(8, 22, lift) },
		re = { lerp(-4, -95, lift), 0, 0 },
		le = { lerp(-4, -95, lift), 0, 0 },
		rh = { lerp(-6, 25, lift), 0, 0 },
		lh = { lerp(-6, 25, lift), 0, 0 },
		rk = { lerp(-12, -60, lift), 0, 0 },
		lk = { lerp(-12, -60, lift), 0, 0 },
		waist = { sway, 0, 0 },
		neck = { lerp(-8, 12, lift), 0, 0 },
		lift = lift * 1.9,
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

function POSES.charge(_lift: number, t: number): Pose
	-- wind-up: throwing arm back, torso twisted, wide stance, shaking with power
	local shake = math.sin(t * 40) * 1.5
	return {
		rs = { -70 + shake, 0, -25 },
		ls = { 60, 0, 25 },
		re = { -60, 0, 0 },
		le = { -20, 0, 0 },
		rh = { 18, 0, 14 },
		lh = { -28, 0, -14 },
		rk = { -28, 0, 0 },
		lk = { -18, 0, 0 },
		waist = { -6, 28, 0 },
		neck = { 0, -22, 0 },
		lift = -0.35,
	}
end

function POSES.throw(u: number, _t: number): Pose
	-- u: 0 -> 1 over the throw (fast forward swing, then follow-through)
	local swing = math.min(u / 0.25, 1)
	return {
		rs = { lerp(-70, 150, swing), 0, lerp(-25, -10, swing) },
		ls = { lerp(60, -30, swing), 0, 25 },
		re = { lerp(-60, -5, swing), 0, 0 },
		le = { -20, 0, 0 },
		rh = { lerp(18, -30, swing), 0, 10 },
		lh = { lerp(-28, 20, swing), 0, -10 },
		rk = { -14, 0, 0 },
		lk = { -30, 0, 0 },
		waist = { lerp(-6, 16, swing), lerp(28, -24, swing), 0 },
		neck = { 0, lerp(-22, 10, swing), 0 },
		lift = 0,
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
local function holdKettlebell(char: Model, rig: Rig, on: boolean)
	if on and not rig.held then
		local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
		if not hand then
			return
		end
		local m = Instance.new("Model")
		m.Name = "HeldKettlebell"
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.new(1.5, 1.5, 1.5)
		ball.Color = Color3.fromRGB(70, 62, 58)
		ball.Material = Enum.Material.Basalt
		ball.CanCollide = false
		ball.CanQuery = false
		ball.Massless = true
		ball.Parent = m
		local handle = Instance.new("Part")
		handle.Size = Vector3.new(1.1, 0.3, 0.3)
		handle.Color = Color3.fromRGB(235, 225, 200)
		handle.Material = Enum.Material.Marble
		handle.CanCollide = false
		handle.CanQuery = false
		handle.Massless = true
		handle.Parent = m
		local hcf = (hand :: BasePart).CFrame * CFrame.new(0, -0.9, 0)
		handle.CFrame = hcf
		ball.CFrame = hcf * CFrame.new(0, -0.85, 0)
		for _, p in { ball, handle } do
			local w = Instance.new("WeldConstraint")
			w.Part0 = hand :: BasePart
			w.Part1 = p
			w.Parent = p
		end
		m.Parent = char
		rig.held = m
	elseif not on and rig.held then
		rig.held:Destroy()
		rig.held = nil
	end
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
		return "charge", 0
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
			holdKettlebell(char, rig, name == "kettlebell")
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

-- Avatar poses for EVERY character in the server, driven by replicated attributes on the Player:
--   Training = "pullup" | "kettlebell" | "squat" | "press"  (+ TrainStation, RepAt, Plates)
--   Pose     = "ready" | "charge" | "throw" | "flex"        (+ PoseT, local ChargeP)
-- The body is solved by shared/BodyPose (forward kinematics + two-bone IK, R15 and R6): hands
-- really hold the bar or the kettlebell handle, feet stay planted or hang free. Each client writes
-- the joints' Transform in PreSimulation, after the Animator's step. While a full-body pose plays,
-- the local character's default Animate script is paused and its tracks stopped, so Roblox's
-- idle/fall/jump animations never fight the pose; they come back when the pose ends.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local BodyPose = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BodyPose"))

local Poses = {}

local player = Players.LocalPlayer

type Rig = BodyPose.Rig
type State = {
	rig: Rig,
	char: Model,
	weight: number,
	last: { [string]: CFrame },
	name: string?,
	spec: any,
	setup: any,
	setupKey: string?,
	repLast: number?,
	repPrev: number?,
	repSeen: number?,
	props: Folder?,
	propsKey: string?,
	sig: string,
	checkAt: number,
}

local states: { [Model]: State } = {}

-- a local folder for the props the avatars hold (rebuilt per character, never replicated)
local propRoot = Instance.new("Folder")
propRoot.Name = "PoseProps"
propRoot.Parent = workspace

local ensureProps: (State, string?, number) -> Folder?

-- the joints' offsets as the character has them now (they change if the avatar is rescaled)
local function signature(rig: Rig): string
	local parts = {}
	for _, key in rig.order do
		local inst = rig.joints[key].inst
		local c0 = if inst:IsA("Motor6D") then inst.C0 elseif inst.Attachment0 then inst.Attachment0.CFrame else CFrame.identity
		table.insert(parts, string.format("%.3f,%.3f,%.3f", c0.X, c0.Y, c0.Z))
	end
	return table.concat(parts, ";")
end

local function stateOf(char: Model): State?
	local s = states[char]
	if s and os.clock() >= s.checkAt then
		s.checkAt = os.clock() + 1
		if signature(s.rig) ~= s.sig then
			-- rescaled (or rebuilt) avatar: read the rig again
			local rig = BodyPose.fromCharacter(char)
			if rig then
				s.rig, s.sig, s.setupKey = rig, signature(rig), nil
				table.clear(s.last)
				ensureProps(s, nil, 0)
			end
		end
	end
	if s then
		return s
	end
	local rig = BodyPose.fromCharacter(char)
	if not rig then
		return nil
	end
	s = { rig = rig, char = char, weight = 0, last = {}, sig = signature(rig), checkAt = os.clock() + 1 }
	states[char] = s
	char.Destroying:Connect(function()
		local st = states[char]
		if st and st.props then
			st.props:Destroy()
		end
		states[char] = nil
	end)
	return s
end

-- ---------------------------------------------------------------- local rep prediction

-- the local player's reps start on the press (the server's RepAt arrives a round trip later)
local localReps: { number } = {}
function Poses.localRep(at: number?)
	table.insert(localReps, 1, at or workspace:GetServerTimeNow())
	localReps[3] = nil
end
function Poses.clearLocal()
	table.clear(localReps)
end

-- ---------------------------------------------------------------- props held by the avatar

local PLATE_COLORS = { Color3.fromRGB(220, 60, 50), Color3.fromRGB(50, 110, 220), Color3.fromRGB(240, 190, 40), Color3.fromRGB(60, 170, 80) }

local function newPart(parent: Instance, size: Vector3, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = parent
	return p
end

ensureProps = function(s: State, kind: string?, plates: number): Folder?
	local key = if kind then kind .. ":" .. plates else nil
	if s.propsKey == key then
		return s.props
	end
	if s.props then
		s.props:Destroy()
		s.props = nil
	end
	s.propsKey = key
	if not kind then
		return nil
	end
	local f = Instance.new("Folder")
	f.Name = s.char.Name
	local k = s.rig.scale
	if kind == "plates" then
		-- dip belt: a chain from the hips and one disc per plate (max 8)
		newPart(f, Vector3.new(0.12, 1, 0.12) * k, Color3.fromRGB(60, 60, 66), Enum.Material.Metal).Name = "Chain"
		for i = 1, math.min(plates, 8) do
			local d = (1.6 - (i - 1) * 0.06) * k
			newPart(f, Vector3.new(0.22 * k, d, d), PLATE_COLORS[(i - 1) % 4 + 1], nil, Enum.PartType.Cylinder).Name = "Disc" .. i
		end
	else
		-- bone kettlebell, bigger with every plate
		local d = (1.5 + math.min(plates, 12) * 0.13) * k
		newPart(f, Vector3.new(d, d, d), Color3.fromRGB(70, 62, 58), nil, Enum.PartType.Ball).Name = "Bell"
		newPart(f, Vector3.new(0.9, 0.28, 0.28) * k, Color3.fromRGB(235, 225, 200)).Name = "Handle"
		f:SetAttribute("D", d)
	end
	f.Parent = propRoot
	s.props = f
	return f
end

-- place the props from the pose just written (the root is anchored while training, so the solved
-- part CFrames are exactly where the engine draws the body this frame)
local function placeProps(s: State, rootCF: CFrame, cf: { [string]: CFrame }, t: number)
	local f = s.props
	if not f then
		return
	end
	local rig = s.rig
	local k = rig.scale
	if s.propsKey and string.sub(s.propsKey, 1, 6) == "plates" then
		local pelvisName = rig.joints.rh.p0
		local size = rig.sizes[pelvisName] or Vector3.new(2, 0.4, 1)
		local pelvis = rootCF * cf[pelvisName]
		local hook = pelvis * Vector3.new(0, -size.Y / 2 - 0.05 * k, -size.Z / 2 - 0.12 * k)
		-- the load hangs straight down and swings a little behind the body's motion
		local look = rootCF.LookVector
		local sway = math.sin(t * 2.3) * 0.06 * k
		local bottom = hook - Vector3.new(0, 1.0 * k, 0) + look * sway
		local chain = f:FindFirstChild("Chain") :: BasePart?
		if chain then
			chain.CFrame = CFrame.lookAt((hook + bottom) / 2, bottom) * CFrame.Angles(math.pi / 2, 0, 0)
		end
		local face = CFrame.lookAt(bottom, bottom + look) * CFrame.Angles(0, math.pi / 2, 0)
		for _, d in f:GetChildren() do
			local i = tonumber(string.match(d.Name, "^Disc(%d+)$"))
			if i and d:IsA("BasePart") then
				d.CFrame = face * CFrame.new((i - 1 - (math.min(#f:GetChildren() - 1, 8) - 1) / 2) * 0.24 * k, -d.Size.Y * 0.35, 0)
			end
		end
	else
		local rh = if rig.r15 then rig.joints.rw.p1 else rig.joints.rs.p1
		local lh = if rig.r15 then rig.joints.lw.p1 else rig.joints.ls.p1
		local gr = rootCF * (cf[rh] * rig.grip.R)
		local gl = rootCF * (cf[lh] * rig.grip.L)
		local handle = (gr + gl) / 2
		local sR = rootCF * (cf[rig.joints.rs.p0] * rig.joints.rs.c0).Position
		local sL = rootCF * (cf[rig.joints.ls.p0] * rig.joints.ls.c0).Position
		local along = handle - (sR + sL) / 2
		along = if along.Magnitude > 1e-3 then along.Unit else -rootCF.UpVector
		local d = (f:GetAttribute("D") :: number?) or 1.5
		local h = f:FindFirstChild("Handle") :: BasePart?
		local b = f:FindFirstChild("Bell") :: BasePart?
		local side = (gr - gl)
		side = if side.Magnitude > 1e-3 then side.Unit else rootCF.RightVector
		if h then
			h.CFrame = CFrame.fromMatrix(handle, side, -along)
		end
		if b then
			b.CFrame = CFrame.new(handle + along * (0.2 * k + d / 2))
		end
	end
end

-- ---------------------------------------------------------------- default animation conflicts

local suppressed: Model? = nil
local function suppress(char: Model?, on: boolean)
	if on and suppressed ~= char then
		suppress(suppressed, false)
	end
	if not char then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animate = char:FindFirstChild("Animate")
	if on then
		suppressed = char
		if animate and animate:IsA("BaseScript") and animate.Enabled then
			animate.Enabled = false
			animate:SetAttribute("PausedByPose", true)
		end
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			for _, track in animator:GetPlayingAnimationTracks() do
				track:Stop(0.1)
			end
		end
	elseif suppressed == char then
		suppressed = nil
		if animate and animate:IsA("BaseScript") and animate:GetAttribute("PausedByPose") then
			animate:SetAttribute("PausedByPose", nil)
			animate.Enabled = true -- restarts: idle plays again and blends under the fading pose
		end
	end
end

-- ---------------------------------------------------------------- which pose

local function repTimes(s: State, p: Player): (number?, number?)
	if p == player and localReps[1] then
		return localReps[1], localReps[2]
	end
	local at = p:GetAttribute("RepAt") :: number?
	if at and at ~= s.repSeen then
		s.repSeen = at
		s.repPrev = s.repLast
		s.repLast = at
	end
	return s.repLast, s.repPrev
end

local function pullSetup(s: State, p: Player, rootCF: CFrame): any
	local markers = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Markers")
	local station = markers and markers:FindFirstChild(p:GetAttribute("TrainStation") or "")
	if not station or not station:IsA("BasePart") then
		return nil
	end
	local pos = rootCF.Position
	local key = station.Name .. string.format(":%.1f:%.1f:%.1f", pos.X, pos.Y, pos.Z)
	if s.setupKey ~= key then
		local bar, w = BodyPose.barOf(station)
		s.setup = BodyPose.pullupSetup(s.rig, rootCF, bar, w, BodyPose.floorOf(station))
		s.setupKey = key
	end
	return s.setup
end

-- returns the pose spec for this frame (nil = no pose) and the prop it holds
local function specFor(s: State, p: Player, now: number, t: number, rootCF: CFrame): (any, string?)
	local rig = s.rig
	local pose = p:GetAttribute("Pose")
	local poseT = (p:GetAttribute("PoseT") :: number?) or 0
	local flexing = pose == "flex" and now - poseT < 1.5
	local training = p:GetAttribute("Training")
	if training == "pullup" then
		local g = pullSetup(s, p, rootCF)
		if not g then
			return nil
		end
		if flexing then
			-- on the bar the celebration is a held chin-over-bar with a little leg kick
			return BodyPose.pullup(rig, g, 1, t, true), "plates"
		end
		local last, prev = repTimes(s, p)
		return BodyPose.pullup(rig, g, BodyPose.blendReps(BodyPose.pullCurve, now, last, prev), t), "plates"
	elseif training == "kettlebell" or training == "squat" or training == "press" then
		if flexing then
			return BodyPose.flex(rig, t), nil
		end
		local last, prev = repTimes(s, p)
		if training == "kettlebell" then
			local spec = BodyPose.kettlebell(rig, BodyPose.blendReps(BodyPose.swingCurve, now, last, prev), t)
			return spec, "bell"
		elseif training == "squat" then
			return BodyPose.squat(rig, BodyPose.blendReps(BodyPose.liftCurve, now, last, prev), t), nil
		end
		return BodyPose.press(rig, BodyPose.blendReps(BodyPose.liftCurve, now, last, prev), t), nil
	end
	if flexing then
		return BodyPose.flex(rig, t), nil
	end
	if pose == "throw" and now - poseT < 0.9 then
		return BodyPose.throw(rig, (now - poseT) / 0.9, t), nil
	end
	if pose == "charge" then
		-- the local player knows its exact power; everyone else sees a full wind-up
		local cp = p:GetAttribute("ChargeP")
		return BodyPose.charge(rig, if type(cp) == "number" then cp else 0.85, t), nil
	end
	if pose == "ready" then
		return BodyPose.ready(rig, t), nil
	end
	return nil
end

-- ---------------------------------------------------------------- the frame

local function same(a: CFrame, b: CFrame): boolean
	return (a.Position - b.Position).Magnitude < 1e-3 and a.LookVector:Dot(b.LookVector) > 0.99999 and a.UpVector:Dot(b.UpVector) > 0.99999
end

local function step(s: State, p: Player, now: number, t: number, dt: number)
	local root = s.char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local rootCF = root.CFrame
	local spec, prop = specFor(s, p, now, t, rootCF)
	if spec then
		s.spec = spec
	end
	s.weight += ((if spec then 1 else 0) - s.weight) * math.min(1, dt * 10)
	local full = spec ~= nil and not spec.upper
	if p == player then
		suppress(s.char, full)
	end
	local plates = (p:GetAttribute("Plates") :: number?) or 0
	ensureProps(s, if prop == "plates" and plates <= 0 then nil else prop, plates)
	if s.weight < 0.01 and not spec then
		-- hand the joints back: whatever the Animator is not driving returns to the rest pose
		for key, last in s.last do
			local j = s.rig.joints[key]
			if j and same(j.inst.Transform, last) then
				j.inst.Transform = CFrame.identity
			end
		end
		s.spec = nil
		table.clear(s.last)
		return
	end
	local rig = s.rig
	-- what the Animator produced this frame: a joint we wrote last frame and nobody touched since
	-- has no animation on it (Animate paused), so its base is the rest pose
	local cur: { [string]: CFrame } = {}
	for key, j in rig.joints do
		local tf = j.inst.Transform
		local last = s.last[key]
		cur[key] = if last and same(tf, last) then CFrame.identity else tf
	end
	local target = BodyPose.solve(rig, s.spec, cur)
	local smooth = 1 - math.exp(-dt * 28)
	local final: { [string]: CFrame } = {}
	local upperOnly = s.spec.upper == true
	for key, j in rig.joints do
		if upperOnly and not BodyPose.UPPER[key] then
			-- the walk animation keeps the legs and hips, untouched
			final[key] = cur[key]
			s.last[key] = nil
			continue
		end
		local want = cur[key]:Lerp(target[key], s.weight)
		local last = s.last[key]
		local v = if last then last:Lerp(want, smooth) else want
		j.inst.Transform = v
		s.last[key] = v
		final[key] = v
	end
	if s.props then
		placeProps(s, rootCF, BodyPose.fk(rig, final), t)
	end
end

local warned: { [string]: boolean } = {}
function Poses.start()
	RunService.PreSimulation:Connect(function(dt)
		local now = workspace:GetServerTimeNow()
		local t = os.clock()
		for _, p in Players:GetPlayers() do
			local char = p.Character
			if char and char.Parent then
				local s = stateOf(char)
				if s then
					local ok, err = pcall(step, s, p, now, t, dt)
					if not ok and not warned[tostring(err)] then
						warned[tostring(err)] = true
						warn("Poses: " .. tostring(err))
					end
				end
			end
		end
	end)
end

-- rep timing for the training UI (feedback lands when the chin clears the bar / the bell floats)
function Poses.repTop(pose: string?): number
	if pose == "pullup" then
		return BodyPose.PULL_TOP
	elseif pose == "kettlebell" then
		return BodyPose.SWING_TOP
	end
	return 0.3
end

return Poses

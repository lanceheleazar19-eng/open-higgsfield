-- Procedural full-body poses for Roblox avatars (R15 and R6), shared by client and server.
--
-- A rig is read from the character's joints (Motor6D, or AnimationConstraint on avatars with the
-- upgraded joints): Part1 = Part0 * C0 * Transform * C1:Inverse(). Everything here is computed in
-- the HumanoidRootPart's space (X right, Y up, Z back) with forward kinematics, and the limbs that
-- must touch something (hands on a bar or a kettlebell handle, feet on the floor) are solved with
-- two-bone IK, so the contact is exact whatever the avatar's size and proportions.
--
-- Joint rotations in a pose are written in the PARENT part's axes, in degrees:
--   +X on a shoulder or hip swings the limb forward, +X on the waist or neck tilts back (look up),
--   -X on a knee bends it, +Z on the right shoulder or hip moves the limb out to the side.
-- The module converts them to each joint's own frame, so the same pose works on R6 joints (whose
-- C0 frames are rotated) and on R15 joints.

local BodyPose = {}

export type Joint = { key: string, p0: string, p1: string, c0: CFrame, c1: CFrame, inst: any? }
export type Rig = {
	r15: boolean,
	order: { string },
	joints: { [string]: Joint },
	sizes: { [string]: Vector3 },
	grip: { R: Vector3, L: Vector3 },
	scale: number,
	rest: { [string]: CFrame }?,
}

local R15_JOINTS = {
	{ "root", "Root" },
	{ "waist", "Waist" },
	{ "neck", "Neck" },
	{ "rs", "RightShoulder" },
	{ "re", "RightElbow" },
	{ "rw", "RightWrist" },
	{ "ls", "LeftShoulder" },
	{ "le", "LeftElbow" },
	{ "lw", "LeftWrist" },
	{ "rh", "RightHip" },
	{ "rk", "RightKnee" },
	{ "ra", "RightAnkle" },
	{ "lh", "LeftHip" },
	{ "lk", "LeftKnee" },
	{ "la", "LeftAnkle" },
}
local R6_JOINTS = {
	{ "root", "RootJoint" },
	{ "neck", "Neck" },
	{ "rs", "Right Shoulder" },
	{ "ls", "Left Shoulder" },
	{ "rh", "Right Hip" },
	{ "lh", "Left Hip" },
}
BodyPose.R15_JOINTS = R15_JOINTS
BodyPose.R6_JOINTS = R6_JOINTS

-- the joints a pose of the upper body writes (the walk animation keeps the legs)
local UPPER = { waist = true, neck = true, rs = true, re = true, rw = true, ls = true, le = true, lw = true }
BodyPose.UPPER = UPPER

local function deg(v: Vector3?): CFrame
	if not v then
		return CFrame.identity
	end
	return CFrame.Angles(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
end

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end
BodyPose.lerp = lerp

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
BodyPose.smooth = smooth

-- ------------------------------------------------------------------ reading a character

local function jointOf(char: any, name: string): (any?, string?, string?, CFrame?, CFrame?)
	local inst = char:FindFirstChild(name, true)
	if not inst then
		return nil
	end
	if inst:IsA("Motor6D") then
		local p0, p1 = inst.Part0, inst.Part1
		if p0 and p1 then
			return inst, p0.Name, p1.Name, inst.C0, inst.C1
		end
	elseif inst:IsA("AnimationConstraint") then
		local a0, a1 = inst.Attachment0, inst.Attachment1
		if a0 and a1 and a0.Parent and a1.Parent then
			return inst, a0.Parent.Name, a1.Parent.Name, a0.CFrame, a1.CFrame
		end
	end
	return nil
end

-- nil while the character is still loading (try again next frame)
function BodyPose.fromCharacter(char: any): Rig?
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or not char:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	local r15 = hum.RigType == Enum.HumanoidRigType.R15
	local list = if r15 then R15_JOINTS else R6_JOINTS
	local joints, order, sizes = {}, {}, {}
	for _, e in list do
		local inst, p0, p1, c0, c1 = jointOf(char, e[2])
		if not inst then
			return nil
		end
		joints[e[1]] = { key = e[1], p0 = p0 :: string, p1 = p1 :: string, c0 = c0 :: CFrame, c1 = c1 :: CFrame, inst = inst }
		table.insert(order, e[1])
	end
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") then
			sizes[p.Name] = p.Size
		end
	end
	local function grip(side: string): Vector3
		local hand = if r15 then joints[side .. "w"].p1 else joints[side .. "s"].p1
		local part = char:FindFirstChild(hand)
		local att = part and part:FindFirstChild((if side == "r" then "Right" else "Left") .. "GripAttachment")
		if att and att:IsA("Attachment") then
			return att.Position
		end
		local size = sizes[hand] or Vector3.new(1, 2, 1)
		return Vector3.new(0, -size.Y / 2 + (if r15 then size.Y * 0.2 else 0), 0)
	end
	return BodyPose.build(r15, joints, order, sizes, { R = grip("r"), L = grip("l") })
end

function BodyPose.build(r15: boolean, joints: { [string]: Joint }, order: { string }, sizes: { [string]: Vector3 }, grip: { R: Vector3, L: Vector3 }): Rig
	local rig: Rig = { r15 = r15, order = order, joints = joints, sizes = sizes, grip = grip, scale = 1 }
	local rest = BodyPose.fk(rig, {})
	rig.rest = rest
	-- avatar scale relative to the classic 5-stud character, from the shoulders-to-feet span
	local s = rest[joints.rs.p0] * joints.rs.c0
	rig.scale = math.max((s.Position.Y - BodyPose.footBottom(rig, rest)) / 3.75, 0.3)
	return rig
end

-- ------------------------------------------------------------------ kinematics

-- Part CFrames in root space for the given joint Transforms (missing keys = identity).
function BodyPose.fk(rig: Rig, tf: { [string]: CFrame }): { [string]: CFrame }
	local cf: { [string]: CFrame } = { HumanoidRootPart = CFrame.identity }
	for _, key in rig.order do
		local j = rig.joints[key]
		local parent = cf[j.p0]
		if parent then
			cf[j.p1] = parent * j.c0 * (tf[key] or CFrame.identity) * j.c1:Inverse()
		end
	end
	return cf
end

local function partBottom(rig: Rig, cf: { [string]: CFrame }, part: string): number
	local c = cf[part]
	local size = rig.sizes[part]
	if not c or not size then
		return 0
	end
	local low = math.huge
	for _, sx in { -0.5, 0.5 } do
		for _, sz in { -0.5, 0.5 } do
			low = math.min(low, (c * Vector3.new(sx * size.X, -size.Y / 2, sz * size.Z)).Y, (c * Vector3.new(sx * size.X, size.Y / 2, sz * size.Z)).Y)
		end
	end
	return low
end

-- the lowest point of both feet (R6: the legs) in root space
function BodyPose.footBottom(rig: Rig, cf: { [string]: CFrame }): number
	local r = if rig.r15 then rig.joints.ra.p1 else rig.joints.rh.p1
	local l = if rig.r15 then rig.joints.la.p1 else rig.joints.lh.p1
	return math.min(partBottom(rig, cf, r), partBottom(rig, cf, l))
end

-- Transform that rotates (and moves) a joint's child by `r` expressed in the parent part's axes
local function inParent(j: Joint, r: CFrame): CFrame
	local rot = j.c0.Rotation
	return rot:Inverse() * r * rot
end

-- Transform that puts the joint's child part at `child` (root space) given the parent at `parent`
local function toTransform(j: Joint, parent: CFrame, child: CFrame): CFrame
	return j.c0:Inverse() * parent:Inverse() * child * j.c1
end

local function frame(a: Vector3, b: Vector3): CFrame
	local x = a.Unit
	local y = (b - x * b:Dot(x))
	if y.Magnitude < 1e-5 then
		y = if math.abs(x.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
		y = (y - x * y:Dot(x))
	end
	y = y.Unit
	return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
end

-- rotation taking the local direction `a` to `d` and the local axis `ax` (roughly) to `axis`
local function aim(a: Vector3, ax: Vector3, d: Vector3, axis: Vector3): CFrame
	return frame(d, axis) * frame(a, ax):Inverse()
end

-- Two-bone IK. Returns the elbow/knee position, the reached target, both bone directions and the
-- hinge axis. `pole` is where the elbow or knee points; sign is +1 for arms and -1 for legs (their
-- hinges flex in opposite directions around the parts' X axis).
local function ik2(S: Vector3, T: Vector3, l1: number, l2: number, pole: Vector3, sign: number)
	local v = T - S
	local D = v.Magnitude
	local u = if D > 1e-4 then v / D else Vector3.new(0, -1, 0)
	D = math.clamp(D, math.abs(l1 - l2) + 1e-3, l1 + l2 - 1e-3)
	local x = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
	local h = math.sqrt(math.max(l1 * l1 - x * x, 0))
	local pp = pole - u * pole:Dot(u)
	if pp.Magnitude < 1e-4 then
		pp = if math.abs(u.Y) < 0.9 then Vector3.yAxis - u * u.Y else Vector3.zAxis
	end
	pp = pp.Unit
	local E = S + u * x + pp * h
	local Tc = S + u * D
	return E, Tc, (E - S).Unit, (Tc - E).Unit, pp:Cross(u).Unit * sign
end

-- ------------------------------------------------------------------ limbs

type Limb = { s: string, e: string?, w: string?, side: string }
local ARM = { R = { s = "rs", e = "re", w = "rw", side = "R" }, L = { s = "ls", e = "le", w = "lw", side = "L" } }
local LEG = { R = { s = "rh", e = "rk", w = "ra", side = "R" }, L = { s = "lh", e = "lk", w = "la", side = "L" } }

-- the hand's grip point expressed in the lower arm (wrist straight)
local function gripInForearm(rig: Rig, side: string): Vector3
	local w = rig.joints[ARM[side].w]
	return (w.c0 * w.c1:Inverse()) * rig.grip[side]
end

-- shoulder-to-grip length (R6: the whole arm), useful to place the body under a bar
function BodyPose.armReach(rig: Rig, side: string): number
	local s = rig.joints[ARM[side].s]
	if rig.r15 then
		local e = rig.joints[ARM[side].e]
		return (e.c0.Position - s.c1.Position).Magnitude + (gripInForearm(rig, side) - e.c1.Position).Magnitude
	end
	return (rig.grip[side] - s.c1.Position).Magnitude
end

-- Solve one arm so its grip point lands on `target` (root space), elbow towards `pole`.
local function solveArm(rig: Rig, cf: { [string]: CFrame }, out: { [string]: CFrame }, side: string, target: Vector3, pole: Vector3)
	local limb = ARM[side]
	local js = rig.joints[limb.s]
	local chest = cf[js.p0]
	local S = (chest * js.c0).Position
	if rig.r15 then
		local je, jw = rig.joints[limb.e :: string], rig.joints[limb.w :: string]
		local a = je.c0.Position - js.c1.Position
		local g = gripInForearm(rig, side)
		local b = g - je.c1.Position
		local E, Tc, d, f, axis = ik2(S, target, a.Magnitude, b.Magnitude, pole, 1)
		local ru = aim(a, Vector3.xAxis, d, axis)
		local upper = CFrame.new(S) * ru * CFrame.new(-js.c1.Position)
		local rl = aim(b, Vector3.xAxis, f, axis)
		local lower = CFrame.new(E) * rl * CFrame.new(-je.c1.Position)
		out[limb.s] = toTransform(js, chest, upper)
		out[limb.e :: string] = toTransform(je, upper, lower)
		out[limb.w :: string] = CFrame.identity
		cf[js.p1], cf[je.p1] = upper, lower
		cf[jw.p1] = lower * jw.c0 * jw.c1:Inverse()
		return Tc
	end
	-- R6: one rigid arm, aimed at the target
	local a = rig.grip[side] - js.c1.Position
	local v = target - S
	local d = if v.Magnitude > 1e-4 then v.Unit else Vector3.new(0, -1, 0)
	local pp = pole - d * pole:Dot(d)
	local axis = (if pp.Magnitude > 1e-4 then pp.Unit else Vector3.zAxis):Cross(d)
	local arm = CFrame.new(S) * aim(a, Vector3.xAxis, d, axis) * CFrame.new(-js.c1.Position)
	out[limb.s] = toTransform(js, chest, arm)
	cf[js.p1] = arm
	return S + d * a.Magnitude
end

-- Solve one leg so the ankle (R6: the sole) lands on `target`, the foot kept flat as at rest.
local function solveLeg(rig: Rig, cf: { [string]: CFrame }, out: { [string]: CFrame }, side: string, target: Vector3, pole: Vector3)
	local limb = LEG[side]
	local jh = rig.joints[limb.s]
	local pelvis = cf[jh.p0]
	local H = (pelvis * jh.c0).Position
	local rest = rig.rest :: { [string]: CFrame }
	if rig.r15 then
		local jk, ja = rig.joints[limb.e :: string], rig.joints[limb.w :: string]
		local a = jk.c0.Position - jh.c1.Position
		local b = ja.c0.Position - jk.c1.Position
		local K, Tc, d, f, axis = ik2(H, target, a.Magnitude, b.Magnitude, pole, -1)
		local thigh = CFrame.new(H) * aim(a, Vector3.xAxis, d, axis) * CFrame.new(-jh.c1.Position)
		local shin = CFrame.new(K) * aim(b, Vector3.xAxis, f, axis) * CFrame.new(-jk.c1.Position)
		local footRest = rest[ja.p1]
		local foot = CFrame.new(Tc) * footRest.Rotation * CFrame.new(-ja.c1.Position)
		out[limb.s] = toTransform(jh, pelvis, thigh)
		out[limb.e :: string] = toTransform(jk, thigh, shin)
		out[limb.w :: string] = toTransform(ja, shin, foot)
		cf[jh.p1], cf[jk.p1], cf[ja.p1] = thigh, shin, foot
		return
	end
	local size = rig.sizes[jh.p1] or Vector3.new(1, 2, 1)
	local a = Vector3.new(0, -size.Y / 2, 0) - jh.c1.Position
	local v = target - H
	local d = if v.Magnitude > 1e-4 then v.Unit else Vector3.new(0, -1, 0)
	local pp = pole - d * pole:Dot(d)
	local axis = -(if pp.Magnitude > 1e-4 then pp.Unit else -Vector3.zAxis):Cross(d)
	local leg = CFrame.new(H) * aim(a, Vector3.xAxis, d, axis) * CFrame.new(-jh.c1.Position)
	out[limb.s] = toTransform(jh, pelvis, leg)
	cf[jh.p1] = leg
end

-- where the ankles (R6: the soles' centres) are when standing at rest
function BodyPose.restFeet(rig: Rig): (Vector3, Vector3)
	local rest = rig.rest :: { [string]: CFrame }
	if rig.r15 then
		local ra, la = rig.joints.ra, rig.joints.la
		return (rest[ra.p0] * ra.c0).Position, (rest[la.p0] * la.c0).Position
	end
	local r, l = rig.joints.rh.p1, rig.joints.lh.p1
	local sr, sl = rig.sizes[r] or Vector3.new(1, 2, 1), rig.sizes[l] or Vector3.new(1, 2, 1)
	return (rest[r] * Vector3.new(0, -sr.Y / 2, 0)), (rest[l] * Vector3.new(0, -sl.Y / 2, 0))
end

-- ------------------------------------------------------------------ solving a pose

-- A pose spec (root space, degrees):
--   root  = { pos = Vector3?, rot = Vector3? }   moves/turns the whole body around the root joint
--   rot   = { [jointKey] = Vector3 }             joint rotations in the parent part's axes
--   arms  = { R = { target, pole, chest = bool? }, L = ... }   hands on a point (chest = the
--            target is in the upper torso's space, so it follows the walk animation's torso)
--   legs  = { R = { target, pole }, L = ... }    ankles planted on a point
--   upper = true                                 only the upper-body joints are written
-- `current` holds the Transforms the Animator produced this frame (used for the joints the pose
-- leaves alone). Returns the Transforms to write and the resulting part CFrames.
function BodyPose.solve(rig: Rig, spec: any, current: { [string]: CFrame }?): ({ [string]: CFrame }, { [string]: CFrame })
	local cur = current or {}
	local out: { [string]: CFrame } = {}
	local upper = spec.upper == true
	local rot = spec.rot or {}
	for _, key in rig.order do
		local j = rig.joints[key]
		if key == "root" then
			if upper then
				out.root = cur.root or CFrame.identity
			else
				local r = spec.root or {}
				local m = CFrame.new(r.pos or Vector3.zero) * deg(r.rot)
				if not rig.r15 and rot.waist then
					m *= deg(rot.waist) -- R6 has no waist: the torso takes it
				end
				out.root = inParent(j, m)
			end
		elseif rot[key] and (not upper or UPPER[key]) then
			out[key] = inParent(j, deg(rot[key]))
		elseif upper then
			out[key] = cur[key] or CFrame.identity
		else
			out[key] = CFrame.identity
		end
	end
	local cf = BodyPose.fk(rig, out)
	if spec.arms then
		local chestName = rig.joints.rs.p0
		for side, arm in spec.arms do
			local target = arm.target
			local pole = arm.pole
			if arm.chest then
				target = cf[chestName] * target
				pole = cf[chestName].Rotation * pole
			end
			solveArm(rig, cf, out, side, target, pole)
		end
	end
	if spec.legs and not upper then
		for side, leg in spec.legs do
			solveLeg(rig, cf, out, side, leg.target, leg.pole or Vector3.new(0, 0, -1))
		end
		if not rig.r15 then
			-- R6 legs cannot bend: raise or lower the whole body so the soles stay on the floor
			local r = spec.root or {}
			local lift = 0
			for _ = 1, 3 do
				local drop = BodyPose.footBottom(rig, rig.rest :: any) - BodyPose.footBottom(rig, cf)
				if math.abs(drop) < 1e-3 then
					break
				end
				lift += drop
				local fixed = table.clone(spec)
				fixed.root = { pos = (r.pos or Vector3.zero) + Vector3.new(0, lift, 0), rot = r.rot }
				fixed.legs = nil
				out, cf = BodyPose.solve(rig, fixed, current)
				for side, leg in spec.legs do
					solveLeg(rig, cf, out, side, leg.target, leg.pole or Vector3.new(0, 0, -1))
				end
			end
		end
	end
	return out, cf
end

-- ------------------------------------------------------------------ stations

-- The bar of a pull-up station, from its marker's attributes (barH above the marker, barF in
-- front of it, barW half the clear width between the posts).
function BodyPose.barOf(marker: any): (CFrame, number)
	local h = marker:GetAttribute("barH") or 8
	local f = marker:GetAttribute("barF") or 0
	local w = marker:GetAttribute("barW") or 2.5
	return marker.CFrame * CFrame.new(0, h, -f), w
end

function BodyPose.floorOf(marker: any): number
	return marker.Position.Y + (marker:GetAttribute("floorH") or 0)
end

-- root CFrame that stands the avatar on the floor at `at` (its orientation is kept)
function BodyPose.standCFrame(rig: Rig, at: CFrame, floorY: number): CFrame
	local rest = rig.rest :: { [string]: CFrame }
	local foot = BodyPose.footBottom(rig, rest)
	return CFrame.new(at.Position.X, floorY - foot, at.Position.Z) * at.Rotation
end

-- ------------------------------------------------------------------ pull-up

local function gripWidth(rig: Rig, barW: number): number
	local rest = rig.rest :: { [string]: CFrame }
	local s = (rest[rig.joints.rs.p0] * rig.joints.rs.c0).Position
	-- a little wider than the shoulders, never against the posts
	return math.min(math.abs(s.X) + 0.7 * rig.scale, barW - 0.3)
end

-- the body (everything but the arms) at lift p
local function pullBody(p: number, t: number, g: any, hold: boolean)
	local hang = 1 - p
	local swing = math.sin(t * 1.25) * 1.6 * hang
	local sway = math.sin(t * 0.8) * 1.2 * hang
	local kick = if hold then math.sin(t * 11) * 7 else 0
	local kip = math.sin(math.pi * p) * 10
	local back = g.back * math.min(1, p * 1.5)
	return {
		root = {
			pos = Vector3.new(0, g.travel * p, back),
			rot = Vector3.new(g.lean * p + swing, 0, sway),
		},
		rot = {
			waist = Vector3.new(lerp(-3, 4, p), 0, 0),
			neck = Vector3.new(lerp(3, 14, p), 0, 0),
			rh = Vector3.new(g.hip + lerp(0, 16, p) + kip + kick, 0, 4),
			lh = Vector3.new(g.hip + lerp(0, 16, p) + kip - kick, 0, -4),
			rk = Vector3.new(-(g.knee + lerp(0, 20, p) + kip * 0.8), 0, 0),
			lk = Vector3.new(-(g.knee + lerp(0, 26, p) + kip * 0.8), 0, 0),
			ra = Vector3.new(-22, 0, 0),
			la = Vector3.new(-22, 0, 0),
		},
	}
end

-- Geometry of a set on one bar (computed once per session): the bar and grips in root space, how
-- far the body rises so the chin clears the bar, how far it moves back so the face passes behind
-- it, and how much the knees fold so the feet never touch the floor.
function BodyPose.pullupSetup(rig: Rig, rootCF: CFrame, barCF: CFrame, barW: number, floorY: number)
	local bar = rootCF:ToObjectSpace(barCF)
	local k = rig.scale
	local barR = 0.25
	local g = { bar = bar, barW = barW, gripW = gripWidth(rig, barW), travel = 0, back = 0, lean = 7, knee = 28, hip = 6 }
	local neckJ = rig.joints.neck
	local head = rig.sizes[neckJ.p1] or Vector3.new(1.2, 1.2, 1.2)
	-- top of the rep: chin over the bar
	local _, cf1 = BodyPose.solve(rig, pullBody(1, 0, g, false))
	local neck = (cf1[neckJ.p0] * neckJ.c0).Position
	local barTop = bar * Vector3.new(0, barR, 0)
	g.travel = barTop.Y + 0.12 * k - neck.Y
	-- the face (half the head's depth in front of the neck) passes behind the bar
	g.back = math.max(0, (bar.Position.Z + barR + 0.06 * k + head.Z / 2) - neck.Z)
	-- feet: fold the knees until the soles clear the floor in the dead hang
	local floor = floorY - rootCF.Position.Y
	for knee = 28, 118, 10 do
		g.knee = knee
		g.hip = 6 + math.max(0, knee - 60) * 0.5
		local _, cf0 = BodyPose.solve(rig, pullBody(0, 0, g, false))
		if BodyPose.footBottom(rig, cf0) > floor + 0.45 * k then
			break
		end
	end
	return g
end

-- Pull-up at lift p (0 = dead hang, 1 = chin over the bar): both hands stay on the bar.
function BodyPose.pullup(rig: Rig, g: any, p: number, t: number, hold: boolean?)
	local spec = pullBody(p, t, g, hold == true)
	local bar = g.bar
	local pole = Vector3.new(1, -0.55, 0.25)
	local wR, wL = g.gripW, -g.gripW
	if not rig.r15 then
		-- R6 arms have no elbows: the hands slide out along the bar so the straight arms keep
		-- holding it while the body rises (from a narrow hang to a wide top)
		local _, cf = BodyPose.solve(rig, spec)
		for _, side in { "R", "L" } do
			local js = rig.joints[ARM[side].s]
			local S = bar:PointToObjectSpace((cf[js.p0] * js.c0).Position)
			local L = BodyPose.armReach(rig, side)
			local rem = L * L - S.Y * S.Y - S.Z * S.Z
			local dx = math.sqrt(math.max(rem, 0.04))
			local x = math.clamp(math.abs(S.X) + dx, 0, g.barW - 0.25) * (if side == "R" then 1 else -1)
			if side == "R" then
				wR = x
			else
				wL = x
			end
		end
	end
	spec.arms = {
		R = { target = bar * Vector3.new(wR, 0, 0), pole = pole },
		L = { target = bar * Vector3.new(wL, 0, 0), pole = Vector3.new(-pole.X, pole.Y, pole.Z) },
	}
	return spec
end

-- Root CFrame for the dead hang under a bar (used by the server to place the avatar).
function BodyPose.hangCFrame(rig: Rig, barCF: CFrame, barW: number): CFrame
	local g = { bar = CFrame.identity, barW = barW, gripW = gripWidth(rig, barW), travel = 0, back = 0, lean = 7, knee = 28, hip = 6 }
	local _, cf = BodyPose.solve(rig, pullBody(0, 0, g, false))
	local js = rig.joints.rs
	local SR = (cf[js.p0] * js.c0).Position
	local SL = (cf[rig.joints.ls.p0] * rig.joints.ls.c0).Position
	local mid = (SR + SL) / 2
	local L = BodyPose.armReach(rig, "R")
	local dz = 0.42 * rig.scale -- the bar a little in front of the shoulders
	local dx = if rig.r15 then g.gripW - math.abs(SR.X - mid.X) else 0.3 * rig.scale
	local reach = if rig.r15 then L * 0.95 else L
	local v = math.sqrt(math.max(reach * reach - dx * dx - dz * dz, 0.2))
	return barCF * CFrame.new(0, -v, dz) * CFrame.new(-mid)
end

-- ------------------------------------------------------------------ standing lifts

-- Kettlebell swing. w: -1 = hinged with the bell back between the legs, 0 = standing with the bell
-- held low, 1 = bell floating at chest height in front.
function BodyPose.kettlebell(rig: Rig, w: number, t: number)
	local k = rig.scale
	local hinge = math.max(-w, 0)
	local up = math.max(w, 0)
	local fr, fl = BodyPose.restFeet(rig)
	local spec = {
		root = {
			pos = Vector3.new(0, -hinge * 0.42 * k + math.sin(t * 2) * 0.02 * k, hinge * 0.5 * k),
			rot = Vector3.new(-hinge * 40 + up * 3, 0, 0),
		},
		rot = {
			waist = Vector3.new(-hinge * 8, 0, 0),
			neck = Vector3.new(hinge * 30, 0, 0),
		},
		legs = {
			R = { target = fr + Vector3.new(0.1 * k, 0, 0), pole = Vector3.new(0.15, 0, -1) },
			L = { target = fl - Vector3.new(0.1 * k, 0, 0), pole = Vector3.new(-0.15, 0, -1) },
		},
	}
	local _, cf = BodyPose.solve(rig, spec)
	local SR = (cf[rig.joints.rs.p0] * rig.joints.rs.c0).Position
	local SL = (cf[rig.joints.ls.p0] * rig.joints.ls.c0).Position
	local mid = (SR + SL) / 2
	local gap = 0.24 * k
	-- arms straight but not locked: the arc's radius leaves room for the hands' side offset
	local side = math.abs(SR.X - mid.X) - gap
	local L = BodyPose.armReach(rig, "R") * 0.96
	local reach = math.sqrt(math.max(L * L - side * side, 0.25))
	-- the bell travels on an arc around the shoulders: back between the legs -> forward and up
	local a = math.rad(if w < 0 then lerp(8, -24, hinge) else lerp(8, 88, up))
	local handle = mid + Vector3.new(0, -math.cos(a), -math.sin(a)) * reach
	spec.arms = {
		R = { target = handle + Vector3.new(gap, 0, 0), pole = Vector3.new(0.3, 0, 1) },
		L = { target = handle - Vector3.new(gap, 0, 0), pole = Vector3.new(-0.3, 0, 1) },
	}
	return spec, handle
end

-- Squat holding the load at the chest (goblet). p: 0 = standing, 1 = bottom.
function BodyPose.squat(rig: Rig, p: number, t: number)
	local k = rig.scale
	local fr, fl = BodyPose.restFeet(rig)
	local d = smooth(p)
	return {
		root = { pos = Vector3.new(0, -d * 1.25 * k + math.sin(t * 2) * 0.02 * k, d * 0.55 * k), rot = Vector3.new(-d * 18, 0, 0) },
		rot = { waist = Vector3.new(-d * 6, 0, 0), neck = Vector3.new(d * 18, 0, 0) },
		legs = {
			R = { target = fr + Vector3.new(0.25 * k, 0, 0), pole = Vector3.new(0.45, 0, -1) },
			L = { target = fl - Vector3.new(0.25 * k, 0, 0), pole = Vector3.new(-0.45, 0, -1) },
		},
		arms = {
			R = { target = Vector3.new(0.22 * k, 0.15 * k, -1.0 * k), pole = Vector3.new(0.6, -1, 0.2), chest = true },
			L = { target = Vector3.new(-0.22 * k, 0.15 * k, -1.0 * k), pole = Vector3.new(-0.6, -1, 0.2), chest = true },
		},
	}
end

-- Overhead press. p: 0 = load at the shoulders, 1 = arms locked overhead.
function BodyPose.press(rig: Rig, p: number, t: number)
	local k = rig.scale
	local fr, fl = BodyPose.restFeet(rig)
	local dip = math.sin(math.clamp(p, 0, 1) * math.pi) * 0.12
	local y = lerp(0.55, 2.05, smooth(p)) * k
	return {
		root = { pos = Vector3.new(0, -dip * k + math.sin(t * 2) * 0.02 * k, 0), rot = Vector3.new(lerp(2, -2, p), 0, 0) },
		rot = { neck = Vector3.new(lerp(-4, 8, p), 0, 0) },
		legs = {
			R = { target = fr + Vector3.new(0.2 * k, 0, 0), pole = Vector3.new(0.2, 0, -1) },
			L = { target = fl - Vector3.new(0.2 * k, 0, 0), pole = Vector3.new(-0.2, 0, -1) },
		},
		arms = {
			R = { target = Vector3.new(0.95 * k, y, -0.35 * k), pole = Vector3.new(1, -1, 0.3), chest = true },
			L = { target = Vector3.new(-0.95 * k, y, -0.35 * k), pole = Vector3.new(-1, -1, 0.3), chest = true },
		},
	}
end

-- ------------------------------------------------------------------ throw zone

-- Capsule held at the chest with both hands. Upper body only: the walk animation keeps the legs.
function BodyPose.ready(rig: Rig, t: number)
	local k = rig.scale
	local b = math.sin(t * 2.2) * 0.04 * k
	return {
		upper = true,
		rot = { neck = Vector3.new(-3, 0, 0) },
		arms = {
			R = { target = Vector3.new(0.32 * k, -0.25 * k + b, -1.05 * k), pole = Vector3.new(0.8, -1, 0.5), chest = true },
			L = { target = Vector3.new(-0.32 * k, -0.25 * k + b, -1.05 * k), pole = Vector3.new(-0.8, -1, 0.5), chest = true },
		},
	}
end

local function bezier(a: Vector3, b: Vector3, c: Vector3, u: number): Vector3
	return a:Lerp(b, u):Lerp(b:Lerp(c, u), u)
end

-- Wind-up that deepens with the power p (0..1): throwing arm back, torso coiled, back leg loaded.
local WIND = Vector3.new(1.35, 0.7, 1.15)
function BodyPose.charge(rig: Rig, p: number, t: number)
	local k = rig.scale
	local fr, fl = BodyPose.restFeet(rig)
	local shake = math.sin(t * 40) * (0.3 + p * 1.6)
	return {
		root = { pos = Vector3.new(0, -(0.1 + p * 0.45) * k, (0.05 + p * 0.25) * k), rot = Vector3.new(-p * 6, -(8 + p * 22), 0) },
		rot = { waist = Vector3.new(0, -p * 18 + shake * 0.3, 0), neck = Vector3.new(-2, 10 + p * 34, 0) },
		legs = {
			R = { target = fr + Vector3.new(0.15 * k, 0, 0.65 * k), pole = Vector3.new(0.3, 0, -1) },
			L = { target = fl + Vector3.new(-0.1 * k, 0, -0.5 * k), pole = Vector3.new(-0.2, 0, -1) },
		},
		arms = {
			R = { target = Vector3.new(0.55, 0.0, -0.9):Lerp(WIND, smooth(p)) * k + Vector3.new(0, shake * 0.01, 0), pole = Vector3.new(0.6, -1, 0.4), chest = true },
			L = { target = Vector3.new(-0.35, 0.1, -1.1):Lerp(Vector3.new(-0.45, 0.45, -1.75), p) * k, pole = Vector3.new(-0.6, -1, 0.2), chest = true },
		},
	}
end

-- The throw, u: 0 -> 1. An explosive swing over the top driven by the hips, follow-through
-- across the body, then recovery to standing.
function BodyPose.throw(rig: Rig, u: number, _t: number)
	local k = rig.scale
	local fr, fl = BodyPose.restFeet(rig)
	local swing = math.min(u / 0.26, 1)
	local e = 1 - (1 - swing) ^ 3
	local rec = smooth((u - 0.55) / 0.45)
	local hand = bezier(WIND, Vector3.new(1.0, 1.9, -0.6), Vector3.new(-0.55, -0.55, -1.3), e)
	hand = hand:Lerp(Vector3.new(0.4, -0.3, -0.7), rec)
	local twist = lerp(-30, 26, e) * (1 - rec)
	return {
		root = {
			pos = Vector3.new(0, lerp(-0.55, -0.25, e) * (1 - rec) * k, lerp(0.3, -0.35, e) * (1 - rec) * k),
			rot = Vector3.new(lerp(-6, -16, e) * (1 - rec), twist, 0),
		},
		rot = { waist = Vector3.new(lerp(0, -10, e) * (1 - rec), lerp(-18, 20, e) * (1 - rec), 0), neck = Vector3.new(0, -twist * 0.8, 0) },
		legs = {
			R = { target = fr + Vector3.new(0.15 * k, 0, 0.65 * k):Lerp(Vector3.new(0.1 * k, 0, 0.3 * k), e), pole = Vector3.new(0.3, 0, -1) },
			L = { target = fl + Vector3.new(-0.1 * k, 0, -0.5 * k), pole = Vector3.new(-0.2, 0, -1) },
		},
		arms = {
			R = { target = hand * k, pole = Vector3.new(0.5, -1, 0.6), chest = true },
			L = { target = Vector3.new(-0.45, 0.45, -1.75):Lerp(Vector3.new(-1.0, -0.6, 0.2), e):Lerp(Vector3.new(-0.5, -1.2, -0.3), rec) * k, pole = Vector3.new(-0.6, -1, 0.2), chest = true },
		},
	}
end

-- Double-biceps flex (standing).
function BodyPose.flex(rig: Rig, t: number)
	local k = rig.scale
	local pump = math.sin(t * 6) * 0.06 * k
	local fr, fl = BodyPose.restFeet(rig)
	return {
		root = { pos = Vector3.new(0, -0.15 * k, 0), rot = Vector3.new(-3, 0, 0) },
		rot = { neck = Vector3.new(-8, 0, 0) },
		legs = {
			R = { target = fr + Vector3.new(0.3 * k, 0, 0), pole = Vector3.new(0.4, 0, -1) },
			L = { target = fl - Vector3.new(0.3 * k, 0, 0), pole = Vector3.new(-0.4, 0, -1) },
		},
		arms = {
			R = { target = Vector3.new(1.6 * k, 1.05 * k + pump, -0.15 * k), pole = Vector3.new(1, -1.2, 0.2), chest = true },
			L = { target = Vector3.new(-1.6 * k, 1.05 * k + pump, -0.15 * k), pole = Vector3.new(-1, -1.2, 0.2), chest = true },
		},
	}
end

-- ------------------------------------------------------------------ rep timing

-- Pull-up lift for a rep that started s seconds ago: a strong pull, the chin held over the bar for
-- an instant, then a controlled way down to the dead hang.
BodyPose.PULL_TOP = 0.32
function BodyPose.pullCurve(s: number): number
	if s < 0 then
		return 0
	elseif s < 0.32 then
		local u = s / 0.32
		return 1 - (1 - u) ^ 2.2
	elseif s < 0.42 then
		return 1 + math.sin((s - 0.32) / 0.1 * math.pi) * 0.025
	elseif s < 0.86 then
		return 1 - smooth((s - 0.42) / 0.44)
	end
	return 0
end

-- Kettlebell swing value for a rep that started s seconds ago (see BodyPose.kettlebell).
BodyPose.SWING_TOP = 0.46
function BodyPose.swingCurve(s: number): number
	if s < 0 then
		return 0
	elseif s < 0.2 then
		return -smooth(s / 0.2)
	elseif s < 0.46 then
		local u = (s - 0.2) / 0.26
		return lerp(-1, 1, 1 - (1 - u) ^ 2)
	elseif s < 0.56 then
		return 1
	elseif s < 0.95 then
		return 1 - smooth((s - 0.56) / 0.39)
	end
	return 0
end

-- Generic press/squat effort curve (0 -> 1 -> 0).
function BodyPose.liftCurve(s: number): number
	if s < 0 then
		return 0
	elseif s < 0.3 then
		return smooth(s / 0.3)
	elseif s < 0.4 then
		return 1
	elseif s < 0.85 then
		return 1 - smooth((s - 0.4) / 0.45)
	end
	return 0
end

-- The value of a curve with two overlapping reps: the new one takes over within 0.15 s, so a rep
-- that starts before the last one finished never jumps.
function BodyPose.blendReps(curve: (number) -> number, now: number, last: number?, prev: number?): number
	if not last then
		return curve(math.huge)
	end
	local a = curve(now - last)
	if not prev then
		return a
	end
	local b = curve(now - prev)
	return lerp(b, a, smooth((now - last) / 0.15))
end

return BodyPose

-- Standard R15 (block) and R6 rigs as joint tables, for testing BodyPose without Roblox.
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local Rigs = {}

local function V(x, y, z)
	return Vector3.new(x, y, z)
end

function Rigs.r15(BodyPose, scale: number?)
	local k = scale or 1
	local j, order, sizes = {}, {}, {}
	local function J(key, p0, p1, c0, c1)
		j[key] = { key = key, p0 = p0, p1 = p1, c0 = CFrame.new(c0 * k), c1 = CFrame.new(c1 * k) }
		table.insert(order, key)
	end
	J("root", "HumanoidRootPart", "LowerTorso", V(0, -1, 0), V(0, -0.2, 0))
	J("waist", "LowerTorso", "UpperTorso", V(0, 0.2, 0), V(0, -0.8, 0))
	J("neck", "UpperTorso", "Head", V(0, 0.8, 0), V(0, -0.5, 0))
	for _, s in { { "r", "Right", 1 }, { "l", "Left", -1 } } do
		local x = s[3]
		J(s[1] .. "s", "UpperTorso", s[2] .. "UpperArm", V(1 * x, 0.563, 0), V(-0.5 * x, 0.42, 0))
		J(s[1] .. "e", s[2] .. "UpperArm", s[2] .. "LowerArm", V(0, -0.334, 0), V(0, 0.26, 0))
		J(s[1] .. "w", s[2] .. "LowerArm", s[2] .. "Hand", V(0, -0.5, 0), V(0, 0.125, 0))
	end
	for _, s in { { "r", "Right", 1 }, { "l", "Left", -1 } } do
		local x = s[3]
		J(s[1] .. "h", "LowerTorso", s[2] .. "UpperLeg", V(0.5 * x, -0.2, 0), V(0, 0.42, 0))
		J(s[1] .. "k", s[2] .. "UpperLeg", s[2] .. "LowerLeg", V(0, -0.41, 0), V(0, 0.37, 0))
		J(s[1] .. "a", s[2] .. "LowerLeg", s[2] .. "Foot", V(0, -0.55, 0), V(0, 0.1, 0))
	end
	-- reorder to the module's topological order
	local ord = {}
	for _, e in BodyPose.R15_JOINTS do
		table.insert(ord, e[1])
	end
	local sz = {
		HumanoidRootPart = V(2, 2, 1), LowerTorso = V(2, 0.4, 1), UpperTorso = V(2, 1.6, 1), Head = V(1.2, 1.2, 1.2),
		RightUpperArm = V(1, 1.169, 1), RightLowerArm = V(1, 1.052, 1), RightHand = V(1, 0.3, 1),
		LeftUpperArm = V(1, 1.169, 1), LeftLowerArm = V(1, 1.052, 1), LeftHand = V(1, 0.3, 1),
		RightUpperLeg = V(1, 1.217, 1), RightLowerLeg = V(1, 1.193, 1), RightFoot = V(1, 0.3, 1),
		LeftUpperLeg = V(1, 1.217, 1), LeftLowerLeg = V(1, 1.193, 1), LeftFoot = V(1, 0.3, 1),
	}
	for n, v in sz do
		sizes[n] = v * k
	end
	return BodyPose.build(true, j, ord, sizes, { R = V(0, -0.15, 0) * k, L = V(0, -0.15, 0) * k })
end

function Rigs.r6(BodyPose)
	local j = {}
	local function J(key, p0, p1, c0, c1)
		j[key] = { key = key, p0 = p0, p1 = p1, c0 = c0, c1 = c1 }
	end
	J("root", "HumanoidRootPart", "Torso", CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	J("neck", "Torso", "Head", CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), CFrame.new(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	J("rs", "Torso", "Right Arm", CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), CFrame.new(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	J("ls", "Torso", "Left Arm", CFrame.new(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), CFrame.new(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	J("rh", "Torso", "Right Leg", CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), CFrame.new(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	J("lh", "Torso", "Left Leg", CFrame.new(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), CFrame.new(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	local ord = {}
	for _, e in BodyPose.R6_JOINTS do
		table.insert(ord, e[1])
	end
	local sizes = {
		HumanoidRootPart = V(2, 2, 1), Torso = V(2, 2, 1), Head = V(2, 1, 1),
		["Right Arm"] = V(1, 2, 1), ["Left Arm"] = V(1, 2, 1), ["Right Leg"] = V(1, 2, 1), ["Left Leg"] = V(1, 2, 1),
	}
	return BodyPose.build(false, j, ord, sizes, { R = V(0, -1, 0), L = V(0, -1, 0) })
end

return Rigs

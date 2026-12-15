-- Runtime check of src/client/Poses.luau in the mock environment: R15 and R6 characters go through
-- a pull-up set, the kettlebell, the capsule-ready pose and back to rest without errors.
-- usage: lune run tests/poses_runtime.luau
local Env = require("../tools/ui/env")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local Loader = require("./loader")
local BodyPose = Loader.require("src/shared/BodyPose")
local Rigs = require("./rigs")

local Instance = Env.Instance
local warnings = 0
Env.verbose = false
local Poses = Env.require("src/client/Poses")
local RunService = Env.service("RunService")
local Players = Env.service("Players")
local ws = Env.workspace
local lp = Players.LocalPlayer

-- markers
local world = Instance.new("Folder"); world.Name = "World"; world.Parent = ws
local markers = Instance.new("Folder"); markers.Name = "Markers"; markers.Parent = world
local m = Instance.new("Part"); m.Name = "PullUp1"; m.CFrame = CFrame.new(0, 0.5, 0); m.Parent = markers
m:SetAttribute("barH", 7.75); m:SetAttribute("barF", 0.5); m:SetAttribute("barW", 2.75)

local function makeChar(rigT, r15)
	local char = Instance.new("Model"); char.Name = "Char"
	local parts = {}
	for name, size in rigT.sizes do
		local p = Instance.new("Part"); p.Name = name; p.Size = size; p.Parent = char
		parts[name] = p
	end
	local hum = Instance.new("Humanoid"); hum.RigType = if r15 then roblox.Enum.HumanoidRigType.R15 else roblox.Enum.HumanoidRigType.R6; hum.Parent = char
	for _, key in rigT.order do
		local j = rigT.joints[key]
		local mo = Instance.new("Motor6D")
		mo.Name = (if r15 then BodyPose.R15_JOINTS else BodyPose.R6_JOINTS)[table.find(rigT.order, key)][2]
		mo.Part0 = parts[j.p0]; mo.Part1 = parts[j.p1]; mo.C0 = j.c0; mo.C1 = j.c1; mo.Transform = CFrame.identity
		mo.Parent = parts[j.p1]
	end
	return char, parts
end

for _, case in { { true }, { false } } do
	local r15 = case[1]
	local rigT = if r15 then Rigs.r15(BodyPose) else Rigs.r6(BodyPose)
	local char, parts = makeChar(rigT, r15)
	char.Parent = ws
	lp.Character = char
	local root = BodyPose.hangCFrame(rigT, BodyPose.barOf(m))
	parts.HumanoidRootPart.CFrame = root
	lp:SetAttribute("Training", "pullup")
	lp:SetAttribute("TrainStation", "PullUp1")
	lp:SetAttribute("Plates", 3)
	Poses.start()
	Poses.localRep()
	for i = 1, 40 do
		RunService.PreSimulation:Fire(1 / 60)
	end
	local rs = parts[if r15 then "RightUpperArm" else "Right Arm"]
	local sh = char:FindFirstChild(if r15 then "RightShoulder" else "Right Shoulder", true)
	assert(sh.Transform.LookVector:Dot(Vector3.new(0, 0, -1)) < 0.9, "the arm should be raised on the bar")
	assert(#ws:FindFirstChild("PoseProps"):GetChildren() == 1, "the plates should hang from the belt")
	lp:SetAttribute("Training", "kettlebell")
	for i = 1, 30 do RunService.PreSimulation:Fire(1 / 60) end
	lp:SetAttribute("Training", nil)
	lp:SetAttribute("Pose", "ready")
	for i = 1, 30 do RunService.PreSimulation:Fire(1 / 60) end
	lp:SetAttribute("Pose", nil)
	for i = 1, 60 do RunService.PreSimulation:Fire(1 / 60) end
	assert(sh.Transform == CFrame.identity, "joints return to rest after the pose")
	assert(#ws:FindFirstChild("PoseProps"):GetChildren() == 0, "props removed after training")
	print((if r15 then "R15" else "R6") .. " ok")
	char:Destroy()
end

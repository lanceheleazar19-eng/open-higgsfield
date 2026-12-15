-- Poses creatures with the real client animation code (src/client/Creatures.luau) inside the mock
-- environment and writes every joint's Transform, for tools/voxel/preview_poses.py.
-- usage: lune run tools/voxel/pose_dump.luau OUT.json Species:mode:seconds ...
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")

local Env = require("../ui/env")
local Creatures = Env.require("src/client/Creatures")
local RunService = Env.service("RunService")
local CFrame = require("@lune/roblox").CFrame

local out = {}
for i = 2, #process.args do
	local spec = process.args[i]
	local species, mode, secs = string.match(spec, "^(.-):(%a+):([%d%.]+)$")
	assert(species, "bad spec " .. spec)
	local model = Creatures.build(species, 1)
	model.Parent = Env.workspace
	Creatures.register(model, mode)
	Creatures.setMode(model, mode)
	local e = Creatures._entry(model)
	e.phase = 0
	for _, m in e.motors do
		m.Transform = CFrame.identity -- the engine default (the mock starts empty)
	end
	local s = tonumber(secs) :: number
	-- run enough frames for the eased joints to settle on this moment of the mode
	for _ = 1, 40 do
		e.modeStart = os.clock() - s
		RunService.PreSimulation:Fire(1 / 30)
	end
	local joints = {}
	for name, m in e.motors do
		local c = { m.Transform:GetComponents() }
		joints[name] = c
	end
	out[spec] = { species = species, joints = joints }
	model:Destroy()
end
fs.writeFile(process.args[1], serde.encode("json", out))
print("posed " .. (#process.args - 1))

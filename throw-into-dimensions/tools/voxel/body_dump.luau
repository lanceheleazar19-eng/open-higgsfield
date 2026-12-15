-- Poses the standard R15 and R6 avatars with the game's own BodyPose code and writes every part's
-- CFrame and size, for tools/voxel/preview_body.py (a Blender preview, not a Roblox capture).
-- usage: lune run tools/voxel/body_dump.luau OUT.json
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame

local Loader = require("../../tests/loader")
local BodyPose = Loader.require("src/shared/BodyPose")
local Rigs = require("../../tests/rigs")

local frames = {}
local function add(label: string, rig, root, spec, extra)
	local _, cf = BodyPose.solve(rig, spec)
	local parts = {}
	for name, c in cf do
		local size = rig.sizes[name]
		if size and name ~= "HumanoidRootPart" then
			table.insert(parts, { name = name, cf = { (root * c):GetComponents() }, size = { size.X, size.Y, size.Z } })
		end
	end
	table.insert(frames, { label = label, parts = parts, extra = extra or {} })
end

local barW = 2.75
for _, case in { { "R15", Rigs.r15(BodyPose) }, { "R6", Rigs.r6(BodyPose) } } do
	local name, rig = case[1], case[2]
	local barCF = CFrame.new(0, 7.75, -0.5)
	local root = BodyPose.hangCFrame(rig, barCF, barW)
	local g = BodyPose.pullupSetup(rig, root, barCF, barW, 0)
	local bar = { { "bar", { barCF:GetComponents() }, { 6.5, 0.5, 0.5 } } }
	for _, x in { -3.25, 3.25 } do
		table.insert(bar, { "post", { CFrame.new(x, 3.75, -0.25):GetComponents() }, { 0.5, 7.5, 0.5 } })
	end
	for _, s in { { 0, "dead hang" }, { 0.5, "pulling" }, { 1, "chin over bar" } } do
		add(name .. " pull-up " .. s[2], rig, root, BodyPose.pullup(rig, g, s[1], 0), bar)
	end
	local stand = BodyPose.standCFrame(rig, CFrame.identity, 0)
	for _, s in { { -1, "swing bottom" }, { 1, "swing top" } } do
		local spec, handle = BodyPose.kettlebell(rig, s[1], 0)
		add(name .. " kettlebell " .. s[2], rig, stand, spec, { { "bell", { (stand * CFrame.new(handle - roblox.Vector3.new(0, 0.9, 0))):GetComponents() }, { 1.5, 1.5, 1.5 } } })
	end
	add(name .. " charge", rig, stand, BodyPose.charge(rig, 0.9, 0))
	add(name .. " throw", rig, stand, BodyPose.throw(rig, 0.22, 0))
	add(name .. " capsule ready", rig, stand, BodyPose.ready(rig, 0))
end
fs.writeFile(process.args[1], serde.encode("json", frames))
print(#frames .. " frames")

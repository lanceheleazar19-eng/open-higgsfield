-- Minimal Rojo-style module loader for Lune: lets pure modules that use
-- require(script.Parent.X) run outside Roblox.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local task = require("@lune/task")
local roblox = require("@lune/roblox")

local Loader = {}
local cache = {}

local function node(path: string)
	local n = { __path = path }
	return setmetatable(n, {
		__index = function(_, key)
			if key == "Parent" then
				local parent = string.match(path, "^(.*)/[^/]+$")
				return node(parent)
			end
			return node(path .. "/" .. key)
		end,
	})
end

local function load(n)
	local path = rawget(n, "__path")
	if cache[path] ~= nil then
		return cache[path]
	end
	local file = path .. ".luau"
	if not fs.isFile(file) then
		file = path .. "/init.luau"
	end
	local chunk = luau.load(fs.readFile(file), {
		debugName = file,
		environment = {
			script = node(path),
			require = load,
			task = task,
			CFrame = roblox.CFrame,
			Vector3 = roblox.Vector3,
		},
	})
	local result = chunk()
	cache[path] = result
	return result
end

function Loader.require(path: string)
	return load(node(path))
end

return Loader

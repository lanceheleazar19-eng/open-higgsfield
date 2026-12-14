-- Shows every player's best creatures on the pedestals behind their launch pad.
-- Data comes from the player attribute "Display" (JSON, written by the server).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Creatures = require(script.Parent.Creatures)
local World = require(script.Parent.World)

local Display = {}

local shown: { [Player]: { Model } } = {}
local DISPLAY_MAX_SCALE = 2.2 -- big creatures are capped on pedestals (GDD 6.3); the reveal shows the real size

local function clear(p: Player)
	for _, m in shown[p] or {} do
		m:Destroy()
	end
	shown[p] = {}
end

local function refresh(p: Player)
	clear(p)
	local pad = p:GetAttribute("Pad")
	local raw = p:GetAttribute("Display")
	if type(pad) ~= "number" or pad < 1 or type(raw) ~= "string" then
		return
	end
	local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok or type(list) ~= "table" then
		return
	end
	local slots = World.pedestals[pad]
	if not slots then
		return
	end
	for i, c in list do
		local pos = slots[i]
		if pos then
			local scale = math.min(c.z or 1, DISPLAY_MAX_SCALE)
			local m = Creatures.build(c.s, scale)
			m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(180), 0))
			m.Parent = World.folder
			Creatures.register(m)
			if c.m and c.m ~= "None" then
				Creatures.applyMutation(m, c.m)
			end
			table.insert(shown[p], m)
		end
	end
end

function Display.start()
	local function watch(p: Player)
		p:GetAttributeChangedSignal("Display"):Connect(function()
			refresh(p)
		end)
		p:GetAttributeChangedSignal("Pad"):Connect(function()
			refresh(p)
		end)
		refresh(p)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(clear)
end

return Display

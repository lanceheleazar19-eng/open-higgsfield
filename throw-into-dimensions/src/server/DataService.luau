-- Player profiles: DataStore with retries, session cache and periodic saves.
-- In Studio, DataStores only work if "Enable Studio Access to API Services" is on; otherwise the
-- profile stays in memory (the game still works, it just does not persist).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local DataService = {}

local SCHEMA = 1
local STORE_NAME = "TID_Profiles_v1"

local store: DataStore? = nil
local storeOk = pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local profiles: { [Player]: any } = {}
-- Players whose saved profile could not be read: we never overwrite their real data with a fresh one.
local loadFailed: { [Player]: boolean } = {}

function DataService.default()
	return {
		schema = SCHEMA,
		ether = 0,
		upgrades = { Motor = 1, Tuner = 1, Stabilizer = 1 },
		launches = 0,
		perfects = 0,
		streak = 0,
		bestStreak = 0,
		bestDistance = 0,
		bestiary = {}, -- [species] = { count, bestMetres, sizes = {[id]=true}, mutations = {[id]=true} }
		display = {}, -- up to Config.DisplaySlots creatures { species, rarity, size, scale, metres, mutation, income }
		settings = { lang = "auto", skipRepeats = true },
	}
end

local function reconcile(data)
	local def = DataService.default()
	if type(data) ~= "table" then
		return def
	end
	for k, v in def do
		if data[k] == nil then
			data[k] = v
		end
	end
	for k, v in def.upgrades do
		data.upgrades[k] = data.upgrades[k] or v
	end
	for k, v in def.settings do
		if data.settings[k] == nil then
			data.settings[k] = v
		end
	end
	data.schema = SCHEMA
	return data
end

local function key(player: Player)
	return "u_" .. player.UserId
end

function DataService.load(player: Player)
	local data = nil
	if storeOk and store then
		loadFailed[player] = true
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return (store :: DataStore):GetAsync(key(player))
			end)
			if ok then
				data = result
				loadFailed[player] = nil
				break
			end
			warn(("[Data] load attempt %d failed for %s: %s"):format(attempt, player.Name, tostring(result)))
			task.wait(attempt)
		end
	end
	profiles[player] = reconcile(data)
	return profiles[player]
end

function DataService.get(player: Player)
	return profiles[player]
end

function DataService.save(player: Player)
	local data = profiles[player]
	if not data or not storeOk or not store or loadFailed[player] then
		return
	end
	if RunService:IsStudio() and data.devTouched then
		return -- never save profiles edited with the Studio test panel
	end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(key(player), data)
	end)
	if not ok then
		warn("[Data] save failed for " .. player.Name .. ": " .. tostring(err))
	end
end

function DataService.release(player: Player)
	DataService.save(player)
	profiles[player] = nil
	loadFailed[player] = nil
end

function DataService.reset(player: Player)
	profiles[player] = DataService.default()
	profiles[player].devTouched = true
	return profiles[player]
end

function DataService.start()
	task.spawn(function()
		while true do
			task.wait(Config.SaveIntervalSeconds)
			for _, p in Players:GetPlayers() do
				task.spawn(DataService.save, p)
			end
		end
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			DataService.save(p)
		end
	end)
end

return DataService

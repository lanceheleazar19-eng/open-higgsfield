-- Player profiles (schema 2, GDD v1.4): DataStore with retries, session cache and periodic saves.
-- In Studio, DataStores only work if "Enable Studio Access to API Services" is on; otherwise the
-- profile stays in memory (the game still works, it just does not persist).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local DataService = {}

local SCHEMA = 2
local STORE_NAME = "TID_Profiles_v2" -- v0.1 profiles (Motor/Tuner) are not migrated: the prototype was never published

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
		strength = Config.Strength.start,
		pump = Config.Training.pumpMax,
		pumpT = os.time(),
		equipment = { PullupBar = 0 }, -- owned equipment -> weight plates bought
		capsules = { AmberPod = true },
		capsule = "AmberPod",
		tracks = { Power = 1, Range = 1, Stability = 1 },
		unlocked = 1, -- highest dimension unlocked
		dimension = 1, -- the dimension the portal sends your throws to
		barrier = {}, -- ["dimension index"] = true once a throw broke through its Barrier
		slots = Config.Sanctuary.slotsStart,
		creatures = {}, -- { uid, species, rarity, size, scale, metres, mutation, income, placed }
		nextUid = 1,
		launches = 0,
		perfects = 0,
		streak = 0,
		bestStreak = 0,
		bestDistance = 0,
		reps = 0,
		bestiary = {}, -- [species] = { count, bestMetres, sizes = {[id]=true}, mutations = {[id]=true} }
		settings = { lang = "auto", skipRepeats = true, autoPlace = true, musicVol = 0.8, sfxVol = 1, ambVol = 0.7, shake = true, reduceFlashes = false, muteAll = false, quality = "high", particles = true, cinematic = true },
		trail = { best = 0, stars = 0, tokens = {}, runs = 0 }, -- Creature Trail: best time, stars, tokens found
		lastSeen = 0,
	}
end

local function reconcile(data)
	local def = DataService.default()
	if type(data) ~= "table" or data.schema ~= SCHEMA then
		return def
	end
	for k, v in def do
		if data[k] == nil then
			data[k] = v
		end
	end
	for _, sub in { "tracks", "settings" } do
		for k, v in def[sub] do
			if data[sub][k] == nil then
				data[sub][k] = v
			end
		end
	end
	if data.equipment.PullupBar == nil then
		data.equipment.PullupBar = 0
	end
	data.capsules.AmberPod = true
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
	data.lastSeen = os.time()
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

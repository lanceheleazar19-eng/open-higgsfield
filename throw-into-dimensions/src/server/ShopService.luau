-- Everything bought with Ether: capsule tiers and tracks (Capsule Lab), equipment and plates
-- (Training Zone), sanctuary slots and dimension keys. Plus settings and the Studio test panel.
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Progress = require(Shared.Progress)

local DataService = require(script.Parent.DataService)
local Sync = require(script.Parent.Sync)
local ProgressService = require(script.Parent.ProgressService)
local SanctuaryService = require(script.Parent.SanctuaryService)
local TrainingService = require(script.Parent.TrainingService)

local ShopService = {}

local lastCall: { [Player]: number } = {}

local function spend(d, cost: number): boolean
	if d.ether < cost then
		return false
	end
	d.ether -= cost
	return true
end

local function buyTrack(d, id: string, n: number): (boolean, string?)
	local count = 0
	local cap = Formulas.trackCap(id, Sync.bestTier(d))
	for _ = 1, math.clamp(n, 1, 100) do
		local lvl = d.tracks[id]
		if lvl >= cap then
			break
		end
		if not spend(d, Formulas.trackCost(id, lvl)) then
			break
		end
		d.tracks[id] = lvl + 1
		count += 1
	end
	if count == 0 then
		return false, if d.tracks[id] >= cap then "shop_capped" else "shop_no_ether"
	end
	return true
end

local function onShop(player: Player, kind: any, id: any, n: any)
	local d = DataService.get(player)
	if not d or type(kind) ~= "string" then
		return false
	end
	local t = os.clock()
	if lastCall[player] and t - lastCall[player] < 0.12 then
		return false
	end
	lastCall[player] = t
	local ok, reason = false, nil
	if kind == "track" and type(id) == "string" and d.tracks[id] then
		ok, reason = buyTrack(d, id, if type(n) == "number" then n else 1)
	elseif kind == "capsule" and type(id) == "string" then
		local c = Config.CapsuleById[id]
		if c and not d.capsules[id] then
			if d.unlocked < c.dim then
				reason = "shop_need_dim"
			elseif spend(d, c.cost) then
				d.capsules[id] = true
				d.capsule = id
				ok = true
			else
				reason = "shop_no_ether"
			end
		end
	elseif kind == "equipCapsule" and type(id) == "string" then
		if d.capsules[id] then
			d.capsule = id
			ok = true
		end
	elseif kind == "equipment" and type(id) == "string" then
		local e = Config.EquipmentById[id]
		if e and d.equipment[id] == nil then
			if d.unlocked < e.dim then
				reason = "shop_need_dim"
			elseif spend(d, e.cost) then
				d.equipment[id] = 0
				ok = true
			else
				reason = "shop_no_ether"
			end
		end
	elseif kind == "plate" and type(id) == "string" then
		local plates = d.equipment[id]
		if plates ~= nil and plates < Config.Training.platesMax then
			if spend(d, Formulas.plateCost(id, plates)) then
				d.equipment[id] = plates + 1
				ok = true
			else
				reason = "shop_no_ether"
			end
		end
	elseif kind == "slot" then
		if d.slots < Config.Sanctuary.slotsMax then
			if spend(d, Formulas.slotCost(d.slots)) then
				d.slots += 1
				if d.settings.autoPlace then
					SanctuaryService.autoArrange(d)
				end
				ok = true
			else
				reason = "shop_no_ether"
			end
		end
	elseif kind == "travel" and type(id) == "number" then
		-- the portal takes you to any playable dimension you unlocked; the precision target resets
		local i = math.floor(id)
		if i >= 1 and i <= math.min(d.unlocked, Config.PlayableDimensions) then
			d.dimension = i
			d.target = nil
			player:SetAttribute("Dimension", i)
			ok = true
		else
			reason = "travel_locked"
		end
	elseif kind == "key" then
		-- the key of the next dimension: you must have reached the Barrier of the current one
		local nextDim = d.unlocked + 1
		local dim = Config.Dimensions[nextDim]
		if dim then
			-- you must have broken through the Barrier of the last dimension you unlocked, there
			local cur = Config.DimDefs[d.unlocked]
			local reachedBarrier = cur ~= nil
				and ((d.barrier and d.barrier[tostring(d.unlocked)]) or (d.unlocked == 1 and d.bestDistance >= cur.length))
			if not reachedBarrier then
				reason = "key_need_barrier"
			elseif spend(d, dim.keyCost) then
				d.unlocked = nextDim
				ok = true
			else
				reason = "shop_no_ether"
			end
		end
	end
	Sync.push(player)
	if ok then
		task.defer(ProgressService.check, player)
	end
	return ok, reason
end

local function onSetSetting(player: Player, k: any, v: any)
	local d = DataService.get(player)
	if not d then
		return false
	end
	if k == "lang" and (v == "auto" or v == "en" or v == "es") then
		d.settings.lang = v
	elseif (k == "skipRepeats" or k == "autoPlace" or k == "shake" or k == "reduceFlashes" or k == "muteAll" or k == "particles" or k == "cinematic") and type(v) == "boolean" then
		d.settings[k] = v
	elseif k == "quality" and (v == "low" or v == "medium" or v == "high") then
		d.settings.quality = v
	elseif (k == "musicVol" or k == "sfxVol" or k == "ambVol") and type(v) == "number" and v == v then
		d.settings[k] = math.floor(math.clamp(v, 0, 1) * 20 + 0.5) / 20
	else
		return false
	end
	return true
end

-- ---------------------------------------------------------------- Studio test panel (never in live servers)
local function onDev(player: Player, action: any, arg: any)
	if not RunService:IsStudio() then
		return false
	end
	local d = DataService.get(player)
	if not d then
		return false
	end
	d.devTouched = true
	if action == "money" then
		d.ether += 1e6
	elseif action == "money100" then
		d.ether += 1e8
	elseif action == "barrier" then
		-- enough Strength to reach the Barrier with a good throw, and Range to see the Overcharge
		d.strength = math.max(d.strength, 175000)
		d.tracks.Range = math.max(d.tracks.Range, 4)
		d.launches = math.max(d.launches, 1)
	elseif action == "crater" then
		d.strength = math.max(d.strength, 100000)
		d.launches = math.max(d.launches, 1)
	elseif action == "pump" then
		d.pump = Config.Training.pumpMax
		d.pumpT = os.time()
	elseif action == "offline" then
		-- simulate coming back after 1 hour away (offline earnings popup)
		d.offlinePending = { amount = Formulas.offlineEarnings(Sync.incomePerSecond(d), 3600), seconds = 3600 }
	elseif action == "reset" then
		d = DataService.reset(player)
		Sync.devForce[player] = nil
	elseif action == "force" and type(arg) == "table" then
		local f = Sync.devForce[player] or {}
		for k, v in arg do
			if (k == "rarity" or k == "species" or k == "size" or k == "mutation") and type(v) == "string" then
				f[k] = v
				if k == "rarity" then
					f.species = nil
				elseif k == "species" then
					f.rarity = nil
				end
			end
		end
		Sync.devForce[player] = f
	elseif action == "target_new" then
		local m = Formulas.targetPick(math.random, d.strength)
		d.target = if m then { m = m, misses = 0 } else nil
	elseif action == "clear" then
		Sync.devForce[player] = nil
	elseif action == "quests" then
		-- finish today's dailies and the current tutorial step (to test the rewards)
		ProgressService.ensure(d, player)
		for _, e in d.quests.daily.list do
			e.progress = e.target
		end
		d.quests.base = -1e9
	elseif action == "luck" then
		ProgressService.ensure(d, player)
		d.boosts.luckLaunches += 10
	-- capsules
	elseif action == "capsule" and type(arg) == "table" and Config.CapsuleById[arg.id] then
		d.capsules[arg.id] = true
		d.capsule = arg.id
	elseif action == "capsules_all" then
		for _, c in Config.Capsules do
			d.capsules[c.id] = true
		end
	elseif action == "tracks_max" then
		local c = Config.CapsuleById[d.capsule] or Config.Capsules[1]
		for k, v in c.caps do
			d.tracks[k] = v
		end
	elseif action == "tracks_reset" then
		d.tracks = { Power = 1, Range = 1, Stability = 1 }
	-- training
	elseif action == "gear" and type(arg) == "table" and Config.EquipmentById[arg.id] then
		d.equipment[arg.id] = math.clamp(math.floor(tonumber(arg.plates) or 0), 0, Config.Training.platesMax)
	elseif action == "gear_reset" then
		d.equipment = { PullupBar = 0 }
	elseif action == "frenzy" or action == "challenge" then
		if not TrainingService.dev(player, action) then
			return false, "dev_train_first"
		end
	-- quests and achievements
	elseif action == "quests_reset" then
		d.quests = nil
	elseif action == "adventure_reset" then
		d.trail = { best = 0, stars = 0, tokens = {}, runs = 0 }
		player:SetAttribute("TrailBest", nil)
	elseif action == "new_day" then
		if d.quests then
			d.quests.daily = nil -- new set of challenges
		end
	elseif action == "achievements_ready" then
		d.devAchReady = true
	elseif action == "achievements_reset" then
		d.achievements = {}
		d.devAchReady = nil
		d.cosmetics = Progress.defaultCosmetics()
		ProgressService.attributes(player, d)
	elseif action == "cosmetics_all" then
		ProgressService.ensure(d, player)
		for _, id in Progress.TrailOrder do
			d.cosmetics.owned.trail[id] = true
		end
		for _, id in Progress.ColorOrder do
			d.cosmetics.owned.color[id] = true
		end
		for _, id in Progress.Titles do
			d.cosmetics.owned.title[id] = true
		end
		for _, id in Progress.PlotOrder do
			d.cosmetics.owned.plot[id] = true
		end
	end
	if d then
		ProgressService.ensure(d, player)
		task.defer(ProgressService.check, player)
	end
	Sync.push(player)
	return true
end

function ShopService.start()
	Net.get("Shop").OnServerInvoke = onShop
	Net.get("SetSetting").OnServerInvoke = onSetSetting
	Net.get("Dev").OnServerInvoke = onDev
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		lastCall[p] = nil -- rate-limit stamps would otherwise pile up for the server's lifetime
	end)
end

return ShopService

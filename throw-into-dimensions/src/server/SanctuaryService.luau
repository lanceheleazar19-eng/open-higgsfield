-- Creature Sanctuary (GDD 8.2): plot assignment, storage and placement, Ether over time, offline earnings.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local Sync = require(script.Parent.Sync)
local ProgressService = require(script.Parent.ProgressService)

local SanctuaryService = {}

local plotOwner: { [number]: Player } = {}

function SanctuaryService.assignPlot(player: Player): number
	for i = 1, Config.Sanctuary.plots do
		if not plotOwner[i] then
			plotOwner[i] = player
			player:SetAttribute("Plot", i)
			player:SetAttribute("Pad", i) -- each plot has its launch pad
			return i
		end
	end
	player:SetAttribute("Plot", 0)
	player:SetAttribute("Pad", 1)
	return 0
end

function SanctuaryService.releasePlot(player: Player)
	for i, p in plotOwner do
		if p == player then
			plotOwner[i] = nil
		end
	end
end

local function placedCount(d): number
	local n = 0
	for _, c in d.creatures do
		if c.placed then
			n += 1
		end
	end
	return n
end

local function weakest(d, placed: boolean)
	local w, wi = nil, nil
	for i, c in d.creatures do
		if (c.placed == true) == placed and (not w or c.income < w.income) then
			w, wi = c, i
		end
	end
	return w, wi
end

-- A new creature arrives from a launch. Auto-place it if there is a free slot or it beats the weakest.
function SanctuaryService.add(d, c): string
	c.uid = d.nextUid
	d.nextUid += 1
	c.placed = false
	table.insert(d.creatures, c)
	local result = "stored"
	if placedCount(d) < d.slots then
		c.placed = true
		result = "placed"
	elseif d.settings.autoPlace then
		local w = weakest(d, true)
		if w and c.income > w.income then
			w.placed = false
			c.placed = true
			result = "placed"
		end
	end
	-- storage full: release the weakest stored creature
	local stored = #d.creatures - placedCount(d)
	if stored > Config.Sanctuary.storage then
		local _, wi = weakest(d, false)
		if wi then
			table.remove(d.creatures, wi)
			result = if result == "placed" then "placed" else "released"
		end
	end
	return result
end

local function find(d, uid)
	for _, c in d.creatures do
		if c.uid == uid then
			return c
		end
	end
	return nil
end

function SanctuaryService.autoArrange(d)
	table.sort(d.creatures, function(a, b)
		return a.income > b.income
	end)
	for i, c in d.creatures do
		c.placed = i <= d.slots
	end
end

local function onSanctuary(player: Player, action: string, uid: any)
	local d = DataService.get(player)
	if not d or type(action) ~= "string" then
		return false
	end
	if action == "auto" then
		SanctuaryService.autoArrange(d)
	elseif action == "place" and type(uid) == "number" then
		local c = find(d, uid)
		if not c or c.placed then
			return false
		end
		if placedCount(d) >= d.slots then
			local w = weakest(d, true)
			if not w then
				return false
			end
			w.placed = false
		end
		c.placed = true
		ProgressService.event(player, "place", 1)
	elseif action == "store" and type(uid) == "number" then
		local c = find(d, uid)
		if not c or not c.placed then
			return false
		end
		c.placed = false
	elseif action == "autoToggle" then
		d.settings.autoPlace = not d.settings.autoPlace
	else
		return false
	end
	Sync.push(player)
	task.defer(ProgressService.check, player)
	return true
end

-- Offline earnings: computed on join from the server clock; the player collects them with a tap.
function SanctuaryService.onJoin(_player: Player, d)
	if d.lastSeen and d.lastSeen > 0 then
		local away = os.time() - d.lastSeen
		local earned = Formulas.offlineEarnings(Sync.incomePerSecond(d), away)
		if earned > 0 then
			d.offlinePending = { amount = earned, seconds = away }
		end
	end
	d.lastSeen = os.time()
end

local function onClaimOffline(player: Player)
	local d = DataService.get(player)
	if not d or not d.offlinePending then
		return 0
	end
	local amount = d.offlinePending.amount
	d.ether += amount
	d.offlinePending = nil
	Sync.push(player)
	return amount
end

function SanctuaryService.start()
	Net.get("Sanctuary").OnServerInvoke = onSanctuary
	Net.get("ClaimOffline").OnServerInvoke = onClaimOffline
	-- Ether over time from the creatures living in each plot
	task.spawn(function()
		local ticks = 0
		while true do
			task.wait(1)
			ticks += 1
			if ticks % 10 == 0 then
				for _, p in Players:GetPlayers() do
					task.spawn(ProgressService.check, p)
				end
			end
			for _, p in Players:GetPlayers() do
				local d = DataService.get(p)
				if d then
					local inc = Sync.incomePerSecond(d)
					if inc > 0 then
						d.ether += inc
						ProgressService.event(p, "ether", inc)
						Sync.partial(p, { ether = d.ether, perSec = inc })
						local ls = p:FindFirstChild("leaderstats")
						if ls then
							(ls:FindFirstChild("Ether") :: NumberValue).Value = math.floor(d.ether)
						end
					end
				end
			end
		end
	end)
end

return SanctuaryService

-- Quests, achievements, cosmetics, temporary luck boosts and friendly competition (v0.3).
-- Server-authoritative: the client only asks to claim a finished reward or to equip something owned.

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local Progress = require(Shared.Progress)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local Sync = require(script.Parent.Sync)

local ProgressService = {}


-- ---------------------------------------------------------------- profile fields
function ProgressService.ensure(d, player: Player?)
	d.stats = d.stats or {}
	local st = d.stats
	st.found = st.found or {}
	st.perfectReps = st.perfectReps or 0
	st.bestCombo = st.bestCombo or 0
	st.frenzies = st.frenzies or 0
	st.etherEarned = st.etherEarned or 0
	st.bullseyes = st.bullseyes or 0
	st.bullseyeStreak = st.bullseyeStreak or 0
	st.bestBullseyeStreak = st.bestBullseyeStreak or 0
	d.pity = d.pity or { Epic = 0, Legendary = 0 }
	d.boosts = d.boosts or { luckLaunches = 0 }
	d.cosmetics = d.cosmetics or Progress.defaultCosmetics()
	d.cosmetics.owned.plot = d.cosmetics.owned.plot or { Meadow = true }
	d.cosmetics.equipped.plot = d.cosmetics.equipped.plot or "Meadow"
	d.achievements = d.achievements or {} -- [id] = true once claimed
	d.quests = d.quests or { step = 1, base = 0 }
	local q = d.quests
	if q.step <= #Progress.Tutorial and q.base == nil then
		q.base = 0
	end
	-- challenges: 3 open at a time, no expiry (older profiles keep their current ones)
	if not q.daily then
		q.daily = { seq = 0, level = Progress.level(d), list = {}, done = 0 }
		for i = 1, Progress.DailyCount do
			q.daily.list[i] = ProgressService.newChallenge(d, player)
		end
	end
	q.daily.done = q.daily.done or 0
	q.daily.seq = q.daily.seq or (q.daily.day or 0)
end

-- a fresh challenge sized for the player's level now
function ProgressService.newChallenge(d, player: Player?)
	local q = d.quests
	q.daily.seq += 1
	local level = Progress.level(d)
	q.daily.level = level
	local open = {}
	for _, e in q.daily.list do
		table.insert(open, e.id)
	end
	local id = Progress.pickChallenge(q.daily.seq, if player then player.UserId else 0, level, Formulas.maxReach(d.strength or 0), open)
	return { id = id, target = Progress.DailyById[id].target[level], progress = 0, claimed = false }
end

-- ---------------------------------------------------------------- views for the client
local function tutorialView(d)
	local q = d.quests
	local def = Progress.Tutorial[q.step]
	if not def then
		return nil
	end
	local value = Progress.metric(d, def.metric)
	local progress = if def.count then value - (q.base or 0) else value
	return {
		id = def.id,
		step = q.step,
		total = #Progress.Tutorial,
		progress = math.clamp(progress, 0, def.target),
		target = def.target,
		done = progress >= def.target,
		reward = def.reward,
	}
end

function ProgressService.view(d)
	local q = d.quests
	local dailies = {}
	for _, e in q.daily.list do
		table.insert(dailies, { id = e.id, progress = math.min(e.progress, e.target), target = e.target, claimed = e.claimed, done = e.progress >= e.target })
	end
	local ach = {}
	for _, a in Progress.Achievements do
		local v = Progress.metric(d, a.metric)
		local done = Progress.achieved(d, a)
		ach[a.id] = { progress = if done then a.target else math.min(v, a.target), target = a.target, done = done, claimed = d.achievements[a.id] == true }
	end
	return {
		tutorial = tutorialView(d),
		daily = dailies,
		dailyReward = Progress.dailyReward(q.daily.level),
		dailyBonusReady = q.daily.done >= Progress.DailyBonusEvery,
		dailyBonusProgress = math.min(q.daily.done, Progress.DailyBonusEvery),
		achievements = ach,
		cosmetics = d.cosmetics,
		boosts = d.boosts,
		pity = d.pity,
	}
end

-- count of things ready to claim (badge on the Quests button)
function ProgressService.claimable(d): number
	local n = 0
	local tv = tutorialView(d)
	if tv and tv.done then
		n += 1
	end
	for _, e in d.quests.daily.list do
		if e.progress >= e.target and not e.claimed then
			n += 1
		end
	end
	for _, a in Progress.Achievements do
		if not d.achievements[a.id] and Progress.achieved(d, a) then
			n += 1
		end
	end
	return n
end

-- ---------------------------------------------------------------- events from gameplay
-- kind: launch, perfect, rep, perfectRep, combo(value), streak(value), findRare, findEpic,
-- place, distance(value), ether(amount), frenzy
function ProgressService.event(player: Player, kind: string, amount: number?)
	local d = DataService.get(player)
	if not d then
		return
	end
	ProgressService.ensure(d, player)
	local a = amount or 1
	local changed = false
	for _, e in d.quests.daily.list do
		local def = Progress.DailyById[e.id]
		if def and def.event == kind and not e.claimed then
			local before = e.progress
			if def.mode == "max" then
				e.progress = math.max(e.progress, a)
			else
				e.progress += a
			end
			if before < e.target and e.progress >= e.target then
				Sync.toast(player, "quest_ready", { quest = "quest_" .. e.id })
				changed = true
			end
		end
	end
	if kind == "ether" then
		d.stats.etherEarned += a
	end
	return changed
end

-- called after any change that may finish the tutorial step or an achievement
local announced: { [Player]: { [string]: boolean } } = {}
function ProgressService.check(player: Player)
	local d = DataService.get(player)
	if not d then
		return
	end
	ProgressService.ensure(d, player)
	announced[player] = announced[player] or {}
	local seen = announced[player]
	local tv = tutorialView(d)
	if tv and tv.done and not seen["t" .. tv.id] then
		seen["t" .. tv.id] = true
		Sync.toast(player, "quest_ready", { quest = "quest_" .. tv.id })
	end
	for _, a in Progress.Achievements do
		if not d.achievements[a.id] and not seen[a.id] and Progress.achieved(d, a) then
			seen[a.id] = true
			Net.get("Toast"):FireClient(player, "ach_unlocked", { ach = "ach_" .. a.id }, "achievement")
		end
	end
end

-- ---------------------------------------------------------------- rewards
local function give(_player: Player, d, reward)
	if reward.ether then
		d.ether += reward.ether
	end
	if reward.strength then
		d.strength += reward.strength
	end
	if reward.luckBoost then
		d.boosts.luckLaunches = (d.boosts.luckLaunches or 0) + reward.luckBoost
	end
	if reward.unlock then
		local u = reward.unlock
		d.cosmetics.owned[u.kind][u.id] = true
	end
	return reward
end

local function onClaim(player: Player, kind: any, id: any)
	local d = DataService.get(player)
	if not d then
		return false
	end
	ProgressService.ensure(d, player)
	local reward
	if kind == "tutorial" then
		local tv = tutorialView(d)
		if not tv or not tv.done then
			return false, "quest_not_done"
		end
		reward = give(player, d, tv.reward)
		d.quests.step += 1
		local nextDef = Progress.Tutorial[d.quests.step]
		d.quests.base = if nextDef then Progress.metric(d, nextDef.metric) else 0
	elseif kind == "daily" then
		local list = d.quests.daily.list
		for i, e in list do
			if e.id == id and not e.claimed and e.progress >= e.target then
				reward = give(player, d, { ether = Progress.dailyReward(d.quests.daily.level) })
				d.quests.daily.done += 1
				list[i] = ProgressService.newChallenge(d, player) -- the next one appears right away
				break
			end
		end
	elseif kind == "dailyBonus" then
		if d.quests.daily.done >= Progress.DailyBonusEvery then
			d.quests.daily.done -= Progress.DailyBonusEvery
			reward = give(player, d, { luckBoost = Progress.DailyBonusLuckLaunches })
		end
	elseif kind == "achievement" then
		local a = Progress.AchievementById[id]
		if a and not d.achievements[a.id] and Progress.achieved(d, a) then
			d.achievements[a.id] = true
			reward = give(player, d, { ether = a.ether, unlock = a.unlock })
		end
	end
	if not reward then
		return false, "quest_not_done"
	end
	task.defer(Sync.push, player)
	task.defer(ProgressService.check, player)
	return true, reward
end

local function onEquip(player: Player, slot: any, id: any)
	local d = DataService.get(player)
	if not d then
		return false
	end
	ProgressService.ensure(d, player)
	if (slot == "trail" or slot == "color" or slot == "title" or slot == "plot") and type(id) == "string" and d.cosmetics.owned[slot][id] then
		d.cosmetics.equipped[slot] = id
		ProgressService.attributes(player, d)
		task.defer(Sync.push, player)
		return true
	end
	return false
end

-- cosmetics replicate through Player attributes so everyone sees your trail, colour and title
function ProgressService.attributes(player: Player, d)
	local eq = d.cosmetics.equipped
	player:SetAttribute("Trail", eq.trail)
	player:SetAttribute("CapColor", eq.color)
	player:SetAttribute("Title", eq.title)
	player:SetAttribute("PlotTheme", eq.plot or "Meadow")
end

-- ---------------------------------------------------------------- friendly competition
-- best launch of this server (resets when the server closes)
local serverBest = { distance = 0, userId = 0, name = "" }

function ProgressService.onLaunchResult(player: Player, distance: number, wasBest: number)
	local out = { record = distance > wasBest + 0.5 and wasBest > 0 }
	if distance > serverBest.distance + 0.5 then
		local prev = serverBest
		serverBest = { distance = distance, userId = player.UserId, name = player.DisplayName }
		if prev.userId ~= player.UserId and prev.distance > 0 and #Players:GetPlayers() > 1 then
			Net.get("Announce"):FireAllClients({ kind = "serverBest", player = player.DisplayName, metres = math.floor(distance), beat = prev.name })
		end
		out.serverBest = true
	end
	return out
end

function ProgressService.serverBest()
	return serverBest
end

-- consume one launch of a luck boost; returns the multiplier for this launch
function ProgressService.consumeLuckBoost(d): number
	if d.boosts and (d.boosts.luckLaunches or 0) > 0 then
		d.boosts.luckLaunches -= 1
		return 2
	end
	return 1
end

function ProgressService.start()
	Sync.extra = function(d)
		ProgressService.ensure(d, nil)
		return ProgressService.view(d)
	end
	Sync.claimable = function(d)
		ProgressService.ensure(d, nil)
		return ProgressService.claimable(d)
	end
	Net.get("Claim").OnServerInvoke = onClaim
	Net.get("Equip").OnServerInvoke = onEquip
	Players.PlayerRemoving:Connect(function(p)
		announced[p] = nil
	end)
end

return ProgressService

-- Creature Trail (Creature Adventures prototype): starts a run with one of your creatures, checks
-- the finished run against the shared rules and pays fixed, guaranteed rewards.
-- Nothing is lost by leaving mid-run: an unfinished run simply pays nothing and costs nothing.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Trail = require(Shared.Trail)

local DataService = require(script.Parent.DataService)
local Sync = require(script.Parent.Sync)
local ProgressService = require(script.Parent.ProgressService)

local TrailService = {}

local runs: { [Player]: { id: number, ability: string, species: string, t0: number } } = {}
local nextId = 0

local function ensure(d)
	d.trail = d.trail or {}
	local t = d.trail
	t.best = t.best or 0 -- seconds, 0 = no run finished yet
	t.stars = t.stars or 0
	t.tokens = t.tokens or {}
	t.runs = t.runs or 0
	return t
end

local function owns(d, species: string): boolean
	for _, c in d.creatures do
		if c.species == species then
			return true
		end
	end
	return false
end

local function onTrail(player: Player, action: string, arg: any)
	local d = DataService.get(player)
	if not d or type(action) ~= "string" then
		return nil
	end
	local tr = ensure(d)
	if action == "start" then
		if type(arg) ~= "string" or not Config.CreatureById[arg] or not owns(d, arg) then
			return nil
		end
		nextId += 1
		local run = { id = nextId, ability = Trail.abilityOf(arg), species = arg, t0 = os.clock() }
		runs[player] = run
		player:SetAttribute("TrailRun", arg)
		return { id = run.id, ability = run.ability }
	elseif action == "cancel" then
		runs[player] = nil
		player:SetAttribute("TrailRun", nil)
		return true
	elseif action == "finish" then
		local run = runs[player]
		runs[player] = nil
		player:SetAttribute("TrailRun", nil)
		if not run or type(arg) ~= "table" or arg.id ~= run.id then
			return nil
		end
		local ok, why = Trail.validate(arg, run.ability, os.clock() - run.t0)
		if not ok then
			warn(("[Trail] run from %s refused: %s"):format(player.Name, tostring(why)))
			return nil
		end
		local newTokens = 0
		for _, k in arg.tokens or {} do
			if not tr.tokens[k] then
				tr.tokens[k] = true
				newTokens += 1
			end
		end
		local stars = Trail.starsFor(arg.time)
		local newStars = math.max(0, stars - tr.stars)
		tr.stars = math.max(tr.stars, stars)
		local improved = tr.best > 0 and arg.time < tr.best
		local first = tr.best == 0
		if first or improved then
			tr.best = math.floor(arg.time * 100) / 100
			player:SetAttribute("TrailBest", tr.best)
		end
		tr.runs += 1
		local r = Trail.rewards(Sync.incomePerSecond(d), arg.gems, newTokens, newStars, improved)
		d.ether += r.total
		ProgressService.event(player, "ether", r.total)
		Sync.push(player)
		task.defer(ProgressService.check, player)
		r.starCount = stars
		r.newStars = newStars
		r.newTokens = newTokens
		r.improved = improved
		r.first = first
		r.bestTime = tr.best
		return r
	end
	return nil
end

function TrailService.onJoin(player: Player, d)
	local tr = ensure(d)
	if tr.best > 0 then
		player:SetAttribute("TrailBest", tr.best)
	end
end

function TrailService.start()
	Net.get("Trail").OnServerInvoke = onTrail
	Players.PlayerRemoving:Connect(function(p)
		runs[p] = nil
	end)
end

return TrailService

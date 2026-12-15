-- Runtime check of src/client/TrailRun.luau in the mock environment: builds the trail, plays a
-- whole run with every ability (keys pressed by a tiny bot), shows the results and tears it down.
-- usage: lune run tests/trail_runtime.luau
local Env = require("../tools/ui/env")
local process = require("@lune/process")
local Loader = require("./loader")
local Trail = Loader.require("src/shared/Trail")

Env.verbose = false
Env.loadMetrics("tools/ui/fontmetrics.json")
local UI = Env.require("src/client/UI")
local State = Env.require("src/client/State")
local TrailRun = Env.require("src/client/TrailRun")
local RunService = Env.service("RunService")

State.profile = { perSec = 120, trail = { best = 0, stars = 0, tokens = {} }, settings = {} }
local Hud = Env.require("src/client/Hud")
local gui = UI.screen("HUD", 1)
local canvas = UI.canvas(gui)
Hud.build(canvas)
TrailRun.init(canvas)

local finished, failed = 0, 0
local lastFinish, current, refused
Env.onInvoke = function(name, action, arg)
	if name ~= "Trail" then
		return nil
	end
	if action == "start" then
		current = Trail.abilityOf(arg)
		return { id = 7, ability = current }
	elseif action == "finish" then
		lastFinish = arg
		-- the same check the server runs (the countdown has passed on the server clock too)
		local ok, why = Trail.validate(arg, current, arg.time + Trail.COUNTDOWN + 0.5)
		refused = if ok then nil else why
		if not ok then
			return nil
		end
		local r = Trail.rewards(120, arg.gems, #arg.tokens, 1, false)
		r.starCount, r.newStars, r.newTokens, r.improved, r.first, r.bestTime = Trail.starsFor(arg.time), 1, #arg.tokens, false, true, arg.time
		return r
	end
	return true
end

for _, species in { "Chomplet", "Mossback", "Ptero-Pip", "Bonewhale" } do
	lastFinish = nil
	local ok, err = pcall(function()
		TrailRun.start(species)
		assert(TrailRun.active, "run did not start")
		-- countdown (real seconds), then frames until the finish line
		for _ = 1, Trail.COUNTDOWN + 1 do
			RunService.RenderStepped:Fire(1 / 30)
			Env.resumeParked()
		end
		for i = 1, 30 * 60 do
			if i % 40 == 0 then
				TrailRun.jump()
			end
			if i % 90 == 0 then
				TrailRun.ability()
			end
			if i % 70 == 0 then
				TrailRun.move(if i % 140 == 0 then 1 else -1)
			end
			RunService.RenderStepped:Fire(1 / 30)
			if lastFinish then
				break
			end
		end
		assert(lastFinish, "never reached the finish")
		assert(lastFinish.id == 7, "wrong run id")
		assert(refused == nil, "server check refused the run: " .. tostring(refused))
		for _ = 1, 10 do
			RunService.RenderStepped:Fire(1 / 30)
		end
		TrailRun.stop(false)
		assert(not TrailRun.active and not State.busy, "did not restore")
	end)
	if ok then
		finished += 1
		print(("%s ok: %.2f s, %d gems"):format(species, lastFinish.time, lastFinish.gems))
	else
		failed += 1
		print(species .. " FAILED: " .. tostring(err))
		TrailRun.stop(true)
	end
end
-- leaving in the middle of the countdown
TrailRun.start("Chomplet")
TrailRun.stop(true)
assert(not State.busy)
print(("%d runs ok, %d failed"):format(finished, failed))
process.exit(if failed > 0 then 1 else 0)

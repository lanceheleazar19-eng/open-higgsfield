-- Training Zone (GDD 8.1): stations, rhythm reps judged by the server clock, Pump, Strength.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local BodyPose = require(Shared.BodyPose)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local Sync = require(script.Parent.Sync)
local ProgressService = require(script.Parent.ProgressService)

local TrainingService = {}

local TR = Config.Training
local sessions: { [Player]: any } = {}
local occupied: { [Instance]: Player } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function markers(): Folder
	return workspace:WaitForChild("World"):WaitForChild("Markers") :: Folder
end

local function rootOf(player: Player): BasePart?
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Where the avatar is held during the set, measured on its own rig (R15 or R6, any scale):
-- pull-up stations hang it under the bar at arm's length; the others stand it on the floor.
local function holdCFrame(player: Player, station: BasePart, pose: string): CFrame
	local char = player.Character
	local rig = char and BodyPose.fromCharacter(char)
	if pose == "pullup" then
		local bar, w = BodyPose.barOf(station)
		if rig then
			return BodyPose.hangCFrame(rig, bar, w)
		end
		return bar * CFrame.new(0, -3.4, 0.45)
	end
	if rig then
		return BodyPose.standCFrame(rig, station.CFrame, BodyPose.floorOf(station))
	end
	return station.CFrame * CFrame.new(0, 3 + (station:GetAttribute("floorH") or 0), 0)
end

-- back on your feet in front of the station, facing away from it
local function exitCFrame(player: Player, station: BasePart): CFrame
	local at = station.CFrame * CFrame.new(0, 0, -5)
	local char = player.Character
	local rig = char and BodyPose.fromCharacter(char)
	if rig then
		return BodyPose.standCFrame(rig, at, station.Position.Y)
	end
	return at * CFrame.new(0, 3, 0)
end

local function stop(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	sessions[player] = nil
	occupied[s.station] = nil
	player:SetAttribute("Training", nil)
	player:SetAttribute("Plates", nil)
	player:SetAttribute("TrainT0", nil)
	player:SetAttribute("RepAt", nil)
	player:SetAttribute("Combo", nil)
	player:SetAttribute("TrainStation", nil)
	local root = rootOf(player)
	if root then
		root.CFrame = exitCFrame(player, s.station)
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = false
	end
end
TrainingService.stop = stop

local function start(player: Player, stationName: any)
	local d = DataService.get(player)
	if not d or type(stationName) ~= "string" or sessions[player] then
		return nil
	end
	local station = markers():FindFirstChild(stationName) :: BasePart?
	local root = rootOf(player)
	if not station or not root then
		return nil
	end
	local eqId = station:GetAttribute("equipment")
	local eq = eqId and Config.EquipmentById[eqId]
	if not eq then
		return nil
	end
	if d.equipment[eq.id] == nil then
		return { error = if d.unlocked < eq.dim then "train_locked_dim" else "train_buy_first", equipment = eq.id }
	end
	if occupied[station] and occupied[station] ~= player then
		return { error = "train_busy" }
	end
	if (root.Position - station.Position).Magnitude > 24 then
		return nil
	end
	occupied[station] = player
	local t0 = now()
	sessions[player] = { station = station, equipment = eq.id, t0 = t0, lastRep = 0, combo = 0, reps = 0, challengeAt = nil }
	local hold = holdCFrame(player, station, eq.pose)
	root.Anchored = true
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = hold
	player:SetAttribute("TrainStation", station.Name)
	player:SetAttribute("Training", eq.pose)
	player:SetAttribute("Plates", d.equipment[eq.id] or 0) -- everyone sees the weight you lift
	player:SetAttribute("TrainT0", t0)
	return { t0 = t0, equipment = eq.id, pose = eq.pose, hold = hold, plates = d.equipment[eq.id], pump = Sync.pump(d), strength = d.strength }
end

function TrainingService.comboMult(combo: number): number
	local m = 1
	for _, tier in TR.comboTiers do
		if combo >= tier.at then
			m = tier.mult
		end
	end
	return m
end

local function rep(player: Player, clientTime: any, auto: any)
	local d = DataService.get(player)
	local s = sessions[player]
	if not d or not s or type(clientTime) ~= "number" then
		return nil
	end
	local t = now()
	local minGap = if auto == true then TR.autoPeriod - 0.15 else 1 / TR.maxRepsPerSecond
	if t - s.lastRep < minGap or s.challengeAt then
		return nil -- rate limit: max 1.5 reps per second, no auto-clickers
	end
	s.lastRep = t
	local pressAt = t
	if clientTime <= t + 0.05 and clientTime >= t - TR.latencyTolerance and clientTime >= s.t0 then
		pressAt = clientTime
	end
	local quality = if auto == true then "good" else Formulas.repQuality(pressAt - s.t0)
	local pump = Sync.pump(d)
	local pumped = pump >= 1
	if pumped then
		d.pump -= 1
	end
	local plates = d.equipment[s.equipment] or 0
	if quality == "perfect" then
		s.combo += 1
	elseif auto ~= true then
		s.combo = 0
	end
	local mult = if auto == true then TR.autoMult else TrainingService.comboMult(s.combo)
	local gain = Formulas.repGain(s.equipment, plates, pumped, quality) * mult
	local reachBefore = Formulas.maxReach(d.strength)
	d.strength += gain
	d.reps += 1
	s.reps += 1
	ProgressService.ensure(d, player)
	ProgressService.event(player, "rep", 1)
	if quality == "perfect" then
		d.stats.perfectReps += 1
		ProgressService.event(player, "perfectRep", 1)
	end
	if s.combo > d.stats.bestCombo then
		d.stats.bestCombo = s.combo
	end
	ProgressService.event(player, "combo", s.combo)
	local frenzy = s.combo == TR.frenzyAt
	if frenzy then
		d.stats.frenzies += 1
		ProgressService.event(player, "frenzy", 1)
	end
	local challenge = s.reps % TR.challengeEvery == 0
	if challenge then
		s.challengeAt = t
	end
	if s.reps % 5 == 0 or frenzy then
		task.defer(ProgressService.check, player)
	end
	player:SetAttribute("RepAt", t)
	player:SetAttribute("Combo", s.combo)
	local flex = s.combo > 0 and s.combo % TR.flexEvery == 0
	if flex then
		-- everyone in the server sees the strength pose (Poses.luau on each client)
		player:SetAttribute("Pose", "flex")
		player:SetAttribute("PoseT", t)
		task.delay(1.6, function()
			if player.Parent and player:GetAttribute("Pose") == "flex" then
				player:SetAttribute("Pose", nil)
			end
		end)
	end
	Sync.attributes(player)
	return {
		gain = gain,
		quality = quality,
		pumped = pumped,
		pump = d.pump,
		strength = d.strength,
		reach = Formulas.maxReach(d.strength),
		reachBefore = reachBefore,
		combo = s.combo,
		mult = mult,
		flex = flex,
		frenzy = frenzy,
		challenge = challenge,
		auto = auto == true,
	}
end

-- Power challenge: the client taps as fast as it can for challengeSeconds and reports the count.
local function challenge(player: Player, taps: any)
	local d = DataService.get(player)
	local s = sessions[player]
	if not d or not s or not s.challengeAt or type(taps) ~= "number" then
		return nil
	end
	local t = now()
	local elapsed = t - s.challengeAt
	s.challengeAt = nil
	if elapsed < TR.challengeSeconds - 0.5 or elapsed > TR.challengeSeconds + 4 then
		return nil
	end
	local n = math.clamp(math.floor(taps), 0, TR.challengeMaxTaps)
	local plates = d.equipment[s.equipment] or 0
	local gain = Formulas.repGain(s.equipment, plates, false, "good") * n * TR.challengeTapValue
	d.strength += gain
	s.lastRep = t
	Sync.attributes(player)
	return { gain = gain, taps = n, strength = d.strength, reach = Formulas.maxReach(d.strength) }
end

local function onTrain(player: Player, action: any, arg: any)
	if action == "start" then
		return start(player, arg)
	elseif action == "rep" then
		return rep(player, arg, false)
	elseif action == "auto" then
		return rep(player, arg, true)
	elseif action == "challenge" then
		return challenge(player, arg)
	elseif action == "stop" then
		stop(player)
		local d = DataService.get(player)
		if d then
			Sync.push(player)
		end
		return true
	end
	return nil
end

function TrainingService.isTraining(player: Player): boolean
	return sessions[player] ~= nil
end

-- Studio test panel: make the next rep reach FRENZY or open the Power Challenge
function TrainingService.dev(player: Player, what: string): boolean
	local s = sessions[player]
	if not s then
		return false
	end
	if what == "frenzy" then
		s.combo = TR.frenzyAt - 1
	elseif what == "challenge" then
		s.reps += (TR.challengeEvery - 1) - (s.reps % TR.challengeEvery)
	end
	return true
end

function TrainingService.start()
	Net.get("Train").OnServerInvoke = onTrain
	-- a respawn ends the set (the new character starts free, the station is released)
	local function watch(p: Player)
		p.CharacterAdded:Connect(function()
			if sessions[p] then
				stop(p)
			end
		end)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		local s = sessions[p]
		if s then
			occupied[s.station] = nil
			sessions[p] = nil
		end
	end)
end

return TrainingService

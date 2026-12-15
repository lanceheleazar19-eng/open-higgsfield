-- Client entry point: loading screen -> the prebuilt world comes alive (WorldFx) -> HUD, panels,
-- training, plots, poses -> the launch loop on your pad.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Loc = require(Shared.Localization)
local Net = require(Shared.Net)

local Client = script.Parent
local UI = require(Client.UI)
local State = require(Client.State)
local WorldFx = require(Client.WorldFx)
local Hud = require(Client.Hud)
local Panels = require(Client.Panels)
local Training = require(Client.Training)
local Sanctuary = require(Client.Sanctuary)
local Poses = require(Client.Poses)
local Flight = require(Client.Flight)
local Reveal = require(Client.Reveal)
local CameraRig = require(Client.CameraRig)
local Cinematic = require(Client.Cinematic)
local Impact = require(Client.Impact)
local Audio = require(Client.Audio)
local Graphics = require(Client.Graphics)
local TrailRun = require(Client.TrailRun)

local T = Loc.T
local player = Players.LocalPlayer

Audio.start()

-- language: automatic from the Roblox locale until the profile says otherwise (GDD 13.4)
Loc.set(Loc.fromLocaleId(player.LocaleId))

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

-- ---------------------------------------------------------------- loading screen
local loadGui = UI.screen("Loading", 50)
local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.fromRGB(36, 24, 80)
bg.Parent = loadGui
UI.gradient(bg, Color3.fromRGB(110, 70, 255), Color3.fromRGB(20, 12, 50))
local loadCanvas = UI.canvas(loadGui)
local loadTitle = UI.text(loadCanvas, {
	text = T("game_title"),
	font = UI.TITLE,
	size = UDim2.fromOffset(900, 120),
	pos = UDim2.fromScale(0.5, 0.38),
	anchor = Vector2.new(0.5, 0.5),
	color = UI.GOLD,
	max = 100,
	strokeSize = 6,
})
UI.pop(loadTitle, 0.6)
UI.text(loadCanvas, {
	text = T("loading"),
	size = UDim2.fromOffset(700, 44),
	pos = UDim2.fromScale(0.5, 0.58),
	anchor = Vector2.new(0.5, 0.5),
	max = 34,
})
local loadBar = UI.frame(loadCanvas, {
	size = UDim2.fromOffset(600, 26),
	pos = UDim2.fromScale(0.5, 0.66),
	anchor = Vector2.new(0.5, 0.5),
	color = Color3.fromRGB(30, 20, 60),
	radius = 13,
})
local loadFill = UI.frame(loadBar, { size = UDim2.fromScale(0.1, 1), color = UI.CYAN, radius = 13, stroke = false })
UI.tween(loadFill, 2.5, { Size = UDim2.fromScale(0.85, 1) })

WorldFx.start()
loadFill.Size = UDim2.fromScale(1, 1)

-- ---------------------------------------------------------------- HUD and systems
local hudGui = UI.screen("HUD", 5)
local canvas = UI.canvas(hudGui)
Hud.build(canvas)
Panels.init(canvas)
Reveal.init(canvas)
Training.init(canvas)
TrailRun.init(canvas)
Poses.start()
Sanctuary.start()

-- quest tracker (top right) and the Quests badge, from the profile's progress view
local function questText(id: string, target: number, tutorial: boolean): string
	return T((if tutorial then "quest_t_" else "quest_d_") .. string.sub(id, 3), { n = Loc.group(target) })
end

local function refreshQuests(p)
	local pr = p.progress
	if not pr then
		return
	end
	Hud.setBadge("quests", (p.claimable or 0) > 0)
	local tv = pr.tutorial
	if tv then
		Hud.setQuest(
			T("quests_tutorial") .. "  " .. tv.step .. "/" .. tv.total,
			questText(tv.id, tv.target, true),
			tv.progress / math.max(tv.target, 1),
			Loc.group(math.floor(tv.progress)) .. " / " .. Loc.group(tv.target),
			tv.done
		)
		return
	end
	for _, e in pr.daily or {} do
		if not e.claimed then
			Hud.setQuest(T("quests_daily"), questText(e.id, e.target, false), e.progress / math.max(e.target, 1), Loc.short(math.floor(e.progress)) .. " / " .. Loc.short(e.target), e.done)
			return
		end
	end
	Hud.setQuest(nil)
end

local volumesApplied = { -1, -1, -1 }
local function applyVolumes(st)
	local m, sf, a = st.musicVol or 0.8, st.sfxVol or 1, st.ambVol or 0.7
	if st.muteAll then
		m, sf, a = 0, 0, 0
	end
	CameraRig.shakeOn = st.shake ~= false
	UI.reduceFlashes = st.reduceFlashes == true
	UI.cinematic = st.cinematic ~= false
	CameraRig.comfort = not UI.cinematic or UI.reduceFlashes
	Graphics.apply(st)
	if m ~= volumesApplied[1] or sf ~= volumesApplied[2] or a ~= volumesApplied[3] then
		volumesApplied = { m, sf, a }
		Audio.setVolumes(m, sf, a)
	end
end

Panels.onSettings = applyVolumes

local profileApplied = false
local offlineShown = false
local function onProfile(p)
	State.apply(p)
	if not p.partial and not profileApplied and p.settings then
		profileApplied = true
		Panels.applyLanguage(p.settings.lang)
	end
	if p.settings then
		applyVolumes(p.settings)
	end
	refreshQuests(State.profile or p)
	if not p.partial and not offlineShown and p.offlinePending then
		offlineShown = true
		task.delay(1.2, function()
			Panels.offline(State.profile and State.profile.offlinePending)
		end)
	end
end
Net.get("Profile").OnClientEvent:Connect(onProfile)
local first = Net.get("GetProfile"):InvokeServer()
if first then
	onProfile(first)
end

-- a toast param may itself be a key (a quest or achievement name); resolve it with its target
local function resolveParam(v: any): any
	if type(v) ~= "string" then
		return v
	end
	local pr = State.profile and State.profile.progress
	local id = string.match(v, "^quest_(.+)$")
	if id then
		local target = 1
		if pr and pr.tutorial and pr.tutorial.id == id then
			target = pr.tutorial.target
			return T("quest_t_" .. string.sub(id, 3), { n = Loc.group(target) })
		end
		for _, e in (pr and pr.daily) or {} do
			if e.id == id then
				target = e.target
			end
		end
		local prefix = if string.sub(id, 1, 2) == "t_" then "quest_t_" else "quest_d_"
		return T(prefix .. string.sub(id, 3), { n = Loc.group(target) })
	end
	local aid = string.match(v, "^ach_(.+)$")
	if aid then
		local a = pr and pr.achievements and pr.achievements[aid]
		return T(v, { n = Loc.group(if a then a.target else 1) })
	end
	return v
end

Net.get("Toast").OnClientEvent:Connect(function(key, params, sound)
	if type(key) ~= "string" then
		return
	end
	local resolved = {}
	if type(params) == "table" then
		for k, v in params do
			resolved[k] = resolveParam(v)
		end
	end
	local gold = sound == "achievement" or key == "quest_ready"
	Hud.toast(T(key, resolved), if gold then 3.5 else 2.5, if gold then Color3.fromRGB(120, 85, 10) else nil)
	if type(sound) == "string" then
		Audio.play(sound)
	elseif key == "quest_ready" then
		Audio.play("quest_done")
	else
		Audio.play("notify", { volume = 0.5 })
	end
end)

UI.tween(bg, 0.6, { BackgroundTransparency = 1 })
task.delay(0.65, function()
	loadGui:Destroy()
end)

-- Studio-only test panel button
if RunService:IsStudio() then
	UI.button(canvas, {
		text = "DEV",
		size = UDim2.fromOffset(110, 44),
		pos = UDim2.new(0, 18, 1, -60),
		color = Color3.fromRGB(60, 60, 70),
		max = 22,
		onClick = function()
			Hud.callbacks.open("dev")
		end,
	})
end

-- big discoveries from anyone in the server (localized per client)
Net.get("Announce").OnClientEvent:Connect(function(a)
	if a.kind == "serverBest" then
		Hud.toast(T("server_best_beat", { player = a.player, beat = a.beat, metres = Loc.group(a.metres) }), 4, Color3.fromRGB(110, 70, 20))
		Audio.play("record", { volume = 0.5 })
		return
	end
	local r = Config.Rarities[Config.RarityIndex[a.rarity]]
	local text = T("announce", { player = a.player, creature = a.species, rarity = T("rarity_" .. a.rarity) }) .. "  " .. T("one_in", { n = Loc.group(a.oneIn) })
	Hud.toast(text, 4, if r then UI.rgb(r.color):Lerp(Color3.new(0, 0, 0), 0.55) else nil)
	if r then
		Audio.play("notify", { pitch = 1 + Config.RarityIndex[a.rarity] * 0.05, volume = 0.6 })
	end
end)

-- ---------------------------------------------------------------- travel shortcuts
local function myPad(): number
	local i = player:GetAttribute("Pad") or 1
	return if i < 1 then 1 else i
end

local function teleport(cf: CFrame)
	local char = player.Character
	if char then
		char:PivotTo(cf)
	end
end

Hud.callbacks.travel = function(where: string)
	if State.busy then
		return
	end
	if Training.active then
		Training.stop()
	end
	Panels.close()
	if where == "pad" then
		local s = WorldFx.standCFrame(myPad())
		teleport(s + Vector3.new(0, 3, 0))
	elseif where == "plot" then
		local cf = Sanctuary.plotCFrame(player)
		if cf then
			-- just inside the gate, looking at your creatures
			teleport(cf * CFrame.new(0, 3, -20) * CFrame.Angles(0, math.pi, 0))
		else
			Hud.toast(T("no_plot"), 2.5)
		end
	elseif where == "gym" then
		teleport(CFrame.lookAt(Vector3.new(-62, 27.5, 164), Vector3.new(-62, 27.5, 200)))
	elseif where == "lab" then
		teleport(CFrame.lookAt(Vector3.new(62, 27.5, 176), Vector3.new(62, 27.5, 214)))
	end
	Audio.play("zone_cross", { pitch = 1.4, volume = 0.5 })
end

-- ---------------------------------------------------------------- facilities by proximity (v0.4.1)
-- The HUD only keeps four menus; the gym shop, the capsule lab, Style and the portal open when
-- you walk up to them.
local facilityPrompts: { { prompt: ProximityPrompt, object: string, action: string } } = {}
local function facilityPrompt(markerName: string, offset: Vector3, panel: string, objectKey: string, key: Enum.KeyCode, range: number)
	local m = WorldFx.marker(markerName)
	if not m then
		return
	end
	local a = Instance.new("Attachment")
	a.Name = "Prompt_" .. panel
	a.WorldPosition = m.Position + offset
	a.Parent = m
	local pr = Instance.new("ProximityPrompt")
	pr.KeyboardKeyCode = key
	pr.GamepadKeyCode = if key == Enum.KeyCode.F then Enum.KeyCode.ButtonY else Enum.KeyCode.ButtonX
	pr.HoldDuration = 0
	pr.MaxActivationDistance = range
	pr.RequiresLineOfSight = false
	pr.ObjectText = T(objectKey)
	pr.ActionText = T("prompt_open")
	pr.Parent = a
	pr.Triggered:Connect(function()
		if not State.busy and not Training.active then
			Hud.callbacks.open(panel)
		end
	end)
	table.insert(facilityPrompts, { prompt = pr, object = objectKey, action = "prompt_open" })
end
facilityPrompt("LabCounter", Vector3.new(0, 1, -3), "lab", "sign_lab", Enum.KeyCode.E, 12)
facilityPrompt("LabCounter", Vector3.new(0, 1, -3), "style", "btn_style", Enum.KeyCode.F, 12)
facilityPrompt("TrainingBoard", Vector3.new(0, -8, -6), "gym", "btn_gym", Enum.KeyCode.E, 12)
facilityPrompt("Portal", Vector3.new(0, -19, 22), "portal", "btn_portal", Enum.KeyCode.E, 10)
facilityPrompt("TrailGate", Vector3.new(0, 3, 0), "adventure", "sign_trail", Enum.KeyCode.E, 12)
Loc.onChanged(function()
	for _, e in facilityPrompts do
		e.prompt.ObjectText = T(e.object)
		e.prompt.ActionText = T(e.action)
	end
end)

-- ---------------------------------------------------------------- the launch loop (v0.4.1)
-- Walk onto the shared Throw Zone: launch mode turns on (capsule in hand, camera behind you,
-- Luck and the THROW button). Hold to charge, release to throw. Walking off restores the lobby.
-- Nothing launches by itself.
local capsule: Model? = nil
local capsuleId: string? = nil
local charge: any = nil
local holding = false
local ready = false -- standing in the Throw Zone
local origin: CFrame? = nil -- launch spot of the current throw (at the player's feet, facing the portal)
local HELD_SCALE = 0.5

local function padCF(): CFrame
	return WorldFx.padCFrame(myPad())
end

local function rootPart(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function inZone(): boolean
	local root = rootPart()
	if not root then
		return false
	end
	local z = WorldFx.marker("ThrowZone")
	if not z then
		return (root.Position - WorldFx.standCFrame(myPad()).Position).Magnitude < 16
	end
	local rel = z.CFrame:PointToObjectSpace(root.Position)
	local w, d = (z:GetAttribute("w") :: number?) or 88, (z:GetAttribute("d") :: number?) or 28
	return math.abs(rel.X) <= w / 2 and math.abs(rel.Z) <= d / 2 and math.abs(rel.Y) < 10
end

-- facing the portal from where the player stands
local function launchSpot(): CFrame
	local root = rootPart()
	if not root then
		return padCF()
	end
	local pos = root.Position
	local portal = WorldFx.portalPos()
	local flat = Vector3.new(portal.X, pos.Y, portal.Z)
	if (flat - pos).Magnitude < 1 then
		flat = pos + Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(pos, flat)
end

-- where the held capsule sits: in the right hand, upright, turned with the body
local function handCF(): CFrame?
	local char = player.Character
	if not char then
		return nil
	end
	local hand = (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")) :: BasePart?
	local root = rootPart()
	if not hand or not root then
		return nil
	end
	local p = if hand.Name == "Right Arm" then (hand.CFrame * CFrame.new(0, -1, 0)).Position else hand.Position
	local h = ((capsule and capsule:GetAttribute("Height")) :: number?) or 3
	local yaw = root.CFrame - root.Position
	return CFrame.new(p) * yaw * CFrame.new(0, -h * HELD_SCALE * 0.45, -0.3)
end

local function scaleCapsule(cap: Model, k: number)
	pcall(function()
		if math.abs(cap:GetScale() - k) > 0.001 then
			cap:ScaleTo(k)
		end
	end)
end

local function ensureCapsule()
	local want = (State.profile and State.profile.capsule) or player:GetAttribute("Capsule") or "AmberPod"
	if capsule and capsule.Parent and capsuleId ~= want and not State.busy then
		capsule:Destroy()
		capsule = nil
	end
	if not capsule or not capsule.Parent then
		capsule = Flight.makeCapsule(want)
		capsuleId = want
		scaleCapsule(capsule :: Model, HELD_SCALE)
		capsule:PivotTo(handCF() or padCF())
		capsule.Parent = WorldFx.fxFolder
	end
	return capsule :: Model
end

local function dropCapsule()
	if capsule and not State.busy then
		capsule:Destroy()
		capsule = nil
	end
end

State.onChanged(function(p, partial)
	if not partial and p.capsule ~= capsuleId and not State.busy and ready then
		ensureCapsule()
	end
end)

local function setControls(on: boolean)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = if on then 16 else 0
		hum.JumpHeight = if on then 7.2 else 0
	end
end

-- the default camera swings behind the player, looking at the portal
local function cameraBehind()
	local root = rootPart()
	if not root then
		return
	end
	local spot = launchSpot()
	local cam = workspace.CurrentCamera
	cam.CFrame = CFrame.lookAt(spot.Position - spot.LookVector * 14 + Vector3.new(0, 6, 0), spot.Position + spot.LookVector * 20 + Vector3.new(0, 3, 0))
end

local function enterZone()
	if ready then
		return
	end
	ready = true
	ensureCapsule()
	Hud.setReadyMode(true)
	Net.get("ThrowReady"):FireServer(true)
	Audio.play("ui_tab", { pitch = 1.2, volume = 0.6 })
	cameraBehind()
	local p = State.profile
	if p and (p.launches or 0) < 3 then
		Hud.toast(T("hint_hold"), 3)
	end
end

local function exitZone()
	if not ready then
		return
	end
	ready = false
	Hud.setReadyMode(false)
	Net.get("ThrowReady"):FireServer(false)
	dropCapsule()
end

local function cancel()
	State.busy = false
	holding = false
	charge = nil
	player:SetAttribute("ChargeP", nil)
	setControls(true)
	CameraRig.reset()
	Cinematic.bars(false)
	Cinematic.grade("neutral")
	Hud.setBarVisible(false)
	Flight.stopCharge()
	if capsule then
		Flight.rest(capsule, handCF() or padCF())
	end
end

local function startCharge()
	if State.busy or Panels.isOpen() or Training.active or not ready then
		return
	end
	State.busy = true
	holding = true
	setControls(false)
	local spot = launchSpot()
	origin = spot
	local root = rootPart()
	if root then
		-- turn to face the portal
		root.CFrame = spot
	end
	local cap = ensureCapsule()
	-- the preparation is filmed: over the shoulder, a low heroic angle, a close-up on the capsule
	-- in the hand, then back over the shoulder (smooth whips; the power bar stays centred)
	local prep = Cinematic.director({
		{ kind = "shoulder", seconds = 1.3 },
		{ kind = "low", seconds = 1.2 },
		{ kind = "closeup", seconds = 1.0 },
	}, true, 0.5)
	local feet = spot.Position - Vector3.new(0, 3, 0)
	Cinematic.bars(true, 0.3)
	Cinematic.grade("launch", 0.3)
	prep:update(0, feet, spot.LookVector, 5)
	CameraRig.setFov(64)
	Hud.setBarVisible(true)
	local c = Net.get("StartCharge"):InvokeServer()
	if not c then
		cancel()
		return
	end
	charge = c
	Hud.setSweet(c.center, c.width)
	-- the player may already have released while we waited for the server
	local lastT = os.clock()
	while charge == c do
		local now = os.clock()
		prep:update(now - lastT, feet, spot.LookVector, 5)
		lastT = now
		local elapsed = workspace:GetServerTimeNow() - c.t0
		local pw = Formulas.needle(elapsed)
		local sweet = Formulas.isPerfect(pw, c.center, c.width)
		Hud.setNeedle(pw, sweet)
		player:SetAttribute("ChargeP", pw)
		Flight.charge(cap, spot, pw, sweet, handCF())
		CameraRig.setFov(64 - pw * 8)
		if not holding then
			break
		end
		RunService.RenderStepped:Wait()
	end
end

local function release()
	if not holding then
		return
	end
	holding = false
	local c = charge
	if not c then
		return -- handled when StartCharge returns
	end
	charge = nil
	local releaseAt = workspace:GetServerTimeNow()
	local result = Net.get("Release"):InvokeServer(c.id, releaseAt)
	player:SetAttribute("ChargeP", nil)
	if not result then
		cancel()
		return
	end
	local cap = ensureCapsule()
	capsule = nil -- this capsule flies away; a new one appears in your hand afterwards
	if result.tutorial then
		Hud.toast(T("signal_calibrated"), 3)
	end
	-- the full-body throw plays right away here (the server's pose replicates to everyone else);
	-- the capsule rides the hand through the forward swing and leaves at the release point
	player:SetAttribute("Pose", "throw")
	player:SetAttribute("PoseT", workspace:GetServerTimeNow())
	Audio.play("throw_swing", { volume = 0.6, pitch = 0.9 })
	-- cut: the full-body throw seen from the side, then recoil (the thrower slides back a step)
	local spot = origin or padCF()
	CameraRig.raw(Cinematic.frame("side", spot.Position - Vector3.new(0, 3, 0), spot.LookVector, 4, 0))
	CameraRig.kick(76)
	local root = rootPart()
	task.delay(0.16, function()
		if root then
			root.AssemblyLinearVelocity = -spot.LookVector * 22 + Vector3.new(0, 6, 0)
		end
		Cinematic.dust(spot.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(235, 225, 210), 16, 1.2)
		CameraRig.shake(0.6, 0.2)
	end)
	local t = 0
	while t < 0.2 do
		t += RunService.RenderStepped:Wait()
		local h = handCF()
		if h then
			cap:PivotTo(h)
		end
	end
	local h = handCF()
	local from = if h then CFrame.new(h.Position) * ((origin or padCF()) - (origin or padCF()).Position) else (origin or padCF())
	scaleCapsule(cap, 1)
	-- the sequence is protected: whatever happens in it, the player always gets their character back
	local ok, err = pcall(function()
		local landPos = Flight.play(cap, from, result)
		Reveal.play(cap, landPos, result)
	end)
	if not ok then
		warn("[Throw into Dimensions!] throw sequence stopped: " .. tostring(err))
		Reveal.abort()
	end
	if cap.Parent then
		cap:Destroy()
	end
	Hud.setHidden(false)
	Impact.clear(0.8)
	Cinematic.resetTime()
	Cinematic.bars(false)
	Cinematic.grade("neutral", 0.4)
	-- back in the zone
	CameraRig.reset()
	setControls(true)
	Hud.setFlightMode(false)
	Hud.setBarVisible(false)
	Hud.pulseEther()
	State.busy = false
	if ready then
		ensureCapsule()
		Net.get("ThrowReady"):FireServer(true)
		cameraBehind()
	end
	Hud.toast(T("flight_reward", { ether = Loc.short(result.flightEther), str = Loc.short(result.strengthGain) }), 3, Color3.fromRGB(60, 50, 110))
	if math.floor(result.reachAfter) > math.floor(result.reachBefore) then
		Hud.toast(T("reach_up", { v = Loc.group(math.floor(result.reachAfter)) }), 3, Color3.fromRGB(60, 120, 60))
	end
	local p = State.profile
	if p and p.launches == 3 then
		Hud.toast(T("first_gym"), 4)
	elseif p and p.launches == 6 then
		Hud.toast(T("first_lab"), 4)
	end
end

local function onDown()
	task.spawn(function()
		startCharge()
		if charge and not holding then
			holding = true
			release()
		end
	end)
end

local function onUp()
	if holding and charge then
		task.spawn(release)
	else
		holding = false
	end
end

Hud.callbacks.launchDown = onDown
Hud.callbacks.launchUp = onUp

local function isLaunchInput(input: InputObject): boolean
	return input.KeyCode == Enum.KeyCode.Space
		or input.KeyCode == Enum.KeyCode.ButtonR2
		or input.UserInputType == Enum.UserInputType.MouseButton1
end

-- Space / click only charge inside the Throw Zone (touch uses the THROW button), so you can still jump
-- and walk around the lobby.
UserInputService.InputBegan:Connect(function(input, processed)
	if UserInputService:GetFocusedTextBox() or Training.active then
		return
	end
	if processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		return
	end
	if isLaunchInput(input) and (State.busy or ready) then
		onDown()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if isLaunchInput(input) then
		onUp()
	end
end)

-- zone watcher: enter/exit launch mode as you walk on and off the Throw Zone
RunService.Heartbeat:Connect(function()
	if State.busy then
		return
	end
	local want = inZone() and not Training.active and not Panels.isOpen()
	if want and not ready then
		enterZone()
	elseif not want and ready then
		exitZone()
	end
	if ready and capsule and capsule.Parent then
		local h = handCF()
		if h then
			capsule:PivotTo(h)
		end
	end
end)

player.CharacterAdded:Connect(function()
	if not State.busy then
		CameraRig.reset()
	end
end)

-- ---------------------------------------------------------------- music and ambience by area
-- Each facility has its own track; the ambience follows the place. Flight and reveals drive the
-- audio themselves while State.busy is set.
local PORTAL = Vector3.new(0, 48, 30)
local function areaOf(pos: Vector3): (string, string)
	if pos.X > -90 and pos.X < -34 and pos.Z > 150 and pos.Z < 252 then
		return "gym", "amb_lobby"
	elseif (Vector3.new(pos.X, 24, pos.Z) - Vector3.new(62, 24, 214)).Magnitude < 34 then
		return "lab", "amb_lobby"
	elseif math.abs(pos.X) > 96 then
		return "sanctuary", "amb_sanctuary"
	elseif (pos - PORTAL).Magnitude < 42 then
		return "lobby", "amb_portal"
	end
	return "lobby", "amb_lobby"
end

task.spawn(function()
	while true do
		task.wait(0.5)
		if not State.busy and not State.audioPreview then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local track, amb = areaOf(root.Position)
				if Training.active and Training.frenzy then
					track = "flight" -- FRENZY: the fast track takes over while it lasts
				end
				if track == "lobby" and State.dimIndex() == 2 then
					track = "seas" -- the plaza plays the shanty while you sail the Buccaneer Seas
				end
				if Audio.currentMusic() ~= track then
					Audio.music(track, 1.6)
				end
				Audio.ambience(amb, 2.5)
			end
		end
	end
end)

task.wait(1)
ensureCapsule()
print("[Throw into Dimensions!] client ready")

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
local Audio = require(Client.Audio)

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
	if m ~= volumesApplied[1] or sf ~= volumesApplied[2] or a ~= volumesApplied[3] then
		volumesApplied = { m, sf, a }
		Audio.setVolumes(m, sf, a)
	end
end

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
		text = "🧪 DEV",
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

-- ---------------------------------------------------------------- the launch loop
local capsule: Model? = nil
local capsuleId: string? = nil
local charge: any = nil
local holding = false

local function padCF(): CFrame
	return WorldFx.padCFrame(myPad())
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
		capsule:PivotTo(padCF())
		capsule.Parent = WorldFx.fxFolder
	end
	return capsule :: Model
end

State.onChanged(function(p, partial)
	if not partial and p.capsule ~= capsuleId and not State.busy then
		ensureCapsule()
	end
end)
player:GetAttributeChangedSignal("Pad"):Connect(function()
	if capsule and not State.busy then
		capsule:PivotTo(padCF())
	end
end)

local function setControls(on: boolean)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = if on then 16 else 0
		hum.JumpHeight = if on then 7.2 else 0
	end
end

local function standAtPad()
	local char = player.Character
	if char then
		local s = WorldFx.standCFrame(myPad())
		char:PivotTo(s + Vector3.new(0, 3, 0))
	end
end

local function cancel()
	State.busy = false
	holding = false
	charge = nil
	setControls(true)
	CameraRig.reset()
	Hud.setBarVisible(false)
	if capsule then
		Flight.rest(capsule, padCF())
	end
end

local function startCharge()
	if State.busy or Panels.isOpen() or Training.active then
		return
	end
	State.busy = true
	holding = true
	setControls(false)
	standAtPad()
	local cap = ensureCapsule()
	local pcf = padCF()
	local stand = WorldFx.standCFrame(myPad())
	-- over-the-shoulder: behind the player, looking over the capsule toward the portal
	local camPos = stand.Position + (stand.Position - pcf.Position).Unit * 12 + Vector3.new(0, 9, 0) + stand.RightVector * 5
	CameraRig.fixed(CFrame.lookAt(camPos, pcf.Position + Vector3.new(0, 3, 0) + (WorldFx.portalPos() - pcf.Position) * 0.15))
	CameraRig.setFov(64)
	Hud.setBarVisible(true)
	local c = Net.get("StartCharge"):InvokeServer()
	if not c then
		cancel()
		return
	end
	charge = c
	Hud.setSweet(c.center, c.width)
	if c.tutorial then
		Hud.toast(T("hint_hold"), 3)
	end
	-- the player may already have released while we waited for the server
	while charge == c do
		local elapsed = workspace:GetServerTimeNow() - c.t0
		local pw = Formulas.needle(elapsed)
		local sweet = Formulas.isPerfect(pw, c.center, c.width)
		Hud.setNeedle(pw, sweet)
		Flight.charge(cap, pcf, pw, sweet)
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
	if not result then
		cancel()
		return
	end
	local cap = ensureCapsule()
	capsule = nil -- this capsule flies away; a new one appears on the pad afterwards
	if result.tutorial then
		Hud.toast(T("signal_calibrated"), 3)
	end
	task.wait(0.12) -- let the throw pose start before the capsule leaves
	local landPos = Flight.play(cap, padCF(), result)
	Reveal.play(cap, landPos, result)
	if cap.Parent then
		cap:Destroy()
	end
	-- back home
	CameraRig.reset()
	setControls(true)
	Hud.setFlightMode(false)
	Hud.setBarVisible(false)
	Hud.pulseEther()
	ensureCapsule()
	State.busy = false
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

-- Space / click only launch near your pad, so you can still jump and walk around the lobby.
-- The on-screen LAUNCH button always works (it takes you back to your pad).
local function nearPad(): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and ((root :: BasePart).Position - WorldFx.standCFrame(myPad()).Position).Magnitude < 16
end

UserInputService.InputBegan:Connect(function(input, processed)
	if UserInputService:GetFocusedTextBox() or Training.active then
		return
	end
	if processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		return
	end
	if isLaunchInput(input) and (State.busy or nearPad()) then
		onDown()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if isLaunchInput(input) then
		onUp()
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

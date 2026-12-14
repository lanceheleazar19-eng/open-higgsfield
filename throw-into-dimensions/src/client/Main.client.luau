-- Client entry point: loading screen -> build Primordial Isle -> HUD -> launch loop.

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
local World = require(Client.World)
local Hud = require(Client.Hud)
local Panels = require(Client.Panels)
local Display = require(Client.Display)
local Flight = require(Client.Flight)
local Reveal = require(Client.Reveal)
local CameraRig = require(Client.CameraRig)
local Sfx = require(Client.Sfx)

local T = Loc.T
local player = Players.LocalPlayer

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
UI.text(loadCanvas, {
	text = T("game_title"),
	font = UI.TITLE,
	size = UDim2.fromOffset(900, 120),
	pos = UDim2.fromScale(0.5, 0.38),
	anchor = Vector2.new(0.5, 0.5),
	color = UI.GOLD,
	max = 100,
	strokeSize = 6,
})
local loadText = UI.text(loadCanvas, {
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
local loadFill = UI.frame(loadBar, { size = UDim2.fromScale(0, 1), color = UI.CYAN, radius = 13, stroke = false })

World.build(function(p)
	loadFill.Size = UDim2.fromScale(p, 1)
end)
loadText.Text = T("loading")

-- ---------------------------------------------------------------- HUD
local hudGui = UI.screen("HUD", 5)
local canvas = UI.canvas(hudGui)
Hud.build(canvas)
Panels.init(canvas)
Reveal.init(canvas)

local profileApplied = false
Net.get("Profile").OnClientEvent:Connect(function(p)
	State.apply(p)
	if not p.partial and not profileApplied and p.settings then
		profileApplied = true
		Panels.applyLanguage(p.settings.lang)
	end
end)
local first = Net.get("GetProfile"):InvokeServer()
if first then
	State.apply(first)
	profileApplied = true
	Panels.applyLanguage(first.settings.lang)
end

Display.start()
UI.tween(bg, 0.6, { BackgroundTransparency = 1 })
task.delay(0.65, function()
	loadGui:Destroy()
end)

-- Studio-only test panel button
if RunService:IsStudio() then
	UI.button(canvas, {
		text = "🧪 DEV",
		size = UDim2.fromOffset(110, 48),
		pos = UDim2.new(0, 18, 1, -66),
		color = Color3.fromRGB(60, 60, 70),
		max = 24,
		onClick = function()
			Hud.callbacks.open("dev")
		end,
	})
end

-- big discoveries from anyone in the server (localized per client)
Net.get("Announce").OnClientEvent:Connect(function(a)
	local r = Config.Rarities[Config.RarityIndex[a.rarity]]
	Hud.toast(T("announce", { player = a.player, creature = a.species, rarity = T("rarity_" .. a.rarity) }) .. "  " .. T("one_in", { n = Loc.group(a.oneIn) }), 4)
	if r then
		Sfx.play("ping", 1.2, 0.5)
	end
end)

-- ---------------------------------------------------------------- the launch loop
local capsule: Model? = nil
local charge: any = nil
local holding = false

local function padPos(): Vector3
	local i = player:GetAttribute("Pad") or 1
	if i < 1 then
		i = 1
	end
	local p = World.pads[i] or World.pads[1]
	return p + Vector3.new(0, 3, 0)
end

local function ensureCapsule()
	if not capsule or not capsule.Parent then
		capsule = Flight.makeCapsule()
		capsule:PivotTo(CFrame.new(padPos()))
		capsule.Parent = World.folder
	end
	return capsule :: Model
end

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
		local p = padPos()
		char:PivotTo(CFrame.lookAt(p + Vector3.new(0, 2, 12), p + Vector3.new(0, 2, -20)))
	end
end

local function startCharge()
	if State.busy or Panels.isOpen() then
		return
	end
	State.busy = true
	holding = true
	setControls(false)
	standAtPad()
	local cap = ensureCapsule()
	local p = padPos()
	CameraRig.fixed(CFrame.lookAt(p + Vector3.new(9, 11, 26), p + Vector3.new(0, 4, -6)))
	CameraRig.setFov(62)
	Hud.setBarVisible(true)
	local c = Net.get("StartCharge"):InvokeServer()
	if not c then
		State.busy = false
		holding = false
		setControls(true)
		CameraRig.reset()
		Hud.setBarVisible(false)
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
		Hud.setNeedle(pw, Formulas.isPerfect(pw, c.center, c.width))
		Flight.charge(cap, p, pw)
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
		return -- the release is handled when StartCharge returns (loop exits on not holding)
	end
	charge = nil
	local releaseAt = workspace:GetServerTimeNow()
	local result = Net.get("Release"):InvokeServer(c.id, releaseAt)
	if not result then
		State.busy = false
		setControls(true)
		CameraRig.reset()
		Hud.setBarVisible(false)
		return
	end
	local cap = ensureCapsule()
	capsule = nil -- this capsule flies away; a new one appears on the pad afterwards
	if result.tutorial then
		Hud.toast(T("signal_calibrated"), 3)
	end
	local landPos = Flight.play(cap, padPos(), result)
	Reveal.play(cap, landPos, result)
	-- back home
	CameraRig.reset()
	setControls(true)
	Hud.setFlightMode(false)
	Hud.setBarVisible(false)
	Hud.pulseEther()
	ensureCapsule()
	State.busy = false
	if State.profile and State.profile.launches == 3 then
		Hud.toast(T("first_motor"), 3)
	end
end

-- If the button was released before StartCharge returned, finish the launch right away.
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

-- Space / click only launch near your pad, so you can still jump and walk around the plaza.
-- The on-screen LAUNCH button always works (it walks you back to the pad).
local function nearPad(): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and ((root :: BasePart).Position - padPos()).Magnitude < 30
end

UserInputService.InputBegan:Connect(function(input, processed)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	-- clicks on buttons are "processed"; Space may be reported as processed by the jump binding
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

task.wait(1)
ensureCapsule()
print("[Throw into Dimensions!] client ready")

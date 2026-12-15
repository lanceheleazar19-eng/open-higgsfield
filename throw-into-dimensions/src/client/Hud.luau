-- HUD v4.1: only what each moment needs, with big numbers.
--   Lobby: Bestiary and Shop on the left, Creatures and Quests on the right, settings in the
--   top-right corner, the active quest at the top centre and the stat stack bottom-left (Ether,
--   Strength, Ether per second). Facilities are used by walking up to them.
--   Throw Zone (ready): the lobby HUD steps aside; Luck, the THROW button and a hint appear.
--   Charge: a segmented power thermometer next to the player with the golden PERFECT zone, the
--   precision target and a power read-out that rides the needle.
--   Flight: a giant luck multiplier with the zone ribbon at the top, distance + track at the bottom.
--   Training: everything hides except the Pump bar (the training UI takes over).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Loc = require(Shared.Localization)
local Formulas = require(Shared.Formulas)
local Config = require(Shared.Config)

local UI = require(script.Parent.UI)
local Audio = require(script.Parent.Audio)
local State = require(script.Parent.State)

local T = Loc.T

local Hud = {}

local canvas: Frame
local refs: any = {}
local texts: { { label: TextLabel, key: string, params: any } } = {}
local lobbyOnly: { GuiObject } = {} -- hidden in charge, flight and training
local statsOnly: { GuiObject } = {} -- hidden in charge and flight

local mode = { charge = false, flight = false, training = false, hidden = false, window = false, ready = false }

local function bind(label: TextLabel, key: string, params: any?)
	label.Text = T(key, params)
	table.insert(texts, { label = label, key = key, params = params })
end

Hud.callbacks = {
	launchDown = function() end,
	launchUp = function() end,
	open = function(_name: string) end,
	travel = function(_where: string) end,
}

local MARGIN = 24
local BTN = 104 -- menu button size (design px)
local ROW = BTN + 40 -- button + caption

local function badge(parent: GuiObject): Frame
	local b = UI.frame(parent, {
		size = UDim2.fromOffset(34, 34),
		pos = UDim2.new(1, 8, 0, -12),
		anchor = Vector2.new(1, 0),
		color = UI.RED,
		radius = 17,
		strokeSize = 3,
		z = 12,
		name = "Badge",
	})
	UI.text(b, { text = "!", font = UI.TITLE, size = UDim2.fromScale(0.8, 0.8), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), max = 28, z = 13 })
	b.Visible = false
	return b
end

-- big square icon button with a caption underneath (the caption is outside the button so it
-- never gets squeezed)
local function menuButton(id: string, icon: string, key: string, pos: UDim2, anchor: Vector2)
	local holder = Instance.new("Frame")
	holder.Name = "Menu_" .. id
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(BTN + 36, ROW)
	holder.Position = pos
	holder.AnchorPoint = anchor
	holder.Parent = canvas
	local b = UI.button(holder, {
		size = UDim2.fromOffset(BTN, BTN),
		pos = UDim2.new(0.5, 0, 0, 0),
		anchor = Vector2.new(0.5, 0),
		color = UI.THEME[id] or UI.BRAND,
		radius = 22,
		strokeSize = 4,
		depth = 7,
		z = 3,
		name = "Button",
		onClick = function()
			Hud.callbacks.open(id)
		end,
	})
	UI.pattern(UI.face(b), { step = 34, w = BTN, h = BTN, z = 5, transparency = 0.9 })
	UI.icon(UI.face(b), icon, { size = UDim2.fromScale(0.84, 0.84), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 8 })
	local cap = UI.text(holder, {
		text = "",
		font = UI.TITLE,
		size = UDim2.new(1, 0, 0, 32),
		pos = UDim2.new(0.5, 0, 0, BTN + 8),
		anchor = Vector2.new(0.5, 0),
		max = UI.TYPE.h3,
		min = 16,
		strokeSize = 4,
		z = 9,
	})
	bind(cap, key)
	refs["btn_" .. id] = b
	refs.badges[id] = badge(b)
	table.insert(lobbyOnly, holder)
	return holder
end

function Hud.build(parent: Frame)
	canvas = parent
	refs.badges = {}

	-- ---------------- menus: two big buttons on each side, settings in the top-right corner.
	-- Facilities (gym, portal, style, lab counter) are used by walking up to them.
	menuButton("bestiary", "bestiary", "btn_bestiary", UDim2.new(0, MARGIN - 8, 0.5, -ROW - 100), Vector2.new(0, 0))
	menuButton("lab", "capsule", "btn_shop", UDim2.new(0, MARGIN - 8, 0.5, -90), Vector2.new(0, 0))
	menuButton("sanctuary", "sanctuary", "btn_creatures", UDim2.new(1, -MARGIN + 8, 0.5, -ROW - 100), Vector2.new(1, 0))
	menuButton("quests", "quests", "btn_quests", UDim2.new(1, -MARGIN + 8, 0.5, -90), Vector2.new(1, 0))
	local gear = UI.button(canvas, {
		size = UDim2.fromOffset(64, 64),
		pos = UDim2.new(1, -MARGIN, 0, 14),
		anchor = Vector2.new(1, 0),
		color = UI.THEME.settings,
		radius = 18,
		depth = 5,
		z = 3,
		name = "Settings",
		onClick = function()
			Hud.callbacks.open("settings")
		end,
	})
	UI.icon(UI.face(gear), "settings", { size = UDim2.fromScale(0.8, 0.8), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 8 })
	refs.btn_settings = gear
	refs.badges.settings = badge(gear)
	table.insert(lobbyOnly, gear)

	-- ---------------- stat stack (bottom-left): Ether, Strength, Ether per second, big numbers
	local stack = Instance.new("Frame")
	stack.Name = "Stats"
	stack.BackgroundTransparency = 1
	stack.Size = UDim2.fromOffset(330, 238)
	stack.Position = UDim2.new(0, MARGIN + 12, 1, -MARGIN)
	stack.AnchorPoint = Vector2.new(0, 1)
	stack.Parent = canvas
	table.insert(statsOnly, stack)
	refs.stats = stack
	local etherChip, ether, _, etherBubble = UI.statChip(stack, {
		icon = "ether", color = Color3.fromRGB(150, 90, 255), size = UDim2.fromOffset(318, 80), height = 80,
		pos = UDim2.fromOffset(0, 0), max = 64, sub = false, name = "Ether",
	})
	refs.ether, refs.etherBubble, refs.etherChip = ether, etherBubble, etherChip
	local _, strength, reach = UI.statChip(stack, {
		icon = "strength", color = Color3.fromRGB(255, 130, 40), size = UDim2.fromOffset(318, 80), height = 80,
		pos = UDim2.fromOffset(0, 92), max = 54, subMax = 20, name = "Strength",
	})
	refs.strength, refs.reach = strength, reach
	local _, perSec = UI.statChip(stack, {
		icon = "sanctuary", color = Color3.fromRGB(50, 190, 90), size = UDim2.fromOffset(250, 58), height = 58,
		pos = UDim2.fromOffset(4, 180), max = 42, sub = false, name = "PerSec",
	})
	refs.perSec = perSec
	perSec.TextColor3 = Color3.fromRGB(200, 255, 190)

	-- ---------------- context: Luck shows in the Throw Zone and while charging; Pump while training
	local luckChip, luck, streak = UI.statChip(canvas, {
		icon = "luck", color = Color3.fromRGB(40, 190, 80), size = UDim2.fromOffset(270, 70), height = 70,
		pos = UDim2.new(0, MARGIN + 12, 1, -MARGIN), anchor = Vector2.new(0, 1), max = 50, subMax = 20, name = "Luck",
	})
	refs.luck, refs.streak, refs.luckChip = luck, streak, luckChip
	local luckHit = Instance.new("TextButton")
	luckHit.BackgroundTransparency = 1
	luckHit.Text = ""
	luckHit.Size = UDim2.fromScale(1, 1)
	luckHit.ZIndex = 9
	luckHit.Name = "LuckHit"
	luckHit.Parent = luckChip
	luckHit.Activated:Connect(function()
		Audio.play("ui_click")
		Hud.callbacks.open("odds")
	end)
	local pumpHolder = Instance.new("Frame")
	pumpHolder.Name = "PumpHolder"
	pumpHolder.BackgroundTransparency = 1
	pumpHolder.Size = UDim2.fromOffset(300, 44)
	pumpHolder.Position = UDim2.new(0, MARGIN + 12, 1, -MARGIN)
	pumpHolder.AnchorPoint = Vector2.new(0, 1)
	pumpHolder.Parent = canvas
	refs.pumpHolder = pumpHolder
	local pumpBack, setPump = UI.progress(pumpHolder, {
		size = UDim2.fromOffset(250, 34),
		pos = UDim2.fromOffset(44, 5),
		color = Color3.fromRGB(255, 70, 140),
		z = 2,
		max = 24,
		name = "Pump",
	})
	refs.setPumpBar = setPump
	UI.icon(pumpBack, "pump", { size = UDim2.fromOffset(50, 50), pos = UDim2.new(0, -44, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 6 })

	-- ---------------- active quest (top centre, compact)
	local qt = Instance.new("TextButton")
	qt.Name = "QuestTracker"
	qt.Text = ""
	qt.AutoButtonColor = false
	qt.Size = UDim2.fromOffset(420, 92)
	qt.Position = UDim2.new(0.5, 0, 0, 12)
	qt.AnchorPoint = Vector2.new(0.5, 0)
	qt.BackgroundColor3 = UI.THEME.quests
	qt.ZIndex = 3
	UI.corner(qt, 18)
	UI.stroke(qt, 4, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	UI.gradient(qt, UI.shade(UI.THEME.quests, 0.15), UI.shade(UI.THEME.quests, -0.35))
	qt.Parent = canvas
	UI.press(qt)
	qt.Activated:Connect(function()
		Audio.play("ui_click")
		Hud.callbacks.open("quests")
	end)
	UI.icon(qt, "quests", { size = UDim2.fromOffset(62, 62), pos = UDim2.new(0, 10, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 4 })
	refs.questTitle = UI.text(qt, { text = "", font = UI.TITLE, size = UDim2.new(1, -92, 0, 28), pos = UDim2.fromOffset(80, 6), alignX = Enum.TextXAlignment.Left, max = 27, strokeSize = 4, z = 4 })
	refs.questText = UI.text(qt, { text = "", size = UDim2.new(1, -92, 0, 24), pos = UDim2.fromOffset(80, 34), alignX = Enum.TextXAlignment.Left, max = 22, z = 4 })
	local qb, setQ = UI.progress(qt, { size = UDim2.new(1, -92, 0, 22), pos = UDim2.fromOffset(80, 62), color = UI.GREEN, z = 4, max = 18 })
	refs.questBar, refs.setQuest = qb, setQ
	refs.questTracker = qt
	qt.Visible = false

	-- ---------------- THROW (only inside the Throw Zone; thumb reach on touch, also clickable)
	local launch, launchLabel = UI.button(canvas, {
		size = UDim2.fromOffset(230, 150),
		pos = UDim2.new(1, -MARGIN, 1, -MARGIN - 6),
		anchor = Vector2.new(1, 1),
		color = Color3.fromRGB(255, 110, 30),
		radius = 30,
		strokeSize = 5,
		depth = 8,
		font = UI.TITLE,
		max = UI.TYPE.h1,
		name = "Launch",
	})
	launchLabel.Position = UDim2.fromScale(0.5, 0.72)
	launchLabel.Size = UDim2.fromScale(0.9, 0.42)
	UI.icon(UI.face(launch), "launch", { size = UDim2.fromOffset(78, 78), pos = UDim2.fromScale(0.5, 0.32), anchor = Vector2.new(0.5, 0.5), z = 8 })
	bind(launchLabel, "launch")
	UI.shine(launch, 3)
	launch.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Hud.callbacks.launchDown()
		end
	end)
	launch.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Hud.callbacks.launchUp()
		end
	end)
	refs.launch = launch
	-- "hold to charge" hint over the player while standing in the zone
	refs.readyHint = UI.text(canvas, {
		text = "",
		font = UI.TITLE,
		size = UDim2.fromOffset(760, 54),
		pos = UDim2.new(0.5, 0, 0, 120),
		anchor = Vector2.new(0.5, 0),
		max = UI.TYPE.h2,
		z = 6,
	})
	bind(refs.readyHint, if UI.isTouch then "throw_enter_touch" else "throw_enter")

	-- ---------------- charge: power thermometer next to the player (screen centre-right)
	local charge = Instance.new("Frame")
	charge.Name = "Charge"
	charge.BackgroundTransparency = 1
	charge.Size = UDim2.fromScale(1, 1)
	charge.Visible = false
	charge.Parent = canvas
	refs.charge = charge
	local bar = UI.frame(charge, {
		size = UDim2.fromOffset(70, 400),
		pos = UDim2.new(0.5, 120, 0.5, 10),
		anchor = Vector2.new(0.5, 0.5),
		color = Color3.new(1, 1, 1),
		radius = 35,
		strokeSize = 6,
		z = 3,
		name = "PowerBar",
	})
	local g = Instance.new("UIGradient")
	g.Rotation = -90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 50)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 200, 40)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 230, 80)),
	})
	g.Parent = bar
	refs.bar = bar
	-- segment lines (the thermometer look)
	for i = 1, 5 do
		local ln = Instance.new("Frame")
		ln.Name = "Seg"
		ln.BorderSizePixel = 0
		ln.BackgroundColor3 = Color3.new(0, 0, 0)
		ln.BackgroundTransparency = 0.55
		ln.Size = UDim2.new(1, -12, 0, 4)
		ln.AnchorPoint = Vector2.new(0.5, 0.5)
		ln.Position = UDim2.fromScale(0.5, i / 6)
		ln.ZIndex = 4
		ln.Parent = bar
	end
	local barGloss = UI.frame(bar, { size = UDim2.new(0.28, 0, 1, -40), pos = UDim2.new(0, 10, 0, 20), color = Color3.new(1, 1, 1), transparency = 0.6, radius = 8, stroke = false, z = 4 })
	barGloss.Name = "Gloss"
	local sweet = UI.frame(bar, {
		size = UDim2.new(1.5, 0, 0.06, 0),
		pos = UDim2.fromScale(0.5, 0.15),
		anchor = Vector2.new(0.5, 0.5),
		color = UI.GOLD,
		radius = 8,
		strokeSize = 4,
		z = 5,
		name = "Sweet",
	})
	sweet.Visible = false
	refs.sweet = sweet
	refs.sweetLabel = UI.text(sweet, { text = "", font = UI.TITLE, size = UDim2.fromOffset(150, 34), pos = UDim2.new(1, 12, 0.5, 0), anchor = Vector2.new(0, 0.5), alignX = Enum.TextXAlignment.Left, color = UI.GOLD, max = 30, strokeSize = 4, z = 6 })
	bind(refs.sweetLabel, "perfect_zone")
	local tband = UI.frame(bar, {
		size = UDim2.new(1.25, 0, 0.05, 0),
		anchor = Vector2.new(0.5, 0.5),
		color = Color3.fromRGB(255, 60, 90),
		transparency = 0.2,
		radius = 6,
		strokeSize = 3,
		strokeColor = Color3.new(1, 1, 1),
		z = 5,
		name = "TargetBand",
	})
	tband.Visible = false
	UI.icon(tband, "target", { size = UDim2.fromOffset(40, 40), pos = UDim2.new(0, -10, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 7 })
	refs.targetLabel = UI.text(tband, { text = "", font = UI.TITLE, size = UDim2.fromOffset(190, 30), pos = UDim2.new(0, -56, 0.5, 0), anchor = Vector2.new(1, 0.5), alignX = Enum.TextXAlignment.Right, color = Color3.fromRGB(255, 150, 160), max = 26, strokeSize = 4, z = 7 })
	refs.targetBand = tband
	local needle = UI.frame(bar, {
		size = UDim2.new(1.7, 0, 0, 22),
		pos = UDim2.fromScale(0.5, 1),
		anchor = Vector2.new(0.5, 0.5),
		color = Color3.new(1, 1, 1),
		radius = 11,
		strokeSize = 5,
		z = 8,
		name = "Needle",
	})
	refs.needle = needle
	refs.powerPct = UI.text(needle, {
		text = "",
		font = UI.TITLE,
		size = UDim2.fromOffset(130, 50),
		pos = UDim2.new(1, 14, 0.5, 0),
		anchor = Vector2.new(0, 0.5),
		alignX = Enum.TextXAlignment.Left,
		max = 46,
		strokeSize = 5,
		z = 9,
	})
	refs.chargeHint = UI.text(charge, {
		text = "",
		font = UI.TITLE,
		size = UDim2.fromOffset(640, 44),
		pos = UDim2.new(0.5, 0, 1, -40),
		anchor = Vector2.new(0.5, 1),
		max = 38,
		strokeSize = 5,
	})
	bind(refs.chargeHint, if UI.isTouch then "charge_hint_touch" else "charge_hint_pc")

	-- ---------------- flight read-outs
	local flight = Instance.new("Frame")
	flight.Name = "Flight"
	flight.BackgroundTransparency = 1
	flight.Size = UDim2.fromScale(1, 1)
	flight.Visible = false
	flight.Parent = canvas
	refs.flight = flight
	-- translucent plate behind the multiplier so it reads over any sky
	local plate = UI.frame(flight, {
		size = UDim2.fromOffset(520, 150),
		pos = UDim2.new(0.5, 0, 0, 8),
		anchor = Vector2.new(0.5, 0),
		color = Color3.fromRGB(30, 60, 140),
		transparency = 0.45,
		radius = 34,
		stroke = false,
		z = 1,
		name = "LuckPlate",
	})
	refs.luckPlate = plate
	refs.luckMult = UI.text(flight, {
		text = "",
		size = UDim2.fromOffset(620, 100),
		pos = UDim2.new(0.5, 0, 0, 6),
		anchor = Vector2.new(0.5, 0),
		font = UI.TITLE,
		max = 100,
		strokeSize = 7,
		color = UI.GOLD,
		z = 3,
	})
	refs.luckWord = UI.text(flight, {
		text = "",
		size = UDim2.fromOffset(300, 34),
		pos = UDim2.new(0.5, 0, 0, 100),
		anchor = Vector2.new(0.5, 0),
		font = UI.TITLE,
		max = 32,
		strokeSize = 5,
		z = 3,
	})
	bind(refs.luckWord, "luck_word")
	local zoneBar = UI.frame(flight, { size = UDim2.fromOffset(420, 50), pos = UDim2.new(0.5, 0, 0, 142), anchor = Vector2.new(0.5, 0), color = Color3.fromRGB(255, 176, 46), radius = 25, strokeSize = 4, z = 3 })
	UI.gradient(zoneBar, Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	refs.zoneBar = zoneBar
	refs.zoneName = UI.text(zoneBar, { text = "", font = UI.TITLE, size = UDim2.new(1, -28, 1, -10), pos = UDim2.fromOffset(14, 5), max = 34, strokeSize = 4, z = 4 })
	-- distance (bottom centre, big) and the course track with your reach, best and target marks
	refs.distance = UI.text(flight, {
		text = "",
		size = UDim2.fromOffset(600, 96),
		pos = UDim2.new(0.5, 0, 1, -66),
		anchor = Vector2.new(0.5, 1),
		font = UI.TITLE,
		max = 92,
		strokeSize = 7,
		z = 3,
	})
	local track = UI.frame(flight, { size = UDim2.fromOffset(640, 22), pos = UDim2.new(0.5, 0, 1, -40), anchor = Vector2.new(0.5, 0), color = Color3.fromRGB(30, 26, 50), radius = 11, strokeSize = 4, z = 3 })
	refs.track = track
	Hud.zoneStrip(Config.Dimension)
	refs.reachMark = UI.frame(track, { size = UDim2.fromOffset(8, 38), pos = UDim2.fromScale(0.25, 0.5), anchor = Vector2.new(0.5, 0.5), color = Color3.new(1, 1, 1), radius = 4, strokeSize = 3, z = 5, name = "Reach" })
	refs.bestMark = UI.frame(track, { size = UDim2.fromOffset(8, 38), pos = UDim2.fromScale(0, 0.5), anchor = Vector2.new(0.5, 0.5), color = UI.GOLD, radius = 4, strokeSize = 3, z = 5, name = "Best" })
	refs.bestMark.Visible = false
	UI.icon(refs.bestMark, "crown", { size = UDim2.fromOffset(30, 30), pos = UDim2.new(0.5, 0, 0, -4), anchor = Vector2.new(0.5, 1), z = 6 })
	refs.targetTick = UI.icon(track, "target", { size = UDim2.fromOffset(34, 34), pos = UDim2.fromScale(0, -0.4), anchor = Vector2.new(0.5, 1), z = 6 })
	refs.targetTick.Visible = false
	refs.flightDot = UI.frame(track, { size = UDim2.fromOffset(36, 36), pos = UDim2.fromScale(0, 0.5), anchor = Vector2.new(0.5, 0.5), color = Color3.new(1, 1, 1), radius = 18, strokeSize = 4, z = 7 })
	UI.icon(refs.flightDot, "capsule", { size = UDim2.fromScale(0.86, 0.86), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 8 })
	refs.speed = UI.text(flight, {
		text = "",
		size = UDim2.fromOffset(220, 30),
		pos = UDim2.new(0.5, 330, 1, -36),
		anchor = Vector2.new(0, 0),
		alignX = Enum.TextXAlignment.Left,
		color = Color3.fromRGB(170, 235, 255),
		max = 26,
		z = 3,
	})

	-- ---------------- banner and toasts
	refs.banner = UI.text(canvas, {
		text = "",
		size = UDim2.fromOffset(1000, 100),
		pos = UDim2.new(0.5, 0, 0.36, 0),
		anchor = Vector2.new(0.5, 0.5),
		font = UI.TITLE,
		max = 88,
		strokeSize = 7,
		z = 40,
	})
	refs.banner.Visible = false
	local stackT = Instance.new("Frame")
	stackT.Name = "Toasts"
	stackT.BackgroundTransparency = 1
	stackT.Size = UDim2.fromOffset(760, 230)
	stackT.Position = UDim2.new(0.5, 0, 0, 100)
	stackT.AnchorPoint = Vector2.new(0.5, 0)
	stackT.ZIndex = 40
	stackT.Parent = canvas
	local sl = Instance.new("UIListLayout")
	sl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	sl.Padding = UDim.new(0, 8)
	sl.SortOrder = Enum.SortOrder.LayoutOrder
	sl.Parent = stackT
	refs.toasts = stackT

	Loc.onChanged(function()
		for _, b in texts do
			b.label.Text = T(b.key, b.params)
		end
		Hud.refresh(State.profile)
	end)
	State.onChanged(function(p)
		Hud.refresh(p)
	end)
	Hud.setBarVisible(false)
	task.spawn(function()
		while true do
			task.wait(1)
			Hud.refreshPump()
		end
	end)
end

-- what is on screen follows the current mode
local function apply()
	if mode.hidden then
		for _, g in lobbyOnly do
			g.Visible = false
		end
		for _, g in statsOnly do
			g.Visible = false
		end
		for _, k in { "launch", "questTracker", "charge", "flight", "toasts", "banner", "luckChip", "pumpHolder", "readyHint" } do
			refs[k].Visible = false
		end
		return
	end
	refs.toasts.Visible = true
	local busy = mode.charge or mode.flight or mode.window
	local throwing = mode.ready or mode.charge
	for _, g in lobbyOnly do
		g.Visible = not (busy or mode.training or mode.ready)
	end
	for _, g in statsOnly do
		g.Visible = not (busy or mode.training or mode.ready)
	end
	refs.launch.Visible = throwing and not (mode.flight or mode.training or mode.window)
	refs.readyHint.Visible = mode.ready and not (mode.charge or mode.flight or mode.window)
	refs.luckChip.Visible = throwing and not (mode.flight or mode.window or mode.training)
	refs.pumpHolder.Visible = mode.training and not mode.window
	refs.questTracker.Visible = refs.questHas == true and not (busy or mode.training or mode.ready)
	refs.charge.Visible = mode.charge and not mode.flight
	refs.flight.Visible = mode.flight
end

local pumpBase, pumpAt = 0, 0
function Hud.refreshPump()
	local now = os.time()
	local p = math.min(Config.Training.pumpMax, pumpBase + (now - pumpAt) / Config.Training.pumpRegenSeconds)
	refs.setPumpBar(p / Config.Training.pumpMax, T("pump", { n = math.floor(p), max = Config.Training.pumpMax }))
end

function Hud.setPump(p: number)
	pumpBase, pumpAt = p, os.time()
	Hud.refreshPump()
end

local function fmtShort(n: number): string
	return Loc.short(math.floor(n))
end

function Hud.refresh(p)
	if not p then
		return
	end
	UI.count(refs.ether, p.ether or 0, fmtShort, 0.5)
	refs.perSec.Text = T("per_sec", { v = Loc.short(p.perSec or 0) })
	UI.count(refs.strength, p.strength or 0, fmtShort, 0.5)
	refs.reach.Text = T("reach", { v = Loc.group(math.floor(p.reach or Formulas.maxReach(p.strength or 0))) })
	if p.pump then
		Hud.setPump(p.pump)
	end
	local tracks = p.tracks or { Power = 1 }
	local base = Formulas.powerLuck(tracks.Power or 1) * Formulas.streakMult(p.streak or 0)
	refs.luck.Text = "×" .. Loc.decimal(base, 2)
	refs.streak.Text = if (p.streak or 0) > 0 then T("streak", { n = p.streak }) else T("luck_word")
	refs.streak.TextColor3 = if (p.streak or 0) > 0 then Color3.fromRGB(255, 220, 120) else Color3.new(1, 1, 1)
	local dim = State.dim()
	Hud.zoneStrip(dim)
	refs.reachMark.Position = UDim2.fromScale(Formulas.courseFrac(p.reach or 0, dim), 0.5)
	local best = p.bestDistance or 0
	refs.bestMark.Visible = best > dim.start
	refs.bestMark.Position = UDim2.fromScale(Formulas.courseFrac(best, dim), 0.5)
	Hud.updateTarget(p)
end

-- the coloured zone strip of the flight bar, for the dimension you are throwing into
local stripDim = nil
function Hud.zoneStrip(dim)
	if stripDim == dim or not refs.track then
		return
	end
	stripDim = dim
	for _, c in refs.track:GetChildren() do
		if c.Name == "Zone" then
			c:Destroy()
		end
	end
	for _, z in dim.zones do
		local a = Formulas.courseFrac(math.max(z.from, dim.start), dim)
		local b = Formulas.courseFrac(z.to, dim)
		UI.frame(refs.track, {
			size = UDim2.new(b - a, -2, 1, -6),
			pos = UDim2.new(a, 1, 0, 3),
			color = UI.rgb(z.color),
			transparency = 0.1,
			radius = 8,
			stroke = false,
			z = 4,
			name = "Zone",
		})
	end
end

-- power needed to land at `m` without PERFECT (Formulas.distance: reach x (0.55 + 0.45 x power))
local function powerFor(m: number, reach: number): number
	return math.clamp((m / math.max(reach, 1) - 0.55) / 0.45, 0, 1)
end

function Hud.updateTarget(p)
	local m, reach = p and p.target, p and p.reach
	refs.targetTick.Visible = m ~= nil
	if not m or not reach then
		refs.targetBand.Visible = false
		return
	end
	local tol = p.targetTol or 8
	local lo, hi = powerFor(m - tol, reach), powerFor(m + tol, reach)
	refs.targetBand.Position = UDim2.fromScale(0.5, 1 - (lo + hi) / 2)
	refs.targetBand.Size = UDim2.new(1.25, 0, math.max(hi - lo, 0.025), 0)
	refs.targetBand.Visible = mode.charge
	refs.targetLabel.Text = T("target_hud", { m = Loc.group(m) })
	refs.targetTick.Position = UDim2.fromScale(Formulas.courseFrac(m, State.dim()), -0.4)
end

-- The charge read-outs. While on, the lobby HUD steps aside (only the thermometer and LAUNCH,
-- which the touch player is holding, stay).
function Hud.setBarVisible(on: boolean)
	mode.charge = on
	Hud.updateTarget(State.profile)
	refs.sweet.Visible = on
	refs.needle.Visible = on
	if on then
		refs.powerPct.Text = ""
	end
	apply()
end

function Hud.setSweet(center: number, width: number)
	refs.sweet.Position = UDim2.fromScale(0.5, 1 - center)
	refs.sweet.Size = UDim2.new(1.5, 0, math.max(width, 0.03), 0)
	refs.sweet.Visible = true
end

local wasSweet = false
function Hud.setNeedle(p: number, inSweet: boolean)
	refs.needle.Position = UDim2.fromScale(0.5, 1 - p)
	refs.needle.Visible = true
	refs.powerPct.Text = tostring(math.floor(p * 100)) .. "%"
	refs.powerPct.TextColor3 = if inSweet then UI.GOLD else Color3.new(1, 1, 1)
	refs.sweet.BackgroundColor3 = if inSweet then Color3.fromRGB(255, 255, 170) else UI.GOLD
	if inSweet and not wasSweet then
		UI.punch(refs.sweet, 0.25)
	end
	wasSweet = inSweet
end

function Hud.setLaunchEnabled(on: boolean)
	UI.setButtonColor(refs.launch, if on then Color3.fromRGB(255, 110, 30) else Color3.fromRGB(120, 110, 120))
end

function Hud.setFlightMode(on: boolean)
	mode.flight = on
	if on then
		mode.charge = false
		refs.distance.Text = ""
		refs.speed.Text = ""
		refs.luckMult.Text = ""
		refs.zoneName.Text = ""
	end
	apply()
end

-- Standing in the Throw Zone: the lobby HUD steps aside for the throw controls and Luck.
function Hud.setReadyMode(on: boolean)
	if mode.ready ~= on then
		mode.ready = on
		if on then
			UI.pop(refs.readyHint, 0.6)
			UI.pop(refs.luckChip, 0.7)
			UI.pop(refs.launch, 0.7)
		end
		apply()
	end
end

-- Hide the launch controls and menus while training (the training UI takes the screen).
function Hud.setTrainingMode(on: boolean)
	mode.training = on
	apply()
end

local lastMetres = 0
function Hud.setDistance(m: number)
	refs.distance.Text = T("metres", { v = Loc.group(m) })
	if math.floor(m / 50) > math.floor(lastMetres / 50) then
		UI.punch(refs.distance, 0.12)
	end
	lastMetres = m
	refs.flightDot.Position = UDim2.fromScale(Formulas.courseFrac(m, State.dim()), 0.5)
end

function Hud.setSpeed(kmh: number)
	refs.speed.Text = T("speed", { v = Loc.group(math.floor(kmh)) })
end

-- giant luck multiplier during the flight (×1.00 -> final luck)
local lastLuckTier = 0
function Hud.setLuckMult(v: number, jump: boolean?)
	refs.luckMult.Text = Loc.decimal(v, if v < 10 then 2 elseif v < 100 then 1 else 0) .. "×"
	local tier = math.floor(math.log(math.max(v, 1), 2))
	local hue = math.clamp(0.14 - tier * 0.03, -0.2, 0.14) % 1
	refs.luckMult.TextColor3 = Color3.fromHSV(hue, 0.75, 1)
	if jump or tier > lastLuckTier then
		UI.punch(refs.luckMult, if jump then 0.35 else 0.15)
	end
	lastLuckTier = tier
end

function Hud.resetLuck()
	lastLuckTier = 0
end

function Hud.setZone(name: string, color: Color3)
	refs.zoneName.Text = name
	refs.zoneBar.BackgroundColor3 = color
	refs.luckPlate.BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.45)
	UI.pop(refs.zoneBar, 0.5)
end

-- quest tracker: nil hides it
function Hud.setQuest(title: string?, text: string?, frac: number?, label: string?, ready: boolean?)
	refs.questHas = title ~= nil
	if title then
		refs.questTitle.Text = title
		refs.questText.Text = text or ""
		refs.setQuest(frac or 0, label)
		refs.questTracker.BackgroundColor3 = if ready then UI.GREEN else UI.THEME.quests
		if ready then
			UI.punch(refs.questTracker, 0.08)
		end
	end
	apply()
end

function Hud.setBadge(name: string, on: boolean)
	local b = refs.badges[name]
	if b then
		if on and not b.Visible then
			UI.pop(b, 0.2)
		end
		b.Visible = on
	end
end

local bannerToken = 0
function Hud.banner(text: string, color: Color3?, seconds: number?)
	bannerToken += 1
	local my = bannerToken
	local b = refs.banner
	b.Text = text
	b.TextColor3 = color or Color3.new(1, 1, 1)
	b.Visible = true
	b.Rotation = math.random(-3, 3)
	UI.pop(b, 0.25)
	task.delay(seconds or 1.4, function()
		if bannerToken == my then
			b.Visible = false
		end
	end)
end

local toastOrder = 0
function Hud.toast(text: string, seconds: number?, color: Color3?)
	toastOrder += 1
	local f = UI.frame(refs.toasts, {
		size = UDim2.fromOffset(100, 46),
		color = color or Color3.fromRGB(46, 40, 90),
		transparency = 0.04,
		radius = 23,
		strokeSize = 4,
		z = 40,
	})
	f.AutomaticSize = Enum.AutomaticSize.X
	f.LayoutOrder = toastOrder
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 20)
	pad.PaddingRight = UDim.new(0, 20)
	pad.Parent = f
	local l = UI.text(f, { text = text, size = UDim2.new(0, 0, 1, 0), z = 41 })
	UI.fitX(l, 24)
	UI.pop(f, 0.7)
	local kids = 0
	for _, c in refs.toasts:GetChildren() do
		if c:IsA("Frame") then
			kids += 1
		end
	end
	if kids > 3 then
		local oldest, lo = nil, math.huge
		for _, c in refs.toasts:GetChildren() do
			if c:IsA("Frame") and c.LayoutOrder < lo then
				oldest, lo = c, c.LayoutOrder
			end
		end
		if oldest then
			oldest:Destroy()
		end
	end
	task.delay(seconds or 2.5, function()
		if f.Parent then
			UI.tween(f, 0.25, { BackgroundTransparency = 1 })
			UI.tween(l, 0.25, { TextTransparency = 1 })
			task.wait(0.26)
			f:Destroy()
		end
	end)
end

function Hud.pulseEther()
	UI.punch(refs.etherBubble, 0.2)
end

-- screen position of the Ether pill (for "+X" that fly into it)
function Hud.etherTarget(): Vector2
	local b = refs.etherBubble
	return (b.AbsolutePosition + b.AbsoluteSize / 2 - canvas.AbsolutePosition) / math.max(UI.scale, 0.01)
end

function Hud.strengthTarget(): Vector2
	local b = refs.strength
	return (b.AbsolutePosition + b.AbsoluteSize / 2 - canvas.AbsolutePosition) / math.max(UI.scale, 0.01)
end

function Hud.canvas(): Frame
	return canvas
end

-- a window is open: menus, stats and LAUNCH step aside (the window shows your Ether)
function Hud.setWindowMode(on: boolean)
	mode.window = on
	apply()
end

-- hide the whole HUD (cinematic scenes such as the creature reveal); other screens drawn on the
-- same canvas (the reveal itself) stay visible
function Hud.setHidden(on: boolean)
	mode.hidden = on
	apply()
end

return Hud

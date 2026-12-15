-- HUD v3 (v0.3 redesign): currency pills with animated counters, Pump meter, luck/streak chips,
-- a 2x4 menu with themed icon buttons and notification badges, quest tracker, travel shortcuts,
-- the vertical power bar with the golden zone and the big LAUNCH button (bottom right, thumb
-- reach), and the flight read-outs: a giant luck multiplier that keeps climbing, zone banner,
-- animated distance counter and speed. Every text goes through Localization.T.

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
local hideInFlight: { GuiObject } = {}
local hideInTraining: { GuiObject } = {}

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

-- currency pill: white icon bubble on the left, big number, small line below
local function pill(parent: GuiObject, pos: UDim2, width: number, icon: string, a: Color3, b: Color3)
	local f = UI.frame(parent, { size = UDim2.fromOffset(width, 58), pos = pos, color = a, radius = 20, strokeSize = 4, z = 2 })
	UI.gradient(f, a, b, 90)
	local gloss = UI.frame(f, { size = UDim2.new(1, -60, 0, 14), pos = UDim2.fromOffset(52, 5), color = Color3.new(1, 1, 1), transparency = 0.8, radius = 7, stroke = false, z = 2 })
	gloss.Name = "Gloss"
	local bubble = UI.frame(f, {
		size = UDim2.fromOffset(72, 72),
		pos = UDim2.new(0, -18, 0.5, 0),
		anchor = Vector2.new(0, 0.5),
		color = Color3.new(1, 1, 1),
		radius = 36,
		strokeSize = 4,
		z = 3,
	})
	UI.gradient(bubble, Color3.new(1, 1, 1), a:Lerp(Color3.new(1, 1, 1), 0.55))
	UI.icon(bubble, icon, { size = UDim2.fromOffset(50, 50), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 4 })
	table.insert(hideInFlight, f)
	local big = UI.text(f, {
		text = "0",
		size = UDim2.new(1, -70, 0, 38),
		pos = UDim2.fromOffset(60, 1),
		alignX = Enum.TextXAlignment.Left,
		font = UI.TITLE,
		max = 36,
		strokeSize = 4,
		z = 3,
	})
	local small = UI.text(f, {
		text = "",
		size = UDim2.new(1, -70, 0, 18),
		pos = UDim2.fromOffset(62, 37),
		alignX = Enum.TextXAlignment.Left,
		max = 18,
		z = 3,
	})
	return f, big, small, bubble
end

local function badge(parent: GuiObject): Frame
	local b = UI.frame(parent, {
		size = UDim2.fromOffset(26, 26),
		pos = UDim2.new(1, -6, 0, -8),
		anchor = Vector2.new(0.5, 0),
		color = UI.RED,
		radius = 13,
		strokeSize = 3,
		z = 9,
		name = "Badge",
	})
	UI.text(b, { text = "!", font = UI.TITLE, size = UDim2.fromScale(1, 1), max = 20, z = 10 })
	b.Visible = false
	return b
end

function Hud.build(parent: Frame)
	canvas = parent

	-- ---------------- top-left: Ether, Strength, Pump
	local _, ether, perSec, etherBubble = pill(canvas, UDim2.fromOffset(40, 58), 290, "ether", Color3.fromRGB(160, 110, 255), Color3.fromRGB(86, 50, 200))
	refs.ether, refs.perSec, refs.etherBubble = ether, perSec, etherBubble
	perSec.TextColor3 = Color3.fromRGB(160, 255, 170)
	local _, strength, reach = pill(canvas, UDim2.fromOffset(40, 132), 290, "strength", Color3.fromRGB(255, 150, 60), Color3.fromRGB(210, 70, 30))
	refs.strength, refs.reach = strength, reach
	reach.TextColor3 = Color3.fromRGB(255, 240, 200)
	local pumpBack, setPump = UI.progress(canvas, {
		size = UDim2.fromOffset(250, 28),
		pos = UDim2.fromOffset(66, 204),
		color = Color3.fromRGB(255, 80, 130),
		z = 2,
		max = 18,
	})
	refs.setPumpBar = setPump
	table.insert(hideInFlight, pumpBack)
	UI.icon(pumpBack, "pump", { size = UDim2.fromOffset(34, 34), pos = UDim2.new(0, -24, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 6 })

	-- ---------------- top-centre chips: luck, streak, destination
	local chips = Instance.new("Frame")
	chips.BackgroundTransparency = 1
	chips.Size = UDim2.fromOffset(560, 44)
	chips.Position = UDim2.new(0.5, 0, 0, 58)
	chips.AnchorPoint = Vector2.new(0.5, 0)
	chips.Parent = canvas
	table.insert(hideInFlight, chips)
	local cl = Instance.new("UIListLayout")
	cl.FillDirection = Enum.FillDirection.Horizontal
	cl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cl.Padding = UDim.new(0, 10)
	cl.Parent = chips
	local function chip(color: Color3, panel: string?)
		local f = UI.frame(chips, { size = UDim2.fromOffset(160, 42), color = color, radius = 21, strokeSize = 3 })
		UI.gradient(f, UI.shade(color, 0.2), UI.shade(color, -0.2))
		f.AutomaticSize = Enum.AutomaticSize.X
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 16)
		pad.PaddingRight = UDim.new(0, 16)
		pad.Parent = f
		local l = UI.text(f, { text = "", font = UI.TITLE, size = UDim2.new(0, 0, 1, 0), max = 26, z = 2 })
		UI.fitX(l, 24)
		if panel then
			local hit = Instance.new("TextButton")
			hit.BackgroundTransparency = 1
			hit.Text = ""
			hit.Size = UDim2.fromScale(1, 1)
			hit.ZIndex = 5
			hit.Parent = f
			hit.Activated:Connect(function()
				Audio.play("ui_click")
				Hud.callbacks.open(panel)
			end)
		end
		return f, l
	end
	refs.luckChip, refs.luck = chip(Color3.fromRGB(40, 160, 80), "odds")
	refs.streakChip, refs.streak = chip(Color3.fromRGB(230, 100, 30))
	refs.destChip, refs.dest = chip(Color3.fromRGB(100, 70, 200), "portal")

	-- ---------------- left menu: 2 columns x 4 rows of themed icon buttons
	local menu = {
		{ "lab", "lab", "btn_lab" },
		{ "gym", "gym", "btn_gym" },
		{ "sanctuary", "sanctuary", "btn_sanctuary" },
		{ "quests", "quests", "btn_quests" },
		{ "bestiary", "bestiary", "btn_bestiary" },
		{ "style", "style", "btn_style" },
		{ "portal", "portal", "btn_portal" },
		{ "settings", "settings", "btn_settings" },
	}
	refs.badges = {}
	for i, m in menu do
		local col = (i - 1) % 2
		local row = (i - 1) // 2
		local b = UI.button(canvas, {
			size = UDim2.fromOffset(76, 76),
			pos = UDim2.new(0, 20 + col * 90, 0, 262 + row * 100),
			color = UI.THEME[m[1]] or UI.BRAND,
			radius = 22,
			onClick = function()
				Hud.callbacks.open(m[1])
			end,
		})
		UI.icon(b, m[2], { size = UDim2.fromOffset(52, 52), pos = UDim2.fromScale(0.5, 0.45), anchor = Vector2.new(0.5, 0.5), z = 6 })
		local cap = UI.text(b, {
			text = "",
			size = UDim2.new(1.25, 0, 0, 22),
			pos = UDim2.new(0.5, 0, 1, 2),
			anchor = Vector2.new(0.5, 0.5),
			font = UI.TITLE,
			max = 18,
			z = 7,
		})
		bind(cap, m[3])
		refs["btn_" .. m[1]] = b
		refs.badges[m[1]] = badge(b)
		table.insert(hideInFlight, b)
		table.insert(hideInTraining, b)
	end

	-- ---------------- top-right: travel shortcuts
	local travel = {
		{ "plot", "plot", "go_plot" },
		{ "pad", "pad", "go_pad" },
		{ "gym", "gym", "go_gym" },
		{ "lab", "lab", "go_lab" },
	}
	for i, tv in travel do
		local b, label = UI.button(canvas, {
			text = "",
			icon = tv[2],
			size = UDim2.fromOffset(136, 48),
			pos = UDim2.new(1, -24 - (i - 1) * 146, 0, 58),
			anchor = Vector2.new(1, 0),
			color = Color3.fromRGB(70, 60, 120),
			radius = 16,
			max = 20,
			onClick = function()
				Hud.callbacks.travel(tv[1])
			end,
		})
		bind(label, tv[3], { icon = "" })
		table.insert(hideInFlight, b)
	end

	-- ---------------- quest tracker (right side)
	local qt = Instance.new("TextButton")
	qt.Name = "QuestTracker"
	qt.Text = ""
	qt.AutoButtonColor = false
	qt.Size = UDim2.fromOffset(300, 92)
	qt.Position = UDim2.new(1, -24, 0, 128)
	qt.AnchorPoint = Vector2.new(1, 0)
	qt.BackgroundColor3 = Color3.fromRGB(40, 32, 70)
	qt.BackgroundTransparency = 0.1
	qt.ZIndex = 3
	UI.corner(qt, 18)
	UI.stroke(qt, 3, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	qt.Parent = canvas
	UI.press(qt)
	qt.Activated:Connect(function()
		Audio.play("ui_click")
		Hud.callbacks.open("quests")
	end)
	UI.icon(qt, "quests", { size = UDim2.fromOffset(40, 40), pos = UDim2.fromOffset(10, 8), z = 4 })
	refs.questTitle = UI.text(qt, { text = "", font = UI.TITLE, size = UDim2.new(1, -64, 0, 22), pos = UDim2.fromOffset(56, 8), alignX = Enum.TextXAlignment.Left, color = UI.GOLD, max = 20, z = 4 })
	refs.questText = UI.text(qt, { text = "", size = UDim2.new(1, -64, 0, 22), pos = UDim2.fromOffset(56, 30), alignX = Enum.TextXAlignment.Left, max = 18, z = 4 })
	local qb, setQ = UI.progress(qt, { size = UDim2.new(1, -24, 0, 24), pos = UDim2.fromOffset(12, 58), color = UI.GOLD, z = 4, max = 16 })
	refs.questBar, refs.setQuest = qb, setQ
	refs.questTracker = qt
	qt.Visible = false
	table.insert(hideInFlight, qt)

	-- ---------------- vertical power bar + LAUNCH button (bottom right)
	local bar = UI.frame(canvas, {
		size = UDim2.fromOffset(52, 340),
		pos = UDim2.new(1, -262, 1, -36),
		anchor = Vector2.new(0.5, 1),
		color = Color3.new(1, 1, 1),
		radius = 26,
		strokeSize = 5,
	})
	local g = Instance.new("UIGradient")
	g.Rotation = -90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 220, 70)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 230, 40)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 50, 50)),
	})
	g.Parent = bar
	refs.bar = bar
	local sweet = Instance.new("Frame")
	sweet.Name = "Sweet"
	sweet.BackgroundColor3 = UI.GOLD
	sweet.BorderSizePixel = 0
	sweet.AnchorPoint = Vector2.new(0.5, 0.5)
	sweet.Position = UDim2.fromScale(0.5, 0.15)
	sweet.Size = UDim2.new(1.45, 0, 0.06, 0)
	sweet.ZIndex = 3
	sweet.Visible = false
	UI.stroke(sweet, 3, Color3.new(1, 1, 1), Enum.ApplyStrokeMode.Border)
	UI.corner(sweet, 6)
	sweet.Parent = bar
	refs.sweet = sweet
	-- precision target: the power band that lands on the target without PERFECT (no extra HUD chip)
	local tband = Instance.new("Frame")
	tband.Name = "TargetBand"
	tband.AnchorPoint = Vector2.new(0.5, 0.5)
	tband.BackgroundColor3 = Color3.fromRGB(255, 60, 80)
	tband.BackgroundTransparency = 0.25
	tband.BorderSizePixel = 0
	tband.ZIndex = 3
	tband.Visible = false
	UI.stroke(tband, 2, Color3.new(1, 1, 1), Enum.ApplyStrokeMode.Border)
	UI.corner(tband, 4)
	tband.Parent = bar
	local tlabel = UI.text(tband, { text = "🎯", size = UDim2.fromOffset(34, 34), pos = UDim2.new(0, -6, 0.5, 0), anchor = Vector2.new(1, 0.5), max = 28, z = 5 })
	refs.targetBand, refs.targetLabel = tband, tlabel
	local needle = Instance.new("Frame")
	needle.Name = "Needle"
	needle.BackgroundColor3 = Color3.new(1, 1, 1)
	needle.BorderSizePixel = 0
	needle.AnchorPoint = Vector2.new(0.5, 0.5)
	needle.Position = UDim2.fromScale(0.5, 1)
	needle.Size = UDim2.new(1.8, 0, 0, 14)
	needle.ZIndex = 4
	UI.stroke(needle, 4, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	UI.corner(needle, 5)
	needle.Parent = bar
	refs.needle = needle
	refs.powerPct = UI.text(bar, {
		text = "",
		size = UDim2.fromOffset(110, 36),
		pos = UDim2.new(0.5, 0, 0, -8),
		anchor = Vector2.new(0.5, 1),
		font = UI.TITLE,
		max = 32,
		strokeSize = 4,
		z = 5,
	})

	local launch, launchLabel = UI.button(canvas, {
		size = UDim2.fromOffset(200, 150),
		pos = UDim2.new(1, -24, 1, -36),
		anchor = Vector2.new(1, 1),
		color = Color3.fromRGB(255, 120, 40),
		radius = 44,
		strokeSize = 5,
		font = UI.TITLE,
		max = 48,
	})
	launchLabel.Position = UDim2.fromScale(0.5, 0.66)
	launchLabel.Size = UDim2.fromScale(0.86, 0.34)
	UI.icon(launch, "launch", { size = UDim2.fromOffset(70, 70), pos = UDim2.fromScale(0.5, 0.32), anchor = Vector2.new(0.5, 0.5), z = 6 })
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
	table.insert(hideInFlight, launch)
	refs.hint = UI.text(canvas, {
		text = "",
		size = UDim2.fromOffset(360, 24),
		pos = UDim2.new(1, -24, 1, -8),
		anchor = Vector2.new(1, 1),
		max = 18,
	})
	bind(refs.hint, if UI.isTouch then "hint_hold" else "hint_pc")
	table.insert(hideInFlight, refs.hint)

	-- ---------------- flight read-outs
	local flight = Instance.new("Frame")
	flight.BackgroundTransparency = 1
	flight.Size = UDim2.fromScale(1, 1)
	flight.Visible = false
	flight.Parent = canvas
	refs.flight = flight
	-- giant luck multiplier (top centre), keeps climbing during the flight
	refs.luckMult = UI.text(flight, {
		text = "",
		size = UDim2.fromOffset(700, 96),
		pos = UDim2.new(0.5, 0, 0, 34),
		anchor = Vector2.new(0.5, 0),
		font = UI.TITLE,
		max = 96,
		strokeSize = 6,
		color = UI.GOLD,
	})
	refs.luckWord = UI.text(flight, {
		text = "",
		size = UDim2.fromOffset(300, 30),
		pos = UDim2.new(0.5, 0, 0, 126),
		anchor = Vector2.new(0.5, 0),
		font = UI.TITLE,
		max = 28,
		strokeSize = 4,
	})
	bind(refs.luckWord, "luck_word")
	local zoneBar = UI.frame(flight, { size = UDim2.fromOffset(420, 46), pos = UDim2.new(0.5, 0, 0, 166), anchor = Vector2.new(0.5, 0), color = Color3.fromRGB(255, 176, 46), radius = 23, strokeSize = 4 })
	UI.gradient(zoneBar, Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))
	refs.zoneBar = zoneBar
	refs.zoneName = UI.text(zoneBar, { text = "", font = UI.TITLE, size = UDim2.new(1, -24, 1, -8), pos = UDim2.fromOffset(12, 4), max = 32, strokeSize = 4, z = 3 })
	-- distance (bottom centre, big)
	refs.distance = UI.text(flight, {
		text = "",
		size = UDim2.fromOffset(700, 100),
		pos = UDim2.new(0.5, 0, 1, -112),
		anchor = Vector2.new(0.5, 1),
		font = UI.TITLE,
		max = 100,
		strokeSize = 6,
	})
	local track = UI.frame(flight, { size = UDim2.fromOffset(640, 20), pos = UDim2.new(0.5, 0, 1, -80), anchor = Vector2.new(0.5, 0), color = Color3.fromRGB(30, 26, 50), radius = 10 })
	for i, z in Config.Dimension.zones do
		UI.frame(track, {
			size = UDim2.new(1 / #Config.Dimension.zones, -2, 1, -4),
			pos = UDim2.new((i - 1) / #Config.Dimension.zones, 1, 0, 2),
			color = UI.rgb(z.color),
			transparency = 0.25,
			radius = 8,
			stroke = false,
			z = 2,
		})
	end
	refs.reachMark = UI.frame(track, { size = UDim2.fromOffset(6, 34), pos = UDim2.fromScale(0.25, 0.5), anchor = Vector2.new(0.5, 0.5), color = Color3.new(1, 1, 1), radius = 3, strokeSize = 2, z = 3 })
	refs.targetTick = UI.text(track, { text = "🎯", size = UDim2.fromOffset(30, 30), pos = UDim2.fromScale(0, -0.4), anchor = Vector2.new(0.5, 1), max = 26, z = 3 })
	refs.targetTick.Visible = false
	refs.flightDot = UI.frame(track, { size = UDim2.fromOffset(30, 30), pos = UDim2.fromScale(0, 0.5), anchor = Vector2.new(0.5, 0.5), color = Color3.new(1, 1, 1), radius = 15, strokeSize = 4, z = 4 })
	UI.icon(refs.flightDot, "capsule", { size = UDim2.fromScale(0.9, 0.9), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 5 })
	refs.speed = UI.text(flight, {
		text = "",
		size = UDim2.fromOffset(400, 30),
		pos = UDim2.new(0.5, 0, 1, -48),
		anchor = Vector2.new(0.5, 0),
		color = Color3.fromRGB(150, 230, 255),
		max = 26,
	})

	-- ---------------- banner and toasts
	refs.banner = UI.text(canvas, {
		text = "",
		size = UDim2.fromOffset(1000, 96),
		pos = UDim2.new(0.5, 0, 0.36, 0),
		anchor = Vector2.new(0.5, 0.5),
		font = UI.TITLE,
		max = 84,
		strokeSize = 6,
		z = 40,
	})
	refs.banner.Visible = false
	local stack = Instance.new("Frame")
	stack.BackgroundTransparency = 1
	stack.Size = UDim2.fromOffset(760, 220)
	stack.Position = UDim2.new(0.5, 0, 0, 112)
	stack.AnchorPoint = Vector2.new(0.5, 0)
	stack.ZIndex = 40
	stack.Parent = canvas
	local sl = Instance.new("UIListLayout")
	sl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	sl.Padding = UDim.new(0, 6)
	sl.SortOrder = Enum.SortOrder.LayoutOrder
	sl.Parent = stack
	refs.toasts = stack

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
	refs.luck.Text = "🍀 " .. T("luck", { v = Loc.decimal(base, 2) })
	refs.streakChip.Visible = (p.streak or 0) > 0
	refs.streak.Text = "🔥 " .. T("streak", { n = p.streak or 0 })
	refs.dest.Text = "🌀 " .. T("dim_PrimordialIsle")
	refs.reachMark.Position = UDim2.fromScale(math.clamp((p.reach or 0) / Config.Dimension.length, 0, 1), 0.5)
	Hud.updateTarget(p)
end

-- power needed to land at `m` without PERFECT (Formulas.distance: reach x (0.55 + 0.45 x power))
local function powerFor(m: number, reach: number): number
	return math.clamp((m / math.max(reach, 1) - 0.55) / 0.45, 0, 1)
end

local barOn = false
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
	refs.targetBand.Size = UDim2.new(1.15, 0, math.max(hi - lo, 0.02), 0)
	refs.targetBand.Visible = barOn
	refs.targetLabel.Text = "🎯 " .. T("target_hud", { m = Loc.group(m) })
	refs.targetLabel.Size = UDim2.fromOffset(170, 30)
	refs.targetTick.Position = UDim2.fromScale(math.clamp(m / Config.Dimension.length, 0, 1), -0.4)
end

function Hud.setBarVisible(on: boolean)
	barOn = on
	Hud.updateTarget(State.profile)
	refs.sweet.Visible = on
	refs.needle.Visible = on
	refs.powerPct.Visible = on
end

function Hud.setSweet(center: number, width: number)
	refs.sweet.Position = UDim2.fromScale(0.5, 1 - center)
	refs.sweet.Size = UDim2.new(1.45, 0, width, 0)
	refs.sweet.Visible = true
end

function Hud.setNeedle(p: number, inSweet: boolean)
	refs.needle.Position = UDim2.fromScale(0.5, 1 - p)
	refs.needle.Visible = true
	refs.powerPct.Visible = true
	refs.powerPct.Text = tostring(math.floor(p * 100)) .. "%"
	refs.powerPct.TextColor3 = if inSweet then UI.GOLD else Color3.new(1, 1, 1)
	refs.sweet.BackgroundColor3 = if inSweet then Color3.fromRGB(255, 255, 160) else UI.GOLD
end

function Hud.setLaunchEnabled(on: boolean)
	UI.setButtonColor(refs.launch, if on then Color3.fromRGB(255, 120, 40) else Color3.fromRGB(120, 110, 120))
end

function Hud.setFlightMode(on: boolean)
	for _, g in hideInFlight do
		g.Visible = not on
	end
	if not on then
		refs.questTracker.Visible = refs.questHas == true
	end
	refs.bar.Visible = not on
	refs.flight.Visible = on
	if on then
		refs.distance.Text = ""
		refs.speed.Text = ""
		refs.luckMult.Text = ""
	end
end

-- Hide the launch controls and menu while training (the training UI takes the screen).
function Hud.setTrainingMode(on: boolean)
	refs.launch.Visible = not on
	refs.bar.Visible = not on
	refs.hint.Visible = not on
	for _, g in hideInTraining do
		g.Visible = not on
	end
end

local lastMetres = 0
function Hud.setDistance(m: number)
	refs.distance.Text = T("metres", { v = Loc.group(m) })
	if math.floor(m / 50) > math.floor(lastMetres / 50) then
		UI.punch(refs.distance, 0.12)
	end
	lastMetres = m
	refs.flightDot.Position = UDim2.fromScale(math.clamp(m / Config.Dimension.length, 0, 1), 0.5)
end

function Hud.setSpeed(kmh: number)
	refs.speed.Text = T("speed", { v = Loc.group(math.floor(kmh)) })
end

-- giant luck multiplier during the flight (×1.00 -> final luck)
local lastLuckTier = 0
function Hud.setLuckMult(v: number, jump: boolean?)
	refs.luckMult.Text = "×" .. Loc.decimal(v, if v < 10 then 2 elseif v < 100 then 1 else 0)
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
	UI.pop(refs.zoneBar, 0.5)
end

-- quest tracker: nil hides it
function Hud.setQuest(title: string?, text: string?, frac: number?, label: string?, ready: boolean?)
	refs.questHas = title ~= nil
	refs.questTracker.Visible = title ~= nil and not refs.flight.Visible
	if not title then
		return
	end
	refs.questTitle.Text = title
	refs.questText.Text = text or ""
	refs.setQuest(frac or 0, label)
	refs.questTracker.BackgroundColor3 = if ready then Color3.fromRGB(70, 140, 50) else Color3.fromRGB(40, 32, 70)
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
		size = UDim2.fromOffset(100, 42),
		color = color or Color3.fromRGB(40, 34, 72),
		transparency = 0.05,
		radius = 21,
		strokeSize = 3,
		z = 40,
	})
	f.AutomaticSize = Enum.AutomaticSize.X
	f.LayoutOrder = toastOrder
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 18)
	pad.PaddingRight = UDim.new(0, 18)
	pad.Parent = f
	local l = UI.text(f, { text = text, size = UDim2.new(0, 0, 1, 0), z = 41 })
	UI.fitX(l, 23)
	UI.pop(f, 0.7)
	local kids = 0
	for _, c in refs.toasts:GetChildren() do
		if c:IsA("Frame") then
			kids += 1
		end
	end
	if kids > 4 then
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

return Hud

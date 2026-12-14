-- HUD (GDD 13.2): Ether, Ether/s, Strength and max reach, Pump, luck and streak chips, left menu,
-- travel shortcuts, vertical power bar with the golden zone, LAUNCH button, flight read-outs,
-- banners and stacked toasts. Every text goes through Localization.T and re-renders on language change.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Loc = require(Shared.Localization)
local Formulas = require(Shared.Formulas)
local Config = require(Shared.Config)

local UI = require(script.Parent.UI)
local State = require(script.Parent.State)

local T = Loc.T

local Hud = {}

local canvas: Frame
local refs: any = {}
local texts: { { label: TextLabel, key: string, params: any } } = {}
local hideInFlight: { GuiObject } = {}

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

-- rounded pill with an icon bubble on the left
local function pill(parent: GuiObject, pos: UDim2, size: UDim2, icon: string, a: Color3, b: Color3)
	local f = UI.frame(parent, { size = size, pos = pos, color = a, radius = 18, strokeSize = 4 })
	UI.gradient(f, a, b, 90)
	local bubble = UI.frame(f, {
		size = UDim2.fromOffset(size.Y.Offset + 8, size.Y.Offset + 8),
		pos = UDim2.new(0, -14, 0.5, 0),
		anchor = Vector2.new(0, 0.5),
		color = Color3.new(1, 1, 1),
		radius = 100,
		strokeSize = 4,
		z = 3,
	})
	UI.text(bubble, { text = icon, size = UDim2.fromScale(1, 1), max = size.Y.Offset, stroke = false, z = 4 })
	table.insert(hideInFlight, f)
	return f
end

function Hud.build(parent: Frame)
	canvas = parent

	-- ---------------- top-left: Ether, Strength, Pump
	local ether = pill(canvas, UDim2.fromOffset(34, 64), UDim2.fromOffset(270, 56), "💎", Color3.fromRGB(150, 110, 255), Color3.fromRGB(80, 50, 190))
	refs.ether = UI.text(ether, {
		text = "0",
		size = UDim2.new(1, -66, 0, 38),
		pos = UDim2.fromOffset(52, 2),
		alignX = Enum.TextXAlignment.Left,
		font = UI.TITLE,
		color = Color3.new(1, 1, 1),
		max = 36,
		z = 3,
	})
	refs.perSec = UI.text(ether, {
		text = "",
		size = UDim2.new(1, -66, 0, 18),
		pos = UDim2.fromOffset(54, 36),
		alignX = Enum.TextXAlignment.Left,
		color = Color3.fromRGB(150, 255, 160),
		max = 18,
		z = 3,
	})
	local str = pill(canvas, UDim2.fromOffset(34, 132), UDim2.fromOffset(270, 56), "💪", Color3.fromRGB(255, 150, 60), Color3.fromRGB(200, 70, 30))
	refs.strength = UI.text(str, {
		text = "0",
		size = UDim2.new(1, -66, 0, 36),
		pos = UDim2.fromOffset(52, 2),
		alignX = Enum.TextXAlignment.Left,
		font = UI.TITLE,
		max = 34,
		z = 3,
	})
	refs.reach = UI.text(str, {
		text = "",
		size = UDim2.new(1, -66, 0, 18),
		pos = UDim2.fromOffset(54, 36),
		alignX = Enum.TextXAlignment.Left,
		color = Color3.fromRGB(255, 240, 200),
		max = 18,
		z = 3,
	})
	-- Pump meter
	local pump = UI.frame(canvas, { size = UDim2.fromOffset(250, 30), pos = UDim2.fromOffset(52, 200), color = Color3.fromRGB(30, 26, 50), radius = 15, strokeSize = 3 })
	table.insert(hideInFlight, pump)
	refs.pumpFill = UI.frame(pump, { size = UDim2.fromScale(0.5, 1), color = Color3.fromRGB(255, 80, 120), radius = 15, stroke = false, z = 2 })
	UI.gradient(refs.pumpFill, Color3.fromRGB(255, 120, 160), Color3.fromRGB(230, 40, 90), 0)
	refs.pump = UI.text(pump, { text = "", size = UDim2.new(1, -16, 1, 0), pos = UDim2.fromOffset(8, 0), max = 20, z = 3 })

	-- ---------------- top-centre chips: luck + streak
	local chips = Instance.new("Frame")
	chips.BackgroundTransparency = 1
	chips.Size = UDim2.fromOffset(520, 40)
	chips.Position = UDim2.new(0.5, 0, 0, 62)
	chips.AnchorPoint = Vector2.new(0.5, 0)
	chips.Parent = canvas
	table.insert(hideInFlight, chips)
	local cl = Instance.new("UIListLayout")
	cl.FillDirection = Enum.FillDirection.Horizontal
	cl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cl.Padding = UDim.new(0, 10)
	cl.Parent = chips
	local function chip(color: Color3)
		local f = UI.frame(chips, { size = UDim2.fromOffset(200, 38), color = color, radius = 19, strokeSize = 3 })
		f.AutomaticSize = Enum.AutomaticSize.X
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 14)
		pad.PaddingRight = UDim.new(0, 14)
		pad.Parent = f
		local l = UI.text(f, { text = "", size = UDim2.new(0, 0, 1, 0), max = 24, z = 2 })
		UI.fitX(l, 22)
		return f, l
	end
	refs.luckChip, refs.luck = chip(Color3.fromRGB(40, 150, 80))
	refs.streakChip, refs.streak = chip(Color3.fromRGB(220, 100, 30))
	refs.destChip, refs.dest = chip(Color3.fromRGB(70, 60, 140))
	-- tap the luck chip for the odds table, the destination chip for the portal
	for chipName, panel in { luckChip = "odds", destChip = "portal" } do
		local hit = Instance.new("TextButton")
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 5
		hit.Parent = refs[chipName]
		hit.Activated:Connect(function()
			Hud.callbacks.open(panel)
		end)
	end

	-- ---------------- left menu
	local menu = {
		{ "lab", "🚀", "btn_lab", Color3.fromRGB(190, 110, 255) },
		{ "sanctuary", "🦖", "btn_sanctuary", Color3.fromRGB(70, 200, 120) },
		{ "gym", "🏋️", "btn_gym", Color3.fromRGB(255, 140, 50) },
		{ "bestiary", "📖", "btn_bestiary", Color3.fromRGB(255, 190, 60) },
		{ "portal", "🌀", "btn_portal", Color3.fromRGB(60, 180, 255) },
		{ "settings", "⚙️", "btn_settings", Color3.fromRGB(150, 150, 175) },
	}
	for i, m in menu do
		local b = UI.button(canvas, {
			text = m[2],
			size = UDim2.fromOffset(70, 70),
			pos = UDim2.new(0, 22, 0, 252 + (i - 1) * 86),
			color = m[4],
			radius = 20,
			max = 40,
			onClick = function()
				Hud.callbacks.open(m[1])
			end,
		})
		UI.gradient(b, m[4]:Lerp(Color3.new(1, 1, 1), 0.25), m[4]:Lerp(Color3.new(0, 0, 0), 0.2), 90)
		local cap = UI.text(b, {
			text = "",
			size = UDim2.new(1.5, 0, 0, 20),
			pos = UDim2.new(0.5, 0, 1, 0),
			anchor = Vector2.new(0.5, 0.35),
			max = 17,
			z = 6,
		})
		bind(cap, m[3])
		refs["btn_" .. m[1]] = b
		table.insert(hideInFlight, b)
	end

	-- ---------------- top-right: travel shortcuts
	local travel = {
		{ "plot", "🏡", "go_plot" },
		{ "pad", "🎯", "go_pad" },
		{ "gym", "🏋️", "go_gym" },
		{ "lab", "🧪", "go_lab" },
	}
	for i, tv in travel do
		local b, label = UI.button(canvas, {
			text = "",
			size = UDim2.fromOffset(132, 44),
			pos = UDim2.new(1, -24 - (i - 1) * 140, 0, 64),
			anchor = Vector2.new(1, 0),
			color = Color3.fromRGB(45, 40, 80),
			radius = 14,
			max = 20,
			onClick = function()
				Hud.callbacks.travel(tv[1])
			end,
		})
		bind(label, tv[3], { icon = tv[2] })
		table.insert(hideInFlight, b)
	end

	-- ---------------- vertical power bar (right) + LAUNCH button
	local bar = UI.frame(canvas, {
		size = UDim2.fromOffset(48, 330),
		pos = UDim2.new(1, -250, 1, -40),
		anchor = Vector2.new(0.5, 1),
		color = Color3.new(1, 1, 1),
		radius = 24,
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
	sweet.Size = UDim2.new(1.35, 0, 0.06, 0)
	sweet.ZIndex = 3
	sweet.Visible = false
	UI.stroke(sweet, 3, Color3.new(1, 1, 1), Enum.ApplyStrokeMode.Border)
	UI.corner(sweet, 6)
	sweet.Parent = bar
	refs.sweet = sweet
	local needle = Instance.new("Frame")
	needle.Name = "Needle"
	needle.BackgroundColor3 = Color3.new(1, 1, 1)
	needle.BorderSizePixel = 0
	needle.AnchorPoint = Vector2.new(0.5, 0.5)
	needle.Position = UDim2.fromScale(0.5, 1)
	needle.Size = UDim2.new(1.7, 0, 0, 12)
	needle.ZIndex = 4
	UI.stroke(needle, 4, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	UI.corner(needle, 5)
	needle.Parent = bar
	refs.needle = needle
	refs.powerPct = UI.text(bar, {
		text = "",
		size = UDim2.fromOffset(90, 30),
		pos = UDim2.new(0.5, 0, 0, -8),
		anchor = Vector2.new(0.5, 1),
		font = UI.TITLE,
		max = 26,
		z = 5,
	})

	local launch, launchLabel = UI.button(canvas, {
		size = UDim2.fromOffset(190, 140),
		pos = UDim2.new(1, -24, 1, -40),
		anchor = Vector2.new(1, 1),
		color = Color3.fromRGB(255, 120, 40),
		radius = 40,
		strokeSize = 5,
		font = UI.TITLE,
		max = 46,
	})
	UI.gradient(launch, Color3.fromRGB(255, 190, 70), Color3.fromRGB(240, 80, 30), 90)
	bind(launchLabel, "launch")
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
		size = UDim2.fromOffset(330, 24),
		pos = UDim2.new(1, -24, 1, -10),
		anchor = Vector2.new(1, 1),
		max = 18,
	})
	bind(refs.hint, "hint_hold")
	table.insert(hideInFlight, refs.hint)

	-- ---------------- flight read-outs (distance, zone progress, speed)
	local flight = Instance.new("Frame")
	flight.BackgroundTransparency = 1
	flight.Size = UDim2.fromOffset(720, 150)
	flight.Position = UDim2.new(0.5, 0, 0, 40)
	flight.AnchorPoint = Vector2.new(0.5, 0)
	flight.Visible = false
	flight.Parent = canvas
	refs.flight = flight
	refs.distance = UI.text(flight, {
		text = "",
		size = UDim2.new(1, 0, 0, 84),
		font = UI.TITLE,
		max = 80,
		strokeSize = 5,
	})
	local track = UI.frame(flight, { size = UDim2.new(1, -60, 0, 18), pos = UDim2.new(0.5, 0, 0, 96), anchor = Vector2.new(0.5, 0), color = Color3.fromRGB(30, 26, 50), radius = 9 })
	for i, z in Config.Dimension.zones do
		UI.frame(track, {
			size = UDim2.new(1 / #Config.Dimension.zones, -2, 1, -4),
			pos = UDim2.new((i - 1) / #Config.Dimension.zones, 1, 0, 2),
			color = UI.rgb(z.color),
			transparency = 0.35,
			radius = 7,
			stroke = false,
			z = 2,
		})
	end
	refs.flightDot = UI.frame(track, { size = UDim2.fromOffset(26, 26), pos = UDim2.fromScale(0, 0.5), anchor = Vector2.new(0.5, 0.5), color = Color3.new(1, 1, 1), radius = 13, strokeSize = 4, z = 4 })
	refs.speed = UI.text(flight, {
		text = "",
		size = UDim2.new(1, 0, 0, 28),
		pos = UDim2.fromOffset(0, 120),
		color = Color3.fromRGB(150, 230, 255),
		max = 24,
	})

	-- ---------------- banner and toasts
	refs.banner = UI.text(canvas, {
		text = "",
		size = UDim2.fromOffset(900, 80),
		pos = UDim2.new(0.5, 0, 0.3, 0),
		anchor = Vector2.new(0.5, 0.5),
		font = UI.TITLE,
		max = 70,
		strokeSize = 5,
		z = 20,
	})
	refs.banner.Visible = false
	local stack = Instance.new("Frame")
	stack.BackgroundTransparency = 1
	stack.Size = UDim2.fromOffset(760, 200)
	stack.Position = UDim2.new(0.5, 0, 0, 112)
	stack.AnchorPoint = Vector2.new(0.5, 0)
	stack.ZIndex = 20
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
	-- Pump refills over time: refresh the meter every second from the profile's last value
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
	refs.pump.Text = "⚡ " .. T("pump", { n = math.floor(p), max = Config.Training.pumpMax })
	refs.pumpFill.Size = UDim2.fromScale(math.max(0.04, p / Config.Training.pumpMax), 1)
end

function Hud.setPump(p: number)
	pumpBase, pumpAt = p, os.time()
	Hud.refreshPump()
end

local lastEther = nil
function Hud.refresh(p)
	if not p then
		return
	end
	refs.ether.Text = Loc.short(p.ether or 0)
	if lastEther and (p.ether or 0) > lastEther + 0.5 then
		UI.pop(refs.ether, 0.85)
	end
	lastEther = p.ether
	refs.perSec.Text = T("per_sec", { v = Loc.short(p.perSec or 0) })
	refs.strength.Text = Loc.short(p.strength or 0)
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
end

function Hud.setBarVisible(on: boolean)
	refs.sweet.Visible = on
	refs.needle.Visible = on
	refs.powerPct.Visible = on
end

function Hud.setSweet(center: number, width: number)
	refs.sweet.Position = UDim2.fromScale(0.5, 1 - center)
	refs.sweet.Size = UDim2.new(1.35, 0, width, 0)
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
	refs.launch.BackgroundTransparency = if on then 0 else 0.5
end

function Hud.setFlightMode(on: boolean)
	for _, g in hideInFlight do
		g.Visible = not on
	end
	refs.bar.Visible = not on
	refs.flight.Visible = on
	if on then
		refs.distance.Text = ""
		refs.speed.Text = ""
	end
end

-- Hide the launch controls while training (the training UI takes the bottom of the screen).
function Hud.setTrainingMode(on: boolean)
	refs.launch.Visible = not on
	refs.bar.Visible = not on
	refs.hint.Visible = not on
end

function Hud.setDistance(m: number)
	refs.distance.Text = T("metres", { v = Loc.group(m) })
	refs.flightDot.Position = UDim2.fromScale(math.clamp(m / Config.Dimension.length, 0, 1), 0.5)
end

function Hud.setSpeed(kmh: number)
	refs.speed.Text = T("speed", { v = Loc.group(math.floor(kmh)) })
end

local bannerToken = 0
function Hud.banner(text: string, color: Color3?, seconds: number?)
	bannerToken += 1
	local my = bannerToken
	local b = refs.banner
	b.Text = text
	b.TextColor3 = color or Color3.new(1, 1, 1)
	b.Visible = true
	UI.pop(b, 0.3)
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
		size = UDim2.fromOffset(100, 38),
		color = color or Color3.fromRGB(35, 30, 62),
		transparency = 0.1,
		radius = 19,
		strokeSize = 3,
		z = 20,
	})
	f.AutomaticSize = Enum.AutomaticSize.X
	f.LayoutOrder = toastOrder
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 18)
	pad.PaddingRight = UDim.new(0, 18)
	pad.Parent = f
	local l = UI.text(f, { text = text, size = UDim2.new(0, 0, 1, 0), z = 21 })
	UI.fitX(l, 22)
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
	UI.pop(refs.ether.Parent, 0.85)
end

function Hud.canvas(): Frame
	return canvas
end

return Hud

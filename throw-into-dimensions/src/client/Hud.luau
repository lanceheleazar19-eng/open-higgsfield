-- HUD: Ether, luck, streak, power bar with the golden zone, LAUNCH button, menu buttons,
-- banners and toasts (GDD 13.2 #1). All text goes through Localization.T.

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

-- label whose text is re-rendered when the language changes
local function bind(label: TextLabel, key: string, params: any?)
	label.Text = T(key, params)
	table.insert(texts, { label = label, key = key, params = params })
end

Hud.callbacks = {
	launchDown = function() end,
	launchUp = function() end,
	open = function(_name: string) end,
}

function Hud.build(parent: Frame)
	canvas = parent

	-- ---------------- top-left: Ether
	local ether = UI.frame(canvas, {
		size = UDim2.fromOffset(300, 74),
		pos = UDim2.fromOffset(16, 70),
		color = Color3.fromRGB(40, 30, 80),
		radius = 20,
		strokeSize = 4,
	})
	UI.gradient(ether, Color3.fromRGB(120, 90, 255), Color3.fromRGB(60, 40, 150))
	refs.ether = UI.text(ether, {
		text = "✦ 0",
		size = UDim2.new(1, -20, 0, 46),
		pos = UDim2.fromOffset(12, 4),
		alignX = Enum.TextXAlignment.Left,
		font = UI.TITLE,
		color = UI.GOLD,
		max = 44,
	})
	refs.perSec = UI.text(ether, {
		text = "+0/s",
		size = UDim2.new(1, -20, 0, 22),
		pos = UDim2.fromOffset(14, 48),
		alignX = Enum.TextXAlignment.Left,
		max = 22,
	})

	-- ---------------- top-centre: luck + streak chips
	refs.luck = UI.text(canvas, {
		text = "",
		size = UDim2.fromOffset(300, 38),
		pos = UDim2.new(0.5, 0, 0, 70),
		anchor = Vector2.new(0.5, 0),
		color = Color3.fromRGB(140, 255, 140),
		max = 32,
	})
	refs.streak = UI.text(canvas, {
		text = "",
		size = UDim2.fromOffset(300, 32),
		pos = UDim2.new(0.5, 0, 0, 108),
		anchor = Vector2.new(0.5, 0),
		color = Color3.fromRGB(255, 160, 60),
		max = 28,
	})

	-- ---------------- left menu buttons
	local menu = {
		{ "bestiary", "📖", "btn_bestiary", Color3.fromRGB(255, 170, 60) },
		{ "upgrades", "⬆️", "btn_upgrades", Color3.fromRGB(80, 210, 110) },
		{ "odds", "🍀", "btn_odds", Color3.fromRGB(70, 190, 255) },
		{ "settings", "⚙️", "btn_settings", Color3.fromRGB(170, 170, 190) },
	}
	for i, m in menu do
		local b = UI.button(canvas, {
			text = m[2],
			size = UDim2.fromOffset(78, 78),
			pos = UDim2.new(0, 18, 0.5, -170 + (i - 1) * 104),
			color = m[4],
			radius = 22,
			max = 46,
			onClick = function()
				Hud.callbacks.open(m[1])
			end,
		})
		local cap = UI.text(b, {
			text = "",
			size = UDim2.new(1.3, 0, 0, 22),
			pos = UDim2.new(0.5, 0, 1, 2),
			anchor = Vector2.new(0.5, 0),
			max = 20,
			z = 5,
		})
		bind(cap, m[3])
		refs["btn_" .. m[1]] = b
	end

	-- ---------------- destination selector + power bar (bottom centre)
	local barW = 620
	refs.dest = UI.text(canvas, {
		text = "",
		size = UDim2.fromOffset(420, 34),
		pos = UDim2.new(0.5, 0, 1, -170),
		anchor = Vector2.new(0.5, 0),
		font = UI.TITLE,
		max = 30,
	})
	local function arrow(dir: number)
		UI.button(canvas, {
			text = if dir < 0 then "◀" else "▶",
			size = UDim2.fromOffset(64, 56),
			pos = UDim2.new(0.5, dir * (barW / 2 + 46), 1, -112),
			anchor = Vector2.new(0.5, 0),
			color = Color3.fromRGB(70, 60, 110),
			onClick = function()
				Hud.toast(T("dim_" .. (if dir > 0 then "BuccaneerSeas" else "Dragonhold")) .. " · " .. T("dim_locked", {
					cost = Loc.short(Config.Dimension.nextKeyCost),
				}))
			end,
		})
	end
	arrow(-1)
	arrow(1)
	local bar = UI.frame(canvas, {
		size = UDim2.fromOffset(barW, 50),
		pos = UDim2.new(0.5, 0, 1, -110),
		anchor = Vector2.new(0.5, 0),
		color = Color3.new(1, 1, 1),
		radius = 25,
		strokeSize = 5,
	})
	local g = Instance.new("UIGradient")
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
	sweet.Position = UDim2.fromScale(0.85, 0.5)
	sweet.Size = UDim2.new(0.06, 0, 1.3, 0)
	sweet.ZIndex = 3
	sweet.Visible = false
	UI.stroke(sweet, 3, Color3.fromRGB(255, 255, 255), Enum.ApplyStrokeMode.Border)
	UI.corner(sweet, 6)
	sweet.Parent = bar
	refs.sweet = sweet
	local needle = Instance.new("Frame")
	needle.Name = "Needle"
	needle.BackgroundColor3 = Color3.new(1, 1, 1)
	needle.BorderSizePixel = 0
	needle.AnchorPoint = Vector2.new(0.5, 0.5)
	needle.Position = UDim2.fromScale(0, 0.5)
	needle.Size = UDim2.new(0, 14, 1.6, 0)
	needle.ZIndex = 4
	UI.stroke(needle, 4, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	UI.corner(needle, 5)
	needle.Parent = bar
	refs.needle = needle
	refs.hint = UI.text(canvas, {
		text = "",
		size = UDim2.fromOffset(560, 28),
		pos = UDim2.new(0.5, 0, 1, -52),
		anchor = Vector2.new(0.5, 0),
		max = 24,
	})
	bind(refs.hint, "hint_hold")

	-- ---------------- LAUNCH button (bottom-right, big for thumbs)
	local launch, launchLabel = UI.button(canvas, {
		size = UDim2.fromOffset(190, 150),
		pos = UDim2.new(1, -28, 1, -28),
		anchor = Vector2.new(1, 1),
		color = Color3.fromRGB(255, 120, 40),
		radius = 40,
		strokeSize = 5,
		font = UI.TITLE,
		max = 46,
	})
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

	-- ---------------- flight distance counter
	refs.distance = UI.text(canvas, {
		text = "",
		size = UDim2.fromOffset(500, 90),
		pos = UDim2.new(0.5, 0, 0, 150),
		anchor = Vector2.new(0.5, 0),
		font = UI.TITLE,
		max = 86,
		strokeSize = 5,
	})
	refs.distance.Visible = false

	-- ---------------- banner and toast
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
	refs.toast = UI.text(canvas, {
		text = "",
		size = UDim2.fromOffset(760, 40),
		pos = UDim2.new(0.5, 0, 0, 250),
		anchor = Vector2.new(0.5, 0),
		max = 30,
		z = 20,
	})
	refs.toast.Visible = false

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
end

function Hud.refresh(p)
	if not p then
		return
	end
	refs.ether.Text = "✦ " .. Loc.short(p.ether or 0)
	refs.perSec.Text = T("per_sec", { v = Loc.short(p.perSec or 0) })
	if p.upgrades then
		local base = Formulas.tunerLuck(p.upgrades.Tuner) * Formulas.streakMult(p.streak or 0)
		refs.luck.Text = "🍀 " .. T("luck", { v = Loc.decimal(base, 2) })
		refs.streak.Text = if (p.streak or 0) > 0 then "🔥 " .. T("streak", { n = p.streak }) else ""
	end
	refs.dest.Text = T("destination") .. ": " .. T("dim_PrimordialIsle")
end

function Hud.setBarVisible(on: boolean)
	refs.sweet.Visible = on
	refs.needle.Visible = on
end

function Hud.setSweet(center: number, width: number)
	refs.sweet.Position = UDim2.fromScale(center, 0.5)
	refs.sweet.Size = UDim2.new(width, 0, 1.3, 0)
	refs.sweet.Visible = true
end

function Hud.setNeedle(p: number, inSweet: boolean)
	refs.needle.Position = UDim2.fromScale(p, 0.5)
	refs.needle.Visible = true
	refs.sweet.BackgroundColor3 = if inSweet then Color3.fromRGB(255, 255, 160) else UI.GOLD
end

function Hud.setLaunchEnabled(on: boolean)
	refs.launch.BackgroundTransparency = if on then 0 else 0.5
	refs.launch.Label.TextTransparency = if on then 0 else 0.5
end

function Hud.setFlightMode(on: boolean)
	for _, k in { "btn_bestiary", "btn_upgrades", "btn_odds", "btn_settings", "launch", "bar", "dest", "hint" } do
		refs[k].Visible = not on
	end
	refs.distance.Visible = on
end

function Hud.setDistance(m: number)
	refs.distance.Text = T("metres", { v = Loc.group(m) })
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

local toastToken = 0
function Hud.toast(text: string, seconds: number?)
	toastToken += 1
	local my = toastToken
	refs.toast.Text = text
	refs.toast.Visible = true
	UI.pop(refs.toast, 0.7)
	task.delay(seconds or 2.5, function()
		if toastToken == my then
			refs.toast.Visible = false
		end
	end)
end

function Hud.pulseEther()
	UI.pop(refs.ether.Parent, 0.85)
end

return Hud

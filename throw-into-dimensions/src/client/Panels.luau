-- Windows: Capsule Lab, Sanctuary, Gym shop, Portal (dimension keys), Bestiary, Odds, Settings,
-- Quests (main chain, dailies, achievements), Style (trail, paint, title), offline earnings popup and
-- the Studio-only test panel. Every purchase, claim and equip is decided by the server.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Odds = require(Shared.Odds)
local Loc = require(Shared.Localization)
local Net = require(Shared.Net)
local Progress = require(Shared.Progress)

local CameraRig = require(script.Parent.CameraRig)
local Creatures = require(script.Parent.Creatures)
local Hud = require(script.Parent.Hud)
local UI = require(script.Parent.UI)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Reveal = require(script.Parent.Reveal)
local TrailRun = require(script.Parent.TrailRun)
local Trail = require(Shared.Trail)

local T = Loc.T
local Panels = {}

local canvas: Frame
local current: GuiObject? = nil
local currentName: string? = nil
local spinning: { { vp: ViewportFrame, model: Model, cam: Camera, dist: number? } } = {}
local scrollKeep: { [string]: Vector2 } = {}

local GREEN = Color3.fromRGB(70, 200, 100)
local GREY = Color3.fromRGB(105, 105, 125)
local CARD = Color3.fromRGB(56, 48, 96)

local function profile()
	return State.profile or {}
end

local function closeCurrent(animated: boolean?)
	if current then
		if animated then
			UI.closeWindow(current)
		else
			current:Destroy()
		end
	end
	current, currentName = nil, nil
	table.clear(spinning)
end

function Panels.close()
	closeCurrent(true)
	Hud.setWindowMode(false)
	State.audioPreview = false -- DEV audio auditions end: the area music takes over again
end

-- each facility keeps its colour and icon in its window (UI kit v2: one look, many identities)
local WINDOW_STYLE = {
	lab = { "lab", "lab" },
	sanctuary = { "sanctuary", "sanctuary" },
	gym = { "gym", "gym" },
	portal = { "portal", "portal" },
	bestiary = { "bestiary", "bestiary" },
	odds = { "default", "luck" },
	settings = { "settings", "settings" },
	quests = { "quests", "quests" },
	style = { "style", "style" },
	offline = { "sanctuary", "ether" },
	adventure = { "sanctuary", "trail" },
	dev = { "default", "star" },
}

local function openWindow(name: string, titleKey: string, size: Vector2, params: any?)
	UI.windowQuiet = currentName == name -- a refresh redraws in place: no pop, no sound
	closeCurrent()
	local st = WINDOW_STYLE[name] or { "default", nil }
	local w, body, title = UI.window(canvas, T(titleKey, params), size, Panels.close, st[1], st[2])
	current, currentName = w, name
	-- the lobby HUD steps aside; your Ether stays in sight in the window header
	Hud.setWindowMode(true)
	if w.AbsoluteSize.X / math.max(UI.scale, 0.01) >= 640 then
		local _, value = UI.statChip(w, {
			icon = "ether",
			color = Color3.fromRGB(150, 90, 255),
			size = UDim2.fromOffset(200, 48),
			height = 48,
			sub = false,
			pos = UDim2.new(1, -78, 0, 21),
			anchor = Vector2.new(1, 0),
			max = 32,
			z = 13,
			name = "EtherChip",
		})
		value.Text = Loc.short(math.floor(profile().ether or 0))
		title.Size = UDim2.new(title.Size.X.Scale, title.Size.X.Offset - 220, title.Size.Y.Scale, title.Size.Y.Offset)
	end
	return w, body, title
end

local function rarityColor(r: string): Color3
	return UI.rgb(Config.Rarities[Config.RarityIndex[r] or 1].color)
end

local function viewport(parent: GuiObject, key: string, silhouette: boolean, size: UDim2, pos: UDim2, z: number?)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = size
	vp.Position = pos
	vp.ZIndex = z or 13
	vp.Ambient = Color3.fromRGB(170, 170, 190)
	vp.LightColor = Color3.fromRGB(255, 250, 240)
	vp.LightDirection = Vector3.new(-1, -1.5, -1)
	vp.Parent = parent
	local model = Creatures.build(key, 1)
	if silhouette then
		Creatures.silhouette(model, true)
	end
	model.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.Parent = vp
	vp.CurrentCamera = cam
	table.insert(spinning, { vp = vp, model = model, cam = cam })
	return vp
end

-- Calls a shop remote and explains a refusal with the server's reason.
local function shop(kind: string, id: any?, n: number?): boolean
	local ok, reason = Net.get("Shop"):InvokeServer(kind, id, n)
	if ok then
		Audio.play(if kind == "plate" or kind == "plates" then "plate_on" else "buy")
	else
		Hud.toast(T(reason or "shop_no_ether"), 2.2, Color3.fromRGB(120, 50, 60))
	end
	return ok == true
end

local function label(parent: GuiObject, text: string, size: UDim2, pos: UDim2, props: any?)
	local p = props or {}
	return UI.text(parent, {
		text = text,
		size = size,
		pos = pos,
		font = p.font,
		color = p.color,
		alignX = p.alignX,
		max = p.max or 22,
		min = p.min,
		wrap = p.wrap,
		z = p.z or 13,
		stroke = p.stroke,
	})
end

local function scroller(parent: GuiObject, name: string, pos: UDim2, size: UDim2, padding: number?)
	local s = Instance.new("ScrollingFrame")
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.Position = pos
	s.Size = size
	s.ScrollBarThickness = 8
	s.ZIndex = 12
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.CanvasSize = UDim2.new()
	s.Parent = parent
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, padding or 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = s
	if scrollKeep[name] then
		task.defer(function()
			s.CanvasPosition = scrollKeep[name]
		end)
	end
	s:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scrollKeep[name] = s.CanvasPosition
	end)
	return s
end

-- ---------------------------------------------------------------- Capsule Lab (GDD 8.3)
local TRACK_ICON = { Power = "luck", Range = "distance", Stability = "target" }

local function trackEffect(id: string, level: number): string
	if id == "Power" then
		return "×" .. Loc.decimal(Formulas.powerLuck(level), 2)
	elseif id == "Range" then
		return "×" .. Loc.decimal(Formulas.rangeCap(level), 2)
	end
	return Loc.decimal(Formulas.sweetWidth(level) * 100, 1) .. "%"
end

local TRACK_COLOR = { Power = Color3.fromRGB(60, 190, 96), Range = Color3.fromRGB(255, 146, 40), Stability = Color3.fromRGB(232, 72, 96) }
local labTab = "capsules"

-- v0.4.1 store look: two tabs; every capsule and every upgrade is a coloured product card
-- with an illustrated art panel and a big green price button.
local function lab()
	local _, body = openWindow("lab", "lab_title", Vector2.new(1080, 640))
	local p = profile()
	local owned = p.capsules or { AmberPod = true }
	local unlocked = p.unlocked or 1
	local bestTier = p.bestTier or 1
	local ether = p.ether or 0
	UI.tabs(body, {
		tabs = {
			{ id = "capsules", text = T("lab_capsules"), icon = "capsule" },
			{ id = "upgrades", text = T("lab_tracks"), icon = "upgrade" },
		},
		selected = labTab,
		width = 250,
		size = UDim2.new(1, 0, 0, 62),
		color = UI.THEME.lab:Lerp(UI.GOLD, 0.35),
		onSelect = function(id)
			labTab = id
			lab()
		end,
	})

	if labTab == "capsules" then
		local list = scroller(body, "lab_caps", UDim2.fromOffset(0, 74), UDim2.new(1, 0, 1, -74), 0)
		list:FindFirstChildOfClass("UIListLayout"):Destroy()
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingTop = UDim.new(0, 12)
		pad.PaddingBottom = UDim.new(0, 12)
		pad.Parent = list
		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(322, 330)
		gl.CellPadding = UDim2.fromOffset(14, 16)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = list
		list.AutomaticCanvasSize = Enum.AutomaticSize.None
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(#Config.Capsules / 3) * 346 + 24)
		for i, c in Config.Capsules do
			local has = owned[c.id] == true
			local equipped = p.capsule == c.id
			local locked = c.dim > unlocked
			local tint = UI.rgb(c.color)
			local dimName = T("dim_" .. Config.Dimensions[c.dim].id)
			local card, art = UI.productCard(list, {
				color = if locked then tint:Lerp(Color3.fromRGB(90, 86, 120), 0.6) else tint,
				title = T("cap_" .. c.id),
				sub = c.mk .. " · " .. dimName,
				artHeight = 150,
				highlight = equipped,
				tag = if equipped then T("lab_equipped") else nil,
				tagWidth = 140,
				z = 12,
				name = "Cap_" .. c.id,
			})
			card.LayoutOrder = i
			viewport(art, "Capsule" .. c.id, locked, UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), 14)
			if locked then
				UI.icon(art, "lock", { size = UDim2.fromOffset(56, 56), pos = UDim2.new(1, -8, 1, -8), anchor = Vector2.new(1, 1), z = 15 })
			end
			label(card, T("lab_caps", { p = c.caps.Power, r = c.caps.Range, s = c.caps.Stability }), UDim2.new(1, -16, 0, 22), UDim2.fromOffset(8, 228), { max = 18, z = 14 })
			local text, color, action, icon
			if equipped then
				text, color, icon = T("lab_equipped"), UI.shade(UI.GOLD, -0.1), "check"
			elseif has then
				text, color = T("lab_equip"), UI.BRAND
				action = function()
					shop("equipCapsule", c.id)
				end
			elseif locked then
				text, color, icon = T("lab_unlocks", { d = dimName }), GREY, "lock"
			else
				text, icon = Loc.short(c.cost), "ether"
				color = if ether >= c.cost then GREEN else GREY
				action = function()
					shop("capsule", c.id)
				end
			end
			UI.button(card, {
				text = text,
				icon = icon,
				size = UDim2.new(1, -20, 0, 58),
				pos = UDim2.new(0.5, 0, 1, -14),
				anchor = Vector2.new(0.5, 1),
				color = color,
				max = if icon == "ether" then 34 else 26,
				z = 14,
				name = "Buy",
				onClick = action,
			})
		end
		return
	end

	-- Upgrades: the three tracks (levels stay when you change capsule; the tier raises the caps)
	label(body, T("lab_tracks_hint"), UDim2.new(1, -10, 0, 26), UDim2.fromOffset(4, 70), { alignX = Enum.TextXAlignment.Left, max = UI.TYPE.small, color = Color3.fromRGB(225, 225, 245) })
	local tracks = p.tracks or { Power = 1, Range = 1, Stability = 1 }
	local n = #Config.Tracks
	for i, tr in Config.Tracks do
		local level = tracks[tr.id] or 1
		local cap = Formulas.trackCap(tr.id, bestTier)
		local maxed = level >= cap
		local card, art = UI.productCard(body, {
			color = TRACK_COLOR[tr.id] or UI.BRAND,
			title = T("track_" .. tr.id),
			sub = T("level_cap", { n = level, cap = cap }),
			subColor = UI.GOLD,
			artHeight = 128,
			size = UDim2.new(1 / n, -14, 1, -118),
			pos = UDim2.new((i - 1) / n, 7, 0, 114),
			tag = if maxed then T("maxed") else nil,
			tagWidth = 96,
			z = 12,
			name = "Track_" .. tr.id,
		})
		UI.icon(art, TRACK_ICON[tr.id], { size = UDim2.fromOffset(104, 104), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 15 })
		local desc = if maxed
			then T("track_" .. tr.id .. "_now", { a = trackEffect(tr.id, level) })
			else T("track_" .. tr.id .. "_desc", { a = trackEffect(tr.id, level), b = trackEffect(tr.id, level + 1) })
		label(card, desc, UDim2.new(1, -20, 0, 48), UDim2.fromOffset(10, 212), { max = 22, wrap = true, z = 14 })
		local bar = UI.frame(card, { size = UDim2.new(1, -28, 0, 16), pos = UDim2.fromOffset(14, 266), color = UI.shade(TRACK_COLOR[tr.id], -0.6), radius = 8, strokeSize = 2, z = 13 })
		UI.frame(bar, { size = UDim2.fromScale(math.clamp(level / math.max(cap, 1), 0.04, 1), 1), color = UI.GOLD, radius = 8, stroke = false, z = 14 })
		if maxed then
			UI.button(card, {
				text = if cap < tr.maxLevel then T("track_need_tier") else T("maxed"),
				size = UDim2.new(1, -20, 0, 58),
				pos = UDim2.new(0.5, 0, 1, -14),
				anchor = Vector2.new(0.5, 1),
				color = GREY,
				max = 22,
				z = 14,
			})
		else
			local cost = Formulas.trackCost(tr.id, level)
			local can = ether >= cost
			UI.button(card, {
				text = Loc.short(cost),
				icon = "ether",
				size = UDim2.new(1, -20, 0, 58),
				pos = UDim2.new(0.5, 0, 1, -80),
				anchor = Vector2.new(0.5, 1),
				color = if can then GREEN else GREY,
				max = 34,
				z = 14,
				name = "Buy1",
				onClick = function()
					shop("track", tr.id, 1)
				end,
			})
			for k, m in { 10, 100 } do
				UI.button(card, {
					text = if m == 100 then T("buy_max") else "x10",
					size = UDim2.new(0.5, -15, 0, 52),
					pos = UDim2.new((k - 1) * 0.5, if k == 1 then 10 else 5, 1, -14),
					anchor = Vector2.new(0, 1),
					color = if can then UI.shade(GREEN, -0.18) else GREY,
					max = 26,
					z = 14,
					onClick = function()
						shop("track", tr.id, m)
					end,
				})
			end
		end
	end
end

-- store look: equipment and dimensions are coloured product cards in a 3-column grid
local EQ_COLOR = {
	PullupBar = Color3.fromRGB(255, 120, 40),
	BoneKettlebell = Color3.fromRGB(196, 160, 96),
	AnchorHoist = Color3.fromRGB(60, 150, 230),
	DragonEggSquat = Color3.fromRGB(205, 56, 56),
	ObeliskPull = Color3.fromRGB(222, 170, 50),
	TitanColumnPress = Color3.fromRGB(130, 146, 200),
	MeteorGravityRing = Color3.fromRGB(150, 70, 255),
}

local function cardGrid(body: GuiObject, name: string, top: number, count: number, cell: Vector2)
	local list = scroller(body, name, UDim2.fromOffset(0, top), UDim2.new(1, 0, 1, -top), 0)
	list:FindFirstChildOfClass("UIListLayout"):Destroy()
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 14)
	pad.Parent = list
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.fromOffset(cell.X, cell.Y)
	gl.CellPadding = UDim2.fromOffset(14, 18)
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = list
	list.AutomaticCanvasSize = Enum.AutomaticSize.None
	list.CanvasSize = UDim2.fromOffset(0, math.ceil(count / 3) * (cell.Y + 18) + 24)
	return list
end

local function cardButton(card: GuiObject, props)
	return UI.button(card, {
		text = props.text,
		icon = props.icon,
		size = UDim2.new(1, -20, 0, 56),
		pos = UDim2.new(0.5, 0, 1, -12),
		anchor = Vector2.new(0.5, 1),
		color = props.color,
		max = props.max or (if props.icon == "ether" then 32 else 24),
		z = 14,
		name = "Buy",
		onClick = props.onClick,
	})
end

-- ---------------------------------------------------------------- Sanctuary list (GDD 8.2)
local function sanctuary()
	local _, body = openWindow("sanctuary", "sanct_title", Vector2.new(980, 620))
	local p = profile()
	local list = table.clone(p.creatures or {})
	table.sort(list, function(a, b)
		if (a.placed == true) ~= (b.placed == true) then
			return a.placed == true
		end
		return (a.income or 0) > (b.income or 0)
	end)
	local placed = 0
	for _, c in list do
		if c.placed then
			placed += 1
		end
	end
	local slots = p.slots or Config.Sanctuary.slotsStart
	label(body, T("sanct_slots", { n = placed, max = slots }) .. "   ·   " .. T("sanct_income", { v = Loc.short(p.perSec or 0) }) .. "   ·   " .. T("sanct_stored", { n = #list - placed, max = Config.Sanctuary.storage }), UDim2.new(1, 0, 0, 30), UDim2.new(), { alignX = Enum.TextXAlignment.Left, max = 22 })
	local auto = (p.settings or {}).autoPlace ~= false
	local function top(i: number, text: string, color: Color3, fn)
		UI.button(body, {
			text = text,
			size = UDim2.new(0.25, -10, 0, 52),
			pos = UDim2.new((i - 1) * 0.25, 0, 0, 38),
			color = color,
			max = 19,
			z = 13,
			onClick = fn,
		})
	end
	top(1, T("sanct_auto_arrange"), UI.BRAND, function()
		Net.get("Sanctuary"):InvokeServer("auto")
	end)
	top(2, T("sanct_autoplace", { v = if auto then T("on") else T("off") }), if auto then GREEN else GREY, function()
		Net.get("Sanctuary"):InvokeServer("autoToggle")
	end)
	if slots < Config.Sanctuary.slotsMax then
		local cost = Formulas.slotCost(slots)
		top(3, T("sanct_buy_slot", { cost = Loc.short(cost) }), if (p.ether or 0) >= cost then GREEN else GREY, function()
			shop("slot")
		end)
	else
		top(3, T("maxed"), GREY, nil)
	end
	top(4, T("go_plot_short"), Color3.fromRGB(60, 150, 200), function()
		Panels.close()
		Hud.callbacks.travel("plot")
	end)
	if #list == 0 then
		label(body, T("sanct_empty"), UDim2.new(1, 0, 0, 60), UDim2.fromOffset(0, 140), { max = 26 })
		return
	end
	-- store look: each creature is a card in its rarity colour (3D preview for the first ones)
	local list2 = cardGrid(body, "sanctuary", 98, #list, Vector2.new(214, 318))
	local cols = 4
	list2.CanvasSize = UDim2.fromOffset(0, math.ceil(#list / cols) * 336 + 24)
	for i, c in list do
		local rc = rarityColor(c.rarity)
		local card, art = UI.productCard(list2, {
			color = if c.placed then rc:Lerp(Color3.fromRGB(40, 30, 70), 0.2) else rc:Lerp(Color3.fromRGB(60, 56, 90), 0.55),
			title = c.species,
			sub = T("rarity_" .. c.rarity) .. (if c.size and c.size ~= "Normal" then " · " .. T("size_" .. c.size) else ""),
			subColor = Color3.new(1, 1, 1),
			artHeight = 118,
			highlight = c.placed == true,
			tag = if c.mutation and c.mutation ~= "None" then T("mut_" .. c.mutation) else nil,
			tagWidth = 130,
			z = 12,
			name = "Pet" .. i,
		})
		card.LayoutOrder = i
		if i <= 16 then
			viewport(art, c.species, false, UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3), 14)
		else
			UI.icon(art, "sanctuary", { size = UDim2.fromOffset(80, 80), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 15 })
		end
		label(card, T("income_card", { v = Loc.short(c.income or 0) }), UDim2.new(1, -12, 0, 26), UDim2.fromOffset(6, 192), { max = 24, font = UI.TITLE, color = Color3.fromRGB(150, 255, 140), z = 14 })
		label(card, T("height", { v = Loc.decimal(c.metres or 0, 1) }), UDim2.new(1, -12, 0, 20), UDim2.fromOffset(6, 216), { max = 17, z = 14 })
		cardButton(card, {
			text = if c.placed then T("sanct_store") else T("sanct_place"),
			color = if c.placed then Color3.fromRGB(220, 120, 60) else GREEN,
			max = 24,
			onClick = function()
				Net.get("Sanctuary"):InvokeServer(if c.placed then "store" else "place", c.uid)
			end,
		})
	end
end

-- ---------------------------------------------------------------- Gym shop (GDD 8.1)
local function gym()
	local _, body = openWindow("gym", "gym_title", Vector2.new(1040, 640))
	local p = profile()
	local eqOwned = p.equipment or { PullupBar = 0 }
	local unlocked = p.unlocked or 1
	local ether = p.ether or 0
	label(body, T("gym_intro", { reach = Loc.group(math.floor(p.reach or 0)) }), UDim2.new(1, 0, 0, 28), UDim2.new(), { alignX = Enum.TextXAlignment.Left, max = UI.TYPE.small + 2 })
	label(body, T("gym_pump_rule", { max = Config.Training.pumpMax, sec = Config.Training.pumpRegenSeconds }), UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 30), { alignX = Enum.TextXAlignment.Left, max = 18, color = Color3.fromRGB(255, 200, 215) })
	local list = cardGrid(body, "gym", 58, #Config.Equipment, Vector2.new(306, 318))
	for i, e in Config.Equipment do
		local plates = eqOwned[e.id]
		local has = plates ~= nil
		local locked = e.dim > unlocked
		local col = EQ_COLOR[e.id] or UI.THEME.gym
		local per = Formulas.repBase(e.id, plates or 0)
		local card, art = UI.productCard(list, {
			color = if locked then col:Lerp(Color3.fromRGB(90, 86, 120), 0.6) else col,
			title = T("eq_" .. e.id),
			sub = T("gym_per_rep", { v = Loc.short(per) }),
			subColor = UI.GOLD,
			artHeight = 128,
			highlight = has,
			tag = if has then T("gym_plates", { n = plates, max = Config.Training.platesMax }) else nil,
			tagWidth = 150,
			z = 12,
			name = "Eq_" .. e.id,
		})
		card.LayoutOrder = i
		UI.icon(art, if locked then "lock" else "gym", { size = UDim2.fromOffset(100, 100), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 15 })
		label(card, T("dim_" .. Config.Dimensions[e.dim].id), UDim2.new(1, -16, 0, 22), UDim2.fromOffset(8, 206), { max = 18, z = 14, color = Color3.fromRGB(235, 235, 255) })
		if has then
			if plates < Config.Training.platesMax then
				local cost = Formulas.plateCost(e.id, plates)
				cardButton(card, {
					text = Loc.short(cost),
					icon = "ether",
					color = if ether >= cost then GREEN else GREY,
					onClick = function()
						shop("plate", e.id)
					end,
				})
			else
				cardButton(card, { text = T("maxed"), color = GREY })
			end
		elseif locked then
			cardButton(card, { text = T("gym_need_dim", { dim = T("dim_" .. Config.Dimensions[e.dim].id) }), icon = "lock", color = GREY, max = 20 })
		else
			cardButton(card, {
				text = Loc.short(e.cost),
				icon = "ether",
				color = if ether >= e.cost then GREEN else GREY,
				onClick = function()
					shop("equipment", e.id)
				end,
			})
		end
	end
end

-- ---------------------------------------------------------------- Portal: dimensions and keys (GDD 4, 10)
local function portal()
	local _, body = openWindow("portal", "portal_title", Vector2.new(1040, 640))
	local p = profile()
	local unlocked = p.unlocked or 1
	local ether = p.ether or 0
	label(body, T("portal_intro"), UDim2.new(1, 0, 0, 28), UDim2.new(), { alignX = Enum.TextXAlignment.Left, max = UI.TYPE.small + 2 })
	local list = cardGrid(body, "portal", 34, #Config.Dimensions, Vector2.new(306, 318))
	for i, dim in Config.Dimensions do
		local isOpen = i <= unlocked
		local cap = Config.Capsules[i]
		local col = if cap then UI.rgb(cap.color) else UI.THEME.portal
		local here = i == State.dimIndex()
		local playable = isOpen and i <= Config.PlayableDimensions
		local card, art = UI.productCard(list, {
			color = if isOpen or i == unlocked + 1 then col else col:Lerp(Color3.fromRGB(90, 86, 120), 0.6),
			title = T("dim_" .. dim.id),
			artHeight = 128,
			highlight = here,
			tag = if here then T("portal_tag_here") else nil,
			tagWidth = 150,
			z = 12,
			name = "Dim_" .. dim.id,
		})
		card.LayoutOrder = i
		UI.icon(art, if isOpen or i == unlocked + 1 then "portal" else "lock", { size = UDim2.fromOffset(100, 100), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 15 })
		local sub
		if here then
			sub = T("portal_here", { best = Loc.group(math.floor(p.bestDistance or 0)), len = Loc.group(Config.dimDef(i).length) })
		elseif playable then
			sub = T("portal_travel_sub", { v = Loc.group(dim.incomeMult) })
		elseif isOpen then
			sub = T("portal_unlocked_soon")
		else
			sub = T("portal_income", { v = Loc.group(dim.incomeMult) })
		end
		label(card, sub, UDim2.new(1, -18, 0, 50), UDim2.fromOffset(9, 180), { max = 19, wrap = true, z = 14, color = Color3.fromRGB(255, 244, 210) })
		if playable and not here then
			cardButton(card, {
				text = T("portal_travel"),
				icon = "portal",
				color = GREEN,
				max = 26,
				onClick = function()
					if shop("travel", i) then
						Hud.banner(T("travel_done", { dim = T("dim_" .. dim.id) }), UI.CYAN, 2.2)
						closeCurrent(true)
					end
				end,
			})
		elseif i == unlocked + 1 then
			local prev = Config.DimDefs[unlocked]
			local barrier = p.barrier or {}
			local reached = barrier[tostring(unlocked)] == true or (unlocked == 1 and (p.bestDistance or 0) >= (prev and prev.length or 1000))
			cardButton(card, {
				text = T("portal_key_short", { cost = Loc.short(dim.keyCost) }),
				icon = "key",
				color = if reached and ether >= dim.keyCost then GREEN else GREY,
				max = 26,
				onClick = function()
					if shop("key") then
						Hud.banner(T("key_bought", { dim = T("dim_" .. dim.id) }), UI.CYAN, 2.2)
					end
				end,
			})
		elseif not isOpen then
			cardButton(card, { text = T("portal_locked"), icon = "lock", color = GREY })
		end
	end
end

-- ---------------------------------------------------------------- Bestiary
local bestiaryDim: number? = nil
local function bestiary()
	local _, body = openWindow("bestiary", "bestiary_title", Vector2.new(1000, 620))
	local bes = profile().bestiary or {}
	local open = math.min(profile().unlocked or 1, Config.PlayableDimensions)
	local shownDim = math.clamp(bestiaryDim or State.dimIndex(), 1, open)
	-- one page per dimension you can visit; the Anomalies show on every page
	local list = {}
	local found = 0
	for _, def in Config.Creatures do
		if def.dim == shownDim or def.dim == 0 then
			table.insert(list, def)
			if bes[def.id] then
				found += 1
			end
		end
	end
	local entries = Progress.metric({ bestiary = bes }, "entries")
	local headW = if open > 1 then -380 else 0
	if open > 1 then
		local tabs = {}
		for i = 1, open do
			table.insert(tabs, { id = i, text = T("dim_" .. Config.Dimensions[i].id) })
		end
		UI.tabs(body, {
			tabs = tabs,
			selected = shownDim,
			width = 180,
			max = 20,
			size = UDim2.fromOffset(370, 50),
			pos = UDim2.new(1, -370, 0, 0),
			color = UI.THEME.bestiary or UI.GOLD,
			onSelect = function(id)
				bestiaryDim = id
				bestiary()
			end,
		})
	end
	label(body, T("bestiary_progress", { n = found, total = #list }) .. "  ·  " .. T("bestiary_entries", { n = entries, total = Progress.entriesMax }), UDim2.new(1, headW, 0, 34), UDim2.new(), { alignX = Enum.TextXAlignment.Left, max = UI.TYPE.h3, font = UI.TITLE })
	label(body, T("bestiary_hint"), UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 34), { alignX = Enum.TextXAlignment.Left, max = 18, color = Color3.fromRGB(255, 225, 235) })
	local grid = Instance.new("ScrollingFrame")
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.ScrollBarThickness = 8
	grid.AutomaticCanvasSize = Enum.AutomaticSize.None
	grid.CanvasSize = UDim2.fromOffset(0, math.ceil(#list / 5) * 266 + 24)
	grid.Position = UDim2.fromOffset(0, 62)
	grid.Size = UDim2.new(1, 0, 1, -62)
	grid.ZIndex = 12
	grid.Parent = body
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 12)
	pad.Parent = grid
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(178, 250)
	layout.CellPadding = UDim2.fromOffset(10, 16)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for i, def in list do
		local e = bes[def.id]
		local rcolor = rarityColor(def.rarity)
		local cell, art = UI.productCard(grid, {
			color = if e then rcolor:Lerp(Color3.fromRGB(40, 30, 70), 0.25) else rcolor:Lerp(Color3.fromRGB(60, 56, 90), 0.72),
			title = if e then def.id else T("undiscovered"),
			sub = T("rarity_" .. def.rarity),
			subColor = if e then Color3.new(1, 1, 1) else rcolor,
			artHeight = 132,
			z = 12,
			name = "Entry_" .. def.id,
		})
		cell.LayoutOrder = i
		viewport(art, def.id, e == nil, UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3), 14)
		local info = if e
			then T("bestiary_found", { n = e.count }) .. " · " .. T("bestiary_best", { v = Loc.decimal(e.bestMetres, 1) })
			else T("one_in", { n = Loc.group(math.floor(1 / (Odds.rarityTable(1)[def.rarity] / #Odds.pool(def.rarity, shownDim)) + 0.5)) })
		label(cell, info, UDim2.new(1, -12, 0, 22), UDim2.fromOffset(6, 214), { max = 17 })
		if e then
			local tip = Instance.new("TextButton")
			tip.BackgroundTransparency = 1
			tip.Text = ""
			tip.Size = UDim2.fromScale(1, 1)
			tip.ZIndex = 14
			tip.Parent = cell
			tip.Activated:Connect(function()
				Hud.toast(T("lore_" .. def.id), 4)
				local sizes, muts = {}, {}
				for k in e.sizes or {} do
					table.insert(sizes, T("size_" .. k))
				end
				for k in e.mutations or {} do
					table.insert(muts, T("mut_" .. k))
				end
				if #sizes > 0 then
					Hud.toast(T("bestiary_sizes") .. ": " .. table.concat(sizes, ", "), 4)
				end
				if #muts > 0 then
					Hud.toast(T("bestiary_mutations") .. ": " .. table.concat(muts, ", "), 4)
				end
			end)
		end
	end
end

-- ---------------------------------------------------------------- Odds
local function odds()
	local _, body = openWindow("odds", "odds_title", Vector2.new(1000, 660))
	local p = profile()
	local tracks = p.tracks or { Power = 1 }
	local base = Formulas.powerLuck(tracks.Power or 1) * Formulas.streakMult(p.streak or 0)
	-- your luck, big, on a gold card; the rule underneath in plain words
	local luckCard = UI.frame(body, { size = UDim2.new(0, 250, 0, 66), pos = UDim2.fromOffset(0, 0), color = UI.GOLD, radius = 16, strokeSize = 4, z = 12 })
	UI.icon(luckCard, "luck", { size = UDim2.fromOffset(50, 50), pos = UDim2.new(0, 8, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 13 })
	label(luckCard, "×" .. Loc.decimal(base, 2), UDim2.new(1, -70, 1, -8), UDim2.fromOffset(64, 4), { font = UI.TITLE, max = 44, alignX = Enum.TextXAlignment.Left, z = 13 })
	label(body, T("odds_rule"), UDim2.new(1, -270, 0, 30), UDim2.fromOffset(266, 0), { alignX = Enum.TextXAlignment.Left, max = 24, color = UI.GOLD })
	label(body, T("odds_luck", { v = Loc.decimal(base, 2) }), UDim2.new(1, -270, 0, 34), UDim2.fromOffset(266, 32), { alignX = Enum.TextXAlignment.Left, max = 18, wrap = true })
	-- zone headers: one coloured chip per zone of the course
	local NAME_W = 0.2
	local zones = State.dim().zones
	local colW = (1 - NAME_W) / #zones
	for zi, z in zones do
		local chip = UI.frame(body, { size = UDim2.new(colW, -8, 0, 46), pos = UDim2.new(NAME_W + (zi - 1) * colW, 4, 0, 80), color = UI.rgb(z.color):Lerp(Color3.new(0, 0, 0), 0.25), radius = 12, strokeSize = 3, z = 12 })
		label(chip, T("zone_" .. z.id), UDim2.new(1, -10, 1, -8), UDim2.fromOffset(5, 4), { max = 20, wrap = true, z = 13 })
	end
	-- one card per rarity, rarest on top, tinted with its colour
	for ri = #Config.Rarities, 1, -1 do
		local r = Config.Rarities[ri]
		local col = UI.rgb(r.color)
		local y = 136 + (#Config.Rarities - ri) * 56
		local row = UI.frame(body, { size = UDim2.new(1, 0, 0, 50), pos = UDim2.fromOffset(0, y), color = col:Lerp(Color3.fromRGB(20, 16, 40), 0.62), radius = 14, strokeSize = 3, z = 12 })
		local badge = UI.frame(row, { size = UDim2.new(NAME_W, -8, 1, -10), pos = UDim2.fromOffset(5, 5), color = col, radius = 10, strokeSize = 3, z = 13 })
		label(badge, T("rarity_" .. r.id), UDim2.new(1, -10, 1, -4), UDim2.fromOffset(5, 2), { font = UI.TITLE, max = 24, z = 14 })
		for zi, z in zones do
			local luck = math.min(base * z.luck, Config.Launch.luckCap)
			local pr = Odds.rarityTable(luck)[r.id]
			label(row, T("one_in", { n = Loc.group(math.max(1, math.floor(1 / pr + 0.5))) }), UDim2.new(colW, -8, 1, -6), UDim2.new(NAME_W + (zi - 1) * colW, 4, 0, 3), { max = 24, z = 13 })
		end
	end
	local pity = (p.progress and p.progress.pity) or {}
	label(body, T("pity_line", { e = Config.Pity.Epic - (pity.Epic or 0), l = Config.Pity.Legendary - (pity.Legendary or 0) }), UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 1, -30), { alignX = Enum.TextXAlignment.Left, max = 22, color = Color3.fromRGB(150, 255, 170) })
end

-- ---------------------------------------------------------------- Settings
-- v0.4.1 Settings: three tabs (Audio, Graphics, Game); every row is a card with an icon, a big
-- label and its control. Everything is saved on the profile and applied at once.
local settingsTab = "audio"
local function settings()
	local _, body = openWindow("settings", "settings_title", Vector2.new(820, 640))
	local s = profile().settings or { lang = "auto", skipRepeats = true, autoPlace = true }
	local page = Instance.new("Frame")
	page.BackgroundTransparency = 1
	page.Size = UDim2.new(1, 0, 1, -76)
	page.Position = UDim2.fromOffset(0, 72)
	page.Parent = body
	UI.tabs(body, {
		tabs = {
			{ id = "audio", text = T("settings_tab_audio"), icon = "music" },
			{ id = "graphics", text = T("settings_tab_graphics"), icon = "star" },
			{ id = "game", text = T("settings_tab_game"), icon = "settings" },
		},
		selected = settingsTab,
		width = 236,
		size = UDim2.new(1, 0, 0, 62),
		color = UI.THEME.settings:Lerp(UI.BRAND, 0.5),
		onSelect = function(id)
			settingsTab = id
			settings()
		end,
	})
	local function send(field: string, value: any)
		task.spawn(function()
			Net.get("SetSetting"):InvokeServer(field, value)
		end)
		Panels.applySettings(s)
	end
	local y = 0
	local function row(icon: string, key: string, labelW: number?): Frame
		local r = UI.frame(page, { size = UDim2.new(1, 0, 0, 70), pos = UDim2.fromOffset(0, y), color = CARD, radius = 16, strokeSize = 3, z = 12 })
		UI.icon(r, icon, { size = UDim2.fromOffset(50, 50), pos = UDim2.new(0, 12, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 13 })
		label(r, T(key), UDim2.fromOffset(labelW or 420, 40), UDim2.new(0, 74, 0.5, -20), { alignX = Enum.TextXAlignment.Left, max = UI.TYPE.h3 - 2, z = 13 })
		y += 80
		return r
	end
	local function switch(icon: string, key: string, field: string, default: boolean)
		local r = row(icon, key)
		local value = if default then s[field] ~= false else s[field] == true
		UI.toggle(r, {
			value = value,
			size = UDim2.fromOffset(140, 50),
			pos = UDim2.new(1, -14, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			onText = T("on"),
			offText = T("off"),
			z = 13,
			onChange = function(v)
				s[field] = v
				send(field, v)
			end,
		})
	end
	if settingsTab == "audio" then
		local vols = { { "settings_music", "musicVol", 0.8, "music" }, { "settings_sfx", "sfxVol", 1, "sfx" }, { "settings_ambience", "ambVol", 0.7, "ambience" } }
		local live = { s.musicVol or 0.8, s.sfxVol or 1, s.ambVol or 0.7 }
		for i, v in vols do
			local r = row(v[4], v[1], 240)
			local pct = label(r, tostring(math.floor(live[i] * 100)) .. "%", UDim2.fromOffset(80, 40), UDim2.new(1, -92, 0.5, -20), { max = 26, z = 13 })
			UI.slider(r, {
				value = live[i],
				size = UDim2.new(0.42, -20, 0, 26),
				pos = UDim2.new(0.44, 0, 0.5, -13),
				color = if i == 1 then UI.BRAND elseif i == 2 then UI.ORANGE else UI.GREEN,
				z = 13,
				onMove = function(val)
					live[i] = val
					pct.Text = tostring(math.floor(val * 100 + 0.5)) .. "%"
					if not s.muteAll then
						Audio.setVolumes(live[1], live[2], live[3])
					end
				end,
				onChange = function(val)
					s[v[2]] = val
					send(v[2], val)
				end,
			})
		end
		switch("sfx", "settings_mute", "muteAll", false)
		if not Audio.hasMusic() then
			label(page, T("settings_audio_note"), UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, y + 4), { max = 18, wrap = true, color = Color3.fromRGB(230, 230, 150) })
		end
	elseif settingsTab == "graphics" then
		local r = row("star", "settings_quality", 290)
		local q = s.quality or "high"
		for i, id in { "low", "medium", "high" } do
			UI.button(r, {
				text = T("quality_" .. id),
				size = UDim2.fromOffset(120, 50),
				pos = UDim2.new(1, -14 - (3 - i) * 128, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = if q == id then UI.BRAND else GREY,
				max = 24,
				z = 13,
				onClick = function()
					s.quality = id
					send("quality", id)
					settings()
				end,
			})
		end
		switch("sfx", "settings_particles", "particles", true)
		switch("launch", "settings_cinematic", "cinematic", true)
		switch("target", "settings_shake", "shake", true)
		switch("skip", "settings_flashes", "reduceFlashes", false)
	else
		local r = row("title", "settings_language", 220)
		for i, lang in { "auto", "en", "es" } do
			UI.button(r, {
				text = T("lang_" .. lang),
				size = UDim2.fromOffset(140, 50),
				pos = UDim2.new(1, -14 - (3 - i) * 148, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = if s.lang == lang then UI.BRAND else GREY,
				max = 24,
				z = 13,
				onClick = function()
					Net.get("SetSetting"):InvokeServer("lang", lang)
					s.lang = lang
					Panels.applyLanguage(lang)
					settings()
				end,
			})
		end
		switch("skip", "settings_skip", "skipRepeats", true)
		switch("plot", "settings_autoplace", "autoPlace", true)
	end
	label(body, "v" .. Config.Version, UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 1, -24), { max = 18, color = Color3.fromRGB(170, 170, 190) })
end

-- ---------------------------------------------------------------- Offline earnings popup
function Panels.offline(pending)
	if not pending or (pending.amount or 0) <= 0 then
		return
	end
	local _, body = openWindow("offline", "offline_title", Vector2.new(620, 360))
	local mins = math.floor((pending.seconds or 0) / 60)
	local h, m = math.floor(mins / 60), mins % 60
	label(body, T("offline_away", { h = h, m = m }), UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 10), { max = 26 })
	label(body, T("reward_ether", { v = Loc.short(pending.amount) }), UDim2.new(1, 0, 0, 80), UDim2.fromOffset(0, 54), { font = UI.TITLE, color = Color3.fromRGB(200, 170, 255), max = 72 })
	label(body, T("offline_rule", { pct = math.floor(Config.Sanctuary.offlineRate * 100), hours = Config.Sanctuary.offlineCapSeconds / 3600 }), UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 140), { max = 18, color = Color3.fromRGB(200, 200, 220) })
	UI.button(body, {
		text = T("offline_claim"),
		size = UDim2.fromOffset(300, 70),
		pos = UDim2.new(0.5, 0, 1, -8),
		anchor = Vector2.new(0.5, 1),
		color = GREEN,
		font = UI.TITLE,
		max = 34,
		z = 13,
		onClick = function()
			local got = Net.get("ClaimOffline"):InvokeServer()
			Panels.close()
			if got and got > 0 then
				Audio.play("coin")
				Hud.banner(T("reward_ether", { v = Loc.short(got) }), Color3.fromRGB(200, 170, 255), 1.6)
			end
		end,
	})
end

-- ---------------------------------------------------------------- Studio test panel (DEV mode)
-- Tabs: REVEALS (local showcase: any rarity, species, size, mutation; plays nothing into the
-- profile), LAUNCH (forces the next real launch), AUDIO (every track, cue, ambience and effect),
-- CAPSULES, TRAINING, QUESTS and PROFILE. The server refuses every Dev call outside Studio.
local devTab = "reveal"
local devSel = { rarity = "Legendary", species = nil :: string?, size = "Normal", mutation = "None", isNew = true, pity = false }
local devPlaying = false
local devNowPlaying: string? = nil
local DEV_ON = Color3.fromRGB(230, 170, 40)
local DEV_OFF = Color3.fromRGB(90, 80, 140)

local function devCall(action: string, arg: any?): boolean
	local ok, reason = Net.get("Dev"):InvokeServer(action, arg)
	if ok then
		local suffix = ""
		if type(arg) == "table" then
			local _, v = next(arg)
			suffix = " " .. tostring(v or "")
		end
		Hud.toast(action .. suffix, 1.6)
		if action == "offline" then
			task.wait(0.3)
			Panels.offline(profile().offlinePending)
		end
	else
		Hud.toast(T(reason or "dev_failed"), 2.4, Color3.fromRGB(120, 50, 60))
	end
	return ok == true
end

-- a fake launch result for the showcase (same roll the server uses, forced)
local function showcaseResult(sel)
	local rng = Random.new()
	local force: { [string]: string } = { size = sel.size, mutation = sel.mutation }
	if sel.species then
		force.species = sel.species
	else
		force.rarity = sel.rarity
	end
	local c = Odds.rollCreature(function()
		return rng:NextNumber()
	end, 1, false, force, nil, nil, State.dimIndex())
	c.income = Formulas.income(c.rarity, c.sizeMult, c.mutationMult, c.species)
	c.isNew = sel.isNew
	c.pity = sel.pity
	return { creature = c, stored = "placed", showcase = true, dim = State.dimIndex() }
end

local function playShowcase(list)
	if devPlaying or State.busy then
		return
	end
	devPlaying = true
	Panels.close()
	State.busy = true
	local hum = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	local ws, jp = 16, 50
	if hum then
		ws, jp = hum.WalkSpeed, hum.JumpPower
		hum.WalkSpeed, hum.JumpPower = 0, 0
	end
	task.spawn(function()
		for _, sel in list do
			local ok, err = pcall(Reveal.play, nil, Vector3.zero, showcaseResult(sel))
			CameraRig.reset()
			if not ok then
				warn("[DEV] reveal failed: " .. tostring(err))
				break
			end
			task.wait(0.4)
		end
		if hum and hum.Parent then
			hum.WalkSpeed, hum.JumpPower = ws, jp
		end
		Hud.setFlightMode(false)
		Hud.setBarVisible(false)
		State.busy = false
		devPlaying = false
		Panels.open("dev")
	end)
end

local function dev()
	local _, body = openWindow("dev", "dev_title", Vector2.new(1100, 650))
	local TABS = { "reveal", "launch", "audio", "capsules", "training", "quests", "profile" }
	local tw = 1060 / #TABS
	for i, tab in TABS do
		UI.button(body, {
			text = T("dev_tab_" .. tab),
			size = UDim2.fromOffset(tw - 6, 46),
			pos = UDim2.fromOffset((i - 1) * tw, 0),
			color = if devTab == tab then DEV_ON else GREY,
			z = 12,
			max = 18,
			sound = "ui_tab",
			onClick = function()
				devTab = tab
				dev()
			end,
		})
	end
	local area = Instance.new("Frame")
	area.BackgroundTransparency = 1
	area.Position = UDim2.fromOffset(0, 58)
	area.Size = UDim2.new(1, 0, 1, -58)
	area.ZIndex = 12
	area.Parent = body

	local y = 0
	local function note(text: string)
		label(area, text, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, y), { alignX = Enum.TextXAlignment.Left, max = 17, color = Color3.fromRGB(200, 195, 230) })
		y += 32
	end
	-- a row of buttons; items = { { text, onClick, selected? } }
	local function row(title: string, items, w: number?, h: number?)
		local bw, bh = w or 124, h or 46
		label(area, title, UDim2.fromOffset(150, bh), UDim2.fromOffset(0, y), { alignX = Enum.TextXAlignment.Left, max = 18 })
		for i, it in items do
			UI.button(area, {
				text = it[1],
				size = UDim2.fromOffset(bw, bh),
				pos = UDim2.fromOffset(150 + (i - 1) * (bw + 6), y),
				color = if it[3] then DEV_ON else DEV_OFF,
				z = 12,
				max = 16,
				onClick = it[2],
			})
		end
		y += bh + 10
	end
	local function bigButtons(items, w: number?)
		local bw = w or 250
		for i, it in items do
			UI.button(area, {
				text = it[1],
				size = UDim2.fromOffset(bw, 56),
				pos = UDim2.fromOffset((i - 1) * (bw + 10), y),
				color = it[3] or GREEN,
				z = 12,
				max = 20,
				onClick = it[2],
			})
		end
		y += 66
	end

	if devTab == "reveal" then
		note(T("dev_showcase_note"))
		local rar = {}
		for _, r in Config.Rarities do
			table.insert(rar, { T("rarity_" .. r.id), function()
				devSel.rarity, devSel.species = r.id, nil
				dev()
			end, devSel.rarity == r.id })
		end
		row(T("dev_rarity"), rar, 120)
		local sp = { { T("dev_random"), function()
			devSel.species = nil
			dev()
		end, devSel.species == nil } }
		for _, c in Odds.pool(devSel.rarity, State.dimIndex()) or {} do
			table.insert(sp, { c.id, function()
				devSel.species = c.id
				dev()
			end, devSel.species == c.id })
		end
		row(T("dev_species"), sp, 150)
		local sizes = { { T("size_Normal"), function()
			devSel.size = "Normal"
			dev()
		end, devSel.size == "Normal" } }
		for i = #Config.Sizes, 1, -1 do
			local sz = Config.Sizes[i]
			table.insert(sizes, { T("size_" .. sz.id), function()
				devSel.size = sz.id
				dev()
			end, devSel.size == sz.id })
		end
		row(T("dev_size"), sizes)
		local muts = { { T("mut_None"), function()
			devSel.mutation = "None"
			dev()
		end, devSel.mutation == "None" } }
		for i = #Config.Mutations, 1, -1 do
			local mu = Config.Mutations[i]
			table.insert(muts, { T("mut_" .. mu.id), function()
				devSel.mutation = mu.id
				dev()
			end, devSel.mutation == mu.id })
		end
		row(T("dev_mutation"), muts)
		row(T("dev_options"), {
			{ T("dev_new") .. ": " .. T(if devSel.isNew then "dev_on" else "dev_off"), function()
				devSel.isNew = not devSel.isNew
				dev()
			end, devSel.isNew },
			{ T("dev_pity") .. ": " .. T(if devSel.pity then "dev_on" else "dev_off"), function()
				devSel.pity = not devSel.pity
				dev()
			end, devSel.pity },
		}, 230)
		y += 6
		bigButtons({
			{ T("dev_play"), function()
				playShowcase({ table.clone(devSel) })
			end, UI.GOLD },
			{ T("dev_play_rarities"), function()
				local list = {}
				for _, r in Config.Rarities do
					table.insert(list, { rarity = r.id, size = "Normal", mutation = "None", isNew = true, pity = false })
				end
				playShowcase(list)
			end },
			{ T("dev_play_sizes"), function()
				local list = {}
				for i = #Config.Sizes, 1, -1 do
					table.insert(list, { rarity = devSel.rarity, species = devSel.species, size = Config.Sizes[i].id, mutation = "None", isNew = false, pity = false })
				end
				playShowcase(list)
			end },
			{ T("dev_play_mutations"), function()
				local list = {}
				for i = #Config.Mutations, 1, -1 do
					table.insert(list, { rarity = devSel.rarity, species = devSel.species, size = "Normal", mutation = Config.Mutations[i].id, isNew = false, pity = false })
				end
				playShowcase(list)
			end },
		}, 255)
	elseif devTab == "launch" then
		note(T("dev_launch_note"))
		local rar = {}
		for _, r in Config.Rarities do
			table.insert(rar, { T("rarity_" .. r.id), function()
				devCall("force", { rarity = r.id })
			end })
		end
		row(T("dev_force"), rar, 120)
		local sp1, sp2 = {}, {}
		for i, c in Config.Creatures do
			table.insert(if i <= 6 then sp1 else sp2, { c.id, function()
				devCall("force", { species = c.id })
			end })
		end
		row(T("dev_species"), sp1, 140)
		row("", sp2, 140)
		local sizes = { { T("size_Normal"), function()
			devCall("force", { size = "Normal" })
		end } }
		for i = #Config.Sizes, 1, -1 do
			local sz = Config.Sizes[i]
			table.insert(sizes, { T("size_" .. sz.id), function()
				devCall("force", { size = sz.id })
			end })
		end
		row(T("dev_size"), sizes)
		local muts = { { T("mut_None"), function()
			devCall("force", { mutation = "None" })
		end } }
		for i = #Config.Mutations, 1, -1 do
			local mu = Config.Mutations[i]
			table.insert(muts, { T("mut_" .. mu.id), function()
				devCall("force", { mutation = mu.id })
			end })
		end
		row(T("dev_mutation"), muts)
		row("", { { T("dev_clear"), function()
			devCall("clear")
		end }, { T("dev_target_new"), function()
			devCall("target_new")
		end } }, 220)
	elseif devTab == "audio" then
		local map = require(Shared.Generated.AudioMap)
		local mark = function(ok: boolean)
			return if ok then T("on") else T("off")
		end
		note(T("dev_audio_status", { m = mark(Audio.hasMusic()), s = mark(Audio.hasSfx()) }) .. (if Audio.hasMusic() then "" else "  " .. T("dev_audio_hint")))
		local function playMusic(name: string)
			State.audioPreview = true
			devNowPlaying = name
			Audio.unduck(0.1)
			Audio.music(name, 0.3, true)
			dev()
		end
		local loops, cues, ambs = {}, {}, {}
		for _, name in { "lobby", "gym", "lab", "sanctuary", "flight", "reveal_build" } do
			if map.music[name] then
				table.insert(loops, { name, function()
					playMusic(name)
				end, devNowPlaying == name })
			end
		end
		table.insert(loops, { T("dev_stop"), function()
			devNowPlaying = nil
			Audio.music(nil, 0.3)
			Audio.ambience(nil, 0.3)
			dev()
		end })
		row(T("dev_music"), loops, 120)
		for _, name in { "cue_legendary", "cue_mythic", "cue_anomaly" } do
			table.insert(cues, { name, function()
				State.audioPreview = true
				devNowPlaying = name
				Audio.music(nil, 0.2)
				Audio.duck(0, 0.2)
				local len = Audio.cue(name)
				task.delay(math.max(len, 1), function()
					Audio.unduck(1)
				end)
				dev()
			end, devNowPlaying == name })
		end
		row(T("dev_cues"), cues, 200)
		for _, name in { "amb_lobby", "amb_sanctuary", "amb_portal", "wind_flight" } do
			table.insert(ambs, { name, function()
				State.audioPreview = true
				Audio.ambience(name, 0.5)
			end })
		end
		row(T("dev_ambience"), ambs, 160)
		label(area, T("dev_sfx"), UDim2.fromOffset(150, 30), UDim2.fromOffset(0, y), { alignX = Enum.TextXAlignment.Left, max = 18 })
		local names = {}
		for name in map.sfx do
			table.insert(names, name)
		end
		table.sort(names)
		local grid = Instance.new("ScrollingFrame")
		grid.BackgroundTransparency = 1
		grid.BorderSizePixel = 0
		grid.Position = UDim2.fromOffset(150, y)
		grid.Size = UDim2.new(1, -150, 1, -y)
		grid.ScrollBarThickness = 8
		grid.ZIndex = 12
		grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
		grid.CanvasSize = UDim2.new()
		grid.Parent = area
		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(146, 38)
		gl.CellPadding = UDim2.fromOffset(6, 8)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = grid
		for i, name in names do
			local b = UI.button(grid, {
				text = name,
				color = if string.sub(name, 1, 6) == "stamp_" then Color3.fromRGB(150, 90, 180) else DEV_OFF,
				z = 13,
				max = 14,
				radius = 10,
				strokeSize = 2,
				onClick = function()
					Audio.play(name)
				end,
			})
			b.LayoutOrder = i
		end
	elseif devTab == "capsules" then
		bigButtons({
			{ T("dev_cap_all"), function()
				devCall("capsules_all")
			end },
			{ T("dev_tracks_max"), function()
				devCall("tracks_max")
			end },
			{ T("dev_tracks_reset"), function()
				devCall("tracks_reset")
			end, GREY },
			{ T("btn_lab"), function()
				Panels.open("lab")
			end, UI.THEME.lab },
		})
		local p = profile()
		local tr = p.tracks or {}
		note(T("dev_tracks_now", { p = tr.Power or 1, r = tr.Range or 1, s = tr.Stability or 1 }))
		for i, c in Config.Capsules do
			local x = (i - 1) * 176
			local equipped = p.capsule == c.id
			local cell = UI.frame(area, {
				color = if equipped then Color3.fromRGB(70, 60, 120) else CARD,
				radius = 16,
				strokeSize = if equipped then 5 else 3,
				strokeColor = if equipped then UI.GOLD else UI.rgb(c.color),
				z = 12,
			})
			cell.Size = UDim2.fromOffset(168, 330)
			cell.Position = UDim2.fromOffset(x, y)
			viewport(cell, "Capsule" .. c.id, false, UDim2.new(1, -10, 0, 170), UDim2.fromOffset(5, 6))
			label(cell, T("cap_" .. c.id), UDim2.new(1, -10, 0, 30), UDim2.fromOffset(5, 180), { font = UI.TITLE, max = 22 })
			label(cell, c.mk .. " · " .. T("lab_caps", { p = c.caps.Power, r = c.caps.Range, s = c.caps.Stability }), UDim2.new(1, -10, 0, 22), UDim2.fromOffset(5, 212), { max = 14, color = UI.rgb(c.color) })
			UI.button(cell, {
				text = if equipped then T("lab_equipped") else T("lab_equip"),
				size = UDim2.new(1, -16, 0, 50),
				pos = UDim2.fromOffset(8, 266),
				color = if equipped then UI.GOLD else GREEN,
				z = 13,
				max = 20,
				onClick = function()
					devCall("capsule", { id = c.id })
				end,
			})
		end
	elseif devTab == "training" then
		bigButtons({
			{ T("dev_pump"), function()
				devCall("pump")
			end },
			{ T("dev_frenzy_next"), function()
				devCall("frenzy")
			end, UI.GOLD },
			{ T("dev_challenge_next"), function()
				devCall("challenge")
			end, Color3.fromRGB(230, 90, 60) },
			{ T("btn_gym"), function()
				Panels.open("gym")
			end, UI.THEME.gym },
		})
		note(T("dev_training_note"))
		local eqOwned = profile().equipment or {}
		for _, e in Config.Equipment do
			local plates = eqOwned[e.id]
			local items = {}
			for _, n in { 0, 3, 5, 10 } do
				table.insert(items, { T("dev_plates", { n = n }), function()
					devCall("gear", { id = e.id, plates = n })
				end, plates == n })
			end
			row(T("eq_" .. e.id), items, 120, 42)
		end
		row("", { { T("dev_gear_reset"), function()
			devCall("gear_reset")
		end } }, 250, 42)
	elseif devTab == "quests" then
		local pr = profile().progress
		if pr and pr.tutorial then
			note(T("dev_quest_now", { step = pr.tutorial.step, total = pr.tutorial.total }))
		end
		local items = {
			{ T("dev_quests"), "quests" }, { T("dev_quests_reset"), "quests_reset" }, { T("dev_new_day"), "new_day" },
			{ T("dev_ach_ready"), "achievements_ready" }, { T("dev_ach_reset"), "achievements_reset" }, { T("dev_style_all"), "cosmetics_all" },
			{ T("dev_luck"), "luck" }, { T("dev_trail_reset"), "adventure_reset" },
		}
		for i, it in items do
			UI.button(area, {
				text = it[1],
				size = UDim2.fromOffset(340, 58),
				pos = UDim2.fromOffset(((i - 1) % 3) * 352, y + math.floor((i - 1) / 3) * 70),
				color = DEV_OFF,
				z = 12,
				max = 20,
				onClick = function()
					devCall(it[2])
				end,
			})
		end
		y += math.ceil(#items / 3) * 70 + 10
		bigButtons({
			{ T("dev_open_quests"), function()
				Panels.open("quests")
			end, UI.THEME.quests },
			{ T("dev_open_style"), function()
				Panels.open("style")
			end, UI.THEME.style },
		}, 340)
	else -- profile
		row(T("dev_profile"), {
			{ T("dev_money"), function()
				devCall("money")
			end },
			{ T("dev_money100"), function()
				devCall("money100")
			end },
			{ T("dev_offline"), function()
				devCall("offline")
			end },
			{ T("dev_reset"), function()
				devCall("reset")
			end },
		}, 150)
		row(T("dev_strength"), {
			{ T("dev_crater"), function()
				devCall("crater")
			end },
			{ T("dev_barrier"), function()
				devCall("barrier")
			end },
		}, 150)
	end
end

-- ---------------------------------------------------------------- Quests (v0.3 progression)
local questTab = "quests"

local function claim(kind: string, id: string?)
	local ok, reward = Net.get("Claim"):InvokeServer(kind, id)
	if ok then
		Audio.play(if kind == "achievement" then "achievement" else "quest_done")
		local r = reward or {}
		local parts = {}
		if r.ether then
			table.insert(parts, T("reward_ether", { v = Loc.short(r.ether) }))
		end
		if r.strength then
			table.insert(parts, T("reward_strength", { v = Loc.short(r.strength) }))
		end
		if r.luckBoost then
			table.insert(parts, T("reward_luck", { n = r.luckBoost }))
		end
		Hud.banner(table.concat(parts, "  "), UI.GOLD, 1.6)
		if r.ether then
			local c = canvas.AbsoluteSize / math.max(UI.scale, 0.01)
			UI.fly(canvas, T("reward_ether", { v = Loc.short(r.ether) }), Vector2.new(c.X / 2, c.Y / 2), Hud.etherTarget(), Color3.fromRGB(200, 170, 255), 48)
		end
	else
		Audio.play("ui_error")
		Hud.toast(T(reward or "quest_not_done"), 2, Color3.fromRGB(120, 50, 60))
	end
end

local function rewardText(r): string
	local parts = {}
	if r.ether then
		table.insert(parts, T("reward_ether", { v = Loc.short(r.ether) }))
	end
	if r.strength then
		table.insert(parts, T("reward_strength", { v = Loc.short(r.strength) }))
	end
	if r.luckBoost then
		table.insert(parts, T("reward_luck", { n = r.luckBoost }))
	end
	return table.concat(parts, "  ")
end

-- one quest row: text, bar, reward and a CLAIM button that shines when ready
local rowIcon = "quests" -- icon of the next quest rows (set per section)
local function questRow(parent: GuiObject, order: number, text: string, progress: number, target: number, reward: string, state: string, onClaim: () -> ())
	local col = if state == "ready" then Color3.fromRGB(255, 170, 40) elseif state == "claimed" then Color3.fromRGB(70, 150, 90) else Color3.fromRGB(96, 76, 170)
	local row = UI.frame(parent, { size = UDim2.new(1, -16, 0, 104), color = col, radius = 18, strokeSize = if state == "ready" then 5 else 4, strokeColor = if state == "ready" then UI.GOLD else nil, z = 13 })
	UI.gradient(row, UI.shade(col, 0.15), UI.shade(col, -0.4))
	row.LayoutOrder = order
	local bubble = UI.frame(row, { size = UDim2.fromOffset(78, 78), pos = UDim2.new(0, 12, 0.5, 0), anchor = Vector2.new(0, 0.5), color = UI.shade(col, -0.3), radius = 18, strokeSize = 3, z = 14 })
	UI.checker(bubble, { cell = 13, w = 80, h = 80, z = 14, transparency = 0.86, pos = UDim2.fromOffset(4, 4), size = UDim2.new(1, -8, 1, -8) })
	UI.icon(bubble, if state == "claimed" then "check" else rowIcon, { size = UDim2.fromOffset(60, 60), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 15 })
	label(row, text, UDim2.new(1, -330, 0, 36), UDim2.fromOffset(104, 10), { alignX = Enum.TextXAlignment.Left, max = 26, font = UI.TITLE, z = 14 })
	local _, set = UI.progress(row, { size = UDim2.new(1, -340, 0, 28), pos = UDim2.fromOffset(104, 56), color = if state == "claimed" then Color3.fromRGB(120, 200, 130) else UI.GREEN, z = 14 })
	set(progress / math.max(target, 1), Loc.short(math.floor(progress)) .. " / " .. Loc.short(target))
	local pill = UI.frame(row, { size = UDim2.fromOffset(200, 34), pos = UDim2.new(1, -214, 0, 8), color = Color3.fromRGB(28, 22, 52), radius = 17, strokeSize = 3, z = 14 })
	label(pill, reward, UDim2.new(1, -16, 1, -6), UDim2.fromOffset(8, 3), { max = 22, color = UI.GOLD, font = UI.TITLE, z = 15 })
	if state == "claimed" then
		label(row, T("quests_claimed"), UDim2.fromOffset(200, 44), UDim2.new(1, -214, 0, 50), { max = 26, font = UI.TITLE, color = Color3.fromRGB(190, 255, 200), z = 14 })
	else
		local b = UI.button(row, {
			text = T("quests_claim"),
			size = UDim2.fromOffset(200, 50),
			pos = UDim2.new(1, -214, 0, 46),
			color = if state == "ready" then UI.GREEN else GREY,
			z = 14,
			max = 28,
			onClick = if state == "ready" then onClaim else nil,
		})
		if state == "ready" then
			UI.shine(b, 1.4)
		end
	end
	return row
end

local function quests()
	local _, body = openWindow("quests", "quests_title", Vector2.new(980, 640))
	local pr = profile().progress
	UI.tabs(body, {
		tabs = {
			{ id = "quests", text = T("quests_tab_quests"), icon = "quests" },
			{ id = "ach", text = T("quests_tab_ach"), icon = "trophy" },
			{ id = "records", text = T("quests_tab_records"), icon = "star" },
		},
		selected = questTab,
		width = 292,
		size = UDim2.new(1, 0, 0, 62),
		color = UI.THEME.quests:Lerp(UI.GOLD, 0.3),
		onSelect = function(id)
			questTab = id
			quests()
		end,
	})
	if not pr then
		return
	end
	local list = scroller(body, "quests_" .. questTab, UDim2.fromOffset(0, 72), UDim2.new(1, 0, 1, -72), 12)
	local order = 0
	local function header(text: string, color: Color3?)
		order += 1
		local h = label(list, text, UDim2.new(1, -12, 0, 36), UDim2.new(), { alignX = Enum.TextXAlignment.Left, max = 26, font = UI.TITLE, color = color or UI.GOLD })
		h.LayoutOrder = order
	end
	if questTab == "records" then
		-- personal records: skill, collection and luck, each with its own number to beat
		local p = profile()
		local rec = p.records or {}
		local biggest, bigSpecies = 0, nil
		for species, e in p.bestiary or {} do
			if (e.bestMetres or 0) > biggest then
				biggest, bigSpecies = e.bestMetres, species
			end
		end
		local rarest, rareC = 0, nil
		for _, c in p.creatures or {} do
			if (c.oneIn or 0) > rarest then
				rarest, rareC = c.oneIn, c
			end
		end
		local rows = {
			{ "distance", "rec_distance", T("metres", { v = Loc.group(math.floor(p.bestDistance or 0)) }) },
			{ "streak", "rec_streak", "×" .. (rec.bestStreak or 0) },
			{ "star", "rec_perfects", Loc.group(p.perfects or 0) },
			{ "launch", "rec_bullseyes", Loc.group(rec.bullseyes or 0) .. "  ·  " .. T("rec_best_streak", { n = rec.bestBullseyeStreak or 0 }) },
			{ "gym", "rec_combo", "×" .. (rec.bestCombo or 0) .. "  ·  " .. T("rec_frenzies", { n = rec.frenzies or 0 }) },
			{ "sanctuary", "rec_biggest", if bigSpecies then bigSpecies .. " · " .. T("metres", { v = Loc.decimal(biggest, 1) }) else "—" },
			{ "luck", "rec_rarest", if rareC then rareC.species .. " · " .. T("rarity_" .. rareC.rarity) .. " · 1/" .. Loc.group(rarest) else "—" },
			{ "bestiary", "rec_entries", Progress.metric({ bestiary = p.bestiary }, "entries") .. "/" .. Progress.entriesMax },
			{ "ether", "rec_ether", Loc.short(rec.etherEarned or 0) },
			{ "launch", "rec_launches", Loc.group(p.launches or 0) },
		}
		header(T("rec_title"))
		order += 1
		local tiles = Instance.new("Frame")
		tiles.BackgroundTransparency = 1
		tiles.Size = UDim2.new(1, -12, 0, math.ceil(#rows / 2) * 106)
		tiles.LayoutOrder = order
		tiles.ZIndex = 12
		tiles.Parent = list
		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.new(0.5, -8, 0, 94)
		gl.CellPadding = UDim2.fromOffset(12, 12)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = tiles
		for k, r in rows do
			local col = Color3.fromHSV((k * 0.083) % 1, 0.55, 0.78)
			local tile = UI.frame(tiles, { color = col, radius = 18, strokeSize = 4, z = 12 })
			tile.LayoutOrder = k
			UI.gradient(tile, UI.shade(col, 0.15), UI.shade(col, -0.45))
			local bubble = UI.frame(tile, { size = UDim2.fromOffset(70, 70), pos = UDim2.new(0, 12, 0.5, 0), anchor = Vector2.new(0, 0.5), color = UI.shade(col, -0.35), radius = 16, strokeSize = 3, z = 13 })
			UI.icon(bubble, r[1], { size = UDim2.fromOffset(54, 54), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 14 })
			label(tile, T(r[2]), UDim2.new(1, -104, 0, 26), UDim2.fromOffset(94, 10), { alignX = Enum.TextXAlignment.Left, max = 20, z = 13, color = Color3.fromRGB(255, 244, 220) })
			label(tile, r[3], UDim2.new(1, -104, 0, 46), UDim2.fromOffset(94, 38), { alignX = Enum.TextXAlignment.Left, max = UI.TYPE.h2, font = UI.TITLE, z = 13 })
		end
		return
	end
	if questTab == "quests" then
		local tv = pr.tutorial
		header(T("quests_tutorial") .. (if tv then "  " .. tv.step .. "/" .. tv.total else ""))
		order += 1
		if tv then
			rowIcon = "star"
			questRow(list, order, T("quest_t_" .. string.sub(tv.id, 3), { n = Loc.group(tv.target) }), tv.progress, tv.target, rewardText(tv.reward or {}), if tv.done then "ready" else "todo", function()
				claim("tutorial")
				quests()
			end)
		else
			local l = label(list, T("quests_all_done"), UDim2.new(1, -12, 0, 40), UDim2.new(), { max = 22 })
			l.LayoutOrder = order
		end
		header(T("quests_daily") .. "  ·  " .. T("quests_daily_reset"))
		rowIcon = "daily"
		for _, e in pr.daily or {} do
			order += 1
			questRow(list, order, T("quest_d_" .. string.sub(e.id, 3), { n = Loc.group(e.target) }), e.progress, e.target, T("reward_ether", { v = Loc.short(pr.dailyReward or 0) }), if e.claimed then "claimed" elseif e.done then "ready" else "todo", function()
				claim("daily", e.id)
				quests()
			end)
		end
		order += 1
		rowIcon = "luck"
		questRow(list, order, T("quests_bonus", { n = Progress.DailyBonusLuckLaunches, k = Progress.DailyBonusEvery }), pr.dailyBonusProgress or 0, Progress.DailyBonusEvery, T("luck_word"), if pr.dailyBonusReady then "ready" else "todo", function()
			claim("dailyBonus")
			quests()
		end)
	else
		local done, total = 0, 0
		for _, a in Progress.Achievements do
			total += 1
			local st = pr.achievements and pr.achievements[a.id]
			if st and st.claimed then
				done += 1
			end
		end
		header(T("quests_ach_count", { n = done, t = total }))
		-- ready first, then in progress, claimed last
		local rows = {}
		for i, a in Progress.Achievements do
			local st = (pr.achievements and pr.achievements[a.id]) or { progress = 0, target = a.target }
			local state = if st.claimed then "claimed" elseif st.done then "ready" else "todo"
			local rank = if state == "ready" then 0 elseif state == "todo" then 1 else 2
			table.insert(rows, { a = a, st = st, state = state, key = rank * 1000 + i })
		end
		table.sort(rows, function(x, y)
			return x.key < y.key
		end)
		for _, r in rows do
			order += 1
			local rw = T("reward_ether", { v = Loc.short(r.a.ether) })
			if r.a.unlock then
				rw ..= " + " .. T("btn_style")
			end
			rowIcon = "trophy"
			local row = questRow(list, order, T("ach_" .. r.a.id, { n = Loc.group(r.a.target) }), r.st.progress, r.a.target, rw, r.state, function()
				claim("achievement", r.a.id)
				quests()
			end)
			if r.a.unlock then
				label(row, T("reward_unlock", { item = T(r.a.unlock.kind .. "_" .. r.a.unlock.id) }), UDim2.new(1, -240, 0, 20), UDim2.fromOffset(14, 74), { alignX = Enum.TextXAlignment.Left, max = 16, color = UI.THEME.style, z = 14 })
			end
		end
	end
end

-- ---------------------------------------------------------------- Style (v0.3 personalisation)
local function unlockSource(kind: string, id: string): string?
	for _, a in Progress.Achievements do
		if a.unlock and a.unlock.kind == kind and a.unlock.id == id then
			return T("ach_" .. a.id, { n = Loc.group(a.target) })
		end
	end
	return nil
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 0.8, 1)),
	ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 0.8, 1)),
	ColorSequenceKeypoint.new(0.66, Color3.fromHSV(0.66, 0.8, 1)),
	ColorSequenceKeypoint.new(1, Color3.fromHSV(0.95, 0.8, 1)),
})

-- v0.4.1 Style previews: a trail shows the capsule flying with its streak; a paint shows the
-- capsule in that colour; a title shows the name plate as it looks over your head.
local function stylePreview(area: GuiObject, kind: string, id: string)
	if kind == "trail" then
		local t = Progress.Trails[id]
		local cs = if id == "Rainbow" then RAINBOW
			elseif t and t.colors then ColorSequence.new(UI.rgb(t.colors[1]), UI.rgb(t.colors[2]))
			else ColorSequence.new(Color3.fromRGB(235, 235, 255))
		for k, row in { { 0.5, 22, 0 }, { 0.3, 10, 0.25 }, { 0.7, 10, 0.25 } } do
			local streak = UI.frame(area, {
				size = UDim2.new(0.72 - k * 0.06, 0, 0, row[2]),
				pos = UDim2.new(0.12 + k * 0.03, 0, row[1], 0),
				anchor = Vector2.new(0, 0.5),
				color = Color3.new(1, 1, 1),
				radius = row[2] // 2,
				stroke = false,
				z = 15,
			})
			local g = Instance.new("UIGradient")
			g.Color = cs
			g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.25 + row[3]), NumberSequenceKeypoint.new(1, row[3]) })
			g.Parent = streak
		end
		local cap = UI.icon(area, "capsule", { size = UDim2.fromOffset(70, 70), pos = UDim2.new(1, -8, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 16 })
		cap.Rotation = 90
	elseif kind == "color" then
		local c = Progress.Colors[id]
		local cap = UI.icon(area, "capsule", { size = UDim2.fromOffset(84, 84), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 16 })
		if cap:IsA("ImageLabel") then
			if id == "Rainbow" then
				local g = Instance.new("UIGradient")
				g.Color = RAINBOW
				g.Rotation = 45
				g.Parent = cap
			elseif type(c) == "table" then
				cap.ImageColor3 = UI.rgb(c):Lerp(Color3.new(1, 1, 1), 0.15)
			end
		end
		-- a soft glow in the paint colour behind it
		local glow = UI.frame(area, { size = UDim2.fromOffset(92, 92), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), color = if type(c) == "table" then UI.rgb(c) else Color3.fromRGB(200, 200, 255), transparency = 0.6, radius = 46, stroke = false, z = 15 })
		glow.Name = "Glow"
	elseif kind == "plot" then
		-- a little plot seen from above: lawn stripes, the glowing rim and a creature icon
		local th = Progress.PlotThemes[id] or Progress.PlotThemes.Meadow
		local lawn = UI.frame(area, { size = UDim2.new(0.8, 0, 0, 74), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), color = UI.rgb(th.a), radius = 10, strokeSize = 4, strokeColor = UI.rgb(th.rim), z = 15 })
		lawn.ClipsDescendants = true
		for k = 0, 4 do
			UI.frame(lawn, { size = UDim2.new(0.1, 0, 1, 0), pos = UDim2.fromScale(0.1 + k * 0.2, 0), color = UI.rgb(th.b), round = false, stroke = false, z = 16 })
		end
		UI.icon(lawn, "plot", { size = UDim2.fromOffset(48, 48), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 17 })
	else
		local plate = UI.frame(area, { size = UDim2.new(0.86, 0, 0, 44), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), color = Color3.fromRGB(30, 24, 54), radius = 22, strokeSize = 3, z = 15 })
		label(plate, T("title_" .. id), UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4), { max = 26, font = UI.TITLE, color = UI.GOLD, z = 16 })
	end
end

local function style()
	local _, body = openWindow("style", "style_title", Vector2.new(1000, 640))
	local pr = profile().progress
	local cos = (pr and pr.cosmetics) or Progress.defaultCosmetics()
	local list = scroller(body, "style", UDim2.new(), UDim2.fromScale(1, 1), 10)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 4)
	pad.Parent = list
	local order = 0
	local COLS, CELL_W, CELL_H, GAP = 4, 222, 196, 10
	local function section(kind: string, titleKey: string, ids: { string })
		order += 1
		local h = label(list, T(titleKey), UDim2.new(1, -12, 0, 40), UDim2.new(), { alignX = Enum.TextXAlignment.Left, max = UI.TYPE.h2, font = UI.TITLE, color = Color3.new(1, 1, 1) })
		h.LayoutOrder = order
		order += 1
		local grid = Instance.new("Frame")
		grid.BackgroundTransparency = 1
		local rows = math.ceil(#ids / COLS)
		grid.Size = UDim2.new(1, -12, 0, rows * (CELL_H + GAP))
		grid.LayoutOrder = order
		grid.Parent = list
		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(CELL_W, CELL_H)
		gl.CellPadding = UDim2.fromOffset(GAP, GAP)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = grid
		for i, id in ids do
			local owned = cos.owned[kind] and cos.owned[kind][id]
			local equipped = cos.equipped[kind] == id
			local card = UI.frame(grid, { color = if equipped then Color3.fromRGB(30, 110, 120) else CARD, radius = 16, strokeSize = if equipped then 5 else 3, strokeColor = if equipped then UI.GOLD else nil, z = 13 })
			card.LayoutOrder = i
			-- preview window with the checker backdrop
			local area = UI.frame(card, { size = UDim2.new(1, -16, 0, 96), pos = UDim2.fromOffset(8, 8), color = UI.shade(UI.THEME.style, -0.35), radius = 12, strokeSize = 3, z = 14 })
			area.ClipsDescendants = true
			UI.gradient(area, UI.shade(UI.THEME.style, -0.1), UI.shade(UI.THEME.style, -0.55))
			UI.pattern(area, { step = 26, w = CELL_W, h = 96, z = 14, transparency = 0.82 })
			stylePreview(area, kind, id)
			label(card, T(kind .. "_" .. id), UDim2.new(1, -16, 0, 32), UDim2.fromOffset(8, 106), { max = UI.TYPE.h3 - 2, font = UI.TITLE, z = 14 })
			if equipped then
				local tag = UI.frame(card, { size = UDim2.new(1, -24, 0, 42), pos = UDim2.new(0, 12, 1, -52), color = UI.GOLD, radius = 12, strokeSize = 3, z = 14 })
				UI.icon(tag, "check", { size = UDim2.fromOffset(32, 32), pos = UDim2.new(0, 8, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 15 })
				label(tag, T("style_equipped"), UDim2.new(1, -52, 1, -8), UDim2.fromOffset(44, 4), { max = 22, z = 15 })
			elseif owned then
				UI.button(card, {
					text = T("style_equip"),
					size = UDim2.new(1, -24, 0, 46),
					pos = UDim2.new(0, 12, 1, -56),
					color = UI.GREEN,
					z = 14,
					max = 26,
					onClick = function()
						local ok = Net.get("Equip"):InvokeServer(kind, id)
						if ok then
							cos.equipped[kind] = id
							Audio.play("buy")
							style()
						end
					end,
				})
			else
				UI.icon(card, "lock", { size = UDim2.fromOffset(30, 30), pos = UDim2.new(0, 10, 1, -30), anchor = Vector2.new(0, 0.5), z = 15 })
				label(card, (unlockSource(kind, id) or T("style_locked")), UDim2.new(1, -52, 0, 48), UDim2.new(0, 44, 1, -54), { max = 18, min = 12, wrap = true, alignX = Enum.TextXAlignment.Left, color = Color3.fromRGB(210, 210, 230), z = 14 })
			end
		end
	end
	section("trail", "style_trail", Progress.TrailOrder)
	section("color", "style_color", Progress.ColorOrder)
	section("title", "style_title_slot", Progress.Titles)
	section("plot", "style_plot", Progress.PlotOrder)
end

-- ---------------------------------------------------------------- language
-- Main applies audio, camera and graphics settings (set at start-up)
Panels.onSettings = function(_s: any) end
function Panels.applySettings(st: any)
	Panels.onSettings(st)
end

function Panels.applyLanguage(choice: string)
	local lang = choice
	if choice == "auto" then
		lang = Loc.fromLocaleId(Players.LocalPlayer.LocaleId)
	end
	Loc.set(lang)
end

-- ---------------------------------------------------------------- Creature Trail (Creature Adventures prototype)
-- Pick one of your species and run the trail. The ability depends on the species, not the rarity.
local function trail()
	local _, body = openWindow("adventure", "trail_title", Vector2.new(980, 620))
	local p = profile()
	local tr = p.trail or {}
	local owned = tr.tokens or {}
	local found = 0
	for _ in owned do
		found += 1
	end
	label(body, T("trail_intro"), UDim2.new(1, 0, 0, 28), UDim2.new(), { alignX = Enum.TextXAlignment.Left, max = 22 })
	local best = if (tr.best or 0) > 0 then T("trail_best", { v = Loc.decimal(tr.best, 2) }) else T("trail_best_none")
	label(body, best .. "   ·   " .. T("trail_stars", { n = tr.stars or 0 }) .. "   ·   " .. T("trail_tokens", { n = found }), UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 32), { alignX = Enum.TextXAlignment.Left, max = 22, color = UI.GOLD })
	local r = Trail.rates(p.perSec or 0)
	label(body, T("trail_rates", { f = Loc.short(r.finish), g = Loc.short(r.gem), k = Loc.short(r.token), s = Loc.short(r.star) }), UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 62), { alignX = Enum.TextXAlignment.Left, max = 18, color = Color3.fromRGB(200, 170, 255) })
	-- the three tokens: each one needs a different ability
	for i, a in Trail.ORDER do
		local col = TrailRun.COLORS[a]
		local have = owned[a] == true
		local chip = UI.frame(body, {
			size = UDim2.new(1 / 3, -10, 0, 66),
			pos = UDim2.new((i - 1) / 3, 0, 0, 94),
			color = if have then col:Lerp(Color3.new(0, 0, 0), 0.25) else Color3.fromRGB(56, 50, 88),
			strokeColor = if have then UI.GOLD else nil,
			z = 12,
			name = "Token" .. a,
		})
		UI.icon(chip, TrailRun.ICONS[a], { size = UDim2.fromOffset(44, 44), pos = UDim2.new(0, 10, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 14 })
		label(chip, T("trail_ability_" .. a) .. " · " .. T(if have then "trail_token_found" else "trail_token_missing"), UDim2.new(1, -70, 0, 28), UDim2.fromOffset(62, 6), { alignX = Enum.TextXAlignment.Left, max = 21, color = if have then UI.GOLD else col, z = 14 })
		label(chip, T("trail_token_hint_" .. a), UDim2.new(1, -70, 0, 24), UDim2.fromOffset(62, 36), { alignX = Enum.TextXAlignment.Left, max = 16, z = 14 })
	end
	-- one card per species you own (the run is the same for every rarity)
	local seen, list = {}, {}
	for _, c in p.creatures or {} do
		if not seen[c.species] and Config.CreatureById[c.species] then
			seen[c.species] = true
			table.insert(list, c)
		end
	end
	local order = { dash = 1, smash = 2, glide = 3 }
	table.sort(list, function(a, b)
		local x, y = order[Trail.abilityOf(a.species)], order[Trail.abilityOf(b.species)]
		if x ~= y then
			return x < y
		end
		return (Config.RarityIndex[a.rarity] or 0) < (Config.RarityIndex[b.rarity] or 0)
	end)
	if #list == 0 then
		label(body, T("trail_empty"), UDim2.new(1, 0, 0, 60), UDim2.fromOffset(0, 220), { max = 26 })
		return
	end
	local grid = cardGrid(body, "adventure", 168, #list, Vector2.new(214, 330))
	grid.CanvasSize = UDim2.fromOffset(0, math.ceil(#list / 4) * 348 + 24)
	for i, c in list do
		local a = Trail.abilityOf(c.species)
		local col = TrailRun.COLORS[a]
		local card, art = UI.productCard(grid, {
			color = col:Lerp(Color3.fromRGB(50, 44, 86), 0.45),
			title = c.species,
			sub = T("rarity_" .. c.rarity),
			subColor = rarityColor(c.rarity),
			artHeight = 112,
			z = 12,
			name = "Run" .. i,
		})
		card.LayoutOrder = i
		viewport(art, c.species, false, UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3), 14)
		label(card, T("trail_ability_" .. a), UDim2.new(1, -12, 0, 26), UDim2.fromOffset(6, 190), { max = 24, font = UI.TITLE, color = col, z = 14 })
		label(card, T("trail_desc_" .. a), UDim2.new(1, -16, 0, 40), UDim2.fromOffset(8, 216), { max = 16, wrap = true, z = 14 })
		cardButton(card, {
			text = T("trail_run"),
			color = GREEN,
			max = 26,
			onClick = function()
				Panels.close()
				task.spawn(TrailRun.start, c.species)
			end,
		})
	end
end

local OPENERS = {
	lab = lab,
	sanctuary = sanctuary,
	gym = gym,
	portal = portal,
	bestiary = bestiary,
	odds = odds,
	settings = settings,
	quests = quests,
	style = style,
	adventure = trail,
	dev = dev,
}
local LIVE = { lab = true, sanctuary = true, gym = true, portal = true, quests = true, dev = true, adventure = true }

function Panels.open(name: string)
	local fn = OPENERS[name]
	if fn then
		fn()
	end
end

function Panels.init(parent: Frame)
	canvas = parent
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, s in spinning do
			local h = (s.model:GetAttribute("Height") :: number?) or 3
			local size = s.model:GetExtentsSize()
			local r = math.max(size.X, size.Y, size.Z) * 1.45 + 1
			local c = Vector3.new(0, h * 0.5, 0)
			s.cam.CFrame = CFrame.lookAt(c + Vector3.new(math.sin(t * 0.8) * r, h * 0.35, math.cos(t * 0.8) * r), c)
		end
	end)
	Hud.callbacks.open = function(name: string)
		if currentName == name then
			Panels.close()
			return
		end
		Panels.open(name)
	end
	-- windows that show prices and levels redraw when the server sends a new profile
	State.onChanged(function(_, partial)
		if not partial and currentName and LIVE[currentName] then
			Panels.open(currentName)
		end
	end)
	Loc.onChanged(function()
		if currentName and OPENERS[currentName] then
			Panels.open(currentName)
		end
	end)
end

function Panels.isOpen(): boolean
	return current ~= nil
end

function Panels.currentName(): string?
	return currentName
end

return Panels

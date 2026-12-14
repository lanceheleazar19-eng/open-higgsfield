-- Windows: Bestiary, Upgrades, Odds, Settings and the Studio-only test panel.

local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Odds = require(Shared.Odds)
local Loc = require(Shared.Localization)
local Net = require(Shared.Net)

local Creatures = require(script.Parent.Creatures)
local Hud = require(script.Parent.Hud)
local UI = require(script.Parent.UI)
local State = require(script.Parent.State)

local T = Loc.T
local Panels = {}

local canvas: Frame
local current: GuiObject? = nil
local currentName: string? = nil
local spinning: { { vp: ViewportFrame, model: Model, cam: Camera } } = {}

function Panels.close()
	if current then
		current:Destroy()
	end
	current, currentName = nil, nil
	table.clear(spinning)
end

local function openWindow(name: string, titleKey: string, size: Vector2)
	Panels.close()
	local w, body, title = UI.window(canvas, T(titleKey), size, Panels.close)
	current, currentName = w, name
	return w, body, title
end

-- ---------------------------------------------------------------- Bestiary
local function viewport(parent: GuiObject, species: string, discovered: boolean, size: UDim2, pos: UDim2)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = size
	vp.Position = pos
	vp.ZIndex = 13
	vp.Ambient = Color3.fromRGB(170, 170, 190)
	vp.LightColor = Color3.fromRGB(255, 250, 240)
	vp.LightDirection = Vector3.new(-1, -1.5, -1)
	vp.Parent = parent
	local model = Creatures.build(species, 1)
	if not discovered then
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

local function bestiary()
	local _, body = openWindow("bestiary", "bestiary_title", Vector2.new(980, 600))
	local p = State.profile or {}
	local bes = p.bestiary or {}
	local found = 0
	for _ in bes do
		found += 1
	end
	UI.text(body, {
		text = T("bestiary_progress", { n = found, total = #Config.Creatures }) .. "  ·  " .. T("bestiary_hint"),
		size = UDim2.new(1, 0, 0, 30),
		alignX = Enum.TextXAlignment.Left,
		z = 12,
		max = 26,
	})
	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromOffset(0, 40)
	grid.Size = UDim2.new(1, 0, 1, -40)
	grid.ZIndex = 12
	grid.Parent = body
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(176, 226)
	layout.CellPadding = UDim2.fromOffset(12, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for i, def in Config.Creatures do
		local e = bes[def.id]
		local rcolor = UI.rgb(Config.Rarities[Config.RarityIndex[def.rarity]].color)
		local cell = UI.frame(grid, {
			color = if e then Color3.fromRGB(56, 48, 96) else Color3.fromRGB(34, 30, 56),
			radius = 18,
			strokeSize = 3,
			strokeColor = if e then rcolor else Color3.fromRGB(70, 70, 90),
			z = 12,
		})
		cell.LayoutOrder = i
		viewport(cell, def.id, e ~= nil, UDim2.new(1, -10, 0, 130), UDim2.fromOffset(5, 4))
		UI.text(cell, {
			text = if e then def.id else T("undiscovered"),
			font = UI.TITLE,
			size = UDim2.new(1, -12, 0, 30),
			pos = UDim2.fromOffset(6, 136),
			z = 13,
			max = 26,
		})
		UI.text(cell, {
			text = Config.Rarities[Config.RarityIndex[def.rarity]].shape .. " " .. T("rarity_" .. def.rarity),
			size = UDim2.new(1, -12, 0, 22),
			pos = UDim2.fromOffset(6, 166),
			color = rcolor,
			z = 13,
			max = 20,
		})
		local info = if e
			then T("bestiary_found", { n = e.count }) .. " · " .. T("bestiary_best", { v = Loc.decimal(e.bestMetres, 1) })
			else T("one_in", { n = Loc.group(math.floor(1 / (Odds.rarityTable(1)[def.rarity] / #Config.CreaturesByRarity[def.rarity]) + 0.5)) })
		UI.text(cell, {
			text = info,
			size = UDim2.new(1, -12, 0, 20),
			pos = UDim2.fromOffset(6, 192),
			z = 13,
			max = 16,
		})
		if e then
			local tip = Instance.new("TextButton")
			tip.BackgroundTransparency = 1
			tip.Text = ""
			tip.Size = UDim2.fromScale(1, 1)
			tip.ZIndex = 14
			tip.Parent = cell
			tip.Activated:Connect(function()
				local muts = {}
				for k in e.mutations or {} do
					table.insert(muts, T("mut_" .. k))
				end
				local sizes = {}
				for k in e.sizes or {} do
					table.insert(sizes, T("size_" .. k))
				end
				Hud.toast(T("lore_" .. def.id), 4)
				task.delay(0.05, function()
					Hud.banner(def.id, rcolor, 1.2)
				end)
				if #sizes > 0 or #muts > 0 then
					task.delay(4, function()
						Hud.toast(T("bestiary_sizes") .. ": " .. table.concat(sizes, ", ") .. (if #muts > 0 then "  ·  " .. T("bestiary_mutations") .. ": " .. table.concat(muts, ", ") else ""), 4)
					end)
				end
			end)
		end
	end
end

-- ---------------------------------------------------------------- Upgrades
local function upgrades()
	local _, body = openWindow("upgrades", "upgrades_title", Vector2.new(820, 470))
	local p = State.profile or {}
	local lv = p.upgrades or { Motor = 1, Tuner = 1, Stabilizer = 1 }
	local icons = { Motor = "🚀", Tuner = "🍀", Stabilizer = "🎯" }
	for i, u in Config.Upgrades do
		local level = lv[u.id]
		local card = UI.frame(body, {
			size = UDim2.new(1 / 3, -12, 1, -10),
			pos = UDim2.new((i - 1) / 3, 6, 0, 4),
			color = Color3.fromRGB(56, 48, 96),
			radius = 20,
			z = 12,
		})
		UI.text(card, { text = icons[u.id], size = UDim2.new(1, 0, 0, 70), pos = UDim2.fromOffset(0, 8), z = 13, max = 64, stroke = false })
		UI.text(card, { text = T("upg_" .. u.id), font = UI.TITLE, size = UDim2.new(1, -16, 0, 40), pos = UDim2.fromOffset(8, 82), z = 13, max = 34 })
		UI.text(card, { text = T("level", { n = level }), size = UDim2.new(1, -16, 0, 28), pos = UDim2.fromOffset(8, 124), color = UI.GOLD, z = 13, max = 26 })
		local a, b
		if u.id == "Motor" then
			a, b = Loc.group(Formulas.motorMax(level)), Loc.group(Formulas.motorMax(level + 1))
		elseif u.id == "Tuner" then
			a, b = Loc.decimal(Formulas.tunerLuck(level), 2), Loc.decimal(Formulas.tunerLuck(level + 1), 2)
		else
			a, b = Loc.decimal(Formulas.sweetWidth(level) * 100, 1), Loc.decimal(Formulas.sweetWidth(level + 1) * 100, 1)
		end
		UI.text(card, { text = T("upg_" .. u.id .. "_desc", { a = a, b = b }), size = UDim2.new(1, -20, 0, 64), pos = UDim2.fromOffset(10, 160), z = 13, max = 22 })
		local maxed = level >= u.maxLevel
		local cost = if maxed then 0 else Formulas.upgradeCost(u.id, level)
		local can = not maxed and (p.ether or 0) >= cost
		UI.button(card, {
			text = if maxed then T("maxed") else T("buy", { cost = Loc.short(cost) }),
			size = UDim2.new(1, -28, 0, 64),
			pos = UDim2.new(0.5, 0, 1, -14),
			anchor = Vector2.new(0.5, 1),
			color = if can then Color3.fromRGB(70, 210, 100) else Color3.fromRGB(110, 110, 130),
			font = UI.TITLE,
			z = 13,
			onClick = function()
				if maxed then
					return
				end
				local ok = Net.get("BuyUpgrade"):InvokeServer(u.id)
				if not ok then
					Hud.toast(T("not_enough"))
				end
				task.wait(0.1)
				if currentName == "upgrades" then
					upgrades()
				end
			end,
		})
	end
end

-- ---------------------------------------------------------------- Odds
local function odds()
	local _, body = openWindow("odds", "odds_title", Vector2.new(860, 520))
	local p = State.profile or {}
	local lv = p.upgrades or { Tuner = 1 }
	local base = Formulas.tunerLuck(lv.Tuner) * Formulas.streakMult(p.streak or 0)
	UI.text(body, { text = T("odds_rule"), size = UDim2.new(1, 0, 0, 30), alignX = Enum.TextXAlignment.Left, z = 12, max = 26, color = UI.GOLD })
	UI.text(body, { text = T("odds_luck", { v = Loc.decimal(base, 2) }), size = UDim2.new(1, 0, 0, 40), pos = UDim2.fromOffset(0, 32), alignX = Enum.TextXAlignment.Left, z = 12, max = 18 })
	-- table: rarities x zones
	local cols = { "" }
	for _, z in Config.Dimension.zones do
		table.insert(cols, T("zone_" .. z.id))
	end
	local colW = 1 / #cols
	for ci, txt in cols do
		UI.text(body, { text = txt, size = UDim2.new(colW, -4, 0, 44), pos = UDim2.new((ci - 1) * colW, 0, 0, 80), z = 12, max = 18 })
	end
	for ri = #Config.Rarities, 1, -1 do
		local r = Config.Rarities[ri]
		local row = #Config.Rarities - ri
		local y = 128 + row * 50
		UI.text(body, {
			text = r.shape .. " " .. T("rarity_" .. r.id),
			size = UDim2.new(colW, -4, 0, 40),
			pos = UDim2.new(0, 0, 0, y),
			color = UI.rgb(r.color),
			alignX = Enum.TextXAlignment.Left,
			z = 12,
			max = 22,
		})
		for zi, z in Config.Dimension.zones do
			local luck = math.min(base * z.luck, Config.Launch.luckCap)
			local pr = Odds.rarityTable(luck)[r.id]
			UI.text(body, {
				text = T("one_in", { n = Loc.group(math.max(1, math.floor(1 / pr + 0.5))) }),
				size = UDim2.new(colW, -4, 0, 40),
				pos = UDim2.new(zi * colW, 0, 0, y),
				z = 12,
				max = 20,
			})
		end
	end
end

-- ---------------------------------------------------------------- Settings
local function settings()
	local _, body = openWindow("settings", "settings_title", Vector2.new(700, 360))
	local p = State.profile or {}
	local s = p.settings or { lang = "auto", skipRepeats = true }
	UI.text(body, { text = T("settings_language"), size = UDim2.new(1, 0, 0, 36), alignX = Enum.TextXAlignment.Left, z = 12, max = 30 })
	for i, lang in { "auto", "en", "es" } do
		UI.button(body, {
			text = T("lang_" .. lang),
			size = UDim2.new(1 / 3, -12, 0, 64),
			pos = UDim2.new((i - 1) / 3, 6, 0, 44),
			color = if s.lang == lang then UI.BRAND else Color3.fromRGB(90, 90, 110),
			z = 12,
			onClick = function()
				Net.get("SetSetting"):InvokeServer("lang", lang)
				s.lang = lang
				Panels.applyLanguage(lang)
				settings()
			end,
		})
	end
	UI.text(body, { text = T("settings_skip"), size = UDim2.new(0.7, 0, 0, 40), pos = UDim2.fromOffset(0, 150), alignX = Enum.TextXAlignment.Left, z = 12, max = 26 })
	UI.button(body, {
		text = if s.skipRepeats then T("on") else T("off"),
		size = UDim2.fromOffset(150, 56),
		pos = UDim2.new(1, -160, 0, 142),
		color = if s.skipRepeats then Color3.fromRGB(70, 210, 100) else Color3.fromRGB(200, 80, 90),
		z = 12,
		onClick = function()
			s.skipRepeats = not s.skipRepeats
			Net.get("SetSetting"):InvokeServer("skipRepeats", s.skipRepeats)
			settings()
		end,
	})
	UI.text(body, { text = "v" .. Config.Version, size = UDim2.new(1, 0, 0, 24), pos = UDim2.new(0, 0, 1, -24), z = 12, max = 18, color = Color3.fromRGB(170, 170, 190) })
end

-- ---------------------------------------------------------------- Studio test panel
local function dev()
	local _, body = openWindow("dev", "dev_title", Vector2.new(1000, 560))
	local function call(action, arg)
		Net.get("Dev"):InvokeServer(action, arg)
		local suffix = ""
		if type(arg) == "table" then
			local _, v = next(arg)
			suffix = " " .. tostring(v or "")
		end
		Hud.toast("✔ " .. action .. suffix)
	end
	local row = 0
	local function buttons(labelKey: string?, labelText: string?, items: { { any } })
		UI.text(body, {
			text = if labelKey then T(labelKey) else labelText or "",
			size = UDim2.fromOffset(150, 50),
			pos = UDim2.fromOffset(0, row * 62),
			alignX = Enum.TextXAlignment.Left,
			z = 12,
			max = 20,
		})
		for i, it in items do
			UI.button(body, {
				text = it[1],
				size = UDim2.fromOffset(132, 50),
				pos = UDim2.fromOffset(150 + (i - 1) * 138, row * 62),
				color = Color3.fromRGB(90, 80, 140),
				z = 12,
				max = 20,
				onClick = it[2],
			})
		end
		row += 1
	end
	buttons(nil, "Profile", {
		{ T("dev_money"), function() call("money") end },
		{ T("dev_upgrades"), function() call("upgrades") end },
		{ T("dev_reset"), function() call("reset") end },
		{ T("dev_clear"), function() call("clear") end },
	})
	local rar = {}
	for _, r in Config.Rarities do
		table.insert(rar, { T("rarity_" .. r.id), function() call("force", { rarity = r.id }) end })
	end
	buttons("dev_force", nil, rar)
	local sp1, sp2 = {}, {}
	for i, c in Config.Creatures do
		local item = { c.id, function() call("force", { species = c.id }) end }
		table.insert(if i <= 5 then sp1 else sp2, item)
	end
	buttons(nil, "Species", sp1)
	buttons(nil, "", sp2)
	local sizes = { { T("size_Normal"), function() call("force", { size = "Normal" }) end } }
	for i = #Config.Sizes, 1, -1 do
		local s = Config.Sizes[i]
		table.insert(sizes, { T("size_" .. s.id), function() call("force", { size = s.id }) end })
	end
	buttons(nil, "Size", sizes)
	local muts = { { T("mut_None"), function() call("force", { mutation = "None" }) end } }
	for i = #Config.Mutations, 1, -1 do
		local m = Config.Mutations[i]
		table.insert(muts, { T("mut_" .. m.id), function() call("force", { mutation = m.id }) end })
	end
	buttons(nil, "Mutation", muts)
end

-- ---------------------------------------------------------------- language
function Panels.applyLanguage(choice: string)
	local lang = choice
	if choice == "auto" then
		lang = Loc.fromLocaleId(game:GetService("Players").LocalPlayer.LocaleId)
	end
	Loc.set(lang)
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
		if name == "bestiary" then
			bestiary()
		elseif name == "upgrades" then
			upgrades()
		elseif name == "odds" then
			odds()
		elseif name == "settings" then
			settings()
		elseif name == "dev" then
			dev()
		end
	end
	State.onChanged(function(_, partial)
		if not partial and currentName == "upgrades" then
			upgrades()
		end
	end)
end

function Panels.isOpen(): boolean
	return current ~= nil
end

return Panels

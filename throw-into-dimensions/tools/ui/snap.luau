-- Builds the real client UI modules inside the mock environment (tools/ui/env.luau) and writes a
-- layout dump per scene; tools/ui/render_ui.py draws them. Also checks that the interactive HUD
-- elements do not overlap at several screen sizes.
-- usage: lune run tools/ui/snap.luau <outdir> [scene ...]
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")

local Env = require("./env")
Env.loadMetrics("tools/ui/fontmetrics.json")

local out = process.args[1] or "build/ui"
fs.writeDir(out)

local game = Env.game
local Instance = Env.Instance

-- show the icon atlas as if it was uploaded (the preview draws assets/icons/TID_Icons.png)
local IconAtlas = Env.require("src/shared/IconAtlas")
IconAtlas.image = "rbxassetid://TID_ICONS"

local UI = Env.require("src/client/UI")
local State = Env.require("src/client/State")
local Loc = Env.require("src/shared/Localization")
local Config = Env.require("src/shared/Config")

local profile = {
	ether = 1284500, perSec = 3420, strength = 52800, reach = 460, pump = 7, streak = 3,
	tracks = { Power = 12, Range = 8, Stability = 5, Luck = 4 }, target = 380, targetTol = 10,
	creatures = {
		{ uid = "a", species = "Chomplet", rarity = "Common", size = "Normal", mutation = "None", metres = 1.2, income = 12, placed = true },
		{ uid = "b", species = "Ptero-Pip", rarity = "Rare", size = "Big", mutation = "None", metres = 2.8, income = 340, placed = true },
		{ uid = "c", species = "Volcanorex", rarity = "Legendary", size = "Normal", mutation = "Aureate", metres = 9.4, income = 24000, placed = true },
		{ uid = "d", species = "Mossback", rarity = "Uncommon", size = "Tiny", mutation = "None", metres = 0.6, income = 30, placed = false },
		{ uid = "e", species = "Trikoko", rarity = "Uncommon", size = "Normal", mutation = "None", metres = 1.9, income = 45, placed = false },
	},
	slots = 6, discovered = {}, quests = {}, settings = {}, level = 1,
	progress = {
		tutorial = { id = "t_reps", step = 3, total = 12, progress = 9, target = 15, done = false, reward = { ether = 150, strength = 1500 } },
		daily = {
			{ id = "d_launches", progress = 15, target = 15, done = true, claimed = false },
			{ id = "d_perfects", progress = 2, target = 6, done = false, claimed = false },
			{ id = "d_reps", progress = 60, target = 60, done = true, claimed = true },
		},
		dailyReward = 400,
		dailyBonusReady = false,
		achievements = { a_dist250 = { progress = 250, target = 250, done = true, claimed = true }, a_dist500 = { progress = 460, target = 500, done = false, claimed = false } },
	},
	records = { bestStreak = 6, bullseyes = 14, bestBullseyeStreak = 3, bestCombo = 22, frenzies = 2, etherEarned = 2400000 },
	bestDistance = 452, perfects = 31, launches = 88,
	trail = { best = 31.24, stars = 2, tokens = { dash = true }, runs = 4 },
}

local function newScreen()
	local gui = UI.screen("HUD", 1)
	return gui, UI.canvas(gui)
end

local scenes = {}

function scenes.hud(lang)
	Loc.set(lang)
	local Hud = Env.require("src/client/Hud")
	local _, canvas = newScreen()
	Hud.build(canvas)
	State.apply(profile)
	Hud.refresh(profile)
	Hud.setQuest("Main quest", "Reach 400 m in one throw", 0.62, "248 / 400 m", false)
	return Hud
end

local function dump(name)
	local d = Env.dump()
	fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", d))
	print("dumped " .. name)
	return d
end

-- overlap check: the union box of each visible top-level HUD block (its visible, non-transparent
-- descendants) must not intersect another block, and must stay on screen.
local function overlaps(d, label)
	local boxes = {}
	local function union(n, box, clip)
		if not n.visible then
			return box
		end
		local solid = (n.bgT or 1) < 0.95 or (n.text and n.text ~= "") or (n.image and n.image ~= "")
		local x0, y0, x1, y1 = n.x, n.y, n.x + n.w, n.y + n.h
		if clip then
			x0, y0, x1, y1 = math.max(x0, clip[1]), math.max(y0, clip[2]), math.min(x1, clip[3]), math.min(y1, clip[4])
		end
		if solid and x1 - x0 > 1 and y1 - y0 > 1 then
			if not box then
				box = { x0 = x0, y0 = y0, x1 = x1, y1 = y1 }
			else
				box.x0, box.y0 = math.min(box.x0, x0), math.min(box.y0, y0)
				box.x1, box.y1 = math.max(box.x1, x1), math.max(box.y1, y1)
			end
		end
		local c2 = clip
		if n.clip then
			c2 = { x0, y0, x1, y1 }
		end
		for _, c in n.kids do
			box = union(c, box, c2)
		end
		return box
	end
	for _, g in d.guis do
		for _, canvas in g.kids do
			local function add(n, prefix)
				if n.visible and n.name ~= "Toasts" then
					if n.name == "TrainingUI" or n.name == "TrailUI" then
						-- a full-screen layer: check each of its groups on its own
						for _, k in n.kids do
							add(k, n.name .. "/")
						end
						return
					end
					local box = union(n, nil)
					if box then
						box.name = prefix .. n.name
						table.insert(boxes, box)
					end
				end
			end
			for _, n in canvas.kids do
				add(n, "")
			end
		end
	end
	local bad = 0
	for i = 1, #boxes do
		local a = boxes[i]
		for j = i + 1, #boxes do
			local b = boxes[j]
			local ox = math.min(a.x1, b.x1) - math.max(a.x0, b.x0)
			local oy = math.min(a.y1, b.y1) - math.max(a.y0, b.y0)
			if ox > 2 and oy > 2 then
				bad += 1
				print(string.format("  overlap [%s] %s <-> %s (%dx%d) a=(%d,%d,%d,%d) b=(%d,%d,%d,%d)", label, a.name, b.name, ox, oy, a.x0, a.y0, a.x1, a.y1, b.x0, b.y0, b.x1, b.y1))
			end
		end
		if a.x0 < -1 or a.y0 < -1 or a.x1 > d.w + 1 or a.y1 > d.h + 1 then
			bad += 1
			print(string.format("  offscreen [%s] %s (%d,%d)-(%d,%d)", label, a.name, a.x0, a.y0, a.x1, a.y1))
		end
	end
	return bad
end

local Color3 = require("@lune/roblox").Color3
local which = { table.unpack(process.args, 2) }
if #which == 0 then
	which = { "hud", "hud:ready", "hud:charge", "hud:flight", "hud:training" }
end
local Hud = scenes.hud("en")
local Training = Env.require("src/client/Training")
Training.init(Hud.canvas())
local TrailRun = Env.require("src/client/TrailRun")
TrailRun.init(Hud.canvas())
local total = 0
for _, s in which do
	local _, mode = string.match(s, "^([%w_]+):?([%w_]*)$")
	local sizes = { { 1280, 720, "pc" }, { 1920, 1080, "fhd" }, { 844, 390, "phone" }, { 1024, 768, "tablet" } }
	for _, sz in sizes do
		Env.setInput(sz[3] == "phone" or sz[3] == "tablet")
		Env.setViewport(sz[1], sz[2])
		Hud.setBarVisible(false)
		Hud.setFlightMode(false)
		Hud.setTrainingMode(false)
		Hud.setReadyMode(false)
		Training.preview(mode == "training")
		UI.isTouch = sz[3] == "phone" or sz[3] == "tablet"
		TrailRun.preview(mode == "trail" or mode == "trailend", mode == "trailend")
		UI.isTouch = false
		Hud.setHidden(mode == "trail" or mode == "trailend")
		if mode == "ready" then
			Hud.setReadyMode(true)
		elseif mode == "charge" then
			Hud.setReadyMode(true)
			Hud.setBarVisible(true)
			Hud.setSweet(0.78, 0.1)
			Hud.setNeedle(0.64, false)
		elseif mode == "flight" then
			Hud.setReadyMode(true)
			Hud.setFlightMode(true)
			Hud.setLuckMult(16.9)
			Hud.setZone("Crystal Shallows", Color3.fromRGB(80, 200, 255))
			Hud.setDistance(312)
			Hud.setSpeed(184)
		elseif mode == "training" then
			Hud.setTrainingMode(true)
		end
		local d = dump((s:gsub(":", "_")) .. "_" .. sz[3])
		total += overlaps(d, s .. "@" .. sz[3])
	end
end
Training.preview(false)
TrailRun.preview(false)
print("overlap issues: " .. total)
_ = game
_ = Instance
_ = Config

-- ---------------------------------------------------------------- windows
local panelsArg = os.getenv and nil
local Panels = Env.require("src/client/Panels")
Panels.init(Hud.canvas())
Env.setInput(false)
Env.setViewport(1280, 720)
for _, name in { "lab", "gym", "sanctuary", "quests", "bestiary", "style", "portal", "settings", "odds", "adventure" } do
	local ok, err = pcall(Panels.open, name)
	if ok then
		dump("panel_" .. name)
	else
		print("panel " .. name .. " failed: " .. tostring(err))
	end
	Env.immediateDelay = true
	Panels.close()
	Env.immediateDelay = false
end
_ = panelsArg

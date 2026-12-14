-- Training Zone client (GDD 8.1): a prompt on every station, the rhythm ring, reps sent with the
-- server clock, "+X 💪" pops, combo counter and the flex celebration. The server judges every rep.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Loc = require(Shared.Localization)
local Net = require(Shared.Net)

local UI = require(script.Parent.UI)
local Hud = require(script.Parent.Hud)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local CameraRig = require(script.Parent.CameraRig)
local WorldFx = require(script.Parent.WorldFx)

local T = Loc.T
local TR = Config.Training
local player = Players.LocalPlayer

local Training = {}
Training.active = false

local canvas: Frame
local session: any = nil
local gui: any = {}
local prompts: { ProximityPrompt } = {}

local QUALITY_COLOR = {
	perfect = Color3.fromRGB(255, 214, 60),
	good = Color3.fromRGB(120, 255, 140),
	miss = Color3.fromRGB(255, 120, 120),
}

-- ---------------------------------------------------------------- UI
local function buildUI()
	local root = Instance.new("Frame")
	root.Name = "TrainingUI"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(520, 330)
	root.Position = UDim2.new(0.5, 0, 1, -20)
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Visible = false
	root.Parent = canvas
	gui.root = root

	-- target ring (fixed) and closing ring (shrinks from big to the target once per second)
	local ringBox = Instance.new("Frame")
	ringBox.BackgroundTransparency = 1
	ringBox.Size = UDim2.fromOffset(200, 200)
	ringBox.Position = UDim2.new(0.5, 0, 0, 0)
	ringBox.AnchorPoint = Vector2.new(0.5, 0)
	ringBox.Parent = root
	local function ring(size: number, thick: number, color: Color3, z: number)
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromOffset(size, size)
		f.ZIndex = z
		UI.corner(f, 1000)
		local s = UI.stroke(f, thick, color, Enum.ApplyStrokeMode.Border)
		f.Parent = ringBox
		return f, s
	end
	gui.target, gui.targetStroke = ring(110, 10, Color3.fromRGB(255, 214, 60), 3)
	gui.closing, gui.closingStroke = ring(200, 6, Color3.new(1, 1, 1), 4)
	local core = UI.button(ringBox, {
		text = "💪",
		size = UDim2.fromOffset(86, 86),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		color = Color3.fromRGB(255, 120, 40),
		radius = 43,
		max = 48,
		z = 5,
	})
	core.Activated:Connect(function()
		Training.rep()
	end)
	gui.core = core

	gui.combo = UI.text(root, {
		text = "",
		size = UDim2.fromOffset(260, 40),
		pos = UDim2.new(1, 0, 0, 30),
		anchor = Vector2.new(1, 0),
		font = UI.TITLE,
		color = UI.GOLD,
		max = 34,
	})
	gui.quality = UI.text(root, {
		text = "",
		size = UDim2.fromOffset(260, 40),
		pos = UDim2.new(0, 0, 0, 30),
		font = UI.TITLE,
		max = 34,
	})
	gui.info = UI.text(root, {
		text = "",
		size = UDim2.new(1, 0, 0, 26),
		pos = UDim2.fromOffset(0, 206),
		max = 22,
	})
	gui.hint = UI.text(root, {
		text = "",
		size = UDim2.new(1, 0, 0, 24),
		pos = UDim2.fromOffset(0, 234),
		color = Color3.fromRGB(200, 200, 220),
		max = 20,
	})
	local exit, exitLabel = UI.button(root, {
		size = UDim2.fromOffset(180, 50),
		pos = UDim2.new(0.5, 0, 1, 0),
		anchor = Vector2.new(0.5, 1),
		color = Color3.fromRGB(220, 70, 80),
		max = 26,
		onClick = function()
			Training.stop()
		end,
	})
	gui.exitLabel = exitLabel
	gui.exit = exit
end

local function popGain(text: string, color: Color3)
	local l = UI.text(canvas, {
		text = text,
		size = UDim2.fromOffset(300, 54),
		pos = UDim2.new(0.5, math.random(-120, 120), 0.5, math.random(-40, 20)),
		anchor = Vector2.new(0.5, 0.5),
		font = UI.TITLE,
		color = color,
		max = 46,
		z = 30,
	})
	UI.pop(l, 0.5)
	UI.tween(l, 0.9, { Position = l.Position - UDim2.fromOffset(0, 90), TextTransparency = 1 })
	task.delay(0.95, function()
		l:Destroy()
	end)
end

local function confetti()
	for _ = 1, 26 do
		local f = UI.frame(canvas, {
			size = UDim2.fromOffset(12, 18),
			pos = UDim2.new(0.5, math.random(-60, 60), 0.55, 0),
			anchor = Vector2.new(0.5, 0.5),
			color = Color3.fromHSV(math.random(), 0.8, 1),
			radius = 3,
			stroke = false,
			z = 29,
		})
		f.Rotation = math.random(0, 360)
		UI.tween(f, 1.1, {
			Position = UDim2.new(0.5, math.random(-420, 420), 0.55, math.random(-320, 80)),
			Rotation = math.random(-720, 720),
			BackgroundTransparency = 1,
		})
		task.delay(1.15, function()
			f:Destroy()
		end)
	end
end

-- ---------------------------------------------------------------- session
local function refreshTexts()
	if not session then
		return
	end
	gui.exitLabel.Text = T("train_exit")
	gui.hint.Text = T("train_hint")
	local p = State.profile or {}
	local pump = math.floor(session.pump or p.pump or 0)
	gui.info.Text = T("train_info", {
		eq = T("eq_" .. session.equipment),
		plates = session.plates or 0,
		pump = pump,
		max = TR.pumpMax,
	})
end

function Training.rep()
	if not session or session.waiting then
		return
	end
	session.waiting = true
	local pressAt = workspace:GetServerTimeNow()
	task.spawn(function()
		local r = Net.get("Train"):InvokeServer("rep", pressAt)
		if session then
			session.waiting = false
		end
		if not r or not session then
			return
		end
		session.pump = r.pump
		Hud.setPump(r.pump)
		local color = QUALITY_COLOR[r.quality] or Color3.new(1, 1, 1)
		popGain("+" .. Loc.short(r.gain) .. " 💪", color)
		gui.quality.Text = T("rep_" .. r.quality)
		gui.quality.TextColor3 = color
		UI.pop(gui.quality, 0.6)
		UI.pop(gui.core, 0.8)
		gui.combo.Text = if r.combo > 1 then T("combo", { n = r.combo }) else ""
		if r.quality == "perfect" then
			Sfx.play("ping", 1 + math.min(r.combo, 10) * 0.05, 0.5)
		else
			Sfx.play("whoosh", 1.4, 0.3)
		end
		if not r.pumped then
			Hud.toast(T("train_tired"), 1.6, Color3.fromRGB(120, 60, 70))
		end
		if r.flex then
			confetti()
			Hud.banner(T("flex", { n = r.combo }), UI.GOLD, 1.4)
			Sfx.play("boom", 1.3, 0.5)
		end
		local before = math.floor(r.reachBefore / 10)
		local after = math.floor(r.reach / 10)
		if after > before then
			Hud.toast(T("reach_up", { v = Loc.group(math.floor(r.reach)) }), 2.2, Color3.fromRGB(60, 120, 60))
		end
		local prof = State.profile
		if prof then
			prof.strength = r.strength
			prof.reach = r.reach
			prof.pump = r.pump
			Hud.refresh(prof)
		end
		refreshTexts()
	end)
end

function Training.stop()
	if not session then
		return
	end
	session = nil
	Training.active = false
	gui.root.Visible = false
	Hud.setTrainingMode(false)
	CameraRig.reset()
	task.spawn(function()
		Net.get("Train"):InvokeServer("stop")
	end)
end

local function begin(stationName: string, station: BasePart)
	if session or State.busy then
		return
	end
	local r = Net.get("Train"):InvokeServer("start", stationName)
	if not r then
		return
	end
	if r.error then
		local eq = Config.EquipmentById[r.equipment or ""]
		Hud.toast(T(r.error, {
			eq = if eq then T("eq_" .. eq.id) else "",
			cost = if eq then Loc.short(eq.cost) else "",
			dim = if eq then T("dim_" .. Config.Dimensions[eq.dim].id) else "",
		}), 2.6)
		if r.error == "train_buy_first" then
			Hud.callbacks.open("gym")
		end
		return
	end
	session = { t0 = r.t0, equipment = r.equipment, plates = r.plates, pump = r.pump, station = station }
	Training.active = true
	Hud.setTrainingMode(true)
	gui.root.Visible = true
	gui.combo.Text = ""
	gui.quality.Text = T("train_ready")
	gui.quality.TextColor3 = Color3.new(1, 1, 1)
	refreshTexts()
	-- side camera so you see your avatar lift
	local cf = station.CFrame
	local pos = cf.Position + cf.RightVector * 13 + Vector3.new(0, 7, 0) - cf.LookVector * 3
	CameraRig.fixed(CFrame.lookAt(pos, cf.Position + Vector3.new(0, 5, 0)))
end

local function setupPrompts()
	local markers = WorldFx.markers
	if not markers then
		return
	end
	for _, m in markers:GetChildren() do
		local eqId = m:GetAttribute("equipment")
		if m:IsA("BasePart") and eqId then
			local a = Instance.new("Attachment")
			a.Position = Vector3.new(0, 4.5, 0)
			a.Parent = m
			local pr = Instance.new("ProximityPrompt")
			pr.KeyboardKeyCode = Enum.KeyCode.E
			pr.HoldDuration = 0
			pr.MaxActivationDistance = 9
			pr.RequiresLineOfSight = false
			pr.ObjectText = T("eq_" .. eqId)
			pr.ActionText = T("train_action")
			pr:SetAttribute("Equipment", eqId)
			pr.Parent = a
			pr.Triggered:Connect(function()
				begin(m.Name, m :: BasePart)
			end)
			table.insert(prompts, pr)
		end
	end
end

function Training.init(parent: Frame)
	canvas = parent
	buildUI()
	setupPrompts()
	Loc.onChanged(function()
		for _, pr in prompts do
			pr.ObjectText = T("eq_" .. pr:GetAttribute("Equipment"))
			pr.ActionText = T("train_action")
		end
		refreshTexts()
	end)
	-- Space / click / tap = one rep; jumping or the exit button leaves the station
	UserInputService.InputBegan:Connect(function(input, processed)
		if not session or UserInputService:GetFocusedTextBox() then
			return
		end
		local key = input.KeyCode
		local click = input.UserInputType == Enum.UserInputType.MouseButton1 and not processed
		if key == Enum.KeyCode.Space or key == Enum.KeyCode.ButtonA or key == Enum.KeyCode.ButtonR2 or click then
			Training.rep()
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.ButtonB then
			Training.stop()
		end
	end)
	-- the closing ring follows the server clock: it meets the gold ring exactly at each judged beat
	RunService.RenderStepped:Connect(function()
		if not session then
			return
		end
		local since = workspace:GetServerTimeNow() - session.t0
		local u = (since % TR.period) / TR.period -- 0 -> 1, the beat is at 1 (== 0)
		local size = 110 + (1 - u) * 90
		gui.closing.Size = UDim2.fromOffset(size, size)
		local err = math.min(u, 1 - u) * TR.period
		local col = if err <= TR.perfectWindow then QUALITY_COLOR.perfect elseif err <= TR.goodWindow then QUALITY_COLOR.good else Color3.new(1, 1, 1)
		gui.closingStroke.Color = col
		gui.targetStroke.Transparency = if err <= TR.perfectWindow then 0 else 0.35
	end)
	player.CharacterAdded:Connect(function()
		if session then
			session = nil
			Training.active = false
			gui.root.Visible = false
			Hud.setTrainingMode(false)
		end
	end)
end

return Training

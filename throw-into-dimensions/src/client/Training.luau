-- Training Zone client (GDD 8.1, v0.3 feel): a prompt on every station, the rhythm ring, reps sent
-- with the server clock. v0.3: combo tiers with a visible strength multiplier and progress to the next
-- tier, FRENZY (×3, gold screen, fast music), AUTO training for relaxed play (×0.4, never resets the
-- combo), a Power Challenge every 25 reps (3 s of frantic taps), energy bursts on the avatar, "+X"
-- flying into the Strength counter, and an identity colour and sound per equipment.
-- The server judges every rep, the challenge taps and the auto rate.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Loc = require(Shared.Localization)
local Net = require(Shared.Net)

local UI = require(script.Parent.UI)
local Hud = require(script.Parent.Hud)
local Audio = require(script.Parent.Audio)
local State = require(script.Parent.State)
local CameraRig = require(script.Parent.CameraRig)
local trainingCamera: (BasePart) -> CFrame
local WorldFx = require(script.Parent.WorldFx)

local T = Loc.T
local TR = Config.Training
local player = Players.LocalPlayer

local Training = {}
Training.active = false
Training.frenzy = false

-- identity per equipment: button colour, burst colour, rep pitch
local EQ_STYLE = {
	PullupBar = { color = Color3.fromRGB(255, 120, 40), burst = Color3.fromRGB(255, 190, 90), pitch = 1, icon = "💪" },
	BoneKettlebell = { color = Color3.fromRGB(230, 220, 190), burst = Color3.fromRGB(160, 255, 120), pitch = 0.85, icon = "🦴" },
	AnchorHoist = { color = Color3.fromRGB(60, 150, 230), burst = Color3.fromRGB(120, 220, 255), pitch = 0.9, icon = "⚓" },
	DragonEggSquat = { color = Color3.fromRGB(200, 50, 50), burst = Color3.fromRGB(255, 120, 60), pitch = 0.75, icon = "🥚" },
	ObeliskPull = { color = Color3.fromRGB(230, 190, 70), burst = Color3.fromRGB(255, 230, 120), pitch = 0.8, icon = "🔺" },
	TitanColumnPress = { color = Color3.fromRGB(235, 235, 245), burst = Color3.fromRGB(200, 230, 255), pitch = 0.7, icon = "🏛" },
	MeteorGravityRing = { color = Color3.fromRGB(150, 70, 255), burst = Color3.fromRGB(220, 140, 255), pitch = 0.65, icon = "☄" },
}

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

	-- strength multiplier and progress to the next combo tier
	gui.mult = UI.text(root, {
		text = "",
		size = UDim2.fromOffset(240, 34),
		pos = UDim2.new(1, 0, 0, 72),
		anchor = Vector2.new(1, 0),
		font = UI.TITLE,
		color = Color3.fromRGB(255, 160, 60),
		max = 28,
	})
	gui.tierBack, gui.tierSet = UI.progress(root, { size = UDim2.fromOffset(200, 22), pos = UDim2.new(1, -20, 0, 110), anchor = Vector2.new(1, 0), color = UI.ORANGE })
	-- AUTO toggle (left)
	local auto, autoLabel = UI.button(root, {
		text = T("train_auto"),
		size = UDim2.fromOffset(120, 46),
		pos = UDim2.new(0, 10, 0, 90),
		color = Color3.fromRGB(80, 80, 110),
		max = 22,
		onClick = function()
			Training.toggleAuto()
		end,
	})
	gui.auto, gui.autoLabel = auto, autoLabel

	-- FRENZY: a pulsing gold frame around the whole screen
	local vig = Instance.new("Frame")
	vig.Name = "FrenzyFrame"
	vig.BackgroundTransparency = 1
	vig.Size = UDim2.fromScale(1, 1)
	vig.Visible = false
	vig.ZIndex = 1
	local vs = Instance.new("UIStroke")
	vs.Thickness = 18
	vs.Color = UI.GOLD
	vs.Transparency = 0.3
	vs.Parent = vig
	vig.Parent = canvas
	gui.vig, gui.vigStroke = vig, vs

	-- Power Challenge overlay
	local ch = Instance.new("Frame")
	ch.BackgroundTransparency = 1
	ch.Size = UDim2.fromScale(1, 1)
	ch.Visible = false
	ch.ZIndex = 35
	ch.Parent = canvas
	gui.ch = ch
	gui.chTitle = UI.text(ch, { text = "", font = UI.TITLE, size = UDim2.fromOffset(900, 80), pos = UDim2.fromScale(0.5, 0.2), anchor = Vector2.new(0.5, 0.5), color = Color3.fromRGB(255, 120, 60), max = 80, strokeSize = 6, z = 36 })
	gui.chSub = UI.text(ch, { text = "", font = UI.TITLE, size = UDim2.fromOffset(800, 40), pos = UDim2.fromScale(0.5, 0.29), anchor = Vector2.new(0.5, 0.5), max = 36, z = 36 })
	gui.chCount = UI.text(ch, { text = "0", font = UI.TITLE, size = UDim2.fromOffset(300, 120), pos = UDim2.fromScale(0.5, 0.42), anchor = Vector2.new(0.5, 0.5), color = UI.GOLD, max = 120, strokeSize = 7, z = 36 })
	gui.chBack, gui.chSet = UI.progress(ch, { size = UDim2.fromOffset(420, 30), pos = UDim2.fromScale(0.5, 0.52), anchor = Vector2.new(0.5, 0.5), color = Color3.fromRGB(255, 120, 60), z = 36 })
end

local function comboMult(combo: number): (number, number?, number?)
	local mult, nextAt, nextMult = 1, nil, nil
	for i, tier in TR.comboTiers do
		if combo >= tier.at then
			mult = tier.mult
			local nx = TR.comboTiers[i + 1]
			nextAt, nextMult = if nx then nx.at else nil, if nx then nx.mult else nil
		end
	end
	return mult, nextAt, nextMult
end

local function prevTierAt(combo: number): number
	local at = 0
	for _, tier in TR.comboTiers do
		if combo >= tier.at then
			at = tier.at
		end
	end
	return at
end

local function fmtMult(v: number): string
	return Loc.decimal(v, if v % 1 == 0 then 0 else 1)
end

local function showMult(combo: number)
	local mult, nextAt, nextMult = comboMult(combo)
	gui.mult.Text = T("train_mult", { v = fmtMult(mult) })
	gui.mult.TextColor3 = if mult >= 3 then UI.GOLD elseif mult >= 2 then Color3.fromRGB(255, 120, 60) else Color3.fromRGB(255, 190, 120)
	if nextAt and nextMult then
		local from = prevTierAt(combo)
		gui.tierSet((combo - from) / (nextAt - from), T("train_next", { v = fmtMult(nextMult), n = nextAt }))
	else
		gui.tierSet(1, T("frenzy_on"))
	end
end

-- energy burst at the avatar: a ring at the feet and sparks, bigger with the combo
local function avatarBurst(color: Color3, size: number)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local r = Instance.new("Part")
	r.Shape = Enum.PartType.Cylinder
	r.Anchored, r.CanCollide, r.CanQuery, r.CastShadow = true, false, false, false
	r.Material = Enum.Material.Neon
	r.Color = color
	r.Transparency = 0.2
	r.Size = Vector3.new(0.2, 2, 2)
	r.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
	r.Parent = workspace
	UI.tween(r, 0.45, { Size = Vector3.new(0.1, size, size), Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.3, 0.7)
	pe.Speed = NumberRange.new(6, 14)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new(0.35, 0)
	pe.Parent = r
	pe:Emit(math.floor(size))
	task.delay(0.8, function()
		r:Destroy()
	end)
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

local function setFrenzy(on: boolean)
	if Training.frenzy == on then
		return
	end
	Training.frenzy = on
	gui.vig.Visible = on
	if on then
		Audio.play("frenzy")
		Hud.banner(T("frenzy_on"), UI.GOLD, 1.6)
		Hud.toast(T("frenzy_hint"), 2.5, Color3.fromRGB(120, 85, 10))
		CameraRig.kick(80)
		avatarBurst(UI.GOLD, 26)
	end
end

local function startChallenge()
	if not session then
		return
	end
	local my = { taps = 0, t0 = os.clock() }
	session.challenge = my
	gui.ch.Visible = true
	gui.chTitle.Text = T("challenge_title")
	gui.chSub.Text = T("challenge_tap")
	gui.chCount.Text = "0"
	UI.pop(gui.chTitle, 1.8)
	Audio.play("challenge")
	CameraRig.shake(0.5, 0.3)
	task.spawn(function()
		while session and session.challenge == my and os.clock() - my.t0 < TR.challengeSeconds do
			local left = TR.challengeSeconds - (os.clock() - my.t0)
			gui.chSet(left / TR.challengeSeconds, string.format("%.1f s", left))
			RunService.RenderStepped:Wait()
		end
		if not session or session.challenge ~= my then
			gui.ch.Visible = false
			return
		end
		session.challenge = nil
		local r = Net.get("Train"):InvokeServer("challenge", my.taps)
		gui.ch.Visible = false
		if r then
			Hud.banner(T("challenge_result", { n = r.taps, v = Loc.short(r.gain) }), Color3.fromRGB(255, 160, 60), 1.6)
			Audio.play("flex")
			local c = canvas.AbsoluteSize / math.max(UI.scale, 0.01)
			UI.fly(canvas, "+" .. Loc.short(r.gain) .. " 💪", Vector2.new(c.X / 2, c.Y * 0.45), Hud.strengthTarget(), UI.ORANGE, 56)
			avatarBurst(Color3.fromRGB(255, 140, 50), 30)
			local prof = State.profile
			if prof then
				prof.strength = r.strength
				prof.reach = r.reach
				Hud.refresh(prof)
			end
		end
	end)
end

function Training.rep(auto: boolean?)
	if not session then
		return
	end
	if session.challenge then
		-- every press counts during the Power Challenge
		session.challenge.taps += 1
		gui.chCount.Text = tostring(session.challenge.taps)
		UI.punch(gui.chCount, 0.15)
		Audio.play("rep_good", { pitch = 1 + math.min(session.challenge.taps, 30) * 0.02, volume = 0.5 })
		return
	end
	if session.waiting then
		return
	end
	if not auto then
		session.lastManual = os.clock()
	end
	session.waiting = true
	local pressAt = workspace:GetServerTimeNow()
	task.spawn(function()
		local r = Net.get("Train"):InvokeServer(if auto then "auto" else "rep", pressAt)
		if session then
			session.waiting = false
		end
		if not r or not session then
			return
		end
		session.pump = r.pump
		Hud.setPump(r.pump)
		local style = EQ_STYLE[session.equipment] or EQ_STYLE.PullupBar
		local color = QUALITY_COLOR[r.quality] or Color3.new(1, 1, 1)
		local prevCombo = session.combo or 0
		session.combo = if r.auto then prevCombo else r.combo
		local text = "+" .. Loc.short(r.gain) .. " 💪"
		if r.auto then
			popGain(text, Color3.fromRGB(200, 200, 220))
			Audio.play("rep_good", { pitch = style.pitch * 0.9, volume = 0.35 })
		else
			-- the gain flies into the Strength counter
			local c = canvas.AbsoluteSize / math.max(UI.scale, 0.01)
			UI.fly(canvas, text, Vector2.new(c.X / 2 + math.random(-80, 80), c.Y * 0.55), Hud.strengthTarget(), color, if r.quality == "perfect" then 50 else 40)
			gui.quality.Text = T("rep_" .. r.quality)
			gui.quality.TextColor3 = color
			UI.pop(gui.quality, 0.6)
			UI.pop(gui.core, 0.8)
			if r.quality == "perfect" then
				Audio.play("rep_perfect", { pitch = style.pitch * (1 + math.min(r.combo, 30) * 0.012) })
				avatarBurst(style.burst, 8 + math.min(r.combo, 30) * 0.4)
			elseif r.quality == "good" then
				Audio.play("rep_good", { pitch = style.pitch })
				avatarBurst(style.burst, 6)
			else
				Audio.play("rep_miss")
				if prevCombo >= 5 then
					Hud.banner(T("combo_lost"), QUALITY_COLOR.miss, 0.8)
				end
			end
			-- combo tier reached: a bigger shockwave and a sound
			local before = comboMult(prevCombo)
			local after = comboMult(r.combo)
			if after > before then
				Audio.play("combo_up", { pitch = 0.9 + after * 0.1 })
				avatarBurst(Color3.fromRGB(255, 160, 60), 18 + after * 4)
				UI.punch(gui.mult, 0.5)
				CameraRig.shake(0.4, 0.25)
			elseif r.combo > 0 and r.combo % 5 == 0 then
				avatarBurst(style.burst, 16)
			end
			setFrenzy(r.combo >= TR.frenzyAt)
		end
		gui.combo.Text = if session.combo > 1 then T("combo", { n = session.combo }) else ""
		showMult(session.combo)
		if not r.pumped then
			Hud.toast(T("train_tired"), 1.6, Color3.fromRGB(120, 60, 70))
		end
		if r.flex then
			confetti()
			Hud.banner(T("flex", { n = r.combo }), UI.GOLD, 1.4)
			Audio.play("flex")
		end
		if r.challenge then
			startChallenge()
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
	setFrenzy(false)
	gui.ch.Visible = false
	gui.root.Visible = false
	Hud.setTrainingMode(false)
	CameraRig.reset()
	task.spawn(function()
		Net.get("Train"):InvokeServer("stop")
	end)
end

trainingCamera = function(station: BasePart): CFrame
	local cf = station.CFrame
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local focus = if root then root.Position - Vector3.new(0, 0.4, 0) else cf.Position + Vector3.new(0, 3, 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, station }
	local candidates = {
		{ 0.55, 0.85 }, { -0.55, 0.85 }, { 0, 1 }, { 0.95, 0.3 }, { -0.95, 0.3 }, -- (right, front) mix
	}
	local best: CFrame? = nil
	for _, k in candidates do
		local dir = (cf.RightVector * k[1] + cf.LookVector * k[2]).Unit
		local pos = focus + dir * 15 + Vector3.new(0, 4.5, 0)
		local clear = true
		for _, h in { 2.6, 0, -2.6 } do -- head, waist, feet
			local target = focus + Vector3.new(0, h, 0)
			local hit = workspace:Raycast(pos, target - pos, params)
			if hit and hit.Instance.Transparency < 0.6 then
				clear = false
				break
			end
		end
		local camCF = CFrame.lookAt(pos, focus + Vector3.new(0, 0.6, 0))
		if clear then
			return camCF
		end
		best = best or camCF
	end
	return best :: CFrame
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
	session = { t0 = r.t0, equipment = r.equipment, plates = r.plates, pump = r.pump, station = station, combo = 0, lastManual = os.clock(), auto = false }
	Training.active = true
	Hud.setTrainingMode(true)
	gui.root.Visible = true
	gui.combo.Text = ""
	local style = EQ_STYLE[r.equipment] or EQ_STYLE.PullupBar
	UI.setButtonColor(gui.core, style.color)
	local coreLabel = UI.face(gui.core):FindFirstChild("Label") :: TextLabel?
	if coreLabel then
		coreLabel.Text = style.icon
	end
	gui.autoLabel.Text = T("train_auto")
	UI.setButtonColor(gui.auto, Color3.fromRGB(80, 80, 110))
	showMult(0)
	Audio.play("plate_on", { pitch = style.pitch })
	gui.quality.Text = T("train_ready")
	gui.quality.TextColor3 = Color3.new(1, 1, 1)
	refreshTexts()
	-- full-body 3/4 camera: try a few angles and keep the first one with a clear view of the
	-- avatar (head and feet), so columns and props never hide the workout
	CameraRig.fixed(trainingCamera(station))
	CameraRig.setFov(56)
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

function Training.toggleAuto()
	if not session then
		return
	end
	session.auto = not session.auto
	gui.autoLabel.Text = if session.auto then T("train_auto_on", { v = Loc.decimal(TR.autoMult, 1) }) else T("train_auto")
	UI.setButtonColor(gui.auto, if session.auto then UI.GREEN else Color3.fromRGB(80, 80, 110))
	Audio.play("ui_tab")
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
		-- AUTO: when you stop pressing, the avatar keeps training slowly on its own
		if session.auto and not session.waiting and not session.challenge and os.clock() - session.lastManual > TR.autoPeriod + 0.3 then
			if os.clock() - (session.lastAuto or 0) >= TR.autoPeriod then
				session.lastAuto = os.clock()
				Training.rep(true)
			end
		end
		if Training.frenzy then
			gui.vigStroke.Transparency = 0.25 + math.sin(os.clock() * 8) * 0.2
			gui.vigStroke.Color = UI.GOLD:Lerp(Color3.fromRGB(255, 120, 40), (math.sin(os.clock() * 4) + 1) / 2)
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
			setFrenzy(false)
			gui.ch.Visible = false
			gui.root.Visible = false
			Hud.setTrainingMode(false)
		end
	end)
end

return Training

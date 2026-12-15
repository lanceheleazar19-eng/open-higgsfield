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
local BodyPose = require(Shared.BodyPose)

local UI = require(script.Parent.UI)
local Hud = require(script.Parent.Hud)
local Audio = require(script.Parent.Audio)
local State = require(script.Parent.State)
local CameraRig = require(script.Parent.CameraRig)
local Poses = require(script.Parent.Poses)
local trainingCamera: (BasePart, CFrame, string) -> CFrame
local WorldFx = require(script.Parent.WorldFx)

local T = Loc.T
local TR = Config.Training
local player = Players.LocalPlayer

local Training = {}
Training.active = false
Training.frenzy = false

-- identity per equipment: button colour, burst colour, rep pitch
local EQ_STYLE = {
	PullupBar = { color = Color3.fromRGB(255, 120, 40), burst = Color3.fromRGB(255, 190, 90), pitch = 1 },
	BoneKettlebell = { color = Color3.fromRGB(230, 220, 190), burst = Color3.fromRGB(160, 255, 120), pitch = 0.85 },
	AnchorHoist = { color = Color3.fromRGB(60, 150, 230), burst = Color3.fromRGB(120, 220, 255), pitch = 0.9 },
	DragonEggSquat = { color = Color3.fromRGB(200, 50, 50), burst = Color3.fromRGB(255, 120, 60), pitch = 0.75 },
	ObeliskPull = { color = Color3.fromRGB(230, 190, 70), burst = Color3.fromRGB(255, 230, 120), pitch = 0.8 },
	TitanColumnPress = { color = Color3.fromRGB(235, 235, 245), burst = Color3.fromRGB(200, 230, 255), pitch = 0.7 },
	MeteorGravityRing = { color = Color3.fromRGB(150, 70, 255), burst = Color3.fromRGB(220, 140, 255), pitch = 0.65 },
}

local canvas: Frame
local session: any = nil
local gui: any = {}
local prompts: { ProximityPrompt } = {}
local setBody: (boolean, CFrame?) -> ()

local QUALITY_COLOR = {
	perfect = Color3.fromRGB(255, 214, 60),
	good = Color3.fromRGB(120, 255, 140),
	miss = Color3.fromRGB(255, 120, 120),
}

-- ---------------------------------------------------------------- UI
local function buildUI()
	local root = Instance.new("Frame")
	root.Name = "TrainingUI"
	-- full-screen layer: the rhythm ring sits bottom right (the right thumb on phones), its readouts
	-- in a column to its left, the station info at the top and Leave top left, so the centre of the
	-- screen stays free for the full-body camera
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Visible = false
	root.Parent = canvas
	gui.root = root

	-- target ring (fixed) and closing ring (shrinks from big to the target once per second)
	local ringBox = Instance.new("Frame")
	ringBox.BackgroundTransparency = 1
	ringBox.Size = UDim2.fromOffset(200, 200)
	ringBox.Position = UDim2.new(1, -28, 1, -28)
	ringBox.AnchorPoint = Vector2.new(1, 1)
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
		text = "",
		size = UDim2.fromOffset(86, 86),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		color = Color3.fromRGB(255, 120, 40),
		radius = 43,
		max = 48,
		z = 5,
	})
	UI.icon(UI.face(core), "strength", { size = UDim2.fromOffset(62, 62), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 9 })
	core.Activated:Connect(function()
		Training.rep()
	end)
	gui.core = core

	local right = Enum.TextXAlignment.Right
	gui.quality = UI.text(root, {
		text = "",
		size = UDim2.fromOffset(240, 40),
		pos = UDim2.new(1, -252, 1, -186),
		anchor = Vector2.new(1, 1),
		font = UI.TITLE,
		alignX = right,
		max = 34,
	})
	gui.combo = UI.text(root, {
		text = "",
		size = UDim2.fromOffset(240, 36),
		pos = UDim2.new(1, -252, 1, -150),
		anchor = Vector2.new(1, 1),
		font = UI.TITLE,
		color = UI.GOLD,
		alignX = right,
		max = 28,
	})
	gui.info = UI.text(root, {
		text = "",
		size = UDim2.new(0.56, 0, 0, 26),
		pos = UDim2.new(0.5, 0, 0, 18),
		anchor = Vector2.new(0.5, 0),
		max = 22,
	})
	gui.hint = UI.text(root, {
		text = "",
		size = UDim2.new(0.56, 0, 0, 24),
		pos = UDim2.new(0.5, 0, 0, 46),
		anchor = Vector2.new(0.5, 0),
		color = Color3.fromRGB(220, 220, 235),
		max = 20,
	})
	local exit, exitLabel = UI.button(root, {
		size = UDim2.fromOffset(170, 50),
		pos = UDim2.fromOffset(24, 24),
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
		size = UDim2.fromOffset(240, 30),
		pos = UDim2.new(1, -252, 1, -118),
		anchor = Vector2.new(1, 1),
		font = UI.TITLE,
		color = Color3.fromRGB(255, 160, 60),
		alignX = right,
		max = 24,
	})
	gui.tierBack, gui.tierSet = UI.progress(root, { size = UDim2.fromOffset(200, 20), pos = UDim2.new(1, -252, 1, -88), anchor = Vector2.new(1, 1), color = UI.ORANGE })
	-- AUTO toggle, under the readouts
	local auto, autoLabel = UI.button(root, {
		text = T("train_auto"),
		size = UDim2.fromOffset(140, 46),
		pos = UDim2.new(1, -252, 1, -28),
		anchor = Vector2.new(1, 1),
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
			UI.fly(canvas, T("reward_strength", { v = Loc.short(r.gain) }), Vector2.new(c.X / 2, c.Y * 0.45), Hud.strengthTarget(), UI.ORANGE, 56)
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
		if os.clock() - (session.lastTapAnim or 0) > 0.3 then
			session.lastTapAnim = os.clock()
			Poses.localRep() -- frantic short reps on the bar
		end
		gui.chCount.Text = tostring(session.challenge.taps)
		UI.punch(gui.chCount, 0.15)
		Audio.play("rep_good", { pitch = 1 + math.min(session.challenge.taps, 30) * 0.02, volume = 0.5 })
		return
	end
	if session.waiting then
		return
	end
	-- the server accepts at most maxRepsPerSecond (auto: one per autoPeriod); a press it would refuse
	-- does nothing here either, so every rep the body plays is a rep that counts
	local gap = if auto then TR.autoPeriod - 0.1 else 1 / TR.maxRepsPerSecond + 0.05
	if os.clock() - (session.lastSent or -math.huge) < gap then
		return
	end
	session.lastSent = os.clock()
	if not auto then
		session.lastManual = os.clock()
	end
	session.waiting = true
	local pressAt = workspace:GetServerTimeNow()
	-- the body starts the rep on the press (manual and AUTO alike); the judgement, the Strength gain
	-- and its sound land when the chin clears the bar (or the bell floats at the top)
	Poses.localRep(pressAt)
	local topAt = os.clock() + Poses.repTop(session.pose)
	local s0 = session
	task.spawn(function()
		local r = Net.get("Train"):InvokeServer(if auto then "auto" else "rep", pressAt)
		if session then
			session.waiting = false
		end
		if not r or session ~= s0 then
			return
		end
		local wait = topAt - os.clock()
		if wait > 0 then
			task.wait(wait)
		end
		if session ~= s0 then
			return
		end
		if (session.plates or 0) > 0 and session.pose == "pullup" then
			-- the plates knock together as the body settles back into the hang
			task.delay(0.45, function()
				if session == s0 then
					Audio.play("plate_on", { volume = 0.2, pitch = 1.45 })
				end
			end)
		end
		session.pump = r.pump
		Hud.setPump(r.pump)
		local style = EQ_STYLE[session.equipment] or EQ_STYLE.PullupBar
		local color = QUALITY_COLOR[r.quality] or Color3.new(1, 1, 1)
		local prevCombo = session.combo or 0
		session.combo = if r.auto then prevCombo else r.combo
		local text = T("reward_strength", { v = Loc.short(r.gain) })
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

-- While training: the station prompts are hidden, movement and jumping are off (Space is the rep
-- key), the Humanoid stops balancing (the root is anchored on the bar or the mat) and Poses plays
-- the body. Leaving restores everything.
local controls: any = nil
local function getControls(): any
	if controls == nil then
		local ok, c = pcall(function()
			local pm = player:WaitForChild("PlayerScripts"):FindFirstChild("PlayerModule")
			return pm and (require(pm) :: any):GetControls()
		end)
		controls = if ok and c then c else false
	end
	return controls or nil
end

setBody = function(on: boolean, hold: CFrame?)
	for _, pr in prompts do
		pr.Enabled = not on
	end
	local c = getControls()
	if c then
		pcall(function()
			if on then
				c:Disable()
			else
				c:Enable()
			end
		end)
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = on
		hum.AutoRotate = not on
	end
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if on and root and hold then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = hold -- the server placed it there too: no pop while that replicates
	end
	if not on then
		Poses.clearLocal()
	end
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
	setBody(false)
	task.spawn(function()
		Net.get("Train"):InvokeServer("stop")
		-- the server has put you back on your feet in front of the station
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and not session then
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

-- Full-body front 3/4 camera: the frame fits the whole body (hands on the bar to the feet) and the
-- first diagonal with a clear view of head, hands, waist and feet wins, so posts, columns and props
-- never hide the workout.
trainingCamera = function(station: BasePart, hold: CFrame, pose: string): CFrame
	local char = player.Character
	local top, bottom
	if pose == "pullup" then
		local bar = BodyPose.barOf(station)
		top = bar.Position.Y + 1.1
		bottom = math.max(BodyPose.floorOf(station), hold.Position.Y - 3.6)
	else
		top = hold.Position.Y + (if pose == "press" then 4.8 else 3.2)
		bottom = BodyPose.floorOf(station)
	end
	local focus = Vector3.new(hold.Position.X, (top + bottom) / 2, hold.Position.Z)
	local half = (top - bottom) / 2 + 1.1
	local dist = math.clamp(half / math.tan(math.rad(28)), 10, 24)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, station, workspace:FindFirstChild("PoseProps") }
	local right, front = hold.RightVector, hold.LookVector
	local targets = {
		Vector3.new(focus.X, top - 0.4, focus.Z),
		focus,
		Vector3.new(focus.X, bottom + 0.5, focus.Z),
		Vector3.new(focus.X, top - 0.9, focus.Z) + right * 1.8,
		Vector3.new(focus.X, top - 0.9, focus.Z) - right * 1.8,
	}
	local function blocked(from: Vector3, to: Vector3): boolean
		local hit = workspace:Raycast(from, to - from, params)
		-- what the hands hold (the bar right at the target) does not count as blocking
		return hit ~= nil and hit.Instance.Transparency < 0.6 and (hit.Position - to).Magnitude > 1.3
	end
	local best: CFrame? = nil
	for _, k in { { 0.62, 0.78 }, { -0.62, 0.78 }, { 0.35, 0.94 }, { -0.35, 0.94 }, { 0.9, 0.42 }, { -0.9, 0.42 }, { 0, 1 } } do
		local dir = (right * k[1] + front * k[2]).Unit
		local pos = focus + dir * dist + Vector3.new(0, dist * 0.16, 0)
		local camCF = CFrame.lookAt(pos, focus)
		best = best or camCF
		local clear = not blocked(focus, pos)
		if clear then
			for _, tgt in targets do
				if blocked(pos, tgt) then
					clear = false
					break
				end
			end
		end
		if clear then
			return camCF
		end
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
	session = { t0 = r.t0, equipment = r.equipment, pose = r.pose or "pullup", plates = r.plates, pump = r.pump, station = station, combo = 0, lastManual = os.clock(), auto = false }
	Training.active = true
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hold = r.hold or (root and root.CFrame) or station.CFrame
	setBody(true, hold)
	Hud.setTrainingMode(true)
	gui.root.Visible = true
	gui.combo.Text = ""
	local style = EQ_STYLE[r.equipment] or EQ_STYLE.PullupBar
	UI.setButtonColor(gui.core, style.color)
	gui.autoLabel.Text = T("train_auto")
	UI.setButtonColor(gui.auto, Color3.fromRGB(80, 80, 110))
	showMult(0)
	Audio.play("plate_on", { pitch = style.pitch })
	gui.quality.Text = T("train_ready")
	gui.quality.TextColor3 = Color3.new(1, 1, 1)
	refreshTexts()
	-- full-body 3/4 camera: try a few angles and keep the first one with a clear view of the
	-- avatar (head and feet), so columns and props never hide the workout
	CameraRig.fixed(trainingCamera(station, hold, session.pose))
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

-- layout preview only (tools/ui/snap.luau): the training UI as it looks mid-set
function Training.preview(on: boolean)
	gui.root.Visible = on
	if on then
		gui.quality.Text = T("rep_perfect")
		gui.quality.TextColor3 = QUALITY_COLOR.perfect
		gui.combo.Text = T("combo", { n = 12 })
		gui.autoLabel.Text = T("train_auto")
		showMult(12)
		session = { equipment = "PullupBar", plates = 2, pump = 7, combo = 12 }
		refreshTexts()
		session = nil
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
			CameraRig.reset()
			setBody(false)
		end
	end)
end

return Training

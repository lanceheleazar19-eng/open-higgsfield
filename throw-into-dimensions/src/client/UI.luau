-- UI kit v2 (v0.3): thick rounded fonts with black outlines, bevelled "candy" buttons with a drop
-- shadow, themed windows per system, animated counters and floating numbers. Every interaction
-- has an immediate response (squash + sound). Design space is 1280x720, scaled for phones.

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Audio = require(script.Parent.Audio)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local IconAtlas = require(Shared.IconAtlas)

local UI = {}

UI.FONT = Enum.Font.FredokaOne
UI.TITLE = Enum.Font.FredokaOne
-- v0.4.1 type scale (1280x720 design space): one rounded heavy face, mixed case, white with a black
-- outline; importance is carried by size and outline weight, never by shouting in capitals.
UI.TYPE = {
	display = 104, -- reveal name, flight luck multiplier
	hero = 72, -- big numbers: Ether, distance, combo
	h1 = 52, -- window titles, banners
	h2 = 38, -- card titles, primary buttons
	h3 = 30, -- secondary buttons, list rows
	body = 24, -- descriptions
	small = 20, -- captions, hints
}
UI.BRAND = Color3.fromRGB(123, 92, 255)
UI.CYAN = Color3.fromRGB(41, 224, 255)
UI.GOLD = Color3.fromRGB(255, 201, 60)
UI.DARK = Color3.fromRGB(28, 24, 48)
UI.PANEL = Color3.fromRGB(44, 38, 78)
UI.GREEN = Color3.fromRGB(88, 214, 92)
UI.RED = Color3.fromRGB(255, 84, 84)
UI.ORANGE = Color3.fromRGB(255, 140, 40)
UI.BLUE = Color3.fromRGB(60, 150, 255)

-- one colour per system, used by windows, buttons and icons so the whole UI reads the same way
UI.THEME = {
	lab = Color3.fromRGB(70, 130, 255),
	gym = Color3.fromRGB(255, 96, 52),
	sanctuary = Color3.fromRGB(70, 200, 90),
	portal = Color3.fromRGB(160, 90, 255),
	quests = Color3.fromRGB(255, 186, 40),
	bestiary = Color3.fromRGB(255, 120, 190),
	settings = Color3.fromRGB(130, 136, 170),
	style = Color3.fromRGB(40, 210, 220),
	default = Color3.fromRGB(123, 92, 255),
}

UI.isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

function UI.rgb(t): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

function UI.shade(c: Color3, k: number): Color3
	if k >= 0 then
		return c:Lerp(Color3.new(1, 1, 1), k)
	end
	return c:Lerp(Color3.new(0, 0, 0), -k)
end

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 14)
	c.Parent = parent
	return c
end
UI.corner = corner

local function stroke(parent, thickness, color, mode)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 3
	s.Color = color or Color3.new(0, 0, 0)
	s.ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Contextual
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end
UI.stroke = stroke

function UI.gradient(parent, a: Color3, b: Color3, rot: number?)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = rot or 90
	g.Parent = parent
	return g
end

-- Make a label grow with its text (fixed text size, automatic width).
function UI.fitX(l: TextLabel, textSize: number)
	local c = l:FindFirstChildOfClass("UITextSizeConstraint")
	if c then
		c:Destroy()
	end
	l.TextScaled = false
	l.TextSize = textSize
	l.AutomaticSize = Enum.AutomaticSize.X
end

-- Outlined text label. size/pos in pixels (1280x720 design space) unless UDim2 is given.
function UI.text(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = props.font or UI.FONT
	l.Text = props.text or ""
	l.TextColor3 = props.color or Color3.new(1, 1, 1)
	l.TextScaled = true
	l.RichText = props.rich == true
	l.Size = props.size or UDim2.fromOffset(200, 40)
	l.Position = props.pos or UDim2.new()
	l.AnchorPoint = props.anchor or Vector2.new(0, 0)
	l.TextXAlignment = props.alignX or Enum.TextXAlignment.Center
	l.TextYAlignment = props.alignY or Enum.TextYAlignment.Center
	l.ZIndex = props.z or 2
	l.Name = props.name or "Text"
	l.TextWrapped = props.wrap == true
	local maxSize = props.max or 100
	if props.stroke ~= false then
		-- the outline grows with the text so big numbers keep the chunky sticker look
		local auto = if maxSize >= 80 then 6 elseif maxSize >= 50 then 5 elseif maxSize >= 30 then 4 else 3
		stroke(l, props.strokeSize or auto, props.strokeColor)
	end
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = maxSize
	c.MinTextSize = props.min or 14
	c.Parent = l
	l.Parent = parent
	return l
end

function UI.frame(parent, props)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = props.color or UI.DARK
	f.BackgroundTransparency = props.transparency or 0
	f.Size = props.size or UDim2.fromOffset(100, 100)
	f.Position = props.pos or UDim2.new()
	f.AnchorPoint = props.anchor or Vector2.new(0, 0)
	f.BorderSizePixel = 0
	f.ZIndex = props.z or 1
	f.Name = props.name or "Frame"
	if props.round ~= false then
		corner(f, props.radius)
	end
	if props.stroke ~= false then
		stroke(f, props.strokeSize or 3, props.strokeColor, Enum.ApplyStrokeMode.Border)
	end
	f.Parent = parent
	return f
end

-- Icon: an image from the original icon atlas when it is uploaded, otherwise an emoji label.
function UI.icon(parent, key: string, props): GuiObject
	props = props or {}
	local entry = IconAtlas.icons[key]
	local obj: GuiObject
	if entry and IconAtlas.image ~= "" then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Image = IconAtlas.image
		img.ImageRectOffset = Vector2.new(entry[1], entry[2])
		img.ImageRectSize = Vector2.new(IconAtlas.cell, IconAtlas.cell)
		img.ScaleType = Enum.ScaleType.Fit
		obj = img
	else
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Text = (entry and entry.emoji) or IconAtlas.emoji[key] or key
		l.TextScaled = true
		l.Font = UI.FONT
		l.TextColor3 = Color3.new(1, 1, 1)
		obj = l
	end
	obj.Name = "Icon"
	obj.Size = props.size or UDim2.fromOffset(40, 40)
	obj.Position = props.pos or UDim2.new()
	obj.AnchorPoint = props.anchor or Vector2.new(0, 0)
	obj.ZIndex = props.z or 4
	obj.Parent = parent
	return obj
end

-- Squash on press, pop on release, slight lift on hover. A candy button's face also sinks onto
-- its shadow while held, so every press feels physical.
function UI.press(button: GuiButton)
	local sc = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = button
	local face = button:FindFirstChild("Face") :: GuiObject?
	local depth = button:GetAttribute("Depth") or 0
	local function sink(on: boolean)
		if face then
			TweenService:Create(face, TweenInfo.new(if on then 0.05 else 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Position = UDim2.fromOffset(0, if on then depth - 1 else 0) }):Play()
		end
	end
	button.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.06), { Scale = 0.93 }):Play()
		sink(true)
	end)
	local function up()
		TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		sink(false)
	end
	button.MouseButton1Up:Connect(up)
	button.MouseLeave:Connect(up)
	if not UI.isTouch then
		button.MouseEnter:Connect(function()
			TweenService:Create(sc, TweenInfo.new(0.12), { Scale = 1.05 }):Play()
			Audio.play("ui_hover", { volume = 0.5 })
		end)
	end
	-- gamepad / keyboard selection gets the same lift
	button.SelectionGained:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.12), { Scale = 1.06 }):Play()
	end)
	button.SelectionLost:Connect(up)
end

local GLOSS = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(240, 240, 240)),
	ColorSequenceKeypoint.new(0.52, Color3.fromRGB(214, 214, 218)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(178, 178, 186)),
})

-- Candy button. The TextButton itself is invisible: it holds a dark Shadow (below), a coloured
-- Face with a two-tone gloss and black outline, the icon and the label. (With Sibling z-ordering
-- children always draw over their parent, so face and shadow must be siblings.)
-- props: text, color, size, pos, anchor, z, icon, font, max, onClick, sound, radius, strokeSize, depth
function UI.button(parent, props)
	local color = props.color or UI.BRAND
	local z = props.z or 3
	local radius = props.radius or 16
	local depth = props.depth or 5
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.Size = props.size or UDim2.fromOffset(160, 56)
	b.Position = props.pos or UDim2.new()
	b.AnchorPoint = props.anchor or Vector2.new(0, 0)
	b.ZIndex = z
	b.Name = props.name or "Button"
	b.Selectable = true
	b:SetAttribute("Depth", depth)
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = UI.shade(color, -0.6)
	shadow.BorderSizePixel = 0
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.Position = UDim2.fromOffset(0, depth)
	shadow.ZIndex = z
	corner(shadow, radius)
	stroke(shadow, props.strokeSize or 3, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	shadow.Parent = b
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BackgroundColor3 = color
	face.BorderSizePixel = 0
	face.Size = UDim2.fromScale(1, 1)
	face.ZIndex = z + 1
	corner(face, radius)
	stroke(face, props.strokeSize or 3, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	local g = Instance.new("UIGradient")
	g.Color = GLOSS
	g.Rotation = 90
	g.Parent = face
	face.Parent = b
	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.72
	gloss.BorderSizePixel = 0
	gloss.Size = UDim2.new(1, -14, 0.34, 0)
	gloss.Position = UDim2.fromOffset(7, 4)
	gloss.ZIndex = z + 2
	corner(gloss, math.max(4, radius - 6))
	gloss.Parent = face
	local labelProps = {
		text = props.text or "",
		size = UDim2.fromScale(0.9, 0.76),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		font = props.font or UI.TITLE,
		max = props.max or 56,
		min = props.min or 16,
		z = z + 4,
		name = "Label",
		strokeSize = props.textStroke,
	}
	if props.icon then
		local h = (props.size and props.size.Y.Offset) or 56
		UI.icon(face, props.icon, {
			size = UDim2.fromOffset(h * 0.72, h * 0.72),
			pos = UDim2.new(0, 8, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
			z = z + 3,
		})
		labelProps.size = UDim2.new(1, -(h * 0.72 + 20), 0.76, 0)
		labelProps.pos = UDim2.new(0, h * 0.72 + 12, 0.5, 0)
		labelProps.anchor = Vector2.new(0, 0.5)
	end
	local label = UI.text(face, labelProps)
	b.Parent = parent
	UI.press(b)
	if props.onClick then
		b.Activated:Connect(function()
			Audio.play(props.sound or "ui_click", { volume = 0.7 })
			props.onClick()
		end)
	end
	return b, label
end

-- the coloured part of a candy button (icons and extra labels go here so they sink with it)
function UI.face(b: GuiObject): GuiObject
	return (b:FindFirstChild("Face") :: GuiObject?) or b
end

-- Recolour a candy button (enabled/disabled states).
function UI.setButtonColor(b: GuiObject, color: Color3)
	local face = b:FindFirstChild("Face") :: Frame?
	if face then
		face.BackgroundColor3 = color
	else
		b.BackgroundColor3 = color
	end
	local sh = b:FindFirstChild("Shadow") :: Frame?
	if sh then
		sh.BackgroundColor3 = UI.shade(color, -0.6)
	end
end

function UI.pop(obj: GuiObject, from: number?)
	local sc = obj:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = obj
	sc.Scale = from or 0.4
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- quick "punch" for numbers that change
function UI.punch(obj: GuiObject, amount: number?)
	local sc = obj:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = obj
	sc.Scale = 1 + (amount or 0.25)
	TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function UI.tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Animated number: counts the label from its last value to `to` in `seconds` using fmt(n).
local counters: { [Instance]: { value: number, token: number } } = {}
function UI.count(label: TextLabel, to: number, fmt: (number) -> string, seconds: number?, punch: boolean?)
	local st = counters[label]
	if not st then
		st = { value = to, token = 0 }
		counters[label] = st
		label.Text = fmt(to)
		label.Destroying:Once(function()
			counters[label] = nil
		end)
		return
	end
	if st.value == to then
		label.Text = fmt(to)
		return
	end
	st.token += 1
	local token = st.token
	local from = st.value
	st.value = to
	local dur = seconds or 0.45
	if punch ~= false and to > from then
		UI.punch(label, 0.18)
	end
	task.spawn(function()
		local t0 = os.clock()
		while st.token == token do
			local u = math.min((os.clock() - t0) / dur, 1)
			local e = 1 - (1 - u) ^ 3
			label.Text = fmt(from + (to - from) * e)
			if u >= 1 then
				break
			end
			task.wait()
		end
	end)
end

-- "+123" that flies from a screen point towards another (e.g. into the Ether pill).
function UI.fly(canvas: GuiObject, text: string, from: Vector2, to: Vector2?, color: Color3?, size: number?)
	local l = UI.text(canvas, {
		text = text,
		font = UI.TITLE,
		size = UDim2.fromOffset(240, size or 40),
		pos = UDim2.fromOffset(from.X, from.Y),
		anchor = Vector2.new(0.5, 0.5),
		color = color or UI.GOLD,
		z = 60,
		max = size or 40,
	})
	UI.pop(l, 0.3)
	local target = to or (from + Vector2.new(0, -90))
	local tw = UI.tween(l, if to then 0.75 else 0.9, { Position = UDim2.fromOffset(target.X, target.Y), TextTransparency = if to then 0.2 else 1 },
		if to then Enum.EasingStyle.Quad else Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	tw.Completed:Once(function()
		l:Destroy()
	end)
	return l
end

-- moving shine across a button / panel (draws the eye to important actions)
function UI.shine(obj: GuiObject, every: number?)
	obj = UI.face(obj)
	local holder = Instance.new("Frame")
	holder.Name = "Shine"
	holder.BackgroundTransparency = 1
	holder.ClipsDescendants = true
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = obj.ZIndex + 1
	corner(holder, 16)
	holder.Parent = obj
	local bar = Instance.new("Frame")
	bar.BackgroundColor3 = Color3.new(1, 1, 1)
	bar.BackgroundTransparency = 0.55
	bar.BorderSizePixel = 0
	bar.Size = UDim2.new(0.18, 0, 2, 0)
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromScale(-0.3, 0.5)
	bar.Rotation = 20
	bar.ZIndex = holder.ZIndex
	bar.Parent = holder
	task.spawn(function()
		while holder.Parent do
			bar.Position = UDim2.fromScale(-0.3, 0.5)
			UI.tween(bar, 0.6, { Position = UDim2.fromScale(1.3, 0.5) }, Enum.EasingStyle.Sine)
			task.wait(every or 2.5)
		end
	end)
end

-- Root ScreenGui with automatic scale for the 1280x720 design space.
function UI.screen(name: string, order: number?): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order or 1
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

UI.scale = 1
UI.windowQuiet = false
UI.reduceFlashes = false
-- Settings > Reduce flashes (full-screen flashes are much softer)
UI.cinematic = true -- Settings > Cinematic effects (window blur, slow reveal camera)
-- A full-screen container scaled from 1280x720 (phones get a slightly larger UI for thumbs).
function UI.canvas(gui: ScreenGui): Frame
	local f = Instance.new("Frame")
	f.Name = "Canvas"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(1280, 720)
	f.Parent = gui
	local sc = Instance.new("UIScale")
	sc.Parent = f
	local function fit()
		local v = gui.AbsoluteSize
		if v.X < 10 then
			local cam = workspace.CurrentCamera
			v = cam and cam.ViewportSize or Vector2.new(1280, 720)
		end
		local s = math.min(v.X / 1280, v.Y / 720)
		if UI.isTouch then
			s *= 1.12 -- bigger touch targets on phones
		end
		s = math.clamp(s, 0.42, 2)
		sc.Scale = s
		UI.scale = s
		f.Size = UDim2.fromOffset(v.X / s, v.Y / s)
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	return f
end

-- Scene blur behind open windows (one shared BlurEffect, tweened).
local blurFx: BlurEffect? = nil
function UI.blur(on: boolean)
	local Lighting = game:GetService("Lighting")
	if not blurFx or not blurFx.Parent then
		local b = Instance.new("BlurEffect")
		b.Name = "UIBlur"
		b.Size = 0
		b.Parent = Lighting
		blurFx = b
	end
	TweenService:Create(blurFx :: BlurEffect, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = if on and UI.cinematic then 14 else 0 }):Play()
end

-- Decorative pattern (diamonds and sparkles in white) for coloured panels: the "dimensional"
-- motif of the brand. Cheap: a few dozen small frames, clipped to the panel.
function UI.pattern(parent: GuiObject, props)
	props = props or {}
	local holder = Instance.new("Frame")
	holder.Name = "Pattern"
	holder.BackgroundTransparency = 1
	holder.ClipsDescendants = true
	holder.Size = props.size or UDim2.new(1, -16, 1, -16)
	holder.Position = props.pos or UDim2.fromOffset(8, 8)
	holder.ZIndex = props.z or (parent.ZIndex + 1)
	holder.Parent = parent
	local step = props.step or 84
	local w, h = props.w or 1280, props.h or 720
	local tr = props.transparency or 0.86
	local col = props.color or Color3.new(1, 1, 1)
	local n = 0
	for row = 0, math.ceil(h / step) do
		for c = 0, math.ceil(w / step) do
			n += 1
			local big = (row + c) % 3 == 0
			local d = Instance.new("Frame")
			d.BorderSizePixel = 0
			d.BackgroundColor3 = col
			d.BackgroundTransparency = if big then tr else tr + 0.04
			d.Rotation = 45
			local sz = if big then 16 else 8
			d.Size = UDim2.fromOffset(sz, sz)
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Position = UDim2.fromOffset(c * step + (row % 2) * step / 2, row * step + 20)
			d.ZIndex = holder.ZIndex
			if not big then
				corner(d, 2)
			end
			d.Parent = holder
		end
	end
	return holder
end

-- Checker band (store look): alternating squares over a coloured area. Cheap enough for
-- windows (a few hundred tiny frames at most); `cell` is the square size in design pixels.
function UI.checker(parent: GuiObject, props)
	props = props or {}
	local holder = Instance.new("Frame")
	holder.Name = "Checker"
	holder.BackgroundTransparency = 1
	holder.ClipsDescendants = true
	holder.Size = props.size or UDim2.fromScale(1, 1)
	holder.Position = props.pos or UDim2.new()
	holder.ZIndex = props.z or parent.ZIndex
	holder.Parent = parent
	local cell = props.cell or 26
	local w, h = props.w or 1100, props.h or 80
	local col = props.color or Color3.new(1, 1, 1)
	local tr = props.transparency or 0.84
	for row = 0, math.ceil(h / cell) - 1 do
		for c = 0, math.ceil(w / cell) - 1 do
			if (row + c) % 2 == 0 then
				local q = Instance.new("Frame")
				q.BorderSizePixel = 0
				q.BackgroundColor3 = col
				q.BackgroundTransparency = tr
				q.Size = UDim2.fromOffset(cell, cell)
				q.Position = UDim2.fromOffset(c * cell, row * cell)
				q.ZIndex = holder.ZIndex
				q.Parent = holder
			end
		end
	end
	return holder
end

-- Price pill: Ether icon + amount, the way the store shows prices (no glyphs that a font may lack).
function UI.price(parent: GuiObject, amount: string, props)
	props = props or {}
	local z = props.z or (parent.ZIndex + 1)
	local h = props.height or 40
	local pill = UI.frame(parent, {
		size = props.size or UDim2.fromOffset(150, h),
		pos = props.pos,
		anchor = props.anchor,
		color = props.color or Color3.fromRGB(28, 22, 52),
		radius = h // 2,
		strokeSize = 3,
		z = z,
		name = "Price",
	})
	UI.icon(pill, "ether", { size = UDim2.fromOffset(h + 6, h + 6), pos = UDim2.new(0, -6, 0.5, 0), anchor = Vector2.new(0, 0.5), z = z + 1 })
	UI.text(pill, {
		text = amount,
		font = UI.TITLE,
		size = UDim2.new(1, -(h + 4), 0.84, 0),
		pos = UDim2.new(0, h + 2, 0.5, 0),
		anchor = Vector2.new(0, 0.5),
		alignX = Enum.TextXAlignment.Left,
		color = props.textColor or Color3.new(1, 1, 1),
		max = props.max or 30,
		z = z + 1,
		name = "Amount",
	})
	return pill
end

-- Product card (store look): vivid gradient in the item's colour, a checker art panel with a
-- soft glow for the illustration, big outlined name, a small subtitle, an optional ribbon tag.
-- Returns card, art panel. Buttons and prices are added by the caller at the bottom.
function UI.productCard(parent: GuiObject, props)
	local color = props.color or UI.BRAND
	local z = props.z or 12
	local card = UI.frame(parent, {
		size = props.size or UDim2.fromOffset(230, 420),
		pos = props.pos,
		color = color,
		radius = 22,
		strokeSize = if props.highlight then 5 else 4,
		strokeColor = if props.highlight then UI.GOLD else nil,
		z = z,
		name = props.name or "Card",
	})
	UI.gradient(card, UI.shade(color, 0.18), UI.shade(color, -0.42))
	local artH = props.artHeight or 190
	local art = UI.frame(card, {
		size = UDim2.new(1, -16, 0, artH),
		pos = UDim2.fromOffset(8, 8),
		color = UI.shade(color, -0.25),
		radius = 16,
		strokeSize = 3,
		z = z + 1,
		name = "Art",
	})
	art.ClipsDescendants = true
	UI.checker(art, { cell = 22, w = 400, h = artH, z = z + 1, transparency = 0.86, pos = UDim2.fromOffset(6, 6), size = UDim2.new(1, -12, 1, -12) })
	UI.frame(art, {
		size = UDim2.fromOffset(artH * 0.8, artH * 0.8),
		pos = UDim2.fromScale(0.5, 0.52),
		anchor = Vector2.new(0.5, 0.5),
		color = UI.shade(color, 0.55),
		transparency = 0.55,
		radius = artH,
		stroke = false,
		z = z + 1,
		name = "Glow",
	})
	if props.title then
		UI.text(card, {
			text = props.title,
			font = UI.TITLE,
			size = UDim2.new(1, -16, 0, 38),
			pos = UDim2.fromOffset(8, artH + 14),
			max = UI.TYPE.h3,
			z = z + 2,
			name = "Title",
		})
	end
	if props.sub then
		UI.text(card, {
			text = props.sub,
			size = UDim2.new(1, -16, 0, 24),
			pos = UDim2.fromOffset(8, artH + 52),
			color = props.subColor or Color3.fromRGB(255, 244, 210),
			max = UI.TYPE.small,
			z = z + 2,
			name = "Sub",
		})
	end
	if props.tag then
		local tag = UI.frame(card, {
			size = UDim2.fromOffset(props.tagWidth or 128, 36),
			pos = UDim2.fromOffset(-8, -10),
			color = props.tagColor or UI.GOLD,
			radius = 12,
			strokeSize = 3,
			z = z + 4,
			name = "Tag",
		})
		tag.Rotation = -6
		UI.text(tag, { text = props.tag, font = UI.TITLE, size = UDim2.new(1, -12, 1, -6), pos = UDim2.fromOffset(6, 3), max = 22, z = z + 5 })
	end
	return card, art
end

-- Window: thick black outline, white rim, vivid themed body with the brand pattern, ribbon
-- header with a big icon bubble and a round close button. Opens with a pop and blurs the scene.
-- Returns window, body frame, title label.
function UI.window(parent, titleText: string, size: Vector2, onClose, theme: string?, iconKey: string?)
	local color = UI.THEME[theme or "default"] or UI.THEME.default
	-- never larger than the screen (phones)
	local avail = parent.AbsoluteSize / math.max(UI.scale, 0.01)
	local w0 = math.min(size.X, math.max(avail.X - 24, 320))
	local h0 = math.min(size.Y, math.max(avail.Y - 40, 260))
	local w = UI.frame(parent, {
		size = UDim2.fromOffset(w0, h0),
		pos = UDim2.fromScale(0.5, 0.53),
		anchor = Vector2.new(0.5, 0.5),
		color = color,
		radius = 26,
		strokeSize = 5,
		z = 10,
		name = "Window",
	})
	UI.gradient(w, UI.shade(color, -0.12), UI.shade(color, -0.5))
	UI.pattern(w, { z = 10, w = w0, h = h0 })
	-- white inner rim
	local rim = UI.frame(w, {
		size = UDim2.new(1, -10, 1, -10),
		pos = UDim2.fromOffset(5, 5),
		transparency = 1,
		radius = 22,
		strokeSize = 3,
		strokeColor = Color3.new(1, 1, 1),
		z = 10,
		name = "Rim",
	})
	rim.BackgroundTransparency = 1
	(rim:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 0.35
	-- ribbon header
	local head = UI.frame(w, {
		size = UDim2.new(1, -24, 0, 70),
		pos = UDim2.fromOffset(12, 10),
		color = color,
		radius = 18,
		strokeSize = 4,
		z = 11,
		name = "Head",
	})
	UI.gradient(head, UI.shade(color, 0.35), UI.shade(color, -0.15))
	UI.checker(head, { cell = 24, w = w0, h = 70, z = 11, transparency = 0.88, pos = UDim2.fromOffset(8, 6), size = UDim2.new(1, -16, 1, -12) })
	local hg = UI.frame(head, { size = UDim2.new(1, -16, 0.42, 0), pos = UDim2.fromOffset(8, 4), color = Color3.new(1, 1, 1), transparency = 0.75, radius = 10, stroke = false, z = 11 })
	hg.Name = "Gloss"
	local x0 = 24
	if iconKey then
		local bubble = UI.frame(w, {
			size = UDim2.fromOffset(96, 96),
			pos = UDim2.fromOffset(-14, -18),
			color = Color3.new(1, 1, 1),
			radius = 48,
			strokeSize = 5,
			z = 13,
			name = "IconBubble",
		})
		UI.gradient(bubble, Color3.new(1, 1, 1), UI.shade(color, 0.45))
		UI.icon(bubble, iconKey, { size = UDim2.fromOffset(70, 70), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 14 })
		bubble.Rotation = -6
		x0 = 92
	end
	local title = UI.text(head, {
		text = titleText,
		font = UI.TITLE,
		size = UDim2.new(1, -(x0 + 84), 0, 52),
		pos = UDim2.fromOffset(x0, 10),
		alignX = Enum.TextXAlignment.Left,
		z = 12,
		max = 48,
		strokeSize = 5,
	})
	UI.button(w, {
		text = "X",
		size = UDim2.fromOffset(62, 62),
		pos = UDim2.new(1, 14, 0, -16),
		anchor = Vector2.new(1, 0),
		color = UI.RED,
		radius = 31,
		strokeSize = 4,
		max = 36,
		z = 14,
		sound = "ui_close",
		name = "Close",
		onClick = onClose,
	})
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(22, 92)
	body.Size = UDim2.new(1, -44, 1, -108)
	body.ZIndex = 11
	body.Parent = w
	UI.blur(true)
	if not UI.windowQuiet then
		UI.pop(w, 0.82)
		Audio.play("ui_open", { volume = 0.6 })
	end
	UI.windowQuiet = false
	return w, body, title
end

-- Close a window with a quick shrink, then destroy it.
function UI.closeWindow(w: GuiObject?)
	UI.blur(false)
	if not w or not w.Parent then
		return
	end
	local sc = w:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = w
	TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 }):Play()
	w.Name = "Closing"
	task.delay(0.12, function()
		w:Destroy()
	end)
end

-- Row of tabs (candy buttons). onSelect(id) fires on click; returns setter(id) to mark one active.
function UI.tabs(parent, props)
	local holder = Instance.new("Frame")
	holder.Name = "Tabs"
	holder.BackgroundTransparency = 1
	holder.Size = props.size or UDim2.new(1, 0, 0, 52)
	holder.Position = props.pos or UDim2.new()
	holder.ZIndex = props.z or 12
	holder.Parent = parent
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.Padding = UDim.new(0, 10)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = holder
	local on = props.color or UI.GOLD
	local off = Color3.fromRGB(70, 64, 110)
	local buttons = {}
	local function set(id)
		for k, b in buttons do
			UI.setButtonColor(b, if k == id then on else off)
			local face = UI.face(b)
			face.Position = UDim2.fromOffset(0, if k == id then 2 else 0)
		end
	end
	local width = props.width or 170
	for i, t in props.tabs do
		local b = UI.button(holder, {
			text = t.text,
			icon = t.icon,
			size = UDim2.fromOffset(width, (props.size and props.size.Y.Offset or 52) - 6),
			color = off,
			radius = 16,
			max = props.max or 26,
			z = holder.ZIndex,
			sound = "ui_tab",
			onClick = function()
				set(t.id)
				props.onSelect(t.id)
			end,
		})
		b.LayoutOrder = i
		buttons[t.id] = b
	end
	if props.selected then
		set(props.selected)
	end
	return holder, set, buttons
end

-- On/off switch. onChange(on) after each click; returns frame and setter.
function UI.toggle(parent, props)
	local value = props.value == true
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.Size = props.size or UDim2.fromOffset(110, 46)
	b.Position = props.pos or UDim2.new()
	b.AnchorPoint = props.anchor or Vector2.new(0, 0)
	b.ZIndex = props.z or 13
	b.Name = "Toggle"
	corner(b, 23)
	stroke(b, 3, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	b.Parent = parent
	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0.5, -4, 1, -8)
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.ZIndex = b.ZIndex + 1
	corner(knob, 19)
	stroke(knob, 3, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	knob.Parent = b
	local word = UI.text(b, { text = "", font = UI.TITLE, size = UDim2.new(0.5, -6, 0.7, 0), anchor = Vector2.new(0, 0.5), max = 22, z = b.ZIndex + 1 })
	local function show(animate: boolean)
		b.BackgroundColor3 = if value then UI.GREEN else Color3.fromRGB(120, 116, 140)
		local kp = UDim2.new(if value then 0.5 else 0, 4, 0.5, 0)
		if animate then
			UI.tween(knob, 0.15, { Position = kp }, Enum.EasingStyle.Back)
		else
			knob.Position = kp
		end
		word.Text = if value then (props.onText or "ON") else (props.offText or "OFF")
		word.Position = UDim2.new(if value then 0 else 0.5, if value then 6 else 0, 0.5, 0)
	end
	show(false)
	UI.press(b)
	b.Activated:Connect(function()
		value = not value
		Audio.play("ui_tab", { volume = 0.6 })
		show(true)
		if props.onChange then
			props.onChange(value)
		end
	end)
	return b, function(v: boolean)
		value = v
		show(false)
	end
end

-- Stat chip: icon in a white bubble + big number + small caption, on a coloured pill.
function UI.statChip(parent, props)
	local color = props.color or UI.BRAND
	local h = props.height or 60
	local f = UI.frame(parent, {
		size = props.size or UDim2.fromOffset(240, h),
		pos = props.pos,
		anchor = props.anchor,
		color = color,
		radius = h // 2,
		strokeSize = 4,
		z = props.z or 2,
		name = props.name or "StatChip",
	})
	UI.gradient(f, UI.shade(color, 0.22), UI.shade(color, -0.28))
	local z = f.ZIndex
	local bubble = UI.frame(f, {
		size = UDim2.fromOffset(h + 10, h + 10),
		pos = UDim2.new(0, -12, 0.5, 0),
		anchor = Vector2.new(0, 0.5),
		color = Color3.new(1, 1, 1),
		radius = (h + 10) // 2,
		strokeSize = 4,
		z = z + 1,
		name = "Bubble",
	})
	UI.gradient(bubble, Color3.new(1, 1, 1), UI.shade(color, 0.55))
	UI.icon(bubble, props.icon, { size = UDim2.fromScale(0.78, 0.78), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = z + 2 })
	local hasSub = props.sub ~= false
	local big = UI.text(f, {
		text = props.text or "0",
		font = UI.TITLE,
		size = UDim2.new(1, -(h + 14), if hasSub then 0.66 else 0.9, 0),
		pos = UDim2.new(0, h + 6, if hasSub then 0.02 else 0.05, 0),
		alignX = Enum.TextXAlignment.Left,
		max = props.max or 56,
		strokeSize = 5,
		z = z + 1,
		name = "Value",
	})
	local small = nil
	if hasSub then
		small = UI.text(f, {
			text = "",
			size = UDim2.new(1, -(h + 14), 0.3, 0),
			pos = UDim2.new(0, h + 8, 0.64, 0),
			alignX = Enum.TextXAlignment.Left,
			max = props.subMax or 22,
			strokeSize = 3,
			z = z + 1,
			name = "Sub",
		})
	end
	return f, big, small, bubble
end

-- Horizontal progress bar with label; returns bar frame and setter(fraction, text)
function UI.progress(parent, props)
	local back = UI.frame(parent, {
		size = props.size or UDim2.fromOffset(300, 28),
		pos = props.pos or UDim2.new(),
		anchor = props.anchor,
		color = Color3.fromRGB(20, 16, 36),
		radius = 14,
		strokeSize = 3,
		z = props.z or 3,
		name = props.name or "Progress",
	})
	local fill = UI.frame(back, {
		size = UDim2.fromScale(0, 1),
		color = props.color or UI.GREEN,
		radius = 14,
		stroke = false,
		z = (props.z or 3) + 1,
		name = "Fill",
	})
	UI.gradient(fill, UI.shade(props.color or UI.GREEN, 0.3), UI.shade(props.color or UI.GREEN, -0.15))
	local label = UI.text(back, {
		text = "",
		size = UDim2.new(1, -12, 1, -4),
		pos = UDim2.fromOffset(6, 2),
		z = (props.z or 3) + 2,
		max = props.max or 20,
	})
	local function set(frac: number, text: string?)
		frac = math.clamp(frac, 0, 1)
		UI.tween(fill, 0.35, { Size = UDim2.fromScale(math.max(frac, 0.0001), 1) })
		fill.Visible = frac > 0.001
		if text then
			label.Text = text
		end
	end
	return back, set
end

-- Slider 0..1 with a knob; onChange(value) fires when released.
function UI.slider(parent, props)
	local back = UI.frame(parent, {
		size = props.size or UDim2.fromOffset(300, 26),
		pos = props.pos or UDim2.new(),
		color = Color3.fromRGB(20, 16, 36),
		radius = 13,
		strokeSize = 3,
		z = props.z or 12,
		name = "Slider",
	})
	local fill = UI.frame(back, { size = UDim2.fromScale(props.value or 0.5, 1), color = props.color or UI.CYAN, radius = 13, stroke = false, z = (props.z or 12) + 1 })
	local knob = Instance.new("TextButton")
	knob.Text = ""
	knob.AutoButtonColor = false
	knob.Size = UDim2.fromOffset(40, 40)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.fromScale(props.value or 0.5, 0.5)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.ZIndex = (props.z or 12) + 2
	corner(knob, 20)
	stroke(knob, 3, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	knob.Parent = back
	local dragging = false
	local value = props.value or 0.5
	local function setFromX(x: number)
		local a = back.AbsolutePosition.X
		local w = back.AbsoluteSize.X
		value = math.clamp((x - a) / math.max(w, 1), 0, 1)
		value = math.floor(value * 20 + 0.5) / 20
		knob.Position = UDim2.fromScale(value, 0.5)
		fill.Size = UDim2.fromScale(value, 1)
		if props.onMove then
			props.onMove(value)
		end
	end
	knob.MouseButton1Down:Connect(function()
		dragging = true
	end)
	back.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			Audio.play("ui_tab", { volume = 0.5 })
			if props.onChange then
				props.onChange(value)
			end
		end
	end)
	return back
end

return UI

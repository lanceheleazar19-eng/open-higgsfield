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
UI.TITLE = Enum.Font.LuckiestGuy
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
	if props.stroke ~= false then
		stroke(l, props.strokeSize or 3, props.strokeColor)
	end
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = props.max or 100
	c.MinTextSize = props.min or 8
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

-- Squash on press, pop on release, slight lift on hover.
function UI.press(button: GuiButton)
	local sc = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = button
	button.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.06), { Scale = 0.9 }):Play()
	end)
	local function up()
		TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	button.MouseButton1Up:Connect(up)
	button.MouseLeave:Connect(up)
	if not UI.isTouch then
		button.MouseEnter:Connect(function()
			TweenService:Create(sc, TweenInfo.new(0.12), { Scale = 1.05 }):Play()
			Audio.play("ui_hover", { volume = 0.5 })
		end)
	end
end

-- Candy button: coloured face with a light top and a dark base, black outline, drop shadow.
-- props: text, color, size, pos, anchor, z, icon, font, max, onClick, sound
function UI.button(parent, props)
	local color = props.color or UI.BRAND
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = color
	b.Size = props.size or UDim2.fromOffset(160, 56)
	b.Position = props.pos or UDim2.new()
	b.AnchorPoint = props.anchor or Vector2.new(0, 0)
	b.ZIndex = props.z or 3
	b.Name = props.name or "Button"
	local radius = props.radius or 16
	corner(b, radius)
	stroke(b, props.strokeSize or 3, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.48, Color3.fromRGB(235, 235, 235)),
		ColorSequenceKeypoint.new(0.52, Color3.fromRGB(205, 205, 210)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 165, 175)),
	})
	g.Rotation = 90
	g.Parent = b
	-- drop shadow (a darker copy below the button)
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = UI.shade(color, -0.55)
	shadow.BorderSizePixel = 0
	shadow.Size = UDim2.new(1, 0, 1, 0)
	shadow.Position = UDim2.fromOffset(0, 5)
	shadow.ZIndex = b.ZIndex - 1
	corner(shadow, radius)
	stroke(shadow, props.strokeSize or 3, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	shadow.Parent = b
	-- glossy highlight
	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.78
	gloss.BorderSizePixel = 0
	gloss.Size = UDim2.new(1, -12, 0.36, 0)
	gloss.Position = UDim2.fromOffset(6, 4)
	gloss.ZIndex = b.ZIndex
	corner(gloss, math.max(4, radius - 6))
	gloss.Parent = b
	local labelProps = {
		text = props.text or "",
		size = UDim2.fromScale(0.86, 0.7),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		font = props.font or UI.TITLE,
		max = props.max or 40,
		z = (props.z or 3) + 2,
		name = "Label",
	}
	if props.icon then
		local h = (props.size and props.size.Y.Offset) or 56
		UI.icon(b, props.icon, {
			size = UDim2.fromOffset(h * 0.7, h * 0.7),
			pos = UDim2.new(0, 8, 0.5, 0),
			anchor = Vector2.new(0, 0.5),
			z = (props.z or 3) + 2,
		})
		labelProps.size = UDim2.new(1, -(h * 0.7 + 18), 0.7, 0)
		labelProps.pos = UDim2.new(0, h * 0.7 + 12, 0.5, 0)
		labelProps.anchor = Vector2.new(0, 0.5)
	end
	local label = UI.text(b, labelProps)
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

-- Recolour a candy button (enabled/disabled states).
function UI.setButtonColor(b: GuiObject, color: Color3)
	b.BackgroundColor3 = color
	local sh = b:FindFirstChild("Shadow") :: Frame?
	if sh then
		sh.BackgroundColor3 = UI.shade(color, -0.55)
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

-- Window with a themed title bar, icon and close button. Returns window, body frame, title label.
function UI.window(parent, titleText: string, size: Vector2, onClose, theme: string?, iconKey: string?)
	local color = UI.THEME[theme or "default"] or UI.THEME.default
	-- never larger than the screen (phones)
	local avail = parent.AbsoluteSize / math.max(UI.scale, 0.01)
	local w0 = math.min(size.X, math.max(avail.X - 24, 320))
	local h0 = math.min(size.Y, math.max(avail.Y - 24, 260))
	local w = UI.frame(parent, {
		size = UDim2.fromOffset(w0, h0),
		pos = UDim2.fromScale(0.5, 0.52),
		anchor = Vector2.new(0.5, 0.5),
		color = UI.PANEL,
		radius = 24,
		strokeSize = 4,
		z = 10,
		name = "Window",
	})
	UI.gradient(w, Color3.fromRGB(58, 50, 100), Color3.fromRGB(34, 29, 62))
	-- coloured rim
	local rim = UI.frame(w, {
		size = UDim2.new(1, -8, 1, -8),
		pos = UDim2.fromOffset(4, 4),
		color = color,
		transparency = 1,
		radius = 20,
		strokeSize = 3,
		strokeColor = UI.shade(color, -0.1),
		z = 10,
		name = "Rim",
	})
	rim.BackgroundTransparency = 1
	local head = UI.frame(w, {
		size = UDim2.new(1, 0, 0, 68),
		color = color,
		radius = 24,
		stroke = false,
		z = 11,
		name = "Head",
	})
	UI.gradient(head, UI.shade(color, 0.25), UI.shade(color, -0.2))
	local x0 = 22
	if iconKey then
		local bubble = UI.frame(head, {
			size = UDim2.fromOffset(78, 78),
			pos = UDim2.fromOffset(-8, -14),
			color = Color3.new(1, 1, 1),
			radius = 39,
			strokeSize = 4,
			z = 12,
		})
		UI.gradient(bubble, Color3.new(1, 1, 1), UI.shade(color, 0.55))
		UI.icon(bubble, iconKey, { size = UDim2.fromOffset(56, 56), pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), z = 13 })
		x0 = 82
	end
	local title = UI.text(head, {
		text = titleText,
		font = UI.TITLE,
		size = UDim2.new(1, -(x0 + 80), 0, 46),
		pos = UDim2.fromOffset(x0, 11),
		alignX = Enum.TextXAlignment.Left,
		z = 12,
		max = 40,
		strokeSize = 4,
	})
	UI.button(head, {
		text = "X",
		size = UDim2.fromOffset(54, 54),
		pos = UDim2.new(1, -64, 0, 6),
		color = UI.RED,
		radius = 27,
		z = 12,
		sound = "ui_close",
		onClick = onClose,
	})
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(18, 80)
	body.Size = UDim2.new(1, -36, 1, -94)
	body.ZIndex = 11
	body.Parent = w
	UI.pop(w, 0.6)
	Audio.play("ui_open", { volume = 0.6 })
	return w, body, title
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

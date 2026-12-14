-- UI kit: thick rounded fonts, black outlines, big numbers, squashy buttons (GDD 13.1).
-- Layout is designed for 1280x720 and scaled with UIScale for phones and big screens.

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Sfx = require(script.Parent.Sfx)

local UI = {}

UI.FONT = Enum.Font.FredokaOne
UI.TITLE = Enum.Font.LuckiestGuy
UI.BRAND = Color3.fromRGB(123, 92, 255)
UI.CYAN = Color3.fromRGB(41, 224, 255)
UI.GOLD = Color3.fromRGB(255, 201, 60)
UI.DARK = Color3.fromRGB(28, 24, 48)

function UI.rgb(t): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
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

-- Squash on press, pop on release.
function UI.press(button: GuiButton)
	local sc = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = button
	button.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.08), { Scale = 0.9 }):Play()
	end)
	local function up()
		TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	button.MouseButton1Up:Connect(up)
	button.MouseLeave:Connect(up)
end

function UI.button(parent, props)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = props.color or UI.BRAND
	b.Size = props.size or UDim2.fromOffset(160, 56)
	b.Position = props.pos or UDim2.new()
	b.AnchorPoint = props.anchor or Vector2.new(0, 0)
	b.ZIndex = props.z or 3
	b.Name = props.name or "Button"
	corner(b, props.radius or 16)
	stroke(b, props.strokeSize or 3, Color3.new(0, 0, 0), Enum.ApplyStrokeMode.Border)
	UI.gradient(b, Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 190))
	local label = UI.text(b, {
		text = props.text or "",
		size = UDim2.fromScale(0.86, 0.72),
		pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		font = props.font or UI.FONT,
		max = props.max or 40,
		z = (props.z or 3) + 1,
		name = "Label",
	})
	b.Parent = parent
	UI.press(b)
	if props.onClick then
		b.Activated:Connect(function()
			Sfx.play("click", 1.1, 0.4)
			props.onClick()
		end)
	end
	return b, label
end

function UI.pop(obj: GuiObject, from: number?)
	local sc = obj:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = obj
	sc.Scale = from or 0.4
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function UI.tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Root ScreenGui with automatic scale for the 1280x720 design space.
function UI.screen(name: string, order: number?): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order or 1
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

-- A full-screen container scaled from 1280x720.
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
		local cam = workspace.CurrentCamera
		local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local s = math.min(v.X / 1280, v.Y / 720)
		sc.Scale = math.clamp(s, 0.45, 2)
		f.Size = UDim2.fromOffset(v.X / sc.Scale, v.Y / sc.Scale)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	return f
end

-- Window with title bar and close button. Returns window, body frame, title label.
function UI.window(parent, titleText: string, size: Vector2, onClose)
	local w = UI.frame(parent, {
		size = UDim2.fromOffset(size.X, size.Y),
		pos = UDim2.fromScale(0.5, 0.52),
		anchor = Vector2.new(0.5, 0.5),
		color = Color3.fromRGB(40, 34, 70),
		radius = 22,
		strokeSize = 4,
		z = 10,
		name = "Window",
	})
	local head = UI.frame(w, {
		size = UDim2.new(1, 0, 0, 64),
		color = UI.BRAND,
		radius = 22,
		stroke = false,
		z = 11,
	})
	UI.gradient(head, Color3.fromRGB(150, 120, 255), Color3.fromRGB(95, 60, 230))
	local title = UI.text(head, {
		text = titleText,
		font = UI.TITLE,
		size = UDim2.new(1, -140, 0, 46),
		pos = UDim2.fromOffset(24, 9),
		alignX = Enum.TextXAlignment.Left,
		z = 12,
		max = 40,
	})
	UI.button(head, {
		text = "X",
		size = UDim2.fromOffset(52, 52),
		pos = UDim2.new(1, -60, 0, 6),
		color = Color3.fromRGB(255, 80, 90),
		z = 12,
		onClick = onClose,
	})
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(18, 76)
	body.Size = UDim2.new(1, -36, 1, -90)
	body.ZIndex = 11
	body.Parent = w
	UI.pop(w, 0.6)
	return w, body, title
end

return UI

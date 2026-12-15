-- Minimal Roblox client environment for Lune, used to build the real UI modules outside Studio and
-- dump their layout (tools/ui/snap.luau). It is NOT Roblox: no rendering, no physics, no network.
-- Instances are plain tables with properties, children and no-op signals; tweens jump to their end
-- value; task.wait() parks the coroutine forever so UI loops do not run. AbsoluteSize/Position are
-- computed by a small layout engine (UIScale, UIListLayout, UIGridLayout, UIPadding, AutomaticSize,
-- UIAspectRatioConstraint, UISizeConstraint) so code that measures itself behaves plausibly.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Env = {}

local UDim2, UDim, Vector2, Vector3, Color3 = roblox.UDim2, roblox.UDim, roblox.Vector2, roblox.Vector3, roblox.Color3
local Enum = roblox.Enum

Env.viewport = Vector2.new(1280, 720)
Env.touch = false
Env.metrics = nil :: any -- { [font]: { [char]: advance } } from tools/ui/fontmetrics.json

local gen = 0 -- bumped on every property change: invalidates the layout cache

-- ---------------------------------------------------------------- signals
local Signal = {}
Signal.__index = Signal
function Signal.new()
	return setmetatable({ fns = {} }, Signal)
end
function Signal:Connect(fn)
	table.insert(self.fns, fn)
	return { Disconnect = function() end, Connected = true }
end
function Signal:Once(fn)
	return self:Connect(fn)
end
function Signal:Wait()
	if coroutine.isyieldable() then
		return coroutine.yield()
	end
	return nil
end
function Signal:Fire(...)
	for _, fn in self.fns do
		local co = coroutine.create(fn)
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			warn("signal handler: " .. tostring(err))
		end
	end
end
Env.Signal = Signal

-- ---------------------------------------------------------------- task (loops park, delays never fire)
local parked = {}
-- resume every coroutine parked in task.wait once (tests drive time by hand)
function Env.resumeParked()
	local list = table.clone(parked)
	table.clear(parked)
	for _, co in list do
		local ok, err = coroutine.resume(co)
		if not ok then
			warn("parked task: " .. tostring(err))
		end
	end
end
Env.task = {
	wait = function(_t)
		if coroutine.isyieldable() and coroutine.running() then
			table.insert(parked, coroutine.running())
			coroutine.yield()
		end
		return 0
	end,
	spawn = function(fn, ...)
		local co = if type(fn) == "thread" then fn else coroutine.create(fn)
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			warn("task.spawn: " .. tostring(err) .. "\n" .. debug.traceback(co))
		end
		return co
	end,
	defer = function(fn, ...)
		return Env.task.spawn(fn, ...)
	end,
	delay = function(_t, fn, ...)
		if Env.immediateDelay then
			return Env.task.spawn(fn, ...)
		end
		return nil
	end,
	cancel = function() end,
	synchronize = function() end,
	desynchronize = function() end,
}

-- ---------------------------------------------------------------- class tree
local SUPER = {
	Frame = "GuiObject", ScrollingFrame = "GuiObject", TextLabel = "GuiObject", TextButton = "GuiButton",
	ImageLabel = "GuiObject", ImageButton = "GuiButton", TextBox = "GuiObject", ViewportFrame = "GuiObject",
	CanvasGroup = "GuiObject", VideoFrame = "GuiObject",
	GuiButton = "GuiObject", GuiObject = "GuiBase2d", ScreenGui = "LayerCollector", BillboardGui = "LayerCollector",
	SurfaceGui = "LayerCollector", LayerCollector = "GuiBase2d", GuiBase2d = "Instance",
	UIListLayout = "UIGridStyleLayout", UIGridLayout = "UIGridStyleLayout", UIGridStyleLayout = "UILayout",
	UILayout = "UIComponent", UICorner = "UIComponent", UIStroke = "UIComponent", UIGradient = "UIComponent",
	UIScale = "UIComponent", UIPadding = "UIComponent", UITextSizeConstraint = "UIConstraint",
	UISizeConstraint = "UIConstraint", UIAspectRatioConstraint = "UIConstraint", UIConstraint = "UIComponent",
	UIComponent = "Instance", Part = "BasePart", MeshPart = "BasePart", BasePart = "PVInstance", Model = "PVInstance",
	PVInstance = "Instance", BlurEffect = "PostEffect", ColorCorrectionEffect = "PostEffect", BloomEffect = "PostEffect",
	DepthOfFieldEffect = "PostEffect", SunRaysEffect = "PostEffect", PostEffect = "Instance", Sound = "Instance",
	Camera = "Instance", Folder = "Instance", Player = "Instance", RemoteFunction = "Instance", RemoteEvent = "Instance",
	BindableEvent = "Instance", WorldModel = "Model", Attachment = "Instance", ParticleEmitter = "Instance",
	PointLight = "Instance", Highlight = "Instance", Beam = "Instance", Trail = "Instance", Humanoid = "Instance",
}
local function isA(class: string, want: string): boolean
	local c = class
	while c do
		if c == want then
			return true
		end
		c = SUPER[c]
	end
	return want == "Instance"
end

local white = Color3.new(1, 1, 1)
local DEFAULTS = {
	GuiObject = {
		Size = UDim2.fromOffset(100, 100), Position = UDim2.new(), AnchorPoint = Vector2.new(0, 0), Visible = true,
		ZIndex = 1, BackgroundTransparency = 0, BackgroundColor3 = white, BorderSizePixel = 1, Rotation = 0,
		ClipsDescendants = false, AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = 0, Active = false,
		SizeConstraint = Enum.SizeConstraint.RelativeXY, Selectable = false,
	},
	TextLabel = { Text = "Label", TextColor3 = Color3.fromRGB(27, 42, 53), TextSize = 14, TextScaled = false, Font = Enum.Font.Legacy,
		TextTransparency = 0, TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = false, RichText = false, LineHeight = 1, MaxVisibleGraphemes = -1 },
	TextButton = { Text = "Button", AutoButtonColor = true },
	TextBox = { Text = "", PlaceholderText = "", ClearTextOnFocus = true },
	ImageLabel = { Image = "", ImageColor3 = white, ImageTransparency = 0, ImageRectOffset = Vector2.zero,
		ImageRectSize = Vector2.zero, ScaleType = Enum.ScaleType.Stretch },
	ScrollingFrame = { CanvasSize = UDim2.new(0, 0, 2, 0), CanvasPosition = Vector2.zero, ScrollBarThickness = 12,
		AutomaticCanvasSize = Enum.AutomaticSize.None, ScrollingDirection = Enum.ScrollingDirection.XY },
	ViewportFrame = { Ambient = Color3.fromRGB(200, 200, 200), LightColor = white, ImageTransparency = 0 },
	CanvasGroup = { GroupTransparency = 0, GroupColor3 = white },
	ScreenGui = { Enabled = true, DisplayOrder = 0, IgnoreGuiInset = false, ResetOnSpawn = true },
	UIStroke = { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0, Enabled = true, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual },
	UICorner = { CornerRadius = UDim.new(0, 8) },
	UIScale = { Scale = 1 },
	UIGradient = { Rotation = 0, Offset = Vector2.zero, Enabled = true },
	UIPadding = { PaddingLeft = UDim.new(), PaddingRight = UDim.new(), PaddingTop = UDim.new(), PaddingBottom = UDim.new() },
	UITextSizeConstraint = { MaxTextSize = 100, MinTextSize = 1 },
	UISizeConstraint = { MinSize = Vector2.zero, MaxSize = Vector2.new(math.huge, math.huge) },
	UIAspectRatioConstraint = { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Width, AspectType = Enum.AspectType.FitWithinMaxSize },
	UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Top, Wraps = false },
	UIGridLayout = { FillDirection = Enum.FillDirection.Horizontal, CellSize = UDim2.fromOffset(100, 100), CellPadding = UDim2.fromOffset(5, 5),
		SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Top, FillDirectionMaxCells = 0, StartCorner = Enum.StartCorner.TopLeft },
	Camera = { FieldOfView = 70, CFrame = roblox.CFrame.new(), CameraType = Enum.CameraType.Custom },
	Sound = { Volume = 0.5, PlaybackSpeed = 1, Playing = false, TimePosition = 0, Looped = false, SoundId = "" },
	BlurEffect = { Size = 24, Enabled = true },
	ColorCorrectionEffect = { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = white, Enabled = true },
	BloomEffect = { Intensity = 1, Size = 24, Threshold = 2, Enabled = true },
	Part = { Size = Vector3.new(4, 1, 2), CFrame = roblox.CFrame.new(), Position = Vector3.zero, Anchored = false, Transparency = 0 },
}
local function defaultOf(class: string, key: string)
	local c = class
	while c do
		local d = DEFAULTS[c]
		if d and d[key] ~= nil then
			return d[key]
		end
		c = SUPER[c]
	end
	return nil
end

local EVENTS = {
	Activated = true, MouseButton1Down = true, MouseButton1Up = true, MouseButton1Click = true, MouseButton2Click = true,
	MouseEnter = true, MouseLeave = true, MouseMoved = true, InputBegan = true, InputEnded = true, InputChanged = true,
	Changed = true, Destroying = true, ChildAdded = true, ChildRemoved = true, DescendantAdded = true, AncestryChanged = true,
	FocusLost = true, Focused = true, Heartbeat = true, RenderStepped = true, Stepped = true, Completed = true,
	CharacterAdded = true, CharacterRemoving = true, PlayerAdded = true, PlayerRemoving = true, OnClientEvent = true,
	Event = true, Ended = true, Loaded = true, Played = true, DidLoop = true, TouchTap = true, SelectionGained = true,
	SelectionLost = true, LastInputTypeChanged = true, TouchStarted = true, TouchEnded = true, JumpRequest = true,
	WindowFocused = true, WindowFocusReleased = true, TouchSwipe = true, MenuOpened = true, Died = true, Touched = true, AttributeChanged = true,
	PreSimulation = true, PostSimulation = true, PreRender = true, PreAnimation = true, Triggered = true, TriggerEnded = true,
	PromptTriggered = true, PromptShown = true, PromptHidden = true, MouseWheelForward = true, MouseWheelBackward = true,
}

local Instance = {}
local INST = {} -- [proxy] = data
local methods = {}

local function proxyOf(data)
	return data.proxy
end

local function newInstance(class: string)
	local data = { class = class, props = { Name = class }, children = {}, parent = nil, attrs = {}, signals = {}, propSignals = {}, attrSignals = {} }
	local proxy = newproxy(true)
	data.proxy = proxy
	INST[proxy] = data
	local mt = getmetatable(proxy)
	mt.__index = function(_, key)
		if key == "ClassName" then
			return data.class
		elseif key == "Parent" then
			return data.parent and data.parent.proxy
		elseif key == "AbsoluteSize" or key == "AbsolutePosition" then
			local r = Env.rect(data)
			if key == "AbsoluteSize" then
				return Vector2.new(r.w, r.h)
			end
			return Vector2.new(r.x, r.y)
		elseif key == "AbsoluteRotation" then
			return data.props.Rotation or 0
		elseif key == "TextBounds" then
			local r = Env.rect(data)
			local w, h = Env.textBounds(data, r)
			return Vector2.new(w, h)
		elseif key == "AbsoluteContentSize" then
			local p = data.parent
			if p then
				local cw, ch = Env.contentSize(p)
				return Vector2.new(cw, ch)
			end
			return Vector2.zero
		elseif key == "AbsoluteCanvasSize" or key == "AbsoluteWindowSize" then
			local r = Env.rect(data)
			return Vector2.new(r.w, r.h)
		elseif key == "TextFits" then
			return true
		end
		local m = methods[key]
		if m then
			return m
		end
		local v = data.props[key]
		if v ~= nil then
			return v
		end
		if EVENTS[key] then
			local s = data.signals[key]
			if not s then
				s = Signal.new()
				data.signals[key] = s
			end
			return s
		end
		local d = defaultOf(data.class, key)
		if d ~= nil then
			return d
		end
		-- child by name (game.Workspace, folder.Child)
		for _, c in data.children do
			if c.props.Name == key then
				return c.proxy
			end
		end
		return nil
	end
	mt.__newindex = function(_, key, value)
		gen += 1
		if key == "Parent" then
			local np = value and INST[value]
			if data.parent then
				local list = data.parent.children
				for i, c in list do
					if c == data then
						table.remove(list, i)
						break
					end
				end
			end
			data.parent = np
			if np then
				table.insert(np.children, data)
			end
			return
		end
		data.props[key] = value
		local s = data.propSignals[key]
		if s then
			s:Fire()
		end
	end
	mt.__tostring = function()
		return data.props.Name
	end
	mt.__type = "Instance"
	return proxy
end

function Instance.new(class: string, parent: any?)
	local p = newInstance(class)
	if parent then
		p.Parent = parent
	end
	return p
end
Env.Instance = Instance
Env.data = function(p)
	return INST[p]
end

local function find(data, name, recursive)
	for _, c in data.children do
		if c.props.Name == name then
			return c.proxy
		end
	end
	if recursive then
		for _, c in data.children do
			local r = find(c, name, true)
			if r then
				return r
			end
		end
	end
	return nil
end

function methods.FindFirstChild(self, name, recursive)
	return find(INST[self], name, recursive)
end
function methods.WaitForChild(self, name, _timeout)
	local r = find(INST[self], name, false)
	if r then
		return r
	end
	local d = INST[self]
	if d.waitHook then
		return d.waitHook(name)
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = self
	return f
end
function methods.FindFirstChildOfClass(self, class)
	for _, c in INST[self].children do
		if c.class == class then
			return c.proxy
		end
	end
	return nil
end
function methods.FindFirstChildWhichIsA(self, class, recursive)
	for _, c in INST[self].children do
		if isA(c.class, class) then
			return c.proxy
		end
	end
	if recursive then
		for _, c in INST[self].children do
			local r = methods.FindFirstChildWhichIsA(c.proxy, class, true)
			if r then
				return r
			end
		end
	end
	return nil
end
function methods.FindFirstAncestorOfClass(self, class)
	local p = INST[self].parent
	while p do
		if p.class == class then
			return p.proxy
		end
		p = p.parent
	end
	return nil
end
function methods.FindFirstAncestorWhichIsA(self, class)
	local p = INST[self].parent
	while p do
		if isA(p.class, class) then
			return p.proxy
		end
		p = p.parent
	end
	return nil
end
function methods.FindFirstAncestor(self, name)
	local p = INST[self].parent
	while p do
		if p.props.Name == name then
			return p.proxy
		end
		p = p.parent
	end
	return nil
end
function methods.GetChildren(self)
	local out = {}
	for _, c in INST[self].children do
		table.insert(out, c.proxy)
	end
	return out
end
function methods.GetDescendants(self)
	local out = {}
	local function walk(d)
		for _, c in d.children do
			table.insert(out, c.proxy)
			walk(c)
		end
	end
	walk(INST[self])
	return out
end
function methods.IsA(self, class)
	return isA(INST[self].class, class)
end
function methods.IsDescendantOf(self, other)
	local o = INST[other]
	local p = INST[self].parent
	while p do
		if p == o then
			return true
		end
		p = p.parent
	end
	return false
end
function methods.Destroy(self)
	local d = INST[self]
	if d.signals.Destroying then
		d.signals.Destroying:Fire()
	end
	self.Parent = nil
	d.destroyed = true
end
function methods.Remove(self)
	self.Parent = nil
end
function methods.ClearAllChildren(self)
	for _, c in table.clone(INST[self].children) do
		methods.Destroy(c.proxy)
	end
end
function methods.Clone(self)
	local d = INST[self]
	local p = Instance.new(d.class)
	local nd = INST[p]
	for k, v in d.props do
		nd.props[k] = v
	end
	for k, v in d.attrs do
		nd.attrs[k] = v
	end
	for _, c in d.children do
		methods.Clone(c.proxy).Parent = p
	end
	return p
end
function methods.GetPropertyChangedSignal(self, prop)
	local d = INST[self]
	local s = d.propSignals[prop]
	if not s then
		s = Signal.new()
		d.propSignals[prop] = s
	end
	return s
end
function methods.GetAttributeChangedSignal(self, name)
	local d = INST[self]
	local s = d.attrSignals[name]
	if not s then
		s = Signal.new()
		d.attrSignals[name] = s
	end
	return s
end
function methods.SetAttribute(self, k, v)
	INST[self].attrs[k] = v
end
function methods.GetAttribute(self, k)
	return INST[self].attrs[k]
end
function methods.GetAttributes(self)
	return table.clone(INST[self].attrs)
end
function methods.GetFullName(self)
	local parts = {}
	local d = INST[self]
	while d do
		table.insert(parts, 1, d.props.Name)
		d = d.parent
	end
	return table.concat(parts, ".")
end
function methods.GetService(self, name)
	return Env.service(name)
end
function methods.FindService(self, name)
	return Env.service(name)
end
-- assorted no-op / stub methods used by client code
for _, n in { "Play", "Stop", "Pause", "Resume", "Emit", "Clear", "PivotTo", "SetPrimaryPartCFrame", "BreakJoints",
	"SetCore", "SetCoreGuiEnabled", "PreloadAsync", "AddItem", "BindToRenderStep", "UnbindFromRenderStep",
	"ScaleTo", "SetNetworkOwner", "MoveTo", "LoadAnimation", "ApplyImpulse", "AddTag", "RemoveTag", "FireServer", "Fire",
	"CaptureFocus", "ReleaseFocus", "Select", "BindActionAtPriority", "BindAction", "UnbindAction", "TweenSize", "TweenPosition", "TweenSizeAndPosition" } do
	methods[n] = function()
		return nil
	end
end
function methods.InvokeServer(self, ...)
	if Env.onInvoke then
		return Env.onInvoke(INST[self].props.Name, ...)
	end
	return false
end
function methods.GetPivot()
	return roblox.CFrame.new()
end
function methods.GetBoundingBox()
	return roblox.CFrame.new(), Vector3.new(4, 4, 4)
end
function methods.GetExtentsSize()
	return Vector3.new(4, 4, 4)
end
function methods.GetScale()
	return 1
end
function methods.HasTag()
	return false
end
function methods.GetTags()
	return {}
end
function methods.GetServerTimeNow()
	return os.clock()
end
function methods.GetPlayers()
	return { Env.player }
end
function methods.GetMouse()
	return Instance.new("Folder")
end
function methods.GetLastInputType()
	return if Env.touch then Enum.UserInputType.Touch else Enum.UserInputType.MouseButton1
end
function methods.GetGamepadConnected()
	return false
end
function methods.IsKeyDown()
	return false
end
function methods.GetMouseLocation()
	return Vector2.zero
end
function methods.IsStudio()
	return true
end
function methods.IsClient()
	return true
end
function methods.IsServer()
	return false
end
function methods.IsRunning()
	return true
end
function methods.JSONEncode(_, v)
	return serde.encode("json", v)
end
function methods.JSONDecode(_, s)
	return serde.decode("json", s)
end
function methods.GenerateGUID()
	return "00000000-0000-0000-0000-000000000000"
end
function methods.GetTextSize(_, text, size, _font, _frame)
	return Vector2.new(#text * size * 0.55, size)
end
function methods.WorldToViewportPoint(_, _p)
	return Vector3.new(640, 360, 10), true
end
function methods.WorldToScreenPoint(_, _p)
	return Vector3.new(640, 360, 10), true
end
function methods.ViewportPointToRay()
	return { Origin = Vector3.zero, Direction = Vector3.new(0, 0, -1) }
end
function methods.GetPartBoundsInBox()
	return {}
end
function methods.Raycast()
	return nil
end
function methods.Create(_, obj, _info, props)
	-- TweenService:Create: jump to the end value when played
	local tw = { Completed = Signal.new(), PlaybackState = Enum.PlaybackState.Begin }
	function tw.Play()
		for k, v in props do
			obj[k] = v
		end
		tw.PlaybackState = Enum.PlaybackState.Completed
	end
	tw.Cancel = function() end
	tw.Pause = function() end
	tw.Destroy = function() end
	return tw
end
function methods.GetValue(_, alpha)
	return alpha
end

-- ---------------------------------------------------------------- services
local services = {}
local game = newInstance("DataModel")
INST[game].props.Name = "Game"
Env.game = game
function Env.service(name)
	local s = services[name]
	if s then
		return s
	end
	local class = name
	s = Instance.new(class)
	s.Name = name
	s.Parent = game
	services[name] = s
	return s
end
local workspace = Env.service("Workspace")
local cam = Instance.new("Camera")
cam.Name = "Camera"
cam.Parent = workspace
INST[workspace].props.CurrentCamera = cam
INST[cam].props.ViewportSize = Env.viewport
Env.camera = cam
Env.workspace = workspace

local players = Env.service("Players")
local player = Instance.new("Player")
player.Name = "Tester"
INST[player].props.UserId = 1
INST[player].props.DisplayName = "Tester"
player.Parent = players
local pg = Instance.new("Folder")
pg.Name = "PlayerGui"
pg.Parent = player
INST[players].props.LocalPlayer = player
Env.player = player
Env.playerGui = pg

local uis = Env.service("UserInputService")
function Env.setInput(touch: boolean)
	Env.touch = touch
	INST[uis].props.TouchEnabled = touch
	INST[uis].props.KeyboardEnabled = not touch
	INST[uis].props.MouseEnabled = not touch
	INST[uis].props.GamepadEnabled = false
end
Env.setInput(false)

function Env.setViewport(w: number, h: number)
	Env.viewport = Vector2.new(w, h)
	INST[cam].props.ViewportSize = Env.viewport
	gen += 1
	local s = INST[cam].propSignals.ViewportSize
	if s then
		s:Fire()
	end
	for _, g in INST[pg].children do
		local ss = g.propSignals.AbsoluteSize
		if ss then
			ss:Fire()
		end
	end
end

-- ---------------------------------------------------------------- module loader (Rojo layout)
local cache = {}
local nodeMt = {}
local function node(path: string)
	return setmetatable({ __path = path }, nodeMt)
end
local function childNode(n, name)
	return node(rawget(n, "__path") .. "/" .. name)
end
nodeMt.__index = function(n, key)
	if key == "Parent" then
		return node((string.match(rawget(n, "__path"), "^(.*)/[^/]+$")))
	elseif key == "WaitForChild" or key == "FindFirstChild" then
		return childNode
	elseif key == "Name" then
		return (string.match(rawget(n, "__path"), "([^/]+)$"))
	end
	return childNode(n, key)
end

local root = "."
local load
local function envFor(path)
	local e = {
		script = node(path),
		require = function(x)
			return load(x)
		end,
		game = game,
		workspace = workspace,
		Instance = Instance,
		task = Env.task,
		UDim2 = UDim2, UDim = UDim, Vector2 = Vector2, Vector3 = Vector3, Color3 = Color3, Enum = Enum,
		ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		NumberRange = roblox.NumberRange, CFrame = roblox.CFrame, Rect = roblox.Rect, Font = roblox.Font,
		BrickColor = roblox.BrickColor, Ray = roblox.Ray, Region3 = roblox.Region3, PhysicalProperties = roblox.PhysicalProperties,
		Random = { new = function(seed)
			local x = math.floor(tonumber(seed) or os.clock() * 1e6) % 2147483647 + 1
			local function nxt()
				x = (x * 16807) % 2147483647
				return x / 2147483647
			end
			return {
				NextNumber = function(_, a, b)
					a, b = a or 0, b or 1
					return a + (b - a) * nxt()
				end,
				NextInteger = function(_, a, b)
					return a + math.floor(nxt() * (b - a + 1))
				end,
			}
		end },
		TweenInfo = { new = function(...)
			return { args = { ... } }
		end },
		tick = os.clock, time = os.clock, elapsedTime = os.clock, settings = function()
			return {}
		end,
		typeof = function(v)
			if type(v) == "userdata" and INST[v] then
				return "Instance"
			end
			return typeof(v)
		end,
		warn = function(...)
			if Env.verbose then
				print("[warn]", ...)
			end
		end,
		print = function(...)
			if Env.verbose then
				print(...)
			end
		end,
		DateTime = { now = function()
			return { UnixTimestamp = os.time(), UnixTimestampMillis = os.time() * 1000 }
		end },
	}
	return setmetatable(e, { __index = _G })
end
load = function(n)
	if type(n) ~= "table" or rawget(n, "__path") == nil then
		error("require of non-module " .. tostring(n))
	end
	local path = rawget(n, "__path")
	if cache[path] ~= nil then
		return cache[path]
	end
	local file = root .. "/" .. path .. ".luau"
	if not fs.isFile(file) then
		file = root .. "/" .. path .. "/init.luau"
	end
	local chunk = luau.load(fs.readFile(file), { debugName = path, environment = envFor(path) })
	local result = chunk()
	cache[path] = result
	return result
end
function Env.require(path: string)
	return load(node(path))
end

-- Rojo mapping: ReplicatedStorage.Shared -> src/shared, StarterPlayerScripts.Client -> src/client
local rs = Env.service("ReplicatedStorage")
INST[rs].waitHook = function(name)
	if name == "Shared" then
		return node("src/shared") :: any
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = rs
	if name == "Net" then
		INST[f].waitHook = function(n2)
			local r = Instance.new("RemoteFunction")
			r.Name = n2
			r.Parent = f
			return r
		end
	end
	return f
end
-- the Shared node must also answer :WaitForChild on its children (Generated)
local lighting = Env.service("Lighting")
INST[lighting].props.ClockTime = 14

-- ---------------------------------------------------------------- layout engine
local function udim(u, size)
	return u.Scale * size + u.Offset
end

local function uiScale(data)
	for _, c in data.children do
		if c.class == "UIScale" then
			return c.props.Scale or 1
		end
	end
	return 1
end
local function child(data, class)
	for _, c in data.children do
		if c.class == class then
			return c
		end
	end
	return nil
end

local cacheGen, rectCache = -1, {}

local textWidth -- forward

-- content box of a container (after UIPadding), in absolute pixels, plus the cumulative scale k
local function contentBox(data)
	local r = Env.rect(data)
	local pad = child(data, "UIPadding")
	local x, y, w, h = r.x, r.y, r.w, r.h
	if pad then
		local pl = udim(pad.props.PaddingLeft or UDim.new(), r.w) * (r.k)
		local pr = udim(pad.props.PaddingRight or UDim.new(), r.w) * (r.k)
		local pt = udim(pad.props.PaddingTop or UDim.new(), r.h) * (r.k)
		local pb = udim(pad.props.PaddingBottom or UDim.new(), r.h) * (r.k)
		-- scale part of padding should not be multiplied by k
		x, y, w, h = x + pl, y + pt, w - pl - pr, h - pt - pb
	end
	return { x = x, y = y, w = math.max(w, 0), h = math.max(h, 0), k = r.k }
end

local function isGui(d)
	return isA(d.class, "GuiObject")
end
local function visible(d)
	local v = d.props.Visible
	if v == nil then
		return true
	end
	return v
end

local function sortedKids(data, layout)
	local kids = {}
	for i, c in data.children do
		if isGui(c) and visible(c) then
			table.insert(kids, { d = c, i = i })
		end
	end
	local byName = layout.props.SortOrder == Enum.SortOrder.Name
	table.sort(kids, function(a, b)
		if byName then
			return (a.d.props.Name or "") < (b.d.props.Name or "")
		end
		local la, lb = a.d.props.LayoutOrder or 0, b.d.props.LayoutOrder or 0
		if la ~= lb then
			return la < lb
		end
		return a.i < b.i
	end)
	return kids
end

-- natural size of a gui object (before positioning) given its parent's content box
local function naturalSize(d, pb)
	local size = d.props.Size or UDim2.fromOffset(100, 100)
	local k = pb.k * uiScale(d)
	local w = size.X.Scale * pb.w + size.X.Offset * pb.k
	local h = size.Y.Scale * pb.h + size.Y.Offset * pb.k
	w *= uiScale(d)
	h *= uiScale(d)
	local auto = d.props.AutomaticSize
	if auto and auto ~= Enum.AutomaticSize.None then
		local ax = auto == Enum.AutomaticSize.X or auto == Enum.AutomaticSize.XY
		local ay = auto == Enum.AutomaticSize.Y or auto == Enum.AutomaticSize.XY
		local cw, ch = 0, 0
		if isA(d.class, "TextLabel") or isA(d.class, "TextButton") or isA(d.class, "TextBox") then
			local ts = (d.props.TextSize or 14) * k
			cw = textWidth(d, ts)
			ch = ts * 1.15
		end
		-- children extents (layouts stack, others by offset size)
		local layout = child(d, "UIListLayout")
		local fake = { x = 0, y = 0, w = w, h = h, k = k }
		if layout then
			local horiz = layout.props.FillDirection == Enum.FillDirection.Horizontal
			local pad = udim(layout.props.Padding or UDim.new(), if horiz then w else h) * 1
			local sumMain, maxCross, n = 0, 0, 0
			for _, e in sortedKids(d, layout) do
				local sw, sh = naturalSize(e.d, fake)
				n += 1
				if horiz then
					sumMain += sw
					maxCross = math.max(maxCross, sh)
				else
					sumMain += sh
					maxCross = math.max(maxCross, sw)
				end
			end
			sumMain += math.max(n - 1, 0) * (layout.props.Padding and layout.props.Padding.Offset * k or 0)
			_ = pad
			if horiz then
				cw, ch = math.max(cw, sumMain), math.max(ch, maxCross)
			else
				cw, ch = math.max(cw, maxCross), math.max(ch, sumMain)
			end
		else
			for _, c in d.children do
				if isGui(c) and visible(c) then
					local s = c.props.Size or UDim2.fromOffset(100, 100)
					local p = c.props.Position or UDim2.new()
					cw = math.max(cw, (s.X.Offset + p.X.Offset) * k)
					ch = math.max(ch, (s.Y.Offset + p.Y.Offset) * k)
				end
			end
		end
		local pad = child(d, "UIPadding")
		if pad then
			cw += ((pad.props.PaddingLeft and pad.props.PaddingLeft.Offset or 0) + (pad.props.PaddingRight and pad.props.PaddingRight.Offset or 0)) * k
			ch += ((pad.props.PaddingTop and pad.props.PaddingTop.Offset or 0) + (pad.props.PaddingBottom and pad.props.PaddingBottom.Offset or 0)) * k
		end
		if ax then
			w = math.max(w, cw)
		end
		if ay then
			h = math.max(h, ch)
		end
	end
	local sc = child(d, "UISizeConstraint")
	if sc then
		local mn, mx = sc.props.MinSize or Vector2.zero, sc.props.MaxSize or Vector2.new(math.huge, math.huge)
		w = math.clamp(w, mn.X * pb.k, math.max(mn.X * pb.k, mx.X * pb.k))
		h = math.clamp(h, mn.Y * pb.k, math.max(mn.Y * pb.k, mx.Y * pb.k))
	end
	local ar = child(d, "UIAspectRatioConstraint")
	if ar then
		local r = ar.props.AspectRatio or 1
		if w / math.max(h, 0.001) > r then
			w = h * r
		else
			h = w / r
		end
	end
	return w, h, k
end

function Env.contentSize(data)
	local layout = child(data, "UIListLayout") or child(data, "UIGridLayout")
	if not layout then
		return 0, 0
	end
	local x1, y1 = 0, 0
	local cb = contentBox(data)
	for _, e in sortedKids(data, layout) do
		local r = Env.rect(e.d)
		x1 = math.max(x1, r.x + r.w - cb.x)
		y1 = math.max(y1, r.y + r.h - cb.y)
	end
	local k = math.max(cb.k, 0.0001)
	return x1 / k, y1 / k
end

-- positions of the children of a layout container: { [childData] = {x,y,w,h,k} }
local function layoutChildren(data)
	local cb = contentBox(data)
	local list = child(data, "UIListLayout")
	local grid = child(data, "UIGridLayout")
	local out = {}
	if data.class == "ScrollingFrame" then
		-- children live on the canvas: scrolling does not change their size base for scale=0 items
		local cs = data.props.CanvasSize or UDim2.new(0, 0, 2, 0)
		local auto = data.props.AutomaticCanvasSize
		local ch = cs.Y.Scale * cb.h + cs.Y.Offset * cb.k
		local cw = cs.X.Scale * cb.w + cs.X.Offset * cb.k
		if auto == Enum.AutomaticSize.Y or auto == Enum.AutomaticSize.XY then
			ch = cb.h
		end
		if auto == Enum.AutomaticSize.X or auto == Enum.AutomaticSize.XY then
			cw = cb.w
		end
		cb.w = math.max(cb.w - (data.props.ScrollBarThickness or 12) * cb.k * 0, cw, cb.w)
		cb.h = math.max(ch, cb.h)
		local cp = data.props.CanvasPosition or Vector2.zero
		cb.x -= cp.X * cb.k
		cb.y -= cp.Y * cb.k
	end
	if list then
		local horiz = list.props.FillDirection == Enum.FillDirection.Horizontal
		local padU = list.props.Padding or UDim.new()
		local pad = udim(padU, 0) + padU.Scale * (if horiz then cb.w else cb.h)
		pad = padU.Scale * (if horiz then cb.w else cb.h) + padU.Offset * cb.k
		local items = {}
		local total = 0
		for _, e in sortedKids(data, list) do
			local w, h, k = naturalSize(e.d, cb)
			table.insert(items, { d = e.d, w = w, h = h, k = k })
			total += if horiz then w else h
		end
		total += math.max(#items - 1, 0) * pad
		local ha, va = list.props.HorizontalAlignment, list.props.VerticalAlignment
		local cursor
		if horiz then
			cursor = cb.x
			if ha == Enum.HorizontalAlignment.Center then
				cursor = cb.x + (cb.w - total) / 2
			elseif ha == Enum.HorizontalAlignment.Right then
				cursor = cb.x + cb.w - total
			end
		else
			cursor = cb.y
			if va == Enum.VerticalAlignment.Center then
				cursor = cb.y + (cb.h - total) / 2
			elseif va == Enum.VerticalAlignment.Bottom then
				cursor = cb.y + cb.h - total
			end
		end
		for _, it in items do
			local x, y
			if horiz then
				x = cursor
				y = cb.y
				if va == Enum.VerticalAlignment.Center then
					y = cb.y + (cb.h - it.h) / 2
				elseif va == Enum.VerticalAlignment.Bottom then
					y = cb.y + cb.h - it.h
				end
				cursor += it.w + pad
			else
				y = cursor
				x = cb.x
				if ha == Enum.HorizontalAlignment.Center then
					x = cb.x + (cb.w - it.w) / 2
				elseif ha == Enum.HorizontalAlignment.Right then
					x = cb.x + cb.w - it.w
				end
				cursor += it.h + pad
			end
			out[it.d] = { x = x, y = y, w = it.w, h = it.h, k = it.k }
		end
	elseif grid then
		local cs = grid.props.CellSize or UDim2.fromOffset(100, 100)
		local cp = grid.props.CellPadding or UDim2.fromOffset(5, 5)
		local cw = cs.X.Scale * cb.w + cs.X.Offset * cb.k
		local chh = cs.Y.Scale * cb.h + cs.Y.Offset * cb.k
		local px = cp.X.Scale * cb.w + cp.X.Offset * cb.k
		local py = cp.Y.Scale * cb.h + cp.Y.Offset * cb.k
		local horiz = grid.props.FillDirection ~= Enum.FillDirection.Vertical
		local perLine
		if horiz then
			perLine = math.max(1, math.floor((cb.w + px) / (cw + px)))
		else
			perLine = math.max(1, math.floor((cb.h + py) / (chh + py)))
		end
		local maxc = grid.props.FillDirectionMaxCells or 0
		if maxc > 0 then
			perLine = math.min(perLine, maxc)
		end
		local kids = sortedKids(data, grid)
		local lineW = math.min(#kids, perLine) * (cw + px) - px
		local x0 = cb.x
		if horiz and grid.props.HorizontalAlignment == Enum.HorizontalAlignment.Center then
			x0 = cb.x + (cb.w - lineW) / 2
		elseif horiz and grid.props.HorizontalAlignment == Enum.HorizontalAlignment.Right then
			x0 = cb.x + cb.w - lineW
		end
		for i, e in kids do
			local idx = i - 1
			local a, b = idx % perLine, idx // perLine
			local col, row = if horiz then a else b, if horiz then b else a
			out[e.d] = { x = x0 + col * (cw + px), y = cb.y + row * (chh + py), w = cw, h = chh, k = cb.k * uiScale(e.d) }
		end
	end
	return out, cb
end

function Env.rect(data)
	if cacheGen ~= gen then
		cacheGen = gen
		rectCache = {}
	end
	local hit = rectCache[data]
	if hit then
		return hit
	end
	local r
	if data.class == "ScreenGui" or data.class == "Folder" or data.class == "Player" or not data.parent or not isA(data.class, "GuiBase2d") then
		r = { x = 0, y = 0, w = Env.viewport.X, h = Env.viewport.Y, k = 1 }
	else
		local p = data.parent
		local positioned = nil
		if child(p, "UIListLayout") or child(p, "UIGridLayout") then
			local map = layoutChildren(p)
			positioned = map[data]
		end
		if positioned then
			r = positioned
		else
			local pb = contentBox(p)
			if p.class == "ScrollingFrame" then
				local _, cb2 = layoutChildren(p)
				pb = cb2
			end
			local w, h, k = naturalSize(data, pb)
			local pos = data.props.Position or UDim2.new()
			local ap = data.props.AnchorPoint or Vector2.zero
			local ax = pb.x + pos.X.Scale * pb.w + pos.X.Offset * pb.k
			local ay = pb.y + pos.Y.Scale * pb.h + pos.Y.Offset * pb.k
			r = { x = ax - ap.X * w, y = ay - ap.Y * h, w = w, h = h, k = k }
		end
	end
	rectCache[data] = r
	return r
end

-- ---------------------------------------------------------------- text measurement
local function fontKey(d)
	local f = d.props.Font
	if f == Enum.Font.LuckiestGuy then
		return "lg"
	end
	return "fr"
end
local function stripRich(s: string): string
	return (string.gsub(s, "<[^>]->", ""))
end
textWidth = function(d, size)
	local m = Env.metrics and Env.metrics[fontKey(d)]
	local s = tostring(d.props.Text or "")
	if d.props.RichText then
		s = stripRich(s)
	end
	local w = 0
	for _, cp in utf8.codes(s) do
		local ch = utf8.char(cp)
		local adv = m and m[ch] or 0.6
		w += adv * size
	end
	return w
end
Env.textWidth = textWidth
function Env.textBounds(d, r)
	local size = (d.props.TextSize or 14) * r.k
	if d.props.TextScaled then
		size = math.min(r.h, 100 * r.k)
	end
	return math.min(textWidth(d, size), r.w), size
end

-- ---------------------------------------------------------------- dump
local function enumName(e)
	return if e then e.Name else nil
end
local function c3(c)
	return if c then { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) } else nil
end
local function seqC(s)
	local out = {}
	for _, kp in s.Keypoints do
		table.insert(out, { kp.Time, c3(kp.Value) })
	end
	return out
end
local function seqN(s)
	local out = {}
	for _, kp in s.Keypoints do
		table.insert(out, { kp.Time, kp.Value })
	end
	return out
end

local function dumpNode(d, parentVisible)
	if not isA(d.class, "GuiBase2d") then
		return nil
	end
	local vis = parentVisible and visible(d)
	if d.class == "ScreenGui" then
		vis = parentVisible and (d.props.Enabled ~= false)
	end
	local r = Env.rect(d)
	local n: any = {
		class = d.class, name = d.props.Name, x = r.x, y = r.y, w = r.w, h = r.h, k = r.k,
		visible = vis, z = d.props.ZIndex or 1, rot = d.props.Rotation or 0, order = d.props.DisplayOrder,
		clip = d.props.ClipsDescendants == true or d.class == "ScrollingFrame",
	}
	if isA(d.class, "GuiObject") then
		n.bg = c3(d.props.BackgroundColor3 or white)
		n.bgT = d.props.BackgroundTransparency or 0
		if d.class == "CanvasGroup" then
			n.groupT = d.props.GroupTransparency or 0
		end
	end
	if isA(d.class, "TextLabel") or isA(d.class, "TextButton") or isA(d.class, "TextBox") then
		n.text = tostring(d.props.Text or (if d.class == "TextButton" then "Button" elseif d.class == "TextBox" then "" else "Label"))
		n.font = fontKey(d)
		n.tc = c3(d.props.TextColor3 or Color3.fromRGB(27, 42, 53))
		n.tT = d.props.TextTransparency or 0
		n.scaled = d.props.TextScaled == true
		n.ts = (d.props.TextSize or 14) * r.k
		n.wrap = d.props.TextWrapped == true
		n.rich = d.props.RichText == true
		n.ax = enumName(d.props.TextXAlignment) or "Center"
		n.ay = enumName(d.props.TextYAlignment) or "Center"
		n.lh = d.props.LineHeight or 1
		if d.props.TextStrokeTransparency and d.props.TextStrokeTransparency < 1 then
			n.tst = d.props.TextStrokeTransparency
			n.tsc = c3(d.props.TextStrokeColor3 or Color3.new(0, 0, 0))
		end
	end
	if isA(d.class, "ImageLabel") or isA(d.class, "ImageButton") then
		n.image = d.props.Image or ""
		n.ic = c3(d.props.ImageColor3 or white)
		n.iT = d.props.ImageTransparency or 0
		n.rectO = { (d.props.ImageRectOffset or Vector2.zero).X, (d.props.ImageRectOffset or Vector2.zero).Y }
		n.rectS = { (d.props.ImageRectSize or Vector2.zero).X, (d.props.ImageRectSize or Vector2.zero).Y }
		n.scale = enumName(d.props.ScaleType) or "Stretch"
		if d.props.TileSize then
			local ts = d.props.TileSize
			n.tile = { ts.X.Scale * r.w + ts.X.Offset * r.k, ts.Y.Scale * r.h + ts.Y.Offset * r.k }
		end
	end
	n.kids = {}
	for _, c in d.children do
		if c.class == "UICorner" then
			local cr = c.props.CornerRadius or UDim.new(0, 8)
			n.corner = cr.Scale * math.min(r.w, r.h) + cr.Offset * r.k
		elseif c.class == "UIStroke" and c.props.Enabled ~= false then
			n.stroke = {
				t = (c.props.Thickness or 1) * r.k, c = c3(c.props.Color or Color3.new(0, 0, 0)), tr = c.props.Transparency or 0,
				mode = enumName(c.props.ApplyStrokeMode) or "Contextual",
			}
		elseif c.class == "UIGradient" and c.props.Enabled ~= false then
			n.grad = {
				c = if c.props.Color then seqC(c.props.Color) else { { 0, { 255, 255, 255 } }, { 1, { 255, 255, 255 } } },
				t = if c.props.Transparency then seqN(c.props.Transparency) else nil,
				rot = c.props.Rotation or 0,
				off = { (c.props.Offset or Vector2.zero).X, (c.props.Offset or Vector2.zero).Y },
			}
		elseif c.class == "UITextSizeConstraint" then
			n.tmax = (c.props.MaxTextSize or 100) * r.k
			n.tmin = (c.props.MinTextSize or 1) * r.k
		else
			local cn = dumpNode(c, vis)
			if cn then
				table.insert(n.kids, cn)
			end
		end
	end
	return n
end

function Env.dump()
	local out = {}
	for _, g in INST[pg].children do
		local n = dumpNode(g, true)
		if n then
			table.insert(out, n)
		end
	end
	table.sort(out, function(a, b)
		return (a.order or 0) < (b.order or 0)
	end)
	return { w = Env.viewport.X, h = Env.viewport.Y, guis = out }
end

function Env.loadMetrics(path: string)
	if fs.isFile(path) then
		Env.metrics = serde.decode("json", fs.readFile(path))
	end
end

return Env

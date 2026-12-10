-- Juego: cámara, animaciones de la visita, lupa, móvil, ordenador y vitrina.
-- El servidor decide; este script sólo muestra el estado y pide acciones.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local C = require(RS:WaitForChild("Catalogo"))
local T = require(RS:WaitForChild("Taller"))
local locales = require(RS:WaitForChild("Locales"))
local api = RS:WaitForChild("Mostrador")
local player = Players.LocalPlayer

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

------------------------------------------------------------------ Idioma
local language = 1
local function L(key, ...)
	local text = locales[language].text[key] or key
	if select("#", ...) == 0 then return text end
	return string.format(text, ...)
end
local function money(n)
	local digits = tostring(math.floor(math.abs(n) + 0.5))
	local sep = locales[language].thousands or ","
	local out = digits:reverse():gsub("(%d%d%d)", "%1" .. sep):reverse()
	if out:sub(1, #sep) == sep then out = out:sub(#sep + 1) end
	return (n < 0 and "-" or "") .. string.format(locales[language].money or "€%s", out)
end
local function messageText(m)
	if type(m) == "string" then return L(m) end
	if type(m) ~= "table" then return "" end
	local args = {}
	for i = 2, #m do
		local v = m[i]
		args[i - 1] = type(v) == "number" and money(v) or L(tostring(v))
	end
	return L(m[1], table.unpack(args))
end

------------------------------------------------------------------ Estado
local s = api:InvokeServer("sync")
local busy = false
local render
local page = "counter" -- counter | inspect | phone | computer | display
local phoneTab = "feed" -- feed | camera | news
local computerTab = "archive" -- archive | stocks
local stockBrand = 1
local selected = nil -- pieza elegida en la vitrina
local camShot = {id = nil, yaw = 0.6, pitch = 0.25, dist = 4.8}
local decision = nil -- {id} tarjeta "quedártela o venderla"
local displayedCash = s.cash

------------------------------------------------------------------ Interfaz: utilidades
local palette = {
	ink = Color3.fromHex("F6EBD4"), dim = Color3.fromHex("BFB39A"), panel = Color3.fromHex("1B2B26"),
	panel2 = Color3.fromHex("243832"), green = Color3.fromHex("38574D"), orange = Color3.fromHex("D9733A"),
	gold = Color3.fromHex("E8B04A"), paper = Color3.fromHex("F3EBDD"), dark = Color3.fromHex("121A17"),
}
local gui = Instance.new("ScreenGui")
gui.Name = "LostPair"
gui.ResetOnSpawn = false
gui.AutoLocalize = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function obj(class, parent, props)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) obj("UICorner", o, {CornerRadius = UDim.new(0, r or 10)}) return o end
local function stroke(o, color, t) obj("UIStroke", o, {Color = color or palette.gold, Thickness = t or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}) return o end
local function pad(o, p) obj("UIPadding", o, {PaddingTop = UDim.new(0, p), PaddingBottom = UDim.new(0, p), PaddingLeft = UDim.new(0, p), PaddingRight = UDim.new(0, p)}) return o end
local function list(o, padding, horizontal, align)
	return obj("UIListLayout", o, {Padding = UDim.new(0, padding or 6), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Center})
end
local function text(parent, t, size, props)
	local l = obj("TextLabel", parent, {Text = t, TextSize = size or 15, Font = Enum.Font.GothamMedium, TextColor3 = palette.ink,
		BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, size or 15)})
	for k, v in pairs(props or {}) do l[k] = v end
	return l
end
local function button(parent, t, fn, props)
	local b = obj("TextButton", parent, {Text = t, TextSize = 15, Font = Enum.Font.GothamBold, TextColor3 = palette.ink,
		BackgroundColor3 = palette.green, Size = UDim2.new(1, 0, 0, 40), TextWrapped = true, AutoButtonColor = true})
	corner(b, 10)
	for k, v in pairs(props or {}) do b[k] = v end
	b.Activated:Connect(function()
		if not busy then fn() end
	end)
	return b
end
local function scaled(o, max)
	o.TextScaled = true
	obj("UITextSizeConstraint", o, {MaxTextSize = max or 18, MinTextSize = 9})
	return o
end

------------------------------------------------------------------ Arrastrar y zoom (ratón, trackpad y dedo)
local drag = nil
local zoomHandler = nil
local pinchLast = nil
local function draggable(g, fn)
	g.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			-- Mientras se arrastra el visor, la lista que lo contiene no se desplaza.
			local scroller = g:FindFirstAncestorWhichIsA("ScrollingFrame")
			if scroller then scroller.ScrollingEnabled = false end
			drag = {input = input, touch = t == Enum.UserInputType.Touch, last = Vector2.new(input.Position.X, input.Position.Y), fn = fn, scroller = scroller}
		end
	end)
end
UIS.InputChanged:Connect(function(input)
	if drag and ((drag.touch and input == drag.input) or (not drag.touch and input.UserInputType == Enum.UserInputType.MouseMovement)) then
		local p = Vector2.new(input.Position.X, input.Position.Y)
		local d = p - drag.last
		drag.last = p
		drag.fn(d.X, d.Y)
	elseif input.UserInputType == Enum.UserInputType.MouseWheel and zoomHandler then
		zoomHandler(-input.Position.Z)
	end
end)
UIS.InputEnded:Connect(function(input)
	if drag and (input == drag.input or (not drag.touch and input.UserInputType == Enum.UserInputType.MouseButton1)) then
		if drag.scroller then drag.scroller.ScrollingEnabled = true end
		drag = nil
	end
end)
UIS.TouchPinch:Connect(function(_, scale, _, state)
	if not zoomHandler then return end
	if state == Enum.UserInputState.Begin then
		pinchLast = scale
	elseif pinchLast and scale > 0 then
		zoomHandler((pinchLast / scale - 1) * 4)
		pinchLast = scale
	end
end)

------------------------------------------------------------------ Animación
local function ease(a) return 1 - (1 - a) * (1 - a) end
local function easeInOut(a) return a < 0.5 and 2 * a * a or 1 - (-2 * a + 2) ^ 2 / 2 end
local function easeBack(a)
	local c1 = 1.70158
	return 1 + (c1 + 1) * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
end
-- token.skip termina la secuencia al instante; token.dead la cancela.
local function animate(token, duration, step, curve)
	local t0 = os.clock()
	while true do
		local a = math.min((os.clock() - t0) / duration, 1)
		if token and (token.skip or token.dead) then a = 1 end
		step(curve and curve(a) or a)
		if a >= 1 then return end
		RunService.RenderStepped:Wait()
	end
end
local function pause(token, seconds)
	animate(token, seconds, function() end)
end

------------------------------------------------------------------ Escena
local P = T.points
local scene = {shelf = {}, pedestal = {}, cards = {}}
local view = {
	camCF = P.camera, fov = P.fov, inspectFov = 38,
	custCF = CFrame.new(P.path[1]), walk = 0, hold = 1, wave = false,
	carry = 1, lid = 0, rise = 0, lifted = 0, liftedTarget = 0, lift = 0, liftTarget = 0,
	yaw = 0.3, pitch = 0.2, phase = "arriving",
}
local visitToken = nil
local shownTurn = nil

local function setTransparency(model, t)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = t end
	end
end

local function shelfList(state)
	local ids = {}
	for id = 1, #C.pairs do
		for _ = 1, state.inventory[tostring(id)] or 0 do
			if #ids < #P.slots then table.insert(ids, id) end
		end
	end
	return ids
end

local function clearCards()
	for _, c in ipairs(scene.cards) do c:Destroy() end
	scene.cards = {}
end

local function refreshShelf()
	for _, m in ipairs(scene.shelf) do m.model:Destroy() end
	for _, m in ipairs(scene.pedestal) do m:Destroy() end
	scene.shelf, scene.pedestal = {}, {}
	for i, id in ipairs(shelfList(s)) do
		local model = T.shoe(scene.shop, P.slots[i], id)
		table.insert(scene.shelf, {id = id, model = model, slot = i})
	end
	-- Pares reunidos en el pedestal (las dos piezas, costuras hacia fuera).
	if s.completed > 0 then
		local base = P.pedestal * CFrame.Angles(0, math.rad(-18), 0)
		table.insert(scene.pedestal, (T.shoe(scene.shop, base * CFrame.new(0, 0, -0.48), C.halfMoon.left)))
		table.insert(scene.pedestal, (T.shoe(scene.shop, base * CFrame.new(0, 0, 0.48), C.halfMoon.right)))
	end
end

local function buildShop()
	if scene.shop then scene.shop:Destroy() end
	scene.shop, scene.sign = T.shop(s.tier, L("LOST PAIR"))
	scene.tier = s.tier
	T.lighting(s.tier)
	scene.cards = {}
	refreshShelf()
end

local function floatingCard(cf, lines, color)
	local card = T.part(scene.shop, "Etiqueta", Vector3.new(1.3, 0.55, 0.05), cf, "F3EBDD")
	local g = obj("SurfaceGui", card, {Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 80, LightInfluence = 0.3, AutoLocalize = false})
	local l = obj("TextLabel", g, {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = lines, Font = Enum.Font.GothamBold, TextColor3 = color or Color3.fromHex("8A3B1F")})
	scaled(l, 40)
	table.insert(scene.cards, card)
	return card
end

-- Cliente y caja de la visita actual
local function clearVisit()
	if scene.customer then scene.customer.model:Destroy() end
	if scene.box then scene.box.model:Destroy() end
	if scene.shoe then scene.shoe:Destroy() end
	scene.customer, scene.box, scene.shoe, scene.bubble = nil, nil, nil, nil
end

local function bubbleText()
	return L(C.lines[s.visit.line] or s.visit.line)
end

local function updateBubble()
	local b = scene.bubble
	if not b then return end
	b.Enabled = page == "counter" and (view.phase == "waiting" or view.phase == "open")
	b.Frame.Nombre.Text = L(s.visit.who) .. (s.visit.kind == "lead" and ("   ·   " .. L("From your feed")) or "")
	b.Frame.Linea.Text = bubbleText()
end

local function spawnVisit()
	clearVisit()
	local rig = T.customer(scene.shop, s.visit.who)
	scene.customer = rig
	scene.box = T.box(scene.shop, CFrame.new())
	scene.shoe, scene.insole = T.shoe(scene.shop, CFrame.new(), s.id)
	scene.insoleRel = scene.shoe.WorldPivot:ToObjectSpace(scene.insole.CFrame)
	scene.liftRel = scene.insoleRel * CFrame.new(-0.5, 0.5, 0) * CFrame.Angles(0, 0, math.rad(-30))
	local rarity = Color3.fromHex(C.rarityColor[C.pairs[s.id].rarity])
	scene.box.glow.Color = rarity
	scene.box.sparkle.Color = ColorSequence.new(rarity, Color3.fromHex("FFF2D0"))
	local bb = obj("BillboardGui", rig.head, {Adornee = rig.head, Size = UDim2.fromScale(4.4, 1.55), StudsOffsetWorldSpace = Vector3.new(3.25, -0.5, 0),
		AlwaysOnTop = true, LightInfluence = 0, Enabled = false, AutoLocalize = false, MaxDistance = 60})
	local f = corner(obj("Frame", bb, {Name = "Frame", Size = UDim2.fromScale(1, 1), BackgroundColor3 = palette.paper}), 14)
	stroke(f, s.visit.kind == "lead" and palette.orange or Color3.fromHex("C9B894"), s.visit.kind == "lead" and 3 or 1.5)
	local n = obj("TextLabel", f, {Name = "Nombre", Size = UDim2.fromScale(0.92, 0.26), Position = UDim2.fromScale(0.04, 0.05), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextColor3 = Color3.fromHex("8A3B1F"), TextXAlignment = Enum.TextXAlignment.Left})
	scaled(n, 30)
	local line = obj("TextLabel", f, {Name = "Linea", Size = UDim2.fromScale(0.92, 0.62), Position = UDim2.fromScale(0.04, 0.33), BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromHex("2A2420"), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top})
	scaled(line, 28)
	scene.bubble = bb
	view.custCF = CFrame.new(P.path[1])
	view.walk, view.hold, view.carry, view.lid, view.rise = 0, 1, 1, 0, 0
	view.lifted, view.liftedTarget, view.lift, view.liftTarget = 0, 0, 0, 0
	view.yaw, view.pitch, view.wave = 0.3, 0.2, false
	updateBubble()
end

-- Cada fotograma: coloca cliente, caja, zapatilla y cámara según "view".
local function boxCarryCF()
	return view.custCF * CFrame.new(0, 3.05, -1.15) * CFrame.Angles(0, math.pi, 0)
end
local function boxPivot()
	return boxCarryCF():Lerp(P.boxSpot, 1 - view.carry)
end
local function holdCF()
	return CFrame.new(P.hold) * CFrame.Angles(view.pitch, 0, 0) * CFrame.Angles(0, view.yaw, 0)
end
local function shoeCF()
	local inBox = boxPivot() * CFrame.new(0, 0.09 + 0.55 + view.rise * 0.28, 0)
	return inBox:Lerp(holdCF(), view.lifted)
end

local cluePulse = nil
local function clueFound()
	if not scene.shoe then return false end
	local p = C.pairs[s.id]
	if p.lift and view.lift < 0.85 then return false end
	local cf = shoeCF()
	local dir = cf:VectorToObjectSpace((view.camCF.Position - cf.Position).Unit)
	return C.facing(s.id, dir.X, dir.Y, dir.Z) > C.facingThreshold
end

RunService:BindToRenderStep("LostPairScene", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local inspecting = page == "inspect"
	local targetCF = inspecting and P.inspectCamera or P.camera
	local targetFov = inspecting and view.inspectFov or P.fov
	local k = 1 - math.exp(-dt * 7)
	view.camCF = view.camCF:Lerp(targetCF, k)
	view.fov += (targetFov - view.fov) * k
	cam.CFrame = view.camCF
	cam.FieldOfView = view.fov
	view.lift += (view.liftTarget - view.lift) * (1 - math.exp(-dt * 9))
	view.lifted += (view.liftedTarget - view.lifted) * (1 - math.exp(-dt * 8))
	if scene.customer then
		T.customerPose(scene.customer, view.custCF, view.walk, view.hold, view.wave)
	end
	if scene.box then
		local pivot = boxPivot()
		scene.box.model:PivotTo(pivot)
		T.boxPose(scene.box, pivot, view.lid)
	end
	if scene.shoe and scene.shoe.Parent then
		local cf = shoeCF()
		scene.shoe:PivotTo(cf)
		scene.insole.CFrame = cf * scene.insoleRel:Lerp(scene.liftRel, view.lift)
		setTransparency(scene.shoe, view.lid < 0.35 and 1 or 0)
	end
	if inspecting and cluePulse then cluePulse() end
end)

-- Recorrido del cliente entre puntos.
local function walk(token, from, to, duration, faceEnd)
	local look = CFrame.lookAt(from, to)
	animate(token, duration, function(a)
		local pos = from:Lerp(to, a)
		view.custCF = CFrame.new(pos) * (look - look.Position)
		view.walk = a * duration * 7
	end)
	if faceEnd then
		local start = view.custCF
		animate(token, 0.3, function(a) view.custCF = start:Lerp(faceEnd, a) view.walk = 0 end, ease)
	end
end

local function arrive(token)
	view.phase = "arriving"
	render()
	spawnVisit()
	local path = P.path
	walk(token, path[1], path[2], 1.3)
	walk(token, path[2], path[3], 1.0)
	walk(token, path[3], path[4], 1.3, P.spot)
	-- Apoya la caja en el mostrador.
	animate(token, 0.55, function(a) view.carry = 1 - a view.hold = 1 - a * 0.85 end, easeInOut)
	view.hold = 0
	view.phase = "waiting"
	if s.opened then
		view.lid, view.rise, view.phase = 1, 1, "open"
	end
	render()
end

local function depart(token, event)
	view.phase = "leaving"
	render()
	local bought = event and event.kind == "bought"
	if bought then
		-- La pieza vuela a su balda: consecuencia visible de quedártela.
		local ids = shelfList(s)
		local index
		for i, id in ipairs(ids) do if id == event.id then index = i end end
		local from = shoeCF()
		local to = index and (P.slots[index] * T.SHOE_CENTER) or from * CFrame.new(0, 3, -6)
		local shoe = scene.shoe
		scene.shoe = nil
		animate(token, 0.9, function(a)
			local arc = math.sin(a * math.pi) * 1.2
			shoe:PivotTo(from:Lerp(to, a) * CFrame.new(0, arc, 0))
			scene.insole.CFrame = shoe:GetPivot() * scene.insoleRel
		end, easeInOut)
		shoe:Destroy()
		refreshShelf()
		for _, item in ipairs(scene.shelf) do
			if item.slot == index then
				local h = obj("Highlight", item.model, {FillTransparency = 0.75, FillColor = palette.gold, OutlineColor = palette.gold, DepthMode = Enum.HighlightDepthMode.Occluded})
				task.delay(2.2, function() h:Destroy() end)
			end
		end
	else
		view.liftedTarget = 0
		animate(token, 0.35, function(a) view.rise = 1 - a end, ease)
	end
	animate(token, 0.4, function(a) view.lid = 1 - a end, ease)
	-- Se despide, recoge la caja y se va.
	view.wave = true
	pause(token, 0.6)
	view.wave = false
	animate(token, 0.45, function(a) view.carry = a view.hold = a end, easeInOut)
	local path = P.path
	walk(token, path[4], path[3], 1.1)
	walk(token, path[3], path[2], 0.9)
	walk(token, path[2], path[1], 1.0)
end

local function startVisitSequence(fn)
	if visitToken then visitToken.dead = true end
	local token = {}
	visitToken = token
	task.spawn(function()
		fn(token)
		if visitToken == token then visitToken = nil end
		render()
	end)
end

------------------------------------------------------------------ Revelación de rareza
local reveal = nil
local function showReveal(token)
	local p = C.pairs[s.id]
	local card = corner(obj("Frame", gui, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.42, 0.13),
		BackgroundColor3 = palette.dark, BackgroundTransparency = 0.1, ZIndex = 20}), 14)
	stroke(card, Color3.fromHex(C.rarityColor[p.rarity]), 3)
	local top = scaled(obj("TextLabel", card, {Size = UDim2.fromScale(0.9, 0.5), Position = UDim2.fromScale(0.05, 0.06), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack, TextColor3 = palette.ink, Text = "", ZIndex = 21}), 34)
	local bottom = scaled(obj("TextLabel", card, {Size = UDim2.fromScale(0.9, 0.32), Position = UDim2.fromScale(0.05, 0.6), BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium, TextColor3 = palette.dim, Text = "", ZIndex = 21}), 22)
	reveal = card
	for i = 1, 9 do
		if token.skip or token.dead then break end
		local r = C.rarities[(i + s.id) % #C.rarities + 1]
		top.Text = string.upper(L(r))
		top.TextColor3 = Color3.fromHex(C.rarityColor[r])
		pause(token, 0.05 + i * 0.016)
	end
	top.Text = string.upper(L(p.rarity))
	top.TextColor3 = Color3.fromHex(C.rarityColor[p.rarity])
	bottom.Text = L(p.name)
	pause(token, 0.9)
	card:Destroy()
	reveal = nil
end

local function openSequence(token)
	view.phase = "opening"
	render()
	local box = scene.box
	animate(token, 0.55, function(a) view.lid = a end, easeBack)
	box.sparkle:Emit(30)
	animate(token, 0.45, function(a)
		view.rise = a
		box.glow.Brightness = 3 * math.sin(a * math.pi) + 0.6 * a
	end, ease)
	showReveal(token)
	view.phase = "open"
end

------------------------------------------------------------------ Toasts
local toastHolder = nil
local function avatar(parent, who, size)
	local vf = obj("ViewportFrame", parent, {Size = size or UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("C9B894"),
		Ambient = Color3.fromHex("CFC2AE"), LightColor = Color3.fromHex("FFE6C8"), LightDirection = Vector3.new(0.3, -0.6, 1)})
	corner(vf, 8)
	T.customer(vf, who)
	obj("Camera", vf, {FieldOfView = 30, CFrame = CFrame.lookAt(Vector3.new(0.9, 5.1, -4.2), Vector3.new(0, 4.85, 0))})
	vf.CurrentCamera = vf:FindFirstChildOfClass("Camera")
	return vf
end
local function toast(message, who)
	if not toastHolder then return end
	local f = corner(obj("Frame", toastHolder, {Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = palette.dark, BackgroundTransparency = 0.05}), 12)
	stroke(f, who and palette.orange or palette.gold, who and 2.5 or 1.2)
	if who then
		avatar(f, who, UDim2.new(0, 42, 0, 42)).Position = UDim2.new(0, 5, 0, 5)
	end
	local l = scaled(obj("TextLabel", f, {Size = UDim2.new(1, who and -58 or -16, 1, -8), Position = UDim2.new(0, who and 52 or 8, 0, 4), BackgroundTransparency = 1,
		Text = message, Font = Enum.Font.GothamMedium, TextColor3 = palette.ink, TextXAlignment = Enum.TextXAlignment.Left}), 16)
	l.TextWrapped = true
	task.delay(who and 5 or 3.2, function() f:Destroy() end)
end

------------------------------------------------------------------ Visores 3D en la interfaz
local function shoeViewport(parent, id, shot, size)
	local vf = obj("ViewportFrame", parent, {Size = size or UDim2.new(1, 0, 0, 140), BackgroundColor3 = Color3.fromHex("6E5843"),
		Ambient = Color3.fromHex("B9A88F"), LightColor = Color3.fromHex("FFE2BE"), LightDirection = Vector3.new(-0.4, -1, -0.5)})
	corner(vf, 8)
	T.shoe(vf, CFrame.new(0, -0.55, 0), id)
	T.part(vf, "Mesa", Vector3.new(9, 0.2, 9), CFrame.new(0, -0.66, 0), "8B5A36", Enum.Material.WoodPlanks)
	local cam = obj("Camera", vf, {FieldOfView = 40})
	vf.CurrentCamera = cam
	local function aim(yaw, pitch, dist)
		local dx, dy, dz = C.photoDirection(yaw, pitch)
		cam.CFrame = CFrame.lookAt(Vector3.new(dx, dy, dz) * dist, Vector3.new(0, 0, 0))
	end
	aim(shot.yaw, shot.pitch, shot.dist)
	return vf, aim
end

------------------------------------------------------------------ Acciones
local onState
local function action(a, n, shot)
	if busy then return end
	busy = true
	local prev = s
	local ok, result = pcall(function() return api:InvokeServer(a, n, s.version, shot) end)
	busy = false
	if not ok or type(result) ~= "table" then
		toast(L("Connection lost. Please try again."))
		return
	end
	s = result
	onState(prev, a)
end

local function progressInfo()
	if s.tier >= 3 then return nil end
	local price = C.storePrice[s.tier + 1]
	return C.stores[s.tier + 1], math.clamp(s.cash / price, 0, 1)
end

onState = function(_, a)
	local event = s.event
	if s.tier ~= scene.tier then
		clearVisit()
		buildShop()
		shownTurn = nil
	end
	if a ~= "open" then toast(messageText(s.message), event and event.kind == "posted" and event.comment and "Inés" or nil) end
	if event and event.kind == "sold" then
		-- Consecuencia visible de vender: la pieza desaparece de la balda y queda la etiqueta.
		local victim
		for _, item in ipairs(scene.shelf) do if item.id == event.id then victim = item end end
		if victim then
			local slot = P.slots[victim.slot]
			task.spawn(function()
				animate(nil, 0.6, function(t)
					setTransparency(victim.model, t)
					victim.model:PivotTo(slot * T.SHOE_CENTER * CFrame.new(0, t * 0.5, 0))
				end)
				refreshShelf()
				floatingCard(slot * CFrame.new(0, 0.45, 0.5), L("SOLD") .. "\n" .. money(event.price))
			end)
		else
			refreshShelf()
		end
		if selected == event.id and not (s.inventory[tostring(event.id)]) then selected = nil end
	elseif event and event.kind == "reunited" then
		task.spawn(function()
			local movers = {}
			for _, item in ipairs(scene.shelf) do
				if (item.id == C.halfMoon.left or item.id == C.halfMoon.right) and not movers[item.id] then movers[item.id] = item end
			end
			local base = P.pedestal * CFrame.Angles(0, math.rad(-18), 0)
			animate(nil, 1.1, function(t)
				for id, item in pairs(movers) do
					local to = base * CFrame.new(0, 0, id == C.halfMoon.left and -0.48 or 0.48) * T.SHOE_CENTER
					local from = P.slots[item.slot] * T.SHOE_CENTER
					item.model:PivotTo(from:Lerp(to, t) * CFrame.new(0, math.sin(t * math.pi) * 1.5, 0))
				end
			end, easeInOut)
			refreshShelf()
			for _, m in ipairs(scene.pedestal) do
				local h = obj("Highlight", m, {FillTransparency = 0.7, FillColor = palette.gold, OutlineColor = palette.gold})
				task.delay(3, function() h:Destroy() end)
			end
		end)
		selected = nil
	elseif event and event.kind == "posted" then
		page, phoneTab = "phone", "feed"
	elseif event and event.kind == "bought" and (C.pairs[event.id].value > C.pairs[event.id].asking) then
		decision = {id = event.id}
	end
	if s.turn ~= shownTurn then
		local first = shownTurn == nil
		shownTurn = s.turn
		if page == "inspect" then page = "counter" end
		startVisitSequence(function(token)
			if not first and scene.customer then depart(token, event) end
			clearCards()
			arrive(token)
		end)
	elseif a == "open" then
		startVisitSequence(openSequence)
	end
	render()
end

------------------------------------------------------------------ Paneles
local function counterActions(bar)
	local p = C.pairs[s.id]
	local busyPhase = view.phase == "arriving" or view.phase == "leaving" or view.phase == "opening"
	if busyPhase then
		button(bar, L("Skip"), function() if visitToken then visitToken.skip = true end end, {BackgroundColor3 = palette.panel2, Size = UDim2.fromScale(0.3, 1)})
		return
	end
	if not s.opened then
		button(bar, L("Open %s’s box", L(s.visit.who)), function() action("open") end, {BackgroundColor3 = palette.orange, Size = UDim2.fromScale(0.5, 1)})
		return
	end
	button(bar, L("Inspect with loupe"), function() page = "inspect" render() end, {BackgroundColor3 = palette.orange, Size = UDim2.fromScale(0.32, 1)})
	button(bar, L("Buy for %s", money(p.asking)), function() action("buy") end, {Size = UDim2.fromScale(0.32, 1)})
	button(bar, L("Next customer"), function() action("pass") end, {BackgroundColor3 = palette.panel2, Size = UDim2.fromScale(0.32, 1)})
end

local function inspectPanel(root, bar)
	local p = C.pairs[s.id]
	-- Superficie para girar con el dedo o el ratón (detrás de los botones).
	local surface = obj("TextButton", root, {Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AutoButtonColor = false, ZIndex = 0})
	draggable(surface, function(dx, dy)
		view.yaw += dx * 0.012
		view.pitch = math.clamp(view.pitch + dy * 0.01, -1.35, 1.35)
	end)
	zoomHandler = function(d) view.inspectFov = math.clamp(view.inspectFov + d * 3, 16, 44) end
	-- La ficha va debajo del HUD; el botón de la plantilla vive dentro para no tapar la barra.
	-- La barra se aparta a la derecha para que la ficha no tape «Tasar como auténtica».
	bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(1, 1), UDim2.new(0.985, 0, 1, -56), UDim2.new(0.6, 0, 0, 40)
	local card = corner(obj("Frame", root, {Position = UDim2.new(0.015, 0, 0.02, 74), Size = UDim2.new(0.345, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = palette.dark, BackgroundTransparency = 0.1}), 12)
	pad(card, 10)
	list(card, 6)
	text(card, L("LOUPE") .. "   ·   " .. L(p.name), 14, {Font = Enum.Font.GothamBold, TextColor3 = palette.gold})
	local status = text(card, "", 15)
	text(card, L("Drag to turn the sneaker. Pinch or scroll to zoom."), 12, {TextColor3 = palette.dim})
	local found = false
	cluePulse = function()
		local now = clueFound()
		if now ~= found or status.Text == "" then
			found = now
			if found then
				status.Text = L("Found: %s", L(p.hint))
				status.TextColor3 = palette.gold
			else
				status.Text = p.lift and L("Something may be hidden under the insole.") or L("Turn it and look closely at every side.")
				status.TextColor3 = palette.ink
			end
			if scene.shoe then
				local clue = scene.shoe:FindFirstChild("Pista")
				local h = clue and clue:FindFirstChildOfClass("Highlight")
				if found and clue and not h then
					obj("Highlight", clue, {FillTransparency = 1, OutlineColor = palette.gold, DepthMode = Enum.HighlightDepthMode.Occluded})
				elseif not found and h then
					h:Destroy()
				end
			end
		end
	end
	scaled(button(card, view.liftTarget > 0 and L("Lower the insole") or L("Lift the insole"), function()
		view.liftTarget = view.liftTarget > 0 and 0 or 1
		render()
	end, {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = palette.orange, LayoutOrder = 10}), 15)
	button(bar, L("Appraise as authentic"), function() action("appraise", true) end, {Size = UDim2.fromScale(0.24, 1)})
	button(bar, L("Appraise as a replica"), function() action("appraise", false) end, {Size = UDim2.fromScale(0.24, 1)})
	button(bar, L("Buy for %s", money(p.asking)), function() action("buy") end, {Size = UDim2.fromScale(0.24, 1), BackgroundColor3 = palette.orange})
	button(bar, L("Back to counter"), function() page = "counter" render() end, {Size = UDim2.fromScale(0.24, 1), BackgroundColor3 = palette.panel2})
end

local function phonePanel(root)
	-- Centrado y a toda altura sobre el dock: el HUD queda a la izquierda y los avisos a la derecha.
	local phone = corner(obj("Frame", root, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(0.6, 0, 1, -62), BackgroundColor3 = Color3.fromHex("0F1A16")}), 26)
	obj("UIAspectRatioConstraint", phone, {AspectRatio = 0.78})
	obj("UISizeConstraint", phone, {MaxSize = Vector2.new(420, 700)})
	stroke(phone, Color3.fromHex("B07A4A"), 3)
	local screen = corner(obj("Frame", phone, {Position = UDim2.fromScale(0.04, 0.025), Size = UDim2.fromScale(0.92, 0.95), BackgroundColor3 = Color3.fromHex("1F3A31"), ClipsDescendants = true}), 20)
	local header = scaled(obj("TextLabel", screen, {Size = UDim2.fromScale(0.9, 0.07), Position = UDim2.fromScale(0.05, 0.02), BackgroundTransparency = 1,
		Text = ({feed = L("DISTRICT FEED"), camera = L("CAMERA"), news = L("DISTRICT RADIO")})[phoneTab], Font = Enum.Font.GothamBlack, TextColor3 = palette.ink, TextXAlignment = Enum.TextXAlignment.Left}), 22)
	header.ZIndex = 2
	local body = obj("ScrollingFrame", screen, {Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.92, 0.77), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y})
	list(body, 8)
	local nav = obj("Frame", screen, {Position = UDim2.fromScale(0.04, 0.89), Size = UDim2.fromScale(0.92, 0.09), BackgroundTransparency = 1})
	list(nav, 4, true, Enum.HorizontalAlignment.Center)
	for _, tab in ipairs({{"feed", "Feed"}, {"camera", "Camera"}, {"news", "News"}}) do
		local b = button(nav, L(tab[2]), function() phoneTab = tab[1] render() end, {Size = UDim2.fromScale(0.32, 1), BackgroundColor3 = phoneTab == tab[1] and palette.orange or palette.panel2})
		scaled(b, 15)
	end
	if phoneTab == "feed" then
		if #s.feed == 0 then
			text(body, L("Your neighborhood is listening. Photograph a find from the Camera tab and post it."), 14, {TextColor3 = palette.dim})
		end
		for _, post in ipairs(s.feed) do
			local cardF = corner(obj("Frame", body, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("2A4A40")}), 12)
			pad(cardF, 8)
			list(cardF, 6)
			local photo = obj("Frame", cardF, {Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = palette.paper, Rotation = -1.5})
			pad(photo, 6)
			shoeViewport(photo, post.id, post, UDim2.fromScale(1, 1))
			obj("Frame", photo, {Size = UDim2.new(0, 46, 0, 14), Position = UDim2.new(0, -14, 0, -10), Rotation = -30, BackgroundColor3 = palette.orange, BackgroundTransparency = 0.25})
			text(cardF, L("You") .. "   ·   " .. L(C.pairs[post.id].name) .. "   ·   " .. L("%d likes", post.likes), 13, {TextColor3 = palette.dim})
			if post.comment then
				local row = obj("Frame", cardF, {Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1})
				avatar(row, post.comment.who, UDim2.new(0, 46, 0, 46))
				local t = text(row, "", 14, {Position = UDim2.new(0, 54, 0, 0), Size = UDim2.new(1, -54, 0, 46)})
				t.RichText = true
				t.Text = "<b>" .. L(post.comment.who) .. "</b>\n" .. L(post.comment.text)
			elseif post.id == C.halfMoon.left and not post.good then
				text(cardF, L("Nobody recognized it. A close-up of a detail might help."), 13, {TextColor3 = palette.dim})
			end
		end
	elseif phoneTab == "camera" then
		local owned = {}
		for id = 1, #C.pairs do if (s.inventory[tostring(id)] or 0) > 0 then table.insert(owned, id) end end
		if #owned == 0 then
			text(body, L("Buy a sneaker at the counter to photograph it."), 14, {TextColor3 = palette.dim})
			return
		end
		if not camShot.id or not table.find(owned, camShot.id) then camShot.id = owned[1] end
		-- La cámara no se desplaza: visor y botones ocupan zonas fijas de la pantalla del móvil.
		body.Visible = false
		local chips = obj("Frame", screen, {Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.92, 0.075), BackgroundTransparency = 1})
		list(chips, 4, true)
		for _, id in ipairs(owned) do
			local b = button(chips, L(C.pairs[id].name), function() camShot.id = id render() end, {Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 12,
				BackgroundColor3 = camShot.id == id and palette.orange or palette.panel2})
			pad(b, 6)
		end
		local finder, aim = shoeViewport(screen, camShot.id, camShot, UDim2.fromScale(0.92, 0.46))
		finder.Position, finder.Name = UDim2.fromScale(0.04, 0.19), "Visor"
		for i = 1, 2 do
			obj("Frame", finder, {Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromScale(i / 3, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7, BorderSizePixel = 0})
			obj("Frame", finder, {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, i / 3), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7, BorderSizePixel = 0})
		end
		local focus = text(screen, "", 13, {Position = UDim2.fromScale(0.04, 0.66), Size = UDim2.fromScale(0.92, 0.1), AutomaticSize = Enum.AutomaticSize.None})
		scaled(focus, 13)
		local function refreshFocus()
			aim(camShot.yaw, camShot.pitch, camShot.dist)
			local good = C.photoShowsDetail(camShot.id, camShot.yaw, camShot.pitch, camShot.dist)
			focus.Text = good and L("In focus: %s", L(C.pairs[camShot.id].hint)) or L("Drag to frame the shot. Get close to a detail.")
			focus.TextColor3 = good and palette.gold or palette.dim
		end
		refreshFocus()
		draggable(finder, function(dx, dy)
			camShot.yaw -= dx * 0.012
			camShot.pitch = math.clamp(camShot.pitch + dy * 0.01, 0.05, C.photoLimits.maxPitch)
			refreshFocus()
		end)
		zoomHandler = function(d)
			camShot.dist = math.clamp(camShot.dist + d * 0.4, C.photoLimits.minDist, C.photoLimits.maxDist)
			refreshFocus()
		end
		local zoom = obj("Frame", screen, {Position = UDim2.fromScale(0.04, 0.775), Size = UDim2.fromScale(0.92, 0.09), BackgroundTransparency = 1})
		list(zoom, 6, true)
		button(zoom, "−", function() zoomHandler(1) end, {Size = UDim2.new(0.2, 0, 1, 0), BackgroundColor3 = palette.panel2, TextSize = 22})
		button(zoom, "+", function() zoomHandler(-1) end, {Size = UDim2.new(0.2, 0, 1, 0), BackgroundColor3 = palette.panel2, TextSize = 22})
		scaled(button(zoom, L("Post photo"), function()
			action("post", camShot.id, {yaw = camShot.yaw, pitch = camShot.pitch, dist = camShot.dist})
		end, {Size = UDim2.new(0.56, 0, 1, 0), BackgroundColor3 = palette.orange}), 16)
	else
		text(body, L("Issue %d", s.turn), 13, {TextColor3 = palette.dim})
		for i = 0, #C.news - 1 do
			local headline = L(C.news[(s.turn - 1 + i) % #C.news + 1])
			local tag, rest = headline:match("^(.-)%s+/%s+(.*)$")
			local cardF = corner(obj("Frame", body, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("2A4A40")}), 10)
			pad(cardF, 8)
			list(cardF, 3)
			text(cardF, tag or "", 12, {Font = Enum.Font.GothamBold, TextColor3 = i == 0 and palette.orange or palette.gold})
			text(cardF, rest or headline, 14)
		end
	end
end

local function chart(parent, values)
	local frame = corner(obj("Frame", parent, {Size = UDim2.new(1, 0, 0, 90), BackgroundColor3 = Color3.fromHex("14201C")}), 8)
	local lo, hi = math.huge, -math.huge
	for _, v in ipairs(values) do lo = math.min(lo, v) hi = math.max(hi, v) end
	local span = math.max(hi - lo, 1)
	for i, v in ipairs(values) do
		local h = 0.15 + 0.8 * (v - lo) / span
		obj("Frame", frame, {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale((i - 1) / #values + 0.005, 1), Size = UDim2.fromScale(1 / #values - 0.01, h),
			BackgroundColor3 = i == #values and palette.orange or Color3.fromHex("C98A5A"), BorderSizePixel = 0, BackgroundTransparency = i == #values and 0 or 0.35})
	end
end

local function computerPanel(root)
	-- A la derecha y a toda altura: en esta página el selector de idioma se oculta y los avisos pasan a la izquierda.
	local monitor = corner(obj("Frame", root, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0.985, 0, 0, 4), Size = UDim2.new(0.66, 0, 1, -62), BackgroundColor3 = Color3.fromHex("D8D2C4")}), 14)
	obj("UIAspectRatioConstraint", monitor, {AspectRatio = 1.5})
	obj("UISizeConstraint", monitor, {MaxSize = Vector2.new(980, 650)})
	local screen = corner(obj("Frame", monitor, {Position = UDim2.fromScale(0.02, 0.03), Size = UDim2.fromScale(0.96, 0.94), BackgroundColor3 = Color3.fromHex("1C1F1E")}), 10)
	local head = corner(obj("Frame", screen, {Size = UDim2.fromScale(1, 0.11), BackgroundColor3 = palette.paper}), 10)
	scaled(obj("TextLabel", head, {Size = UDim2.fromScale(0.6, 0.8), Position = UDim2.fromScale(0.03, 0.1), BackgroundTransparency = 1, Text = L("SHOP TERMINAL"),
		Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromHex("1C1F1E"), TextXAlignment = Enum.TextXAlignment.Left}), 24)
	local tabs = obj("Frame", screen, {Position = UDim2.fromScale(0.02, 0.13), Size = UDim2.fromScale(0.96, 0.09), BackgroundTransparency = 1})
	list(tabs, 6, true)
	for _, tab in ipairs({{"archive", "Price archive"}, {"stocks", "Stocks"}}) do
		scaled(button(tabs, L(tab[2]), function() computerTab = tab[1] render() end, {Size = UDim2.fromScale(0.32, 1),
			BackgroundColor3 = computerTab == tab[1] and palette.paper or palette.panel2, TextColor3 = computerTab == tab[1] and Color3.fromHex("1C1F1E") or palette.ink}), 16)
	end
	local body = obj("ScrollingFrame", screen, {Position = UDim2.fromScale(0.03, 0.24), Size = UDim2.fromScale(0.94, 0.74), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
	list(body, 6)
	if computerTab == "archive" then
		local p = C.pairs[s.id]
		if s.opened then
			local offer = corner(obj("Frame", body, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = palette.panel2}), 8)
			pad(offer, 8)
			list(offer, 3)
			text(offer, L("Today's offer   /   %s asks %s for %s", L(s.visit.who), money(p.asking), L(p.name)), 15, {Font = Enum.Font.GothamBold})
			-- El archivo separa auténticas y réplicas del mismo modelo: sólo la lupa dice cuál es.
			for _, other in ipairs(C.pairs) do
				if other.name == p.name then
					local lo, hi = math.min(table.unpack(other.sales)), math.max(table.unpack(other.sales))
					text(offer, L("Archive: %s sold for %s – %s", other.authentic and L("authentic") or L("replica"), money(lo), money(hi)), 14, {TextColor3 = palette.dim})
				end
			end
			local verdict = p.asking < p.value * 0.8 and "Below archive value — if it is what it claims to be." or "At or above archive value."
			text(offer, L(verdict), 13, {TextColor3 = palette.gold})
		else
			text(body, L("Open the box to compare the offer with past sales."), 14, {TextColor3 = palette.dim})
		end
		if #s.sales > 0 then
			text(body, L("Your sales"), 14, {Font = Enum.Font.GothamBold, TextColor3 = palette.gold})
			for _, sale in ipairs(s.sales) do
				text(body, L("Visit %d   ·   %s   ·   %s", sale.turn, L(C.pairs[sale.id].name), money(sale.price)), 13)
			end
		end
		text(body, L("Sales archive · price per item"), 14, {Font = Enum.Font.GothamBold, TextColor3 = palette.gold})
		for _, item in ipairs(C.pairs) do
			text(body, L(item.name) .. "   ·   " .. (item.authentic and L("authentic") or L("replica")) .. "   ·   " .. money(item.value), 13)
		end
		if s.tier < 3 then
			local name, ratio = progressInfo()
			button(body, L("Move to %s · %s", L(name), money(C.storePrice[s.tier + 1])), function() action("upgrade") end,
				{BackgroundColor3 = ratio >= 1 and palette.orange or palette.panel2})
		end
	else
		if s.tier < 2 then
			text(body, L("Stock market unlocks when you buy the Boutique."), 15)
			text(body, L("A share price and a sneaker price are different things: shares follow the brand, sneakers follow each pair."), 13, {TextColor3 = palette.dim})
			return
		end
		local chips = obj("Frame", body, {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1})
		list(chips, 6, true)
		for i, brand in ipairs(C.brands) do
			button(chips, brand, function() stockBrand = i render() end, {Size = UDim2.fromScale(0.3, 1), BackgroundColor3 = stockBrand == i and palette.orange or palette.panel2})
		end
		local i = stockBrand
		local price, prev = s.prices[i], s.previous[i]
		local change = prev > 0 and (price - prev) / prev * 100 or 0
		text(body, L("%s   ·   sneaker brand", C.brands[i]), 18, {Font = Enum.Font.GothamBlack})
		text(body, L("Price per share: %s   (%s%.1f%%)", money(price), change >= 0 and "+" or "", change), 15,
			{TextColor3 = change >= 0 and Color3.fromHex("7FD08F") or Color3.fromHex("E88A7A")})
		chart(body, s.history[i])
		text(body, L("You own %d shares, worth %s.", s.shares[i], money(s.shares[i] * price)), 14, {TextColor3 = palette.dim})
		local row = obj("Frame", body, {Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1})
		list(row, 8, true)
		button(row, L("Buy 1 share"), function() action("invest", i) end, {Size = UDim2.fromScale(0.48, 1), BackgroundColor3 = palette.orange})
		button(row, L("Sell 1 share"), function() action("divest", i) end, {Size = UDim2.fromScale(0.48, 1)})
	end
end

local function displayPanel(root)
	local panel = corner(obj("Frame", root, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0.985, 0, 0.02, 44), Size = UDim2.new(0.44, 0, 1, -112), BackgroundColor3 = palette.panel}), 14)
	stroke(panel, palette.gold, 1.2)
	local body = obj("ScrollingFrame", panel, {Position = UDim2.fromScale(0.04, 0.03), Size = UDim2.fromScale(0.92, 0.94), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
	list(body, 6)
	text(body, L("DISPLAY   /   Half Moon pairs reunited: %d", s.completed), 15, {Font = Enum.Font.GothamBold, TextColor3 = palette.gold})
	local function owns(id) return (s.inventory[tostring(id)] or 0) > 0 end
	if owns(C.halfMoon.left) and owns(C.halfMoon.right) then
		button(body, L("Reunite the Half Moon pair"), function() action("join") end, {BackgroundColor3 = palette.orange})
	end
	if s.tier >= 3 and s.completed > 0 and not s.exhibition then
		button(body, L("Dedicate an exhibition to your reunited pairs"), function() action("exhibit") end, {BackgroundColor3 = palette.orange})
	elseif s.exhibition then
		text(body, L("Exhibition open: %s in tickets after each customer.", money(250 * s.completed)), 13, {TextColor3 = palette.dim})
	end
	if s.featured then
		text(body, L("Window: %s", L(C.pairs[s.featured].name)), 13, {TextColor3 = palette.dim})
	end
	if selected and owns(selected) then
		local item = C.pairs[selected]
		text(body, L(item.name) .. "   ·   " .. L(item.rarity), 16, {Font = Enum.Font.GothamBold})
		local shot = {yaw = 0.5, pitch = 0.25, dist = 4.6}
		local vf, aim = shoeViewport(body, selected, shot, UDim2.new(1, 0, 0, 150))
		draggable(vf, function(dx, dy)
			shot.yaw -= dx * 0.012
			shot.pitch = math.clamp(shot.pitch + dy * 0.01, 0.05, 1.2)
			aim(shot.yaw, shot.pitch, shot.dist)
		end)
		button(body, L("Photograph for the feed"), function()
			camShot.id = selected
			page, phoneTab = "phone", "camera"
			render()
		end, {BackgroundColor3 = palette.orange})
		local name, ratio = progressInfo()
		local sellLabel = L("Sell for %s", money(item.value))
		if name then
			local after = math.clamp((s.cash + item.value) / C.storePrice[s.tier + 1], 0, 1)
			sellLabel ..= "   ·   " .. L("%s %d%% → %d%%", L(name), math.floor(ratio * 100), math.floor(after * 100))
		end
		button(body, sellLabel, function() action("sell", selected) end)
		if s.tier >= 2 and s.featured ~= selected then
			button(body, L("Feature in the window"), function() action("feature", selected) end, {BackgroundColor3 = palette.panel2})
		end
		button(body, L("Back"), function() selected = nil render() end, {BackgroundColor3 = palette.panel2})
		return
	end
	local grid = obj("Frame", body, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
	obj("UIGridLayout", grid, {CellSize = UDim2.new(0.48, 0, 0, 120), CellPadding = UDim2.new(0.04, 0, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder})
	local count = 0
	for id, item in ipairs(C.pairs) do
		local n = s.inventory[tostring(id)] or 0
		if n > 0 then
			count += 1
			local cell = corner(obj("TextButton", grid, {Text = "", BackgroundColor3 = palette.panel2, AutoButtonColor = true}), 10)
			cell.Activated:Connect(function() selected = id render() end)
			local vf = shoeViewport(cell, id, {yaw = 0.5, pitch = 0.3, dist = 4.8}, UDim2.new(1, -8, 0, 80))
			vf.Position = UDim2.new(0, 4, 0, 4)
			vf.Active = false
			scaled(obj("TextLabel", cell, {Position = UDim2.new(0, 6, 0, 86), Size = UDim2.new(1, -12, 0, 28), BackgroundTransparency = 1,
				Text = L(item.name) .. (n > 1 and ("  ×" .. n) or ""), Font = Enum.Font.GothamBold, TextColor3 = palette.ink}), 14)
		end
	end
	if count == 0 then text(body, L("Buy a sneaker at the counter to display it here."), 14, {TextColor3 = palette.dim}) end
end

local function decisionCard(root)
	local item = C.pairs[decision.id]
	local card = corner(obj("Frame", root, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -20), Size = UDim2.fromScale(0.46, 0),
		AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = palette.dark, BackgroundTransparency = 0.04, ZIndex = 5}), 14)
	stroke(card, palette.gold, 2)
	pad(card, 10)
	list(card, 6)
	text(card, L("On your shelf: %s", L(item.name)), 16, {Font = Enum.Font.GothamBold, TextColor3 = palette.gold, ZIndex = 6})
	text(card, L("Keep it for your collection, or sell it to get closer to your next shop."), 13, {TextColor3 = palette.dim, ZIndex = 6})
	local row = obj("Frame", card, {Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, ZIndex = 6})
	list(row, 8, true)
	button(row, L("Keep it"), function() decision = nil render() end, {Size = UDim2.fromScale(0.48, 1), BackgroundColor3 = palette.green, ZIndex = 6})
	local id = decision.id
	local pair = (s.inventory[tostring(C.halfMoon.left)] or 0) > 0 and (s.inventory[tostring(C.halfMoon.right)] or 0) > 0
	if pair and (id == C.halfMoon.left or id == C.halfMoon.right) then
		button(row, L("Reunite the Half Moon pair"), function() decision = nil action("join") end, {Size = UDim2.fromScale(0.48, 1), BackgroundColor3 = palette.orange, ZIndex = 6})
	else
		button(row, L("Sell for %s", money(item.value)), function() decision = nil action("sell", id) end, {Size = UDim2.fromScale(0.48, 1), BackgroundColor3 = palette.orange, ZIndex = 6})
	end
end

render = function()
	-- Limpia todo menos los toasts y la revelación en curso.
	for _, child in ipairs(gui:GetChildren()) do
		if child ~= toastHolder and child ~= reveal then child:Destroy() end
	end
	drag, zoomHandler, cluePulse = nil, nil, nil
	if page == "inspect" and (not s.opened or view.phase ~= "open") then page = "counter" end
	view.liftedTarget = page == "inspect" and 1 or 0
	if page ~= "inspect" then view.liftTarget = 0 view.inspectFov = 38 end

	local root = obj("Frame", gui, {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1})
	-- HUD: tienda, dinero y progreso hasta el siguiente local.
	local hud = corner(obj("Frame", root, {Position = UDim2.new(0.015, 0, 0.02, 0), Size = UDim2.new(0, 230, 0, 66), BackgroundColor3 = palette.dark, BackgroundTransparency = 0.12}), 12)
	scaled(obj("TextLabel", hud, {Position = UDim2.fromScale(0.05, 0.06), Size = UDim2.fromScale(0.9, 0.26), BackgroundTransparency = 1,
		Text = L("LOST PAIR") .. "   ·   " .. L(C.stores[s.tier]), Font = Enum.Font.GothamBold, TextColor3 = palette.gold, TextXAlignment = Enum.TextXAlignment.Left}), 15)
	local cashLabel = scaled(obj("TextLabel", hud, {Name = "Cash", Position = UDim2.fromScale(0.05, 0.3), Size = UDim2.fromScale(0.9, 0.4), BackgroundTransparency = 1,
		Text = money(displayedCash), Font = Enum.Font.GothamBlack, TextColor3 = palette.ink, TextXAlignment = Enum.TextXAlignment.Left}), 28)
	local name, ratio = progressInfo()
	if name then
		local bar = corner(obj("Frame", hud, {Position = UDim2.fromScale(0.05, 0.76), Size = UDim2.fromScale(0.5, 0.12), BackgroundColor3 = palette.panel2}), 4)
		corner(obj("Frame", bar, {Size = UDim2.fromScale(ratio, 1), BackgroundColor3 = palette.orange}), 4)
		scaled(obj("TextLabel", hud, {Position = UDim2.fromScale(0.58, 0.72), Size = UDim2.fromScale(0.38, 0.2), BackgroundTransparency = 1,
			Text = L("%s %d%%", L(name), math.floor(ratio * 100)), Font = Enum.Font.GothamMedium, TextColor3 = palette.dim, TextXAlignment = Enum.TextXAlignment.Left}), 13)
	end
	if s.owed > 0 then
		scaled(obj("TextLabel", root, {Position = UDim2.new(0.015, 0, 0.02, 70), Size = UDim2.new(0, 230, 0, 18), BackgroundTransparency = 1,
			Text = L("Owed to Inés: %s", money(s.owed)), Font = Enum.Font.GothamMedium, TextColor3 = palette.orange, TextXAlignment = Enum.TextXAlignment.Left}), 14)
	end
	task.spawn(function()
		local from, to = displayedCash, s.cash
		if from == to then return end
		animate(nil, 0.7, function(a)
			displayedCash = math.floor(from + (to - from) * a + 0.5)
			if cashLabel.Parent then cashLabel.Text = money(displayedCash) end
		end, ease)
	end)
	-- Avisos: se apartan del panel abierto.
	if page == "computer" then
		toastHolder.AnchorPoint, toastHolder.Position, toastHolder.Size = Vector2.new(0, 0), UDim2.new(0.015, 0, 0.02, 84), UDim2.new(0, 250, 0.6, 0)
	elseif page == "phone" then
		toastHolder.AnchorPoint, toastHolder.Position, toastHolder.Size = Vector2.new(1, 0), UDim2.new(0.985, 0, 0.02, 44), UDim2.new(0, 250, 0.6, 0)
	else
		toastHolder.AnchorPoint, toastHolder.Position, toastHolder.Size = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.02), UDim2.fromScale(0.36, 0.3)
	end
	-- Selector de idioma (oculto tras el monitor del ordenador)
	if page ~= "computer" then scaled(button(root, locales[language % #locales + 1].name, function()
		language = language % #locales + 1
		if scene.sign then scene.sign.Text = L("LOST PAIR") end
		updateBubble()
		render()
	end, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.985, 0.02), Size = UDim2.new(0, 104, 0, 34), BackgroundColor3 = palette.panel2}), 16) end

	-- Barra de acciones y herramientas
	local bar = obj("Frame", root, {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -56), Size = UDim2.new(0.74, 0, 0, 40), BackgroundTransparency = 1})
	list(bar, 8, true, Enum.HorizontalAlignment.Center)
	local dock = corner(obj("Frame", root, {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(0.6, 0, 0, 46), BackgroundColor3 = palette.dark, BackgroundTransparency = 0.15}), 14)
	pad(dock, 5)
	list(dock, 6, true, Enum.HorizontalAlignment.Center)
	local loupeReady = s.opened and view.phase == "open"
	for _, tool in ipairs({{"counter", "Counter"}, {"inspect", "Loupe"}, {"phone", "Phone"}, {"computer", "Computer"}, {"display", "Display"}}) do
		local active = page == tool[1]
		local enabled = tool[1] ~= "inspect" or loupeReady
		local b = button(dock, L(tool[2]), function()
			if not enabled then return end
			page = page == tool[1] and "counter" or tool[1]
			render()
		end, {Size = UDim2.fromScale(0.19, 1), BackgroundColor3 = active and palette.orange or palette.panel2, TextTransparency = enabled and 0 or 0.6})
		scaled(b, 16)
	end

	if page == "counter" then
		counterActions(bar)
	elseif page == "inspect" then
		inspectPanel(root, bar)
	elseif page == "phone" then
		phonePanel(root)
	elseif page == "computer" then
		computerPanel(root)
	elseif page == "display" then
		displayPanel(root)
	end
	if decision and page == "counter" then decisionCard(root) end
	for _, b in ipairs(bar:GetChildren()) do
		if b:IsA("TextButton") then scaled(b, 16) end
	end
	updateBubble()
end

toastHolder = obj("Frame", gui, {Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02), Size = UDim2.fromScale(0.36, 0.3), BackgroundTransparency = 1, ZIndex = 30})
list(toastHolder, 6, false, Enum.HorizontalAlignment.Center).VerticalAlignment = Enum.VerticalAlignment.Top

------------------------------------------------------------------ Inicio
buildShop()
shownTurn = s.turn
startVisitSequence(arrive)
render()

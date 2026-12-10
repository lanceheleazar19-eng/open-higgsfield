-- Juego: cámara, animaciones de la visita, lupa, móvil, ordenador y vitrina.
-- El servidor decide; este script sólo muestra el estado y pide acciones.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local C = require(RS:WaitForChild("Catalogo"))
local T = require(RS:WaitForChild("Taller"))
local locales = require(RS:WaitForChild("Locales"))
local Sonidos = require(RS:WaitForChild("Sonidos"))
local api = RS:WaitForChild("Mostrador")
local player = Players.LocalPlayer
local IN_STUDIO = RunService:IsStudio()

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
local action
local page = "counter" -- counter | inspect | phone | computer | display
local phoneTab = "feed" -- feed | camera | news
local computerTab = "archive" -- archive | stocks
local archiveId = nil -- modelo elegido en el archivo de precios
local stockBrand = 1
local pieceId = nil -- pieza de la colección abierta en la inspección (página "piece")
local pieceView = {yaw = 0.6, pitch = 0.25, dist = 5.1, lift = false}
local collectionScroll = Vector2.new(0, 0) -- posición del inventario: se conserva al volver de una pieza
local camShot = {id = nil, yaw = 0.6, pitch = 0.25, dist = 4.8}
local decision = nil -- {id} tarjeta "quedártela o venderla"
local displayedCash = s.cash
local overlay = nil -- "options" | "test"
local inspectedOnce = false
-- Opciones del jugador. El movimiento reducido arranca con la preferencia del dispositivo.
local settings = {reducedMotion = false, sound = true}
pcall(function() settings.reducedMotion = GuiService.ReducedMotionEnabled end)

------------------------------------------------------------------ Identidad visual
-- Verde petróleo, crema, detalles cobre y menta para la acción principal.
local palette = {
	petrol = Color3.fromHex("0F3B3A"), petrol2 = Color3.fromHex("185352"), petrolDark = Color3.fromHex("0A2827"),
	cream = Color3.fromHex("F3EBDD"), creamDim = Color3.fromHex("C9BFA8"), copper = Color3.fromHex("C9772F"),
	copperLight = Color3.fromHex("E39A57"), mint = Color3.fromHex("7FE3B8"), mintInk = Color3.fromHex("0B2B2A"),
	ink = Color3.fromHex("F6EFE2"), dim = Color3.fromHex("B9C2B6"), gold = Color3.fromHex("E8B04A"),
	up = Color3.fromHex("8FE0A6"), down = Color3.fromHex("F09A87"),
}
local styles = {
	primary = {palette.mint, palette.mintInk},
	secondary = {palette.cream, palette.petrolDark},
	quiet = {palette.petrol2, palette.ink},
	active = {palette.copper, palette.cream},
}

local gui = Instance.new("ScreenGui")
gui.Name = "LostPair"
gui.ResetOnSpawn = false
gui.AutoLocalize = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function obj(class, parent, props)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) obj("UICorner", o, {CornerRadius = UDim.new(0, r or 10)}) return o end
local function stroke(o, color, t) obj("UIStroke", o, {Color = color or palette.copper, Thickness = t or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}) return o end
local function pad(o, p) obj("UIPadding", o, {PaddingTop = UDim.new(0, p), PaddingBottom = UDim.new(0, p), PaddingLeft = UDim.new(0, p), PaddingRight = UDim.new(0, p)}) return o end
local function list(o, padding, horizontal, align)
	return obj("UIListLayout", o, {Padding = UDim.new(0, padding or 6), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Center})
end
local function scaled(o, max, min)
	o.TextScaled = true
	obj("UITextSizeConstraint", o, {MaxTextSize = max or 18, MinTextSize = min or 10})
	return o
end
local function text(parent, t, size, props)
	local l = obj("TextLabel", parent, {Text = t, TextSize = size or 15, Font = Enum.Font.GothamMedium, TextColor3 = palette.ink,
		BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, size or 15)})
	for k, v in pairs(props or {}) do l[k] = v end
	return l
end

------------------------------------------------------------------ Sonido
local function soundGroup(name, volume)
	local g = SoundService:FindFirstChild(name) or Instance.new("SoundGroup")
	g.Name = name
	g.Volume = volume
	g.Parent = SoundService
	return g
end
local sfxGroup = soundGroup("LostPairEfectos", 1)
local ambientGroup = soundGroup("LostPairAmbiente", 1)
local function soundId(name)
	local e = Sonidos[name]
	if not e then return nil end
	if e.id and e.id ~= "" then return "rbxassetid://" .. e.id end
	return e.respaldo
end
local function play(name, volume, speed)
	if not settings.sound then return end
	local id = soundId(name)
	if not id then return end
	local e = Sonidos[name]
	local snd = obj("Sound", SoundService, {Name = name, SoundId = id, Volume = (e.volumen or 0.6) * (volume or 1), PlaybackSpeed = speed or 1, SoundGroup = sfxGroup})
	snd:Play()
	-- Con un id propio el sonido dura lo que dura; el respaldo de pasos se corta tras un paso.
	local life = (e.id == "" or not e.id) and e.corte or nil
	task.delay(life or 4, function()
		if life then snd:Stop() end
		snd:Destroy()
	end)
end
local ambience = nil
local function startAmbience()
	if ambience or not settings.sound then return end
	local id = soundId("ambiente")
	if not id then return end
	ambience = obj("Sound", SoundService, {Name = "ambiente", SoundId = id, Volume = Sonidos.ambiente.volumen or 0.35, Looped = true, SoundGroup = ambientGroup})
	ambience:Play()
end

------------------------------------------------------------------ Botones (con protección contra arrastres)
local drag = nil
local dragGuardUntil = 0
local function button(parent, t, fn, props)
	props = props or {}
	local style = styles[props.style or "quiet"]
	props.style = nil
	local b = obj("TextButton", parent, {Text = t, TextSize = 15, Font = Enum.Font.GothamBold, TextColor3 = style[2],
		BackgroundColor3 = style[1], Size = UDim2.new(1, 0, 0, 40), TextWrapped = true, AutoButtonColor = true})
	corner(b, 12)
	for k, v in pairs(props) do b[k] = v end
	b.Activated:Connect(function()
		-- Un dedo que venía girando la zapatilla no puede pulsar nada al levantarse.
		if drag or os.clock() < dragGuardUntil then return end
		play("toque")
		fn()
	end)
	return b
end

------------------------------------------------------------------ Arrastrar y zoom (ratón, trackpad y dedo)
local zoomHandler = nil
local pinchLast = nil
local function draggable(g, fn)
	g.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			-- Mientras se arrastra, la lista que contiene el visor no se desplaza.
			local scroller = g:FindFirstAncestorWhichIsA("ScrollingFrame")
			if scroller then scroller.ScrollingEnabled = false end
			drag = {input = input, touch = t == Enum.UserInputType.Touch, last = Vector2.new(input.Position.X, input.Position.Y), fn = fn, scroller = scroller, moved = 0}
		end
	end)
end
UIS.InputChanged:Connect(function(input)
	if drag and ((drag.touch and input == drag.input) or (not drag.touch and input.UserInputType == Enum.UserInputType.MouseMovement)) then
		local p = Vector2.new(input.Position.X, input.Position.Y)
		local d = p - drag.last
		drag.last = p
		drag.moved += d.Magnitude
		drag.fn(d.X, d.Y)
	elseif input.UserInputType == Enum.UserInputType.MouseWheel and zoomHandler then
		zoomHandler(-input.Position.Z)
	end
end)
UIS.InputEnded:Connect(function(input)
	if drag and (input == drag.input or (not drag.touch and input.UserInputType == Enum.UserInputType.MouseButton1)) then
		if drag.scroller then drag.scroller.ScrollingEnabled = true end
		if drag.moved > 10 then dragGuardUntil = os.clock() + 0.25 end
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
local function clamp01(x) return math.clamp(x, 0, 1) end
local function ease(a) return 1 - (1 - a) * (1 - a) end
local function easeInOut(a) return a < 0.5 and 2 * a * a or 1 - (-2 * a + 2) ^ 2 / 2 end
local function brake(a) return 1 - (1 - a) ^ 2.4 end -- frena al final: el cliente llega y se detiene
local function easeBackSoft(a)
	local c1 = 0.9
	return 1 + (c1 + 1) * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
end
-- token.skip lleva la secuencia a su final al instante; token.dead la aborta sin tocar nada más.
local CANCELLED = "LostPair: secuencia cancelada"
local function animate(token, duration, step, curve)
	local t0 = os.clock()
	while true do
		if token and token.dead then error(CANCELLED, 0) end
		local a = math.min((os.clock() - t0) / duration, 1)
		if token and token.skip then a = 1 end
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
	camCF = P.camera, fov = P.fov, camOverride = nil, camMode = "main", inspectFov = 38,
	custCF = CFrame.new(P.path[1]), walk = 0, hold = 1, wave = false,
	carried = true, boxPlaced = P.boxSpot, boxBounce = 0, boxTilt = 0,
	lid = 0, rise = 0, shoeYaw = 0, lifted = 0, liftedTarget = 0, lift = 0, liftTarget = 0,
	yaw = 0.3, pitch = 0.2, phase = "arriving", glint = -1, clean = false, chipShown = false,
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

-- Cliente, caja y zapatilla de la visita actual
local function clearVisit()
	if scene.customer then scene.customer.model:Destroy() end
	if scene.box then scene.box.model:Destroy() end
	if scene.shoe then scene.shoe:Destroy() end
	scene.customer, scene.box, scene.shoe, scene.hint, scene.glint = nil, nil, nil, nil, nil
end

local function spawnVisit()
	clearVisit()
	scene.customer = T.customer(scene.shop, s.visit.who)
	scene.box = T.box(scene.shop, CFrame.new())
	scene.shoe, scene.insole = T.shoe(scene.shop, CFrame.new(), s.id)
	scene.insoleRel = scene.shoe.WorldPivot:ToObjectSpace(scene.insole.CFrame)
	scene.liftRel = scene.insoleRel * CFrame.new(-0.5, 0.5, 0) * CFrame.Angles(0, 0, math.rad(-30))
	local glint = scene.shoe:FindFirstChild("Brillo")
	if glint then scene.glint, scene.glintRel = glint, scene.shoe.WorldPivot:ToObjectSpace(glint.CFrame) end
	local p = C.pairs[s.id]
	local rarity = Color3.fromHex(C.rarityColor[p.rarity])
	scene.box.glow.Color = rarity
	scene.box.sparkle.Color = ColorSequence.new(rarity, Color3.fromHex("FFF2D0"))
	-- Indicación sobre la caja: dónde tocar para abrirla.
	local hint = obj("BillboardGui", scene.box.model.Fondo, {Name = "Toca", Adornee = scene.box.model.Fondo, Size = UDim2.new(0, 170, 0, 46),
		StudsOffsetWorldSpace = Vector3.new(0, 1.75, 0), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, AutoLocalize = false, MaxDistance = 60})
	local pill = corner(obj("TextLabel", hint, {Name = "Texto", Size = UDim2.fromScale(1, 1), BackgroundColor3 = palette.mint, TextColor3 = palette.mintInk,
		Font = Enum.Font.GothamBold, Text = ""}), 23)
	scaled(pill, 20)
	stroke(pill, palette.petrolDark, 2)
	scene.hint = hint
	view.custCF = CFrame.new(P.path[1])
	view.walk, view.hold, view.wave = 0, 1, false
	view.carried, view.boxPlaced, view.boxBounce, view.boxTilt = true, P.boxSpot, 0, 0
	view.lid, view.rise, view.shoeYaw = 0, 0, T.boxYaw(s.id)
	view.lifted, view.liftedTarget, view.lift, view.liftTarget = 0, 0, 0, 0
	view.yaw, view.pitch, view.glint, view.chipShown = 0.3, 0.2, -1, false
end

-- Cada fotograma: coloca cliente, caja, zapatilla y cámara según "view".
local function boxCarryCF()
	return view.custCF * CFrame.new(0, 3.05, -1.15) * CFrame.Angles(0, math.pi, 0)
end
local function boxPivot()
	local base = view.carried and boxCarryCF() or view.boxPlaced
	return base * CFrame.new(0, view.boxBounce, 0) * CFrame.Angles(view.boxTilt, 0, view.boxTilt * 0.6)
end
local function holdCF()
	return CFrame.new(P.hold) * CFrame.Angles(view.pitch, 0, 0) * CFrame.Angles(0, view.yaw, 0)
end
local function shoeCF()
	local inBox = boxPivot() * CFrame.new(0, 0.09 + 0.55 + view.rise * 0.85, 0) * CFrame.Angles(0, view.shoeYaw, 0)
	return inBox:Lerp(holdCF(), view.lifted)
end

local function cameraTarget()
	if page == "inspect" then return P.inspectCamera, view.inspectFov end
	if view.camMode == "exclusive" then return P.exclusiveCamera, P.fov - 6 end
	if view.camMode == "reveal" then return P.revealCamera, P.fov end
	return P.camera, P.fov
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
	local targetCF, targetFov = cameraTarget()
	if view.camOverride then
		view.camCF = view.camOverride
	else
		-- Movimiento reducido: la cámara corta en lugar de desplazarse.
		local k = settings.reducedMotion and 1 or 1 - math.exp(-dt * 6)
		view.camCF = view.camCF:Lerp(targetCF, k)
		view.fov += (targetFov - view.fov) * k
	end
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
		if scene.hint then
			scene.hint.Enabled = page == "counter" and view.phase == "waiting" and not overlay
			local bob = settings.reducedMotion and 0 or math.sin(os.clock() * 4) * 0.08
			scene.hint.StudsOffsetWorldSpace = Vector3.new(0, 1.75 + bob, 0)
		end
	end
	if scene.shoe and scene.shoe.Parent then
		local cf = shoeCF()
		scene.shoe:PivotTo(cf)
		scene.insole.CFrame = cf * scene.insoleRel:Lerp(scene.liftRel, view.lift)
		setTransparency(scene.shoe, view.lid < 0.35 and 1 or 0)
		if scene.glint then
			-- La franja de luz recorre la luna dorada (sólo en la apertura exclusiva).
			local g = view.glint
			-- Con movimiento reducido la luz no se desplaza: se enciende fija sobre la luna.
			local at = settings.reducedMotion and 0.5 or math.max(g, 0)
			scene.glint.CFrame = cf * scene.glintRel * CFrame.new(at * 0.95, 0, 0)
			scene.glint.Transparency = g < 0 and 1 or 0.15 + 0.85 * (1 - math.sin(math.pi * g))
			local pl = scene.glint:FindFirstChildOfClass("PointLight")
			if pl then pl.Brightness = g < 0 and 0 or 3 * math.sin(math.pi * g) end
		end
	end
	if page == "inspect" and cluePulse then cluePulse() end
end)

------------------------------------------------------------------ Llegada: el cliente entra, frena y apoya la caja
local function walk(token, from, to, duration, curve)
	local look = CFrame.lookAt(from, to)
	local dist = (to - from).Magnitude
	local base = view.walk
	local lastStep = math.floor(base / math.pi)
	animate(token, duration, function(a)
		local c = curve and curve(a) or a
		view.custCF = CFrame.new(from:Lerp(to, c)) * (look - look.Position)
		-- La zancada depende de la distancia recorrida: al frenar, las piernas también frenan.
		view.walk = base + c * dist * 1.9
		local step = math.floor(view.walk / math.pi)
		if step ~= lastStep and not token.skip then
			lastStep = step
			play("paso", 1, 0.95 + (step % 3) * 0.04)
		end
	end)
end

local function arrive(token)
	view.phase = "arriving"
	view.camMode = "main"
	spawnVisit()
	render()
	local path = P.path
	-- La cámara parte un poco más abierta y termina su recorrido cuando la caja se asienta.
	token.cleanup = function() view.camOverride = nil end
	local camFrom = P.camera * CFrame.new(0, 0.35, 1.8)
	local camTimer = os.clock()
	local camTotal = 4.1
	local function camStep()
		if settings.reducedMotion then view.camOverride = nil return end
		view.camOverride = camFrom:Lerp(P.camera, easeInOut(clamp01((os.clock() - camTimer) / camTotal)))
	end
	local function walkWithCam(from, to, d, curve)
		local stepFn = walk
		task.spawn(function()
			while visitToken == token and view.phase == "arriving" and not token.skip and os.clock() - camTimer < camTotal do
				camStep()
				RunService.RenderStepped:Wait()
			end
		end)
		stepFn(token, from, to, d, curve)
	end
	walkWithCam(path[1], path[2], 1.1)
	walk(token, path[2], path[3], 0.75)
	walk(token, path[3], path[4], 1.35, brake)
	-- Las piernas vuelven a la posición de reposo y se gira hacia el mostrador.
	local w0 = view.walk
	local rest = math.floor(w0 / math.pi + 0.5) * math.pi
	local turnFrom = view.custCF
	animate(token, 0.22, function(a)
		view.walk = w0 + (rest - w0) * a
		view.custCF = turnFrom:Lerp(P.spot, a)
	end, ease)
	-- Apoya la caja con las dos manos: la acerca, la baja y la suelta.
	local carry = boxCarryCF()
	local above = P.boxSpot * CFrame.new(0, 0.16, 0)
	view.carried, view.boxPlaced = false, carry
	animate(token, 0.34, function(a)
		view.boxPlaced = carry:Lerp(above, a)
		view.hold = 1 + 0.12 * math.sin(a * math.pi)
	end, easeInOut)
	animate(token, 0.1, function(a) view.boxPlaced = above:Lerp(P.boxSpot, a) end, function(a) return a * a end)
	view.boxPlaced = P.boxSpot
	-- El golpe suena en el mismo fotograma en que la caja toca la madera.
	scene.box.model:PivotTo(boxPivot())
	if not token.skip then play("carton_madera") end
	-- Se asienta (pequeño rebote amortiguado) y las manos se retiran.
	animate(token, 0.42, function(a)
		local tt = a * 0.42
		local still = settings.reducedMotion and 0 or 1
		view.boxBounce = still * 0.03 * math.exp(-tt * 14) * math.abs(math.sin(tt * 28))
		view.boxTilt = still * math.rad(1.1) * math.exp(-tt * 10) * math.sin(tt * 36)
		view.hold = 1 - easeInOut(clamp01((tt - 0.06) / 0.3))
	end)
	view.boxBounce, view.boxTilt, view.hold = 0, 0, 0
	view.camOverride = nil
	view.phase = "waiting"
	if s.opened then
		view.lid, view.rise, view.phase, view.camMode = 1, 1, "open", "reveal"
	end
	render()
end

local function depart(token, event)
	view.phase = "leaving"
	view.camMode = "main"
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
		scene.shoe, scene.glint = nil, nil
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
	animate(token, 0.35, function(a) view.lid = 1 - a end, ease)
	-- Se despide, recoge la caja y se va.
	view.wave = true
	pause(token, 0.5)
	view.wave = false
	local placed = view.boxPlaced
	animate(token, 0.4, function(a)
		view.boxPlaced = placed:Lerp(boxCarryCF(), a)
		view.hold = a
	end, easeInOut)
	view.carried = true
	local path = P.path
	walk(token, path[4], path[3], 1.0)
	walk(token, path[3], path[2], 0.75)
	walk(token, path[2], path[1], 0.9)
end

local function startVisitSequence(fn)
	if visitToken then visitToken.dead = true end
	local token = {}
	visitToken = token
	task.spawn(function()
		local ok, err = pcall(fn, token)
		if not ok then
			-- Cancelada por otra secuencia: deja luces, interfaz y cámara como estaban.
			if token.cleanup then token.cleanup() end
			if err ~= CANCELLED then error(err, 0) end
			return
		end
		if visitToken == token then visitToken = nil end
		render()
	end)
end

------------------------------------------------------------------ Apertura común (≈0,9 s hasta poder decidir)
local function openSequence(token)
	view.phase = "opening"
	render()
	local box = scene.box
	local rm = settings.reducedMotion
	local yaw0 = T.boxYaw(s.id)
	token.cleanup = function() view.camOverride = nil end
	local camFrom = view.camCF
	local paper = false
	if not token.skip then play("tapa") end
	if not rm then box.sparkle:Emit(10) end
	animate(token, 0.9, function(a)
		local tt = a * 0.9
		-- La tapa gira hacia el cliente, el papel se aparta y la zapatilla sube entera.
		view.lid = rm and clamp01(tt / 0.3) or easeBackSoft(clamp01(tt / 0.42))
		view.rise = ease(clamp01((tt - 0.16) / 0.44))
		view.shoeYaw = yaw0 + (rm and 0 or 0.35 * (1 - ease(clamp01((tt - 0.16) / 0.6))))
		box.glow.Brightness = 2.2 * math.sin(math.pi * clamp01((tt - 0.1) / 0.7)) + 0.5 * clamp01(tt / 0.7)
		if not rm then view.camOverride = camFrom:Lerp(P.revealCamera, easeInOut(clamp01((tt - 0.08) / 0.82))) end
		if tt >= 0.12 and not paper and not token.skip then
			paper = true
			play("papel")
		end
	end)
	view.camOverride = nil
	view.camMode = "reveal"
	view.phase = "open"
end

------------------------------------------------------------------ Apertura exclusiva (Midnight Arc)
-- Señal 0,9 s → pausa 0,35 s → apertura y giro con barrido de luz 1,8 s → instante limpio 1,5 s → oferta.
local banner = nil
local HERO_TURN = 1.1
local function exclusiveSequence(token)
	view.phase = "opening"
	render()
	local rm = settings.reducedMotion
	local box = scene.box
	local cc = Lighting:FindFirstChild("LostPairColorCorrectionEffect")
	local ccBright, ccTint = cc and cc.Brightness or 0, cc and cc.TintColor or Color3.new(1, 1, 1)
	local night = Color3.fromRGB(196, 206, 255)
	local function dimTo(a)
		if cc then
			cc.Brightness = ccBright - 0.2 * a
			cc.TintColor = ccTint:Lerp(night, a * 0.65)
		end
		ambientGroup.Volume = 1 - 0.8 * a
	end
	-- Foco cálido delante de la pieza: el taller queda en penumbra y la zapatilla, iluminada.
	local key = T.part(scene.shop, "Foco", Vector3.new(0.2, 0.2, 0.2), P.exclusiveCamera * CFrame.new(0.8, 0.6, -1.6), "FFF2D8", nil,
		{Transparency = 1, CastShadow = false})
	local keyLight = obj("PointLight", key, {Brightness = 0, Range = 6, Color = Color3.fromHex("FFE9C4"), Shadows = false})
	token.cleanup = function()
		dimTo(0)
		key:Destroy()
		gui.Enabled, view.clean, view.glint, view.camOverride, view.boxTilt = true, false, -1, nil, 0
		if banner then banner:Destroy() banner = nil end
	end
	if not token.skip then play("especial") end
	-- 1. Señal: el taller se atenúa, suena un zumbido y la caja late en dorado.
	banner = corner(obj("TextLabel", gui, {Name = "Especial", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.new(0, 300, 0, 38),
		BackgroundColor3 = palette.petrolDark, BackgroundTransparency = 1, TextTransparency = 1, Text = string.upper(L("Something special…")),
		Font = Enum.Font.GothamBlack, TextColor3 = palette.gold, ZIndex = 40}), 19)
	scaled(banner, 20)
	box.glow.Color = Color3.fromHex("F2C14E")
	animate(token, 0.9, function(a)
		dimTo(a)
		box.glow.Brightness = 4 * a
		banner.BackgroundTransparency = 1 - 0.85 * clamp01(a * 2)
		banner.TextTransparency = 1 - clamp01(a * 2)
		view.boxTilt = rm and 0 or math.rad(1.4) * a * math.sin(os.clock() * 55)
	end)
	view.boxTilt = 0
	-- 2. Pausa corta: nada se mueve.
	pause(token, 0.35)
	-- 3. Se abre; la zapatilla sube y gira mientras la luz recorre la luna dorada.
	-- Termina en tres cuartos: la luna se ve y la pieza cabe en una franja vertical 9:16 del centro.
	local yawEnd = T.boxYaw(s.id) + HERO_TURN
	local yawStart = yawEnd - 1.25
	local camFrom = view.camCF
	local swept = false
	animate(token, 1.8, function(a)
		local tt = a * 1.8
		view.lid = ease(clamp01(tt / 0.55))
		view.rise = ease(clamp01((tt - 0.15) / 0.6))
		view.shoeYaw = rm and yawEnd or yawStart + (yawEnd - yawStart) * easeInOut(clamp01((tt - 0.15) / 1.6))
		if not rm then view.camOverride = camFrom:Lerp(P.exclusiveCamera, easeInOut(a)) end
		view.glint = rm and -1 or clamp01((tt - 0.45) / 0.9)
		if rm and scene.glint then view.glint = 0.5 * clamp01((tt - 0.45) / 0.5) end
		box.glow.Brightness = 4 - 2.4 * a
		dimTo(1 - 0.55 * ease(clamp01((tt - 0.3) / 1.2)))
		keyLight.Brightness = 2.2 * ease(clamp01((tt - 0.2) / 0.8))
		banner.TextTransparency = clamp01(tt / 0.4)
		banner.BackgroundTransparency = 0.15 + 0.85 * clamp01(tt / 0.4)
		if tt >= 0.45 and not swept and not token.skip then
			swept = true
			play("brillo")
		end
	end)
	view.glint = -1
	banner:Destroy()
	banner = nil
	view.camOverride = nil
	view.camMode = "exclusive"
	view.camCF = rm and P.exclusiveCamera or view.camCF
	workspace.CurrentCamera.CFrame = view.camCF -- ya encuadrada en el primer fotograma sin interfaz
	-- 4. Instante limpio para verla y grabarla en vertical: sin interfaz.
	if not token.skip then
		view.clean = true
		gui.Enabled = false
		pause(token, rm and 1.2 or 1.5)
		gui.Enabled = true
		view.clean = false
	end
	-- 5. Vuelve la luz del taller y la cámara regresa a la oferta.
	task.spawn(function()
		animate(nil, rm and 0.01 or 0.8, function(a)
			dimTo(0.45 * (1 - a))
			keyLight.Brightness = 2.2 * (1 - a)
		end)
		key:Destroy()
	end)
	view.camMode = "reveal"
	view.phase = "open"
end

local function openBox()
	if s.opened or view.phase ~= "waiting" or busy or page ~= "counter" then return end
	local exclusive = C.pairs[s.id].exclusive
	startVisitSequence(exclusive and exclusiveSequence or openSequence)
	-- El servidor registra la apertura una sola vez; saltar la animación no repite nada.
	task.spawn(function() action("open") end)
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
	if not toastHolder or message == "" then return end
	local f = corner(obj("Frame", toastHolder, {Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = palette.petrolDark, BackgroundTransparency = 0.05}), 12)
	stroke(f, who and palette.copper or palette.copperLight, who and 2.5 or 1.2)
	if who then
		avatar(f, who, UDim2.new(0, 42, 0, 42)).Position = UDim2.new(0, 5, 0, 5)
	end
	local l = scaled(obj("TextLabel", f, {Size = UDim2.new(1, who and -58 or -16, 1, -8), Position = UDim2.new(0, who and 52 or 8, 0, 4), BackgroundTransparency = 1,
		Text = message, Font = Enum.Font.GothamMedium, TextColor3 = palette.ink, TextXAlignment = Enum.TextXAlignment.Left}), 16)
	l.TextWrapped = true
	task.delay(who and 5 or 3.2, function() f:Destroy() end)
end

------------------------------------------------------------------ Visores 3D en la interfaz (el mismo modelo que en el mostrador)
-- bare = true: sin mesa ni fondo (para las tarjetas de la colección).
local function shoeViewport(parent, id, shot, size, bare)
	local vf = obj("ViewportFrame", parent, {Size = size or UDim2.new(1, 0, 0, 140), BackgroundColor3 = Color3.fromHex("6E5843"),
		BackgroundTransparency = bare and 1 or 0, Ambient = Color3.fromHex("B9A88F"), LightColor = Color3.fromHex("FFE2BE"), LightDirection = Vector3.new(-0.4, -1, -0.5)})
	corner(vf, 8)
	local model, insole = T.shoe(vf, CFrame.new(0, -0.55, 0), id)
	if not bare then
		T.part(vf, "Mesa", Vector3.new(9, 0.2, 9), CFrame.new(0, -0.66, 0), "8B5A36", Enum.Material.WoodPlanks)
	end
	local cam = obj("Camera", vf, {FieldOfView = 40})
	vf.CurrentCamera = cam
	local function aim(yaw, pitch, dist)
		local dx, dy, dz = C.photoDirection(yaw, pitch)
		local centre = Vector3.new(0, -0.3, 0) -- centro de la zapatilla, no de la mesa
		cam.CFrame = CFrame.lookAt(centre + Vector3.new(dx, dy, dz) * dist, centre)
	end
	aim(shot.yaw, shot.pitch, shot.dist)
	return vf, aim, model, insole
end

------------------------------------------------------------------ Acciones
local onState
function action(a, n, shot)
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

local function enterInspect()
	if not (s.opened and view.phase == "open") then return end
	page = "inspect"
	inspectedOnce = true
	-- La lupa recoge la pieza tal y como está en la caja y la gira: la pista queda de espaldas.
	view.yaw = view.shoeYaw + (C.pairs[s.id].lift and 0.4 or 2.5)
	view.pitch = 0.2
	render()
end

onState = function(_, a)
	local event = s.event
	local rebuilt = false
	if s.tier ~= scene.tier then
		clearVisit()
		buildShop()
		shownTurn = nil
		rebuilt = true
	end
	if a == "open" then
		-- La animación ya está en marcha desde el toque; si el servidor no la aceptó, la caja vuelve a cerrarse.
		if not s.opened and s.turn == shownTurn then
			if visitToken then visitToken.dead = true end
			view.lid, view.rise, view.phase, view.camMode, view.camOverride = 0, 0, "waiting", "main", nil
			render()
		end
		return
	end
	toast(messageText(s.message), event and event.kind == "posted" and event.comment and "Inés" or nil)
	if event and (event.kind == "bought" or event.kind == "sold") then play("registradora") end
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
		if pieceId == event.id and not s.inventory[tostring(event.id)] then
			pieceId = nil
			if page == "piece" then page = "display" end
		end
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
		if page == "piece" then page = "display" end
		pieceId = nil
	elseif event and event.kind == "posted" then
		play("obturador")
		page, phoneTab = "phone", "feed"
	elseif event and event.kind == "bought" and (C.pairs[event.id].value > C.pairs[event.id].asking) then
		decision = {id = event.id}
	end
	if s.turn ~= shownTurn then
		local first = shownTurn == nil
		shownTurn = s.turn
		if page == "inspect" or (page == "computer" and not rebuilt) then page = "counter" end
		startVisitSequence(function(token)
			if not first and scene.customer then depart(token, event) end
			clearCards()
			arrive(token)
		end)
	end
	render()
end

-- Tocar la caja la abre; tocar la zapatilla abierta la coge con la lupa.
local function screenRectOf(center, half)
	local cam = workspace.CurrentCamera
	local lo, hi = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
	for _, dx in ipairs({-1, 1}) do
		for _, dy in ipairs({-1, 1}) do
			for _, dz in ipairs({-1, 1}) do
				local p, onScreen = cam:WorldToViewportPoint((center * CFrame.new(dx * half.X, dy * half.Y, dz * half.Z)).Position)
				if not onScreen then return nil end
				lo = Vector2.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y))
				hi = Vector2.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y))
			end
		end
	end
	return lo, hi
end
UIS.InputBegan:Connect(function(input, processed)
	local t = input.UserInputType
	if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
	-- Durante el instante limpio no hay interfaz: tocar en cualquier parte lo salta.
	if view.clean and visitToken then visitToken.skip = true return end
	if processed or overlay or page ~= "counter" then return end
	local at = Vector2.new(input.Position.X, input.Position.Y)
	local function hit(center, half)
		local lo, hi = screenRectOf(center, half)
		return lo and at.X >= lo.X - 14 and at.X <= hi.X + 14 and at.Y >= lo.Y - 14 and at.Y <= hi.Y + 14
	end
	if view.phase == "waiting" and scene.box and hit(boxPivot() * CFrame.new(0, T.BOX.h / 2, 0), Vector3.new(T.BOX.w / 2, T.BOX.h / 2, T.BOX.d / 2)) then
		openBox()
	elseif view.phase == "open" and scene.shoe and hit(shoeCF(), Vector3.new(1.2, 0.6, 0.45)) then
		enterInspect()
	end
end)

------------------------------------------------------------------ Paneles
local function panelFrame(parent, props)
	local f = corner(obj("Frame", parent, props), 14)
	f.BackgroundColor3 = palette.petrol
	f.BackgroundTransparency = 0.06
	stroke(f, palette.copper, 1.2)
	return f
end

-- Tarjeta del cliente (columna izquierda): quién es, qué dice y, con la caja abierta, qué ofrece.
-- El centro de la pantalla queda libre para la zapatilla.
local function dialogueCard(root, withOffer)
	local card = panelFrame(root, {Name = "Dialogo", Position = UDim2.new(0.015, 0, 0.02, 74), Size = UDim2.new(0.29, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y})
	pad(card, 8)
	list(card, 6)
	local row = obj("Frame", card, {Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = 1})
	avatar(row, s.visit.who, UDim2.new(0, 36, 0, 36))
	local who = L(s.visit.who) .. (s.visit.kind == "lead" and ("   ·   " .. L("From your feed")) or "")
	scaled(obj("TextLabel", row, {Name = "Nombre", Position = UDim2.new(0, 44, 0, 0), Size = UDim2.new(1, -44, 1, 0), BackgroundTransparency = 1, Text = who,
		Font = Enum.Font.GothamBold, TextColor3 = palette.copperLight, TextXAlignment = Enum.TextXAlignment.Left}), 15, 10)
	text(card, L(C.lines[s.visit.line] or s.visit.line), 13, {Name = "Linea", LayoutOrder = 2})
	if not withOffer then return end
	local p = C.pairs[s.id]
	local rarity = Color3.fromHex(C.rarityColor[p.rarity])
	local offer = corner(obj("Frame", card, {Name = "Oferta", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = palette.petrolDark, LayoutOrder = 3}), 10)
	pad(offer, 6)
	list(offer, 3)
	stroke(offer, rarity, 2)
	local head = obj("Frame", offer, {Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1})
	local tag = scaled(corner(obj("TextLabel", head, {Name = "Rareza", Size = UDim2.new(0.5, 0, 1, 0), BackgroundColor3 = rarity,
		Text = string.upper(L(C.rarityLabel(s.id))), Font = Enum.Font.GothamBlack, TextColor3 = palette.petrolDark}), 11), 13, 8)
	local price = scaled(obj("TextLabel", head, {Name = "Precio", Position = UDim2.new(0.5, 6, 0, 0), Size = UDim2.new(0.5, -6, 1, 0), BackgroundTransparency = 1,
		Text = L("%s asks %s", L(s.visit.who), money(p.asking)), Font = Enum.Font.GothamMedium, TextColor3 = palette.dim, TextXAlignment = Enum.TextXAlignment.Right}), 13, 8)
	local name = text(offer, L(p.name), 15, {Name = "Pieza", Font = Enum.Font.GothamBold})
	if not view.chipShown then
		view.chipShown = true
		if not settings.reducedMotion then
			task.spawn(function()
				animate(nil, 0.25, function(a)
					offer.BackgroundTransparency = 1 - a
					for _, l in ipairs({tag, name, price}) do l.TextTransparency = 1 - a end
					tag.BackgroundTransparency = 1 - a
				end, ease)
			end)
		end
	end
end

local function counterActions(root, bar)
	local p = C.pairs[s.id]
	local busyPhase = view.phase == "arriving" or view.phase == "leaving" or view.phase == "opening"
	if busyPhase then
		-- Saltar: tocar en cualquier parte termina la presentación en el mismo estado final.
		local catcher = obj("TextButton", root, {Name = "Saltar", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, AutoButtonColor = false})
		catcher.Activated:Connect(function() if visitToken then visitToken.skip = true end end)
		local chip = button(root, L("Skip") .. "  ›", function() if visitToken then visitToken.skip = true end end,
			{style = "quiet", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.985, 0, 1, -56), Size = UDim2.new(0, 96, 0, 34), BackgroundTransparency = 0.25})
		scaled(chip, 15)
		return
	end
	dialogueCard(root, view.phase == "open")
	-- La barra se aparta a la derecha de la tarjeta del cliente.
	bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(1, 1), UDim2.new(0.985, 0, 1, -56), UDim2.new(0.62, 0, 0, 42)
	if view.phase == "waiting" then
		button(bar, L("Open the box"), openBox, {style = "primary", Size = UDim2.fromScale(0.5, 1)})
		return
	end
	local inspect = button(bar, L("Inspect"), enterInspect, {style = "secondary", Size = UDim2.fromScale(0.3, 1)})
	if not inspectedOnce then stroke(inspect, palette.copper, 3) end
	button(bar, L("Buy · %s", money(p.asking)), function() action("buy") end, {style = "primary", Size = UDim2.fromScale(0.36, 1)})
	button(bar, L("Pass"), function() action("pass") end, {style = "quiet", Size = UDim2.fromScale(0.24, 1)})
end

local function inspectPanel(root, bar)
	local p = C.pairs[s.id]
	-- Superficie para girar con el dedo o el ratón (detrás de los botones).
	local surface = obj("TextButton", root, {Name = "Girar", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AutoButtonColor = false, ZIndex = 0})
	draggable(surface, function(dx, dy)
		view.yaw += dx * 0.012
		view.pitch = math.clamp(view.pitch + dy * 0.01, -1.35, 1.35)
	end)
	zoomHandler = function(d) view.inspectFov = math.clamp(view.inspectFov + d * 3, 16, 44) end
	-- La barra se aparta a la derecha para que la ficha no tape ningún botón.
	bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(1, 1), UDim2.new(0.985, 0, 1, -56), UDim2.new(0.6, 0, 0, 40)
	local card = panelFrame(root, {Name = "Lupa", Position = UDim2.new(0.015, 0, 0.02, 74), Size = UDim2.new(0.345, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y})
	pad(card, 10)
	list(card, 6)
	text(card, L("LOUPE") .. "   ·   " .. L(p.name), 14, {Font = Enum.Font.GothamBold, TextColor3 = palette.copperLight})
	local status = text(card, "", 15)
	text(card, L("Drag to turn the sneaker. Pinch or scroll to zoom."), 12, {TextColor3 = palette.dim})
	if p.lift then
		scaled(button(card, view.liftTarget > 0 and L("Lower the insole") or L("Lift the insole"), function()
			view.liftTarget = view.liftTarget > 0 and 0 or 1
			render()
		end, {style = "secondary", Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 10}), 15)
	end
	local priceButton = scaled(button(card, L("Check its last sale"), function()
		archiveId, computerTab, page = s.id, "archive", "computer"
		render()
	end, {style = "quiet", Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 11, Visible = false}), 15)
	local found = nil
	cluePulse = function()
		local now = clueFound()
		if now ~= found then
			found = now
			if found then
				status.Text = L("Found: %s", L(p.hint))
				status.TextColor3 = palette.gold
			else
				status.Text = p.lift and L("Something may be hidden under the insole.") or L("Turn it and look closely at every side.")
				status.TextColor3 = palette.ink
			end
			priceButton.Visible = found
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
	-- Sin botón de compra en la lupa: girar la pieza nunca puede comprarla. Al cerrar vuelves a la misma oferta.
	button(bar, L("Back to the offer"), function() page = "counter" render() end, {style = "secondary", Size = UDim2.fromScale(0.36, 1)})
	button(bar, L("Appraise as authentic"), function() action("appraise", true) end, {style = "quiet", Size = UDim2.fromScale(0.3, 1)})
	button(bar, L("Appraise as a replica"), function() action("appraise", false) end, {style = "quiet", Size = UDim2.fromScale(0.3, 1)})
end

local function phonePanel(root)
	-- Centrado y a toda altura sobre el dock: el HUD queda a la izquierda y los avisos a la derecha.
	local phone = corner(obj("Frame", root, {Name = "Movil", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(0.6, 0, 1, -62), BackgroundColor3 = Color3.fromHex("0B1615")}), 26)
	obj("UIAspectRatioConstraint", phone, {AspectRatio = 0.78})
	obj("UISizeConstraint", phone, {MaxSize = Vector2.new(420, 700)})
	stroke(phone, palette.copper, 3)
	local screen = corner(obj("Frame", phone, {Position = UDim2.fromScale(0.04, 0.025), Size = UDim2.fromScale(0.92, 0.95), BackgroundColor3 = palette.petrol, ClipsDescendants = true}), 20)
	local header = scaled(obj("TextLabel", screen, {Size = UDim2.fromScale(0.9, 0.07), Position = UDim2.fromScale(0.05, 0.02), BackgroundTransparency = 1,
		Text = ({feed = L("DISTRICT FEED"), camera = L("CAMERA"), news = L("DISTRICT RADIO")})[phoneTab], Font = Enum.Font.GothamBlack, TextColor3 = palette.cream, TextXAlignment = Enum.TextXAlignment.Left}), 22)
	header.ZIndex = 2
	local body = obj("ScrollingFrame", screen, {Position = UDim2.fromScale(0.04, 0.1), Size = UDim2.fromScale(0.92, 0.77), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y})
	list(body, 8)
	local nav = obj("Frame", screen, {Position = UDim2.fromScale(0.04, 0.89), Size = UDim2.fromScale(0.92, 0.09), BackgroundTransparency = 1})
	list(nav, 4, true, Enum.HorizontalAlignment.Center)
	for _, tab in ipairs({{"feed", "Feed"}, {"camera", "Camera"}, {"news", "News"}}) do
		local b = button(nav, L(tab[2]), function() phoneTab = tab[1] render() end, {style = phoneTab == tab[1] and "active" or "quiet", Size = UDim2.fromScale(0.32, 1)})
		scaled(b, 15)
	end
	if phoneTab == "feed" then
		if #s.feed == 0 then
			text(body, L("Your neighborhood is listening. Photograph a find from the Camera tab and post it."), 14, {TextColor3 = palette.dim})
			scaled(button(body, L("Open the camera"), function() phoneTab = "camera" render() end, {style = "primary", Size = UDim2.new(1, 0, 0, 36)}), 15)
		end
		for _, post in ipairs(s.feed) do
			local cardF = corner(obj("Frame", body, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = palette.petrol2}), 12)
			pad(cardF, 8)
			list(cardF, 6)
			local photo = obj("Frame", cardF, {Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = palette.cream, Rotation = -1.5})
			pad(photo, 6)
			shoeViewport(photo, post.id, post, UDim2.fromScale(1, 1))
			obj("Frame", photo, {Size = UDim2.new(0, 46, 0, 14), Position = UDim2.new(0, -14, 0, -10), Rotation = -30, BackgroundColor3 = palette.copper, BackgroundTransparency = 0.25})
			text(cardF, L("You") .. "   ·   " .. L(C.pairs[post.id].name) .. "   ·   " .. L("%d likes", post.likes), 13, {TextColor3 = palette.dim})
			if post.comment then
				local row = obj("Frame", cardF, {Name = "Respuesta", Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1})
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
			local b = button(chips, L(C.pairs[id].name), function() camShot.id = id render() end, {style = camShot.id == id and "active" or "quiet",
				Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 12})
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
		button(zoom, "−", function() zoomHandler(1) end, {Size = UDim2.new(0.2, 0, 1, 0), TextSize = 22})
		button(zoom, "+", function() zoomHandler(-1) end, {Size = UDim2.new(0.2, 0, 1, 0), TextSize = 22})
		scaled(button(zoom, L("Post photo"), function()
			action("post", camShot.id, {yaw = camShot.yaw, pitch = camShot.pitch, dist = camShot.dist})
		end, {style = "primary", Size = UDim2.new(0.56, 0, 1, 0)}), 16)
	else
		text(body, L("Issue %d", s.turn), 13, {TextColor3 = palette.dim})
		for i = 0, #C.news - 1 do
			local headline = L(C.news[(s.turn - 1 + i) % #C.news + 1])
			local tag, rest = headline:match("^(.-)%s+/%s+(.*)$")
			local cardF = corner(obj("Frame", body, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = palette.petrol2}), 10)
			pad(cardF, 8)
			list(cardF, 3)
			text(cardF, tag or "", 12, {Font = Enum.Font.GothamBold, TextColor3 = i == 0 and palette.copperLight or palette.gold})
			text(cardF, rest or headline, 14)
		end
	end
end

local function chart(parent, values, height)
	local frame = corner(obj("Frame", parent, {Size = UDim2.new(1, 0, 0, height or 90), BackgroundColor3 = palette.petrolDark}), 8)
	local lo, hi = math.huge, -math.huge
	for _, v in ipairs(values) do lo = math.min(lo, v) hi = math.max(hi, v) end
	local span = math.max(hi - lo, 1)
	for i, v in ipairs(values) do
		local h = 0.15 + 0.8 * (v - lo) / span
		obj("Frame", frame, {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale((i - 1) / #values + 0.005, 1), Size = UDim2.fromScale(1 / #values - 0.01, h),
			BackgroundColor3 = i == #values and palette.mint or palette.copper, BorderSizePixel = 0, BackgroundTransparency = i == #values and 0 or 0.3})
	end
	return frame
end

local function computerPanel(root, bar)
	-- A la derecha y a toda altura: en esta página el selector de idioma se oculta y los avisos pasan a la izquierda.
	local monitor = corner(obj("Frame", root, {Name = "Ordenador", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0.985, 0, 0, 4), Size = UDim2.new(0.68, 0, 1, -62), BackgroundColor3 = palette.creamDim}), 14)
	obj("UIAspectRatioConstraint", monitor, {AspectRatio = 1.55})
	obj("UISizeConstraint", monitor, {MaxSize = Vector2.new(1000, 650)})
	local screen = corner(obj("Frame", monitor, {Position = UDim2.fromScale(0.015, 0.025), Size = UDim2.fromScale(0.97, 0.95), BackgroundColor3 = Color3.fromHex("14201F")}), 10)
	local head = corner(obj("Frame", screen, {Size = UDim2.fromScale(1, 0.11), BackgroundColor3 = palette.cream}), 10)
	scaled(obj("TextLabel", head, {Size = UDim2.fromScale(0.5, 0.8), Position = UDim2.fromScale(0.03, 0.1), BackgroundTransparency = 1, Text = L("SHOP TERMINAL"),
		Font = Enum.Font.GothamBlack, TextColor3 = palette.petrolDark, TextXAlignment = Enum.TextXAlignment.Left}), 22)
	local tabs = obj("Frame", head, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.98, 0.12), Size = UDim2.fromScale(0.46, 0.76), BackgroundTransparency = 1})
	list(tabs, 6, true, Enum.HorizontalAlignment.Right)
	for _, tab in ipairs({{"archive", "Price archive"}, {"stocks", "Stocks"}}) do
		scaled(button(tabs, L(tab[2]), function() computerTab = tab[1] render() end, {style = computerTab == tab[1] and "active" or "quiet", Size = UDim2.fromScale(0.48, 1)}), 15)
	end
	if s.opened then
		-- Volver a decidir: la misma oferta te espera en el mostrador (a la izquierda, fuera del monitor).
		bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0, 1), UDim2.new(0.015, 0, 1, -56), UDim2.new(0.28, 0, 0, 42)
		button(bar, L("Back to the offer"), function() page = "counter" render() end, {style = "secondary", Size = UDim2.fromScale(1, 1)})
	end
	if computerTab == "archive" then
		archiveId = archiveId or (s.opened and s.id) or 1
		local listFrame = obj("ScrollingFrame", screen, {Name = "Modelos", Position = UDim2.fromScale(0.02, 0.14), Size = UDim2.fromScale(0.39, 0.84), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
		list(listFrame, 5)
		for id, item in ipairs(C.pairs) do
			local row = corner(obj("TextButton", listFrame, {Name = "Modelo" .. id, Text = "", Size = UDim2.new(1, -6, 0, 46), AutoButtonColor = true,
				BackgroundColor3 = archiveId == id and palette.copper or palette.petrol2}), 8)
			row.Activated:Connect(function()
				if drag or os.clock() < dragGuardUntil then return end
				archiveId = id
				render()
			end)
			local thumb = shoeViewport(row, id, {yaw = 0.5, pitch = 0.3, dist = 4.4}, UDim2.new(0, 52, 0, 40))
			thumb.Position = UDim2.new(0, 3, 0, 3)
			local label = L(item.name) .. (item.authentic and "" or ("  ·  " .. L("replica")))
			scaled(obj("TextLabel", row, {Position = UDim2.new(0, 60, 0, 0), Size = UDim2.new(1, -64, 1, 0), BackgroundTransparency = 1, Text = label .. (s.opened and s.id == id and "  •" or ""),
				Font = Enum.Font.GothamBold, TextColor3 = palette.ink, TextXAlignment = Enum.TextXAlignment.Left}), 14)
		end
		local item = C.pairs[archiveId]
		local detail = obj("ScrollingFrame", screen, {Name = "Ficha", Position = UDim2.fromScale(0.43, 0.14), Size = UDim2.fromScale(0.55, 0.84), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
		list(detail, 6)
		text(detail, L(item.name) .. "   ·   " .. L(C.rarityLabel(archiveId)) .. "   ·   " .. (item.authentic and L("authentic") or L("replica")), 16, {Font = Enum.Font.GothamBold, TextColor3 = palette.cream})
		local last = item.sales[#item.sales]
		text(detail, L("Last sale: %s", money(last)), 22, {Name = "UltimaVenta", Font = Enum.Font.GothamBlack, TextColor3 = palette.mint})
		if s.opened and s.id == archiveId then
			local p = C.pairs[s.id]
			local diff = math.floor((1 - p.asking / last) * 100 + 0.5)
			local offer = corner(obj("Frame", detail, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = palette.petrol2}), 8)
			pad(offer, 8)
			list(offer, 3)
			text(offer, L("Today's offer: %s asks %s", L(s.visit.who), money(p.asking)), 15, {Font = Enum.Font.GothamBold})
			text(offer, diff > 0 and L("%d%% below its last sale — if it is what it claims to be.", diff) or L("At or above its last sale."), 13, {TextColor3 = palette.gold})
			-- El archivo separa auténticas y réplicas del mismo modelo: sólo la lupa dice cuál es.
			for _, other in ipairs(C.pairs) do
				if other.name == p.name and other ~= p then
					text(offer, L("Careful: a %s of this model sold for %s.", other.authentic and L("authentic") or L("replica"), money(other.sales[#other.sales])), 13, {TextColor3 = palette.dim})
				end
			end
		end
		text(detail, L("Previous sales: %s · %s · %s", money(item.sales[1]), money(item.sales[2]), money(item.sales[3])), 13, {TextColor3 = palette.dim})
		chart(detail, item.sales, 56)
		if #s.sales > 0 then
			text(detail, L("Your sales"), 14, {Font = Enum.Font.GothamBold, TextColor3 = palette.copperLight})
			for _, sale in ipairs(s.sales) do
				text(detail, L("Visit %d   ·   %s   ·   %s", sale.turn, L(C.pairs[sale.id].name), money(sale.price)), 13)
			end
		end
		if s.tier < 3 then
			local name, ratio = progressInfo()
			scaled(button(detail, L("Move to %s · %s", L(name), money(C.storePrice[s.tier + 1])), function() action("upgrade") end,
				{style = ratio >= 1 and "primary" or "quiet", Size = UDim2.new(1, 0, 0, 36)}), 15)
		end
	else
		local body = obj("ScrollingFrame", screen, {Position = UDim2.fromScale(0.03, 0.14), Size = UDim2.fromScale(0.94, 0.84), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
		list(body, 6)
		if s.tier < 2 then
			-- Bolsa bloqueada: explica cómo desbloquearla y cuánto falta.
			local name, ratio = progressInfo()
			text(body, L("Stocks unlock at the Boutique."), 18, {Name = "Bloqueo", Font = Enum.Font.GothamBlack, TextColor3 = palette.cream})
			text(body, L("Move to the Boutique for %s from the Price archive. You have %s.", money(C.storePrice[2]), money(s.cash)), 14)
			local barF = corner(obj("Frame", body, {Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = palette.petrol2}), 7)
			corner(obj("Frame", barF, {Size = UDim2.fromScale(ratio or 1, 1), BackgroundColor3 = palette.mint}), 7)
			text(body, L("%s %d%%", L(name or "Boutique"), math.floor((ratio or 1) * 100)), 13, {TextColor3 = palette.dim})
			text(body, L("A share price and a sneaker price are different things: shares follow the brand, sneakers follow each pair."), 13, {TextColor3 = palette.dim})
			return
		end
		local chips = obj("Frame", body, {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1})
		list(chips, 6, true)
		for i, brand in ipairs(C.brands) do
			button(chips, brand, function() stockBrand = i render() end, {style = stockBrand == i and "active" or "quiet", Size = UDim2.fromScale(0.3, 1)})
		end
		local i = stockBrand
		local price, prev = s.prices[i], s.previous[i]
		local change = prev > 0 and (price - prev) / prev * 100 or 0
		text(body, L("%s   ·   sneaker brand", C.brands[i]), 18, {Font = Enum.Font.GothamBlack})
		text(body, L("Price per share: %s   (%s%.1f%%)", money(price), change >= 0 and "+" or "", change), 15,
			{TextColor3 = change >= 0 and palette.up or palette.down})
		chart(body, s.history[i])
		text(body, L("You own %d shares, worth %s.", s.shares[i], money(s.shares[i] * price)), 14, {TextColor3 = palette.dim})
		local row = obj("Frame", body, {Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1})
		list(row, 8, true)
		button(row, L("Buy 1 share"), function() action("invest", i) end, {style = "primary", Size = UDim2.fromScale(0.48, 1)})
		button(row, L("Sell 1 share"), function() action("divest", i) end, {Size = UDim2.fromScale(0.48, 1)})
	end
end

------------------------------------------------------------------ Colección (inventario)
-- Botón con relieve: borde oscuro, cara verde sobre una base más oscura; al pulsarlo la cara se hunde.
local RELIEF_DEPTH = 4
local reliefColors = {face = Color3.fromHex("5ED68F"), base = Color3.fromHex("2A8A57"), shine = Color3.fromHex("9CF0BF"), edge = Color3.fromHex("08201F")}
local function outlined(label, edge)
	label.TextStrokeColor3 = edge or reliefColors.edge
	label.TextStrokeTransparency = 0
	return label
end

local function reliefButton(parent, label, fn, props)
	local holder = obj("Frame", parent, {Name = "Relieve", BackgroundTransparency = 1})
	for k, v in pairs(props or {}) do holder[k] = v end
	local base = corner(obj("Frame", holder, {Name = "Base", Position = UDim2.fromOffset(0, RELIEF_DEPTH), Size = UDim2.new(1, 0, 1, -RELIEF_DEPTH),
		BackgroundColor3 = reliefColors.base}), 12)
	stroke(base, reliefColors.edge, 2.5)
	-- La cara guarda el texto (accesibilidad y pruebas) pero lo pinta una etiqueta hija: en Roblox los hijos se dibujan
	-- encima del texto del padre, así que el brillo lo taparía.
	local face = corner(obj("TextButton", holder, {Name = "Cara", Size = UDim2.new(1, 0, 1, -RELIEF_DEPTH), BackgroundColor3 = reliefColors.face, AutoButtonColor = false,
		Text = label, TextTransparency = 1, TextStrokeTransparency = 1}), 12)
	stroke(face, reliefColors.edge, 2.5)
	-- Brillo en la parte superior de la cara (el «relieve» de la maqueta).
	corner(obj("Frame", face, {Name = "Brillo", Position = UDim2.new(0, 6, 0, 3), Size = UDim2.new(1, -12, 0.3, 0), BackgroundColor3 = reliefColors.shine,
		BackgroundTransparency = 0.6, ZIndex = face.ZIndex}), 8)
	outlined(scaled(obj("TextLabel", face, {Name = "Texto", Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 1, -4), BackgroundTransparency = 1,
		Text = label, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), ZIndex = face.ZIndex + 1}), 20, 10))
	local function sink(down)
		face.Position = UDim2.fromOffset(0, down and RELIEF_DEPTH or 0)
	end
	face.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then sink(true) end
	end)
	face.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then sink(false) end
	end)
	face.MouseLeave:Connect(function() sink(false) end)
	face.Activated:Connect(function()
		if drag or os.clock() < dragGuardUntil then return end
		play("toque")
		fn()
	end)
	return face, holder
end

local EXCLUSIVE_COLOR = Color3.fromHex("C79BF2")
-- Tarjeta reutilizable de una pieza: modelo 3D (el mismo de toda la tienda), nombre, rareza, edición y «Inspect».
local function shoeCard(parent, id, count, onInspect)
	local item = C.pairs[id]
	local rarity = Color3.fromHex(C.rarityColor[item.rarity])
	local card = corner(obj("Frame", parent, {Name = "Tarjeta" .. id, BackgroundColor3 = palette.petrolDark, LayoutOrder = id, ClipsDescendants = true}), 14)
	stroke(card, palette.petrol2, 3)
	card:SetAttribute("PairId", id)
	-- Trama de color de la rareza en la esquina superior derecha.
	local glow = obj("Frame", card, {Name = "Trama", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.7, 0.55),
		BackgroundColor3 = rarity, BackgroundTransparency = 0.5})
	obj("UIGradient", glow, {Rotation = 135, Transparency = NumberSequence.new(1, 0.45)})
	outlined(scaled(obj("TextLabel", card, {Name = "Nombre", Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1,
		Text = L(item.name), Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left}), 22, 11))
	local chips = obj("Frame", card, {Name = "Rareza", Position = UDim2.new(0, 10, 0, 36), Size = UDim2.new(1, -20, 0, 20), BackgroundTransparency = 1})
	local function chip(label, color, x, w)
		local c = corner(obj("TextLabel", chips, {Position = UDim2.fromScale(x, 0), Size = UDim2.fromScale(w, 1), BackgroundColor3 = color,
			Text = label, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1)}), 8)
		stroke(c, reliefColors.edge, 1.5)
		return outlined(scaled(c, 14, 8))
	end
	chip(L(item.rarity), rarity, 0, item.exclusive and 0.49 or 0.55).Name = "Chip"
	if item.exclusive then chip(L("Exclusive"), EXCLUSIVE_COLOR, 0.51, 0.49).Name = "Exclusiva" end
	scaled(obj("TextLabel", card, {Name = "Edicion", Position = UDim2.new(0, 10, 0, 60), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Text = L(item.edition or ""), Font = Enum.Font.GothamMedium, TextColor3 = palette.dim, TextXAlignment = Enum.TextXAlignment.Left}), 12, 8)
	local vf = shoeViewport(card, id, {yaw = 0.55, pitch = 0.32, dist = 4.3}, UDim2.new(1, -12, 1, -78 - 54), true)
	vf.Position, vf.Name, vf.Active = UDim2.new(0, 6, 0, 76), "Modelo", false
	if count > 1 then
		outlined(scaled(corner(obj("TextLabel", card, {Name = "Cantidad", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 82), Size = UDim2.new(0, 34, 0, 20),
			BackgroundColor3 = palette.copper, Text = "×" .. count, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1)}), 8), 14, 8))
	end
	if s.featured == id then
		scaled(corner(obj("TextLabel", card, {Name = "Escaparate", Position = UDim2.new(0, 8, 1, -74), Size = UDim2.new(0.62, 0, 0, 18), BackgroundColor3 = palette.cream,
			Text = L("In the window"), Font = Enum.Font.GothamBold, TextColor3 = palette.petrolDark}), 6), 12, 8)
	end
	reliefButton(card, L("Inspect"), onInspect, {Name = "Inspeccionar", Position = UDim2.new(0, 10, 1, -52), Size = UDim2.new(1, -20, 0, 44)})
	return card
end

-- Columnas según el ancho disponible (móvil apaisado, vertical, tableta, Mac).
local CARD_MIN_WIDTH, CARD_GAP, PANEL_MAX = 160, 12, 1100
local function collectionLayout()
	local vp = workspace.CurrentCamera.ViewportSize
	local inner = math.min(vp.X * 0.96, PANEL_MAX) - 28 - 8
	local cols = math.clamp(math.floor((inner + CARD_GAP) / (CARD_MIN_WIDTH + CARD_GAP)), 1, 5)
	local cardW = (inner - CARD_GAP * (cols - 1)) / cols
	-- Alto: proporción de la maqueta, sin pasar del hueco visible (barra de Roblox y zona segura ≈ 80, márgenes 10, cabecera 70),
	-- para que la primera fila se vea entera, con su botón, sin desplazar.
	local visible = vp.Y - 80 - 10 - 70
	local cardH = math.clamp(math.min(cardW * 1.25, visible - 2), 180, 320)
	return cols, cardH
end

local function collectionPanel(root)
	local panel = corner(obj("Frame", root, {Name = "Coleccion", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(0.96, 0, 1, -10),
		BackgroundColor3 = palette.petrol}), 18)
	obj("UISizeConstraint", panel, {MaxSize = Vector2.new(PANEL_MAX, 4000)})
	stroke(panel, reliefColors.edge, 4)
	-- Cabecera: etiqueta, título, acción del momento, dinero y cerrar.
	local head = corner(obj("Frame", panel, {Name = "Cabecera", Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = palette.petrol2}), 18)
	local tag = corner(obj("Frame", head, {Name = "Etiqueta", Position = UDim2.fromOffset(12, 7), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = palette.cream, Rotation = -12}), 8)
	stroke(tag, reliefColors.edge, 2)
	local icon = shoeViewport(tag, C.halfMoon.left, {yaw = 0.5, pitch = 0.3, dist = 3.6}, UDim2.fromScale(1, 1), true)
	icon.Active = false
	outlined(scaled(obj("TextLabel", head, {Name = "Titulo", Position = UDim2.fromOffset(62, 4), Size = UDim2.new(0.4, -62, 0, 30), BackgroundTransparency = 1,
		Text = L("Collection"), Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left}), 30, 12))
	local sub = L("Half Moon pairs reunited: %d", s.completed)
	if s.exhibition then sub ..= "   ·   " .. L("Exhibition open: %s in tickets after each customer.", money(250 * s.completed)) end
	scaled(obj("TextLabel", head, {Name = "Subtitulo", Position = UDim2.fromOffset(62, 34), Size = UDim2.new(0.5, -62, 0, 15), BackgroundTransparency = 1,
		Text = sub, Font = Enum.Font.GothamMedium, TextColor3 = palette.dim, TextXAlignment = Enum.TextXAlignment.Left}), 12, 8)
	local close = corner(obj("TextButton", head, {Name = "Cerrar", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 7), Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = Color3.fromHex("D9453B"), Text = "X", Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = Color3.new(1, 1, 1)}), 10)
	stroke(close, reliefColors.edge, 2.5)
	outlined(close)
	close.Activated:Connect(function()
		if drag or os.clock() < dragGuardUntil then return end
		page = "counter"
		render()
	end)
	local cash = corner(obj("Frame", head, {Name = "Dinero", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -56, 0, 9), Size = UDim2.fromOffset(126, 36),
		BackgroundColor3 = palette.petrolDark}), 12)
	stroke(cash, reliefColors.edge, 2)
	scaled(obj("TextLabel", cash, {Name = "Cash", Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), BackgroundTransparency = 1, Text = money(s.cash),
		Font = Enum.Font.GothamBlack, TextColor3 = palette.cream}), 20, 10)
	local function owns(id) return (s.inventory[tostring(id)] or 0) > 0 end
	local actionLabel, actionFn
	if owns(C.halfMoon.left) and owns(C.halfMoon.right) then
		actionLabel, actionFn = L("Reunite the Half Moon pair"), function() action("join") end
	elseif s.tier >= 3 and s.completed > 0 and not s.exhibition then
		actionLabel, actionFn = L("Dedicate an exhibition to your reunited pairs"), function() action("exhibit") end
	end
	if actionLabel then
		scaled(button(head, actionLabel, actionFn, {style = "primary", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -190, 0, 9), Size = UDim2.new(0.3, 0, 0, 36)}), 15, 9)
	end
	-- Rejilla con desplazamiento vertical.
	local ids = {}
	for id = 1, #C.pairs do if owns(id) then table.insert(ids, id) end end
	local cols, cardH = collectionLayout()
	local rows = math.ceil(#ids / cols)
	local grid = obj("ScrollingFrame", panel, {Name = "Rejilla", Position = UDim2.fromOffset(14, 62), Size = UDim2.new(1, -28, 1, -70), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = palette.copper, ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.fromOffset(0, math.max(rows * cardH + (rows - 1) * CARD_GAP, 0))})
	grid:SetAttribute("Columnas", cols)
	obj("UIGridLayout", grid, {CellSize = UDim2.new(1 / cols, -CARD_GAP * (cols - 1) / cols - 8 / cols, 0, cardH), CellPadding = UDim2.fromOffset(CARD_GAP, CARD_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder})
	for _, id in ipairs(ids) do
		shoeCard(grid, id, s.inventory[tostring(id)], function()
			collectionScroll = grid.CanvasPosition
			pieceId = id
			pieceView = {yaw = 0.6, pitch = 0.25, dist = 5.1, lift = false}
			page = "piece"
			render()
		end)
	end
	if #ids == 0 then
		text(grid, L("Buy a sneaker at the counter to display it here."), 15, {TextColor3 = palette.dim})
	end
	-- Vuelve exactamente a donde estaba el inventario (el lienzo ya tiene su alto definitivo).
	grid.CanvasPosition = collectionScroll
	grid:GetPropertyChangedSignal("CanvasPosition"):Connect(function() collectionScroll = grid.CanvasPosition end)
end

-- Inspección de una pieza de la colección: el mismo modelo, girable, con su pista y sus acciones.
local function piecePanel(root, bar)
	local id = pieceId
	local item = C.pairs[id]
	local vf, aim, _, insole = shoeViewport(root, id, pieceView, UDim2.new(0.62, 0, 1, -10))
	vf.Name, vf.AnchorPoint, vf.Position = "Pieza3D", Vector2.new(1, 0), UDim2.new(0.985, 0, 0, 4)
	local frame = stroke(vf, palette.copper, 2)
	local frameStroke = frame:FindFirstChildOfClass("UIStroke")
	local insoleBase = insole.CFrame
	local card = panelFrame(root, {Name = "FichaPieza", Position = UDim2.new(0.015, 0, 0, 4), Size = UDim2.new(0.33, 0, 1, -66)})
	local body = obj("ScrollingFrame", card, {Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 1, -16), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
	list(body, 6)
	text(body, L(item.name), 17, {Font = Enum.Font.GothamBlack, LayoutOrder = 1})
	text(body, L(item.rarity) .. (item.exclusive and ("   ·   " .. L("Exclusive")) or "") .. "   ·   " .. L(item.edition or ""), 12,
		{TextColor3 = Color3.fromHex(C.rarityColor[item.rarity]), Font = Enum.Font.GothamBold, LayoutOrder = 2})
	local status = text(body, "", 14, {LayoutOrder = 3})
	text(body, L("Drag to turn the sneaker. Pinch or scroll to zoom."), 12, {TextColor3 = palette.dim, LayoutOrder = 4})
	local function refresh()
		aim(pieceView.yaw, pieceView.pitch, pieceView.dist)
		insole.CFrame = pieceView.lift and insoleBase * CFrame.new(-0.5, 0.5, 0) * CFrame.Angles(0, 0, math.rad(-30)) or insoleBase
		local dx, dy, dz = C.photoDirection(pieceView.yaw, pieceView.pitch)
		local found = C.facing(id, dx, dy, dz) > C.facingThreshold and (not item.lift or pieceView.lift)
		status.Text = found and L("Found: %s", L(item.hint))
			or (item.lift and L("Something may be hidden under the insole.") or L("Turn it and look closely at every side."))
		status.TextColor3 = found and palette.gold or palette.ink
		frameStroke.Color = found and palette.gold or palette.copper
		frameStroke.Thickness = found and 3 or 2
	end
	draggable(vf, function(dx, dy)
		pieceView.yaw -= dx * 0.012
		pieceView.pitch = math.clamp(pieceView.pitch + dy * 0.01, -1.2, 1.25)
		refresh()
	end)
	zoomHandler = function(d)
		pieceView.dist = math.clamp(pieceView.dist + d * 0.4, 2.6, 6.5)
		refresh()
	end
	if item.lift then
		scaled(button(body, pieceView.lift and L("Lower the insole") or L("Lift the insole"), function()
			pieceView.lift = not pieceView.lift
			render()
		end, {style = "secondary", Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 5}), 15)
	end
	scaled(button(body, L("Photograph for the feed"), function()
		camShot.id = id
		page, phoneTab = "phone", "camera"
		render()
	end, {style = "primary", Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 6}), 15)
	local name, ratio = progressInfo()
	local sellLabel = L("Sell for %s", money(item.value))
	if name then
		local after = math.clamp((s.cash + item.value) / C.storePrice[s.tier + 1], 0, 1)
		sellLabel ..= "   ·   " .. L("%s %d%% → %d%%", L(name), math.floor(ratio * 100), math.floor(after * 100))
	end
	scaled(button(body, sellLabel, function() action("sell", id) end, {style = "secondary", Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 7}), 14, 9)
	if s.tier >= 2 and s.featured ~= id then
		scaled(button(body, L("Feature in the window"), function() action("feature", id) end, {Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 8}), 15)
	end
	-- Volver: la colección se abre donde estaba.
	bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0, 1), UDim2.new(0.015, 0, 1, -6), UDim2.new(0.33, 0, 0, 48)
	reliefButton(bar, L("Back to collection"), function()
		page = "display"
		render()
	end, {Name = "Volver", Size = UDim2.fromScale(1, 1)})
	refresh()
end

local function decisionCard(root)
	local item = C.pairs[decision.id]
	local card = panelFrame(root, {Name = "Decision", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -20), Size = UDim2.fromScale(0.46, 0),
		AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 5})
	pad(card, 10)
	list(card, 6)
	text(card, L("On your shelf: %s", L(item.name)), 16, {Font = Enum.Font.GothamBold, TextColor3 = palette.copperLight, ZIndex = 6})
	text(card, L("Keep it for your collection, or sell it to get closer to your next shop."), 13, {TextColor3 = palette.dim, ZIndex = 6})
	local row = obj("Frame", card, {Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, ZIndex = 6})
	list(row, 8, true)
	button(row, L("Keep it"), function() decision = nil render() end, {style = "secondary", Size = UDim2.fromScale(0.48, 1), ZIndex = 6})
	local id = decision.id
	local pair = (s.inventory[tostring(C.halfMoon.left)] or 0) > 0 and (s.inventory[tostring(C.halfMoon.right)] or 0) > 0
	if pair and (id == C.halfMoon.left or id == C.halfMoon.right) then
		button(row, L("Reunite the Half Moon pair"), function() decision = nil action("join") end, {style = "primary", Size = UDim2.fromScale(0.48, 1), ZIndex = 6})
	else
		button(row, L("Sell for %s", money(item.value)), function() decision = nil action("sell", id) end, {style = "primary", Size = UDim2.fromScale(0.48, 1), ZIndex = 6})
	end
end

local function overlayPanel(root)
	local card = panelFrame(root, {Name = overlay == "test" and "Prueba" or "Opciones", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0.985, 0, 0.02, 44),
		Size = UDim2.new(0, 270, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 20})
	pad(card, 10)
	list(card, 6)
	if overlay == "test" then
		-- Sólo en Roblox Studio: el servidor rechaza estas acciones fuera de Studio.
		text(card, L("TEST MODE · Studio only"), 14, {Font = Enum.Font.GothamBold, TextColor3 = palette.gold, ZIndex = 21})
		scaled(button(card, L("Exclusive opening · Midnight Arc"), function() overlay = nil action("test", C.exclusiveId) end, {style = "primary", ZIndex = 21}), 15)
		scaled(button(card, L("Nilo · Half Moon again"), function() overlay = nil action("test", C.halfMoon.left) end, {ZIndex = 21}), 15)
	else
		text(card, L("OPTIONS"), 14, {Font = Enum.Font.GothamBold, TextColor3 = palette.copperLight, ZIndex = 21})
		scaled(button(card, L("Reduced motion: %s", settings.reducedMotion and L("On") or L("Off")), function()
			settings.reducedMotion = not settings.reducedMotion
			render()
		end, {style = settings.reducedMotion and "active" or "quiet", ZIndex = 21}), 15)
		scaled(button(card, L("Sound: %s", settings.sound and L("On") or L("Off")), function()
			settings.sound = not settings.sound
			if ambience then ambience.Volume = settings.sound and (Sonidos.ambiente.volumen or 0.35) or 0 end
			startAmbience()
			render()
		end, {style = settings.sound and "active" or "quiet", ZIndex = 21}), 15)
	end
	scaled(button(card, L("Close"), function() overlay = nil render() end, {style = "secondary", ZIndex = 21}), 15)
end

render = function()
	-- Limpia todo menos los toasts y el aviso de la exclusiva.
	for _, child in ipairs(gui:GetChildren()) do
		if child ~= toastHolder and child ~= banner then child:Destroy() end
	end
	drag, zoomHandler, cluePulse = nil, nil, nil
	if page == "inspect" and (not s.opened or view.phase ~= "open") then page = "counter" end
	if page == "piece" and not (pieceId and (s.inventory[tostring(pieceId)] or 0) > 0) then page = "display" end
	view.liftedTarget = page == "inspect" and 1 or 0
	if page ~= "inspect" then view.liftTarget = 0 view.inspectFov = 38 end

	local root = obj("Frame", gui, {Name = "Raiz", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1})
	-- Durante la apertura exclusiva sólo queda «Saltar»: nada compite con la caja.
	if page == "counter" and view.phase == "opening" and C.pairs[s.id].exclusive then
		counterActions(root, root)
		return
	end
	-- HUD: tienda, dinero y progreso hasta el siguiente local.
	local hud = corner(obj("Frame", root, {Name = "HUD", Position = UDim2.new(0.015, 0, 0.02, 0), Size = UDim2.new(0, 230, 0, 66), BackgroundColor3 = palette.petrolDark, BackgroundTransparency = 0.1}), 12)
	stroke(hud, palette.copper, 1)
	scaled(obj("TextLabel", hud, {Position = UDim2.fromScale(0.05, 0.06), Size = UDim2.fromScale(0.9, 0.26), BackgroundTransparency = 1,
		Text = L("LOST PAIR") .. "   ·   " .. L(C.stores[s.tier]), Font = Enum.Font.GothamBold, TextColor3 = palette.copperLight, TextXAlignment = Enum.TextXAlignment.Left}), 15)
	local cashLabel = scaled(obj("TextLabel", hud, {Name = "Cash", Position = UDim2.fromScale(0.05, 0.3), Size = UDim2.fromScale(0.9, 0.4), BackgroundTransparency = 1,
		Text = money(displayedCash), Font = Enum.Font.GothamBlack, TextColor3 = palette.cream, TextXAlignment = Enum.TextXAlignment.Left}), 28)
	local name, ratio = progressInfo()
	if name then
		local barF = corner(obj("Frame", hud, {Position = UDim2.fromScale(0.05, 0.76), Size = UDim2.fromScale(0.5, 0.12), BackgroundColor3 = palette.petrol2}), 4)
		corner(obj("Frame", barF, {Size = UDim2.fromScale(ratio, 1), BackgroundColor3 = palette.mint}), 4)
		scaled(obj("TextLabel", hud, {Position = UDim2.fromScale(0.58, 0.72), Size = UDim2.fromScale(0.38, 0.2), BackgroundTransparency = 1,
			Text = L("%s %d%%", L(name), math.floor(ratio * 100)), Font = Enum.Font.GothamMedium, TextColor3 = palette.dim, TextXAlignment = Enum.TextXAlignment.Left}), 13)
	end
	if s.owed > 0 and page ~= "display" and page ~= "piece" then
		scaled(obj("TextLabel", root, {Position = UDim2.new(0.015, 0, 0.02, 70), Size = UDim2.new(0, 230, 0, 18), BackgroundTransparency = 1,
			Text = L("Owed to Inés: %s", money(s.owed)), Font = Enum.Font.GothamMedium, TextColor3 = palette.copperLight, TextXAlignment = Enum.TextXAlignment.Left}), 14)
	end
	task.spawn(function()
		local from, to = displayedCash, s.cash
		if from == to then return end
		animate(nil, settings.reducedMotion and 0.01 or 0.7, function(a)
			displayedCash = math.floor(from + (to - from) * a + 0.5)
			if cashLabel.Parent then cashLabel.Text = money(displayedCash) end
		end, ease)
	end)
	-- Avisos: se apartan del panel abierto.
	if page == "display" or page == "piece" then
		-- En la franja libre de la cabecera (entre el título y el dinero) o sobre la zapatilla: no tapan las tarjetas.
		toastHolder.AnchorPoint, toastHolder.Position, toastHolder.Size = Vector2.new(0.5, 0), UDim2.new(0.56, 0, 0, 5), UDim2.new(0, 260, 0.5, 0)
	elseif page == "computer" then
		toastHolder.AnchorPoint, toastHolder.Position, toastHolder.Size = Vector2.new(0, 0), UDim2.new(0.015, 0, 0.02, 84), UDim2.new(0, 250, 0.6, 0)
	elseif page == "phone" then
		toastHolder.AnchorPoint, toastHolder.Position, toastHolder.Size = Vector2.new(1, 0), UDim2.new(0.985, 0, 0.02, 44), UDim2.new(0, 250, 0.6, 0)
	else
		toastHolder.AnchorPoint, toastHolder.Position, toastHolder.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 48), UDim2.fromScale(0.36, 0.3)
	end
	-- Arriba a la derecha: idioma, opciones y (sólo en Studio) el modo de prueba. Se ocultan tras el monitor.
	local fullPanel = page == "display" or page == "piece"
	hud.Visible = not fullPanel
	if page ~= "computer" and not fullPanel then
		local corner_ = obj("Frame", root, {Name = "Arriba", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.985, 0.02), Size = UDim2.new(0, 320, 0, 34), BackgroundTransparency = 1})
		list(corner_, 6, true, Enum.HorizontalAlignment.Right)
		if IN_STUDIO then
			scaled(button(corner_, L("Test"), function() overlay = overlay == "test" and nil or "test" render() end,
				{style = overlay == "test" and "active" or "quiet", Size = UDim2.new(0, 64, 1, 0), LayoutOrder = 1}), 15)
		end
		scaled(button(corner_, L("Options"), function() overlay = overlay == "options" and nil or "options" render() end,
			{style = overlay == "options" and "active" or "quiet", Size = UDim2.new(0, 92, 1, 0), LayoutOrder = 2}), 15)
		scaled(button(corner_, locales[language % #locales + 1].name, function()
			language = language % #locales + 1
			if scene.sign then scene.sign.Text = L("LOST PAIR") end
			render()
		end, {style = "quiet", Size = UDim2.new(0, 104, 1, 0), LayoutOrder = 3}), 16)
	end

	-- Barra de acciones (sobre el dock) y herramientas
	local bar = obj("Frame", root, {Name = "Acciones", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -56), Size = UDim2.new(0.62, 0, 0, 42), BackgroundTransparency = 1})
	list(bar, 8, true, Enum.HorizontalAlignment.Center)
	-- En la colección y en su inspección el dock se oculta: esos paneles tienen su propia X y su «Volver».
	local dock = corner(obj("Frame", root, {Name = "Dock", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(0.6, 0, 0, 46), BackgroundColor3 = palette.petrolDark, BackgroundTransparency = 0.12,
		Visible = not fullPanel}), 14)
	pad(dock, 5)
	list(dock, 6, true, Enum.HorizontalAlignment.Center)
	local loupeReady = s.opened and view.phase == "open"
	for _, tool in ipairs({{"counter", "Counter"}, {"inspect", "Loupe"}, {"phone", "Phone"}, {"computer", "Computer"}, {"display", "Collection"}}) do
		local active = page == tool[1] or (tool[1] == "display" and page == "piece")
		local enabled = tool[1] ~= "inspect" or loupeReady
		local b = button(dock, L(tool[2]), function()
			if not enabled then return end
			if tool[1] == "inspect" and page ~= "inspect" then enterInspect() return end
			page = page == tool[1] and "counter" or tool[1]
			render()
		end, {style = active and "active" or "quiet", Size = UDim2.fromScale(0.19, 1), TextTransparency = enabled and 0 or 0.6})
		scaled(b, 16)
	end

	if page == "counter" then
		counterActions(root, bar)
	elseif page == "inspect" then
		inspectPanel(root, bar)
	elseif page == "phone" then
		phonePanel(root)
	elseif page == "computer" then
		computerPanel(root, bar)
	elseif page == "display" then
		collectionPanel(root)
	elseif page == "piece" then
		piecePanel(root, bar)
	end
	if decision and page == "counter" and view.phase ~= "opening" then decisionCard(root) end
	if overlay then overlayPanel(root) end
	for _, b in ipairs(bar:GetChildren()) do
		if b:IsA("TextButton") then scaled(b, 17, 11) end
	end
	if scene.hint then scene.hint.Texto.Text = L("Tap the box") end
end

toastHolder = obj("Frame", gui, {Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.fromScale(0.36, 0.3), BackgroundTransparency = 1, ZIndex = 30})
list(toastHolder, 6, false, Enum.HorizontalAlignment.Center).VerticalAlignment = Enum.VerticalAlignment.Top

------------------------------------------------------------------ Inicio
-- Al girar el móvil o cambiar el tamaño de la ventana, la colección recalcula sus columnas.
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	if page == "display" then render() end
end)
buildShop()
startAmbience()
shownTurn = s.turn
startVisitSequence(arrive)
render()

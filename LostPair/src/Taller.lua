-- Taller: construye la tienda, las zapatillas, las cajas y los clientes con piezas simples.
-- Sin assets externos: todo se genera al empezar la partida.
local C = require(script.Parent:WaitForChild("Catalogo"))
local T = {}

local function col(h) return Color3.fromHex(h) end
T.col = col
local SMOOTH = Enum.Material.SmoothPlastic

local function part(parent, name, size, cf, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = col(color)
	p.Material = material or SMOOTH
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in pairs(props) do p[k] = v end
	end
	p.Parent = parent
	return p
end
T.part = part

local function light(parent, class, props)
	local l = Instance.new(class)
	for k, v in pairs(props) do l[k] = v end
	l.Parent = parent
	return l
end

------------------------------------------------------------------ Zapatilla
-- El pivote del modelo está en el centro de la zapatilla (0, .55, 0 respecto a la suela).
-- Eje -X: puntera. Cara +Z / -Z: laterales. +Y: boca y plantilla.
T.SHOE_CENTER = CFrame.new(0, 0.55, 0)

function T.shoe(parent, base, id)
	local info = C.pairs[id]
	local color = info.color
	local model = Instance.new("Model")
	model.Name = "Zapatilla"
	model:SetAttribute("PairId", id)
	model.Parent = parent
	local clue = Instance.new("Model")
	clue.Name = "Pista"
	clue.Parent = model

	local function piece(holder, n, x, y, z, w, h, d, c, tilt, props)
		return part(holder, n, Vector3.new(w, h, d), base * CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(tilt or 0)), c, nil, props)
	end
	local accent = info.accent
	local sole = id == 4 and "E2A345" or "EFE4CC"
	piece(model, "Suela", 0, 0.12, 0, 2.4, 0.24, 0.89, sole)
	piece(model, "Franja suela", 0, 0.27, 0, 2.42, 0.05, 0.91, accent or (id == 4 and "C9822E" or "D8C8A6"))
	piece(model, "Puntera", -0.74, 0.36, 0, 0.92, 0.3, 0.84, color)
	piece(model, "Empeine", -0.14, 0.52, 0, 1.08, 0.44, 0.79, color, 12)
	piece(model, "Talón", 0.65, 0.62, 0, 0.83, 0.97, 0.79, color)
	piece(model, "Interior", 0.65, 1.115, 0, 0.61, 0.038, 0.56, "1E2326")
	piece(model, "Lengüeta", 0.17, 0.92, 0, 0.32, 0.49, 0.61, id == 7 and "E4AF51" or color, 18)
	for i = 0, 3 do
		piece(model, "Cordón", -0.48 + i * 0.16, 0.6 + i * 0.068, 0, 0.074, 0.07, 0.83, "FCEDCB", 12)
		if accent then
			for _, side in ipairs({-1, 1}) do
				piece(model, "Ojal", -0.48 + i * 0.16, 0.6 + i * 0.068, side * 0.42, 0.07, 0.07, 0.03, accent, 12, {Reflectance = 0.25})
			end
		end
	end
	-- Plantilla: se levanta con la lupa.
	local insole = piece(model, "Plantilla", 0.65, 1.16, 0, 0.6, 0.03, 0.55, "D9CDB4")

	-- Decoración lateral por modelo.
	for _, side in ipairs({-1, 1}) do
		local z = side * 0.405
		if id == 7 then
			for i = 1, 3 do
				piece(clue, "Placa de jade", -0.2 + i * 0.26, 0.58, z, 0.2, 0.34, 0.035, "7FD6AA", 0, {Material = Enum.Material.Glass, Transparency = 0.1})
			end
		elseif id == 6 then
			for k = 0, 1 do
				piece(clue, "Ribete", 0.05, 0.86 - k * 0.12, z, 1.7, 0.04, 0.035, "F1E3C9", -6)
			end
		elseif id == 4 then
			for k = 0, 1 do
				piece(clue, "Banda ámbar", 0.05, 0.47 + k * 0.14, z, 1.6, 0.06, 0.035, "E2A345", 0)
			end
		elseif accent then
			-- Pestaña del talón dorada y numerada en ambos lados.
			piece(model, "Pestaña dorada", 1.0, 0.82, z, 0.16, 0.42, 0.035, accent, 0, {Reflectance = 0.25})
		else
			for i = 1, 2 do
				piece(model, "Panel lateral", 0.06 + i * 0.18, 0.51 + i * 0.055, z, 0.1, 0.41, 0.035, "D8C8A6", -32)
			end
		end
	end

	-- Costuras de cobre en el lateral exterior de cada Media Luna.
	if info.clue == "stitches" then
		local z = info.normal[3] * 0.43
		for i = 0, 2 do
			local x = -0.25 + i * 0.27
			for _, a in ipairs({45, -45}) do
				local p = piece(clue, "Puntada de cobre", x, 0.66, z, 0.24, 0.055, 0.03, "C8752F", a)
				p.Reflectance = 0.15
			end
		end
	end

	-- Luna dorada de la Midnight Arc: un creciente de segmentos en el lateral exterior.
	-- "Brillo" es la franja de luz que recorre la luna en la apertura exclusiva (invisible el resto del tiempo).
	if info.clue == "moon" then
		local z = info.normal[3] * 0.425
		local cx, cy, r = 0.12, 0.64, 0.25
		for k = 0, 8 do
			local a = math.rad(95 + k * 21.25)
			local thick = 0.05 + 0.05 * math.sin(k / 8 * math.pi)
			local p = part(clue, "Luna dorada", Vector3.new(0.1, thick, 0.03),
				base * CFrame.new(cx + math.cos(a) * r, cy + math.sin(a) * r, z) * CFrame.Angles(0, 0, a + math.pi / 2), accent or "D9A441")
			p.Reflectance = 0.3
		end
		local glint = part(model, "Brillo", Vector3.new(0.06, 0.75, 0.02),
			base * CFrame.new(cx - 0.45, cy, z + info.normal[3] * 0.015) * CFrame.Angles(0, 0, math.rad(-18)), "FFF6D8", Enum.Material.Neon,
			{Transparency = 1})
		light(glint, "PointLight", {Brightness = 0, Range = 2.2, Color = col("FFE3A0"), Shadows = false})
	end

	-- Bajo la plantilla: estrella (auténtica), rombo (réplica) o sello del taller.
	local mx, my = 0.65, 1.14
	if info.clue == "star" then
		for k = 0, 4 do
			local r = math.rad(k * 72)
			part(clue, "Estrella", Vector3.new(0.2, 0.012, 0.055),
				base * CFrame.new(mx, my, 0) * CFrame.Angles(0, r, 0) * CFrame.new(0.09, 0, 0), "F2C14E", Enum.Material.Neon)
		end
	elseif info.clue == "diamond" then
		part(clue, "Rombo", Vector3.new(0.19, 0.012, 0.19), base * CFrame.new(mx, my, 0) * CFrame.Angles(0, math.rad(45), 0), "F2C14E", Enum.Material.Neon)
	else
		part(model, "Sello", Vector3.new(0.14, 0.012, 0.14), base * CFrame.new(mx, my, 0), "6E6250")
	end
	-- Costura del talón: cinco puntadas en la auténtica, cuatro en la réplica.
	if id == 1 or id == 2 then
		for i = 1, (id == 1 and 5 or 4) do
			piece(model, "Puntada talón", 1.07, 0.25 + i * 0.15, 0, 0.03, 0.06, 0.05, "F1E3C9")
		end
	end

	model.WorldPivot = base * T.SHOE_CENTER
	return model, insole
end

-- Giro de la zapatilla dentro de la caja: la cara con la pista queda de tres cuartos hacia la cámara
-- del mostrador, para que la silueta y el detalle se vean nada más abrir.
function T.boxYaw(id)
	local n = C.pairs[id].normal
	if n[3] < -0.5 then return math.pi - 0.42 end
	if n[3] > 0.5 then return -0.42 end
	return 0.5
end

------------------------------------------------------------------ Caja
-- El pivote está en el centro de la base. La tapa gira sobre la arista trasera.
local BOX = {w = 3.0, h = 0.95, d = 1.8}
T.BOX = BOX
function T.box(parent, cf)
	local m = Instance.new("Model")
	m.Name = "Caja"
	m.Parent = parent
	local w, h, d = BOX.w, BOX.h, BOX.d
	local orange, inner = "D9733A", "B85A2B"
	part(m, "Fondo", Vector3.new(w, 0.08, d), cf * CFrame.new(0, 0.04, 0), inner)
	part(m, "Frente", Vector3.new(w, h, 0.08), cf * CFrame.new(0, h / 2, d / 2 - 0.04), orange)
	part(m, "Trasera", Vector3.new(w, h, 0.08), cf * CFrame.new(0, h / 2, -d / 2 + 0.04), orange)
	part(m, "Izquierda", Vector3.new(0.08, h, d), cf * CFrame.new(-w / 2 + 0.04, h / 2, 0), orange)
	part(m, "Derecha", Vector3.new(0.08, h, d), cf * CFrame.new(w / 2 - 0.04, h / 2, 0), orange)
	-- Logo de la tienda en el frente: dos trazos inclinados.
	for k = 0, 1 do
		part(m, "Logo", Vector3.new(0.5, 0.11, 0.02), cf * CFrame.new(-0.05 + k * 0.16, h * 0.45 + k * 0.13, d / 2 + 0.005) * CFrame.Angles(0, 0, math.rad(25)), "F3D4A8")
	end
	local lid = Instance.new("Model")
	lid.Name = "Tapa"
	lid.Parent = m
	local lidRel = CFrame.new(0, h + 0.075, 0)
	part(lid, "Tapa", Vector3.new(w + 0.12, 0.15, d + 0.12), cf * lidRel, "E58546")
	for k = 0, 1 do
		part(lid, "Logo", Vector3.new(0.6, 0.02, 0.13), cf * lidRel * CFrame.new(-0.06 + k * 0.2, 0.08, 0.1 - k * 0.16) * CFrame.Angles(0, math.rad(-25), 0), "F3D4A8")
	end
	lid.WorldPivot = cf * lidRel
	local tissue = {}
	for _, side in ipairs({-1, 1}) do
		local closed = CFrame.new(0, h - 0.04, side * d / 4)
		-- Abierto, el papel se aparta contra las paredes interiores: ni tapa la caja naranja ni la zapatilla.
		local open = CFrame.new(0, h / 2 + 0.05, side * (d / 2 - 0.11)) * CFrame.Angles(math.pi / 2, 0, 0)
		local p = part(m, "Papel", Vector3.new(w - 0.16, 0.02, d / 2), cf * closed, "F3EBDD", Enum.Material.Fabric)
		table.insert(tissue, {part = p, closed = closed, open = open})
	end
	local glow = light(m.Fondo, "PointLight", {Brightness = 0, Range = 7, Color = col("FFD08A"), Shadows = false})
	local sparkle = light(m.Fondo, "ParticleEmitter", {Rate = 0, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(35, 35), Size = NumberSequence.new(0.25, 0), LightEmission = 1, EmissionDirection = Enum.NormalId.Top})
	m.WorldPivot = cf
	return {model = m, lid = lid, lidRel = lidRel, hinge = CFrame.new(0, h, -d / 2), tissue = tissue, glow = glow, sparkle = sparkle}
end

-- Coloca la tapa con apertura t (0 cerrada, 1 abierta) respecto al pivote de la caja.
function T.boxPose(box, pivot, t)
	local hinge = box.hinge
	local angle = -math.rad(108) * t
	box.lid:PivotTo(pivot * hinge * CFrame.Angles(angle, 0, 0) * hinge:Inverse() * box.lidRel)
	local paper = math.clamp(t * 1.6 - 0.4, 0, 1)
	for _, tp in ipairs(box.tissue) do
		tp.part.CFrame = pivot * tp.closed:Lerp(tp.open, paper)
	end
end

------------------------------------------------------------------ Clientes
-- Pivote a los pies; la cara mira hacia -Z local (Front).
local function face(head)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	g.LightInfluence = 1
	g.Parent = head
	local function dot(x, y, w, h, rot, color)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(x, y)
		f.Size = UDim2.fromScale(w, h)
		f.Rotation = rot or 0
		f.BorderSizePixel = 0
		f.BackgroundColor3 = col(color or "2A2220")
		f.Parent = g
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
		return f
	end
	dot(0.36, 0.45, 0.1, 0.17)
	dot(0.64, 0.45, 0.1, 0.17)
	dot(0.38, 0.43, 0.035, 0.05, 0, "FFFFFF")
	dot(0.66, 0.43, 0.035, 0.05, 0, "FFFFFF")
	dot(0.35, 0.3, 0.16, 0.04, -8)
	dot(0.65, 0.3, 0.16, 0.04, 8)
	dot(0.5, 0.71, 0.2, 0.045)
	dot(0.38, 0.68, 0.08, 0.045, -35)
	dot(0.62, 0.68, 0.08, 0.045, 35)
	return g
end

function T.customer(parent, name)
	local look = C.customers[name] or C.customers.Uma
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	local limbs = {}
	local function block(n, size, pos, color, mat)
		return part(m, n, size, CFrame.new(pos), color, mat or SMOOTH)
	end
	-- Piernas y brazos guardan su articulación para animar el paso.
	for _, side in ipairs({-1, 1}) do
		local leg = block("Pierna", Vector3.new(0.98, 2, 0.98), Vector3.new(side * 0.5, 1, 0), "2B2B33")
		table.insert(limbs, {part = leg, joint = CFrame.new(side * 0.5, 2, 0), offset = CFrame.new(0, -1, 0), swing = side, kind = "leg"})
		local arm = block("Brazo", Vector3.new(0.98, 1.6, 0.98), Vector3.new(side * 1.5, 3.2, 0), look.jacket, Enum.Material.Fabric)
		local hand = block("Mano", Vector3.new(0.9, 0.42, 0.9), Vector3.new(side * 1.5, 2.21, 0), look.skin)
		table.insert(limbs, {part = arm, joint = CFrame.new(side * 1.5, 3.9, 0), offset = CFrame.new(0, -0.7, 0), swing = -side, kind = "arm"})
		table.insert(limbs, {part = hand, joint = CFrame.new(side * 1.5, 3.9, 0), offset = CFrame.new(0, -1.69, 0), swing = -side, kind = "arm"})
	end
	block("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), look.jacket, Enum.Material.Fabric)
	block("Camiseta", Vector3.new(0.8, 1.7, 0.05), Vector3.new(0, 3.05, -0.51), look.shirt)
	if look.chain then block("Cadena", Vector3.new(0.5, 0.08, 0.06), Vector3.new(0, 3.55, -0.54), "E4AF51", Enum.Material.Metal) end
	local head = block("Cabeza", Vector3.new(1.3, 1.25, 1.25), Vector3.new(0, 4.63, 0), look.skin)
	face(head)
	-- Pelo
	local hair = look.hair
	block("Pelo", Vector3.new(1.38, 0.34, 1.33), Vector3.new(0, 5.3, 0.02), hair)
	block("Nuca", Vector3.new(1.38, 0.9, 0.2), Vector3.new(0, 4.85, 0.6), hair)
	if look.style == "spiky" then
		for i = -1, 1 do
			local p = block("Mechón", Vector3.new(0.42, 0.42, 0.42), Vector3.new(i * 0.42, 5.55, 0), hair)
			p.CFrame = p.CFrame * CFrame.Angles(0, math.rad(45), math.rad(45))
		end
	elseif look.style == "bun" then
		block("Moño", Vector3.new(0.62, 0.62, 0.62), Vector3.new(0, 5.65, 0.3), hair)
	elseif look.style == "long" then
		block("Melena", Vector3.new(1.45, 1.6, 0.35), Vector3.new(0, 4.3, 0.62), hair)
		for _, side in ipairs({-1, 1}) do block("Mechón", Vector3.new(0.18, 1.2, 0.9), Vector3.new(side * 0.72, 4.6, 0.12), hair) end
		block("Flequillo", Vector3.new(1.38, 0.22, 0.2), Vector3.new(0, 5.12, -0.6), hair)
	else
		block("Flequillo", Vector3.new(1.0, 0.2, 0.18), Vector3.new(-0.15, 5.13, -0.6), hair)
	end
	if look.hat == "beanie" then
		block("Gorro", Vector3.new(1.46, 0.5, 1.4), Vector3.new(0, 5.38, 0.02), look.hatColor, Enum.Material.Fabric)
		block("Vuelta", Vector3.new(1.5, 0.2, 1.44), Vector3.new(0, 5.13, 0.02), look.hatColor, Enum.Material.Fabric)
	elseif look.hat == "cap" then
		block("Gorra", Vector3.new(1.44, 0.36, 1.38), Vector3.new(0, 5.42, 0.02), look.hatColor)
		block("Visera", Vector3.new(1.1, 0.08, 0.62), Vector3.new(0, 5.27, -0.95), look.hatColor)
	end
	if look.glasses then
		for _, side in ipairs({-1, 1}) do block("Gafas", Vector3.new(0.38, 0.3, 0.05), Vector3.new(side * 0.33, 4.66, -0.65), "3A3330") end
		block("Puente", Vector3.new(0.3, 0.05, 0.05), Vector3.new(0, 4.7, -0.65), "3A3330")
	end
	if look.goggles then
		block("Cinta", Vector3.new(1.42, 0.16, 1.37), Vector3.new(0, 5.12, 0.02), "3A2A20")
		for _, side in ipairs({-1, 1}) do
			block("Lente", Vector3.new(0.44, 0.34, 0.12), Vector3.new(side * 0.3, 5.18, -0.66), look.goggles, Enum.Material.Metal)
			block("Cristal", Vector3.new(0.32, 0.22, 0.05), Vector3.new(side * 0.3, 5.18, -0.73), "8EC5D1", Enum.Material.Glass)
		end
	end
	m.WorldPivot = CFrame.new()
	-- Guarda la posición relativa de cada pieza para poder animarlas.
	local rest = {}
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then rest[p] = p.CFrame end
	end
	return {model = m, limbs = limbs, rest = rest, head = head}
end

-- Coloca al cliente. phase: fase del paso; hold: 0..1 brazos hacia delante sujetando la caja.
function T.customerPose(rig, pivot, phase, hold, wave)
	for p, rel in pairs(rig.rest) do
		p.CFrame = pivot * rel
	end
	for _, limb in ipairs(rig.limbs) do
		local angle = math.sin(phase) * 0.55 * limb.swing
		if limb.kind == "arm" then
			angle = angle * (1 - hold) + hold * 1.35
			if wave and limb.swing == 1 then angle = 2.7 + math.sin(phase * 3) * 0.25 end
		end
		limb.part.CFrame = pivot * limb.joint * CFrame.Angles(angle, 0, 0) * limb.offset
	end
end

------------------------------------------------------------------ Tienda
local function sign(parent, cf, size, text)
	local board = part(parent, "Letrero", size, cf, "1B2A25")
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Back
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 60
	surface.LightInfluence = 0
	surface.Brightness = 2.2
	surface.AutoLocalize = false
	surface.Parent = board
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(0.94, 0.8)
	l.Position = UDim2.fromScale(0.03, 0.1)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = col("FFE3B0")
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	l.Parent = surface
	light(board, "SurfaceLight", {Face = Enum.NormalId.Back, Range = 6, Brightness = 1.2, Color = col("FFCF8A"), Angle = 120})
	return l
end

-- Puntos clave de la escena (los usa el cliente para cámara y animaciones).
T.points = {
	camera = CFrame.lookAt(Vector3.new(0, 5.2, 5.6), Vector3.new(0, 3.7, -1.0)),
	fov = 48,
	inspectCamera = CFrame.lookAt(Vector3.new(0, 5.15, 4.6), Vector3.new(0, 4.35, 1.0)),
	-- Tras abrir: la cámara baja hacia la caja para ver la silueta entera.
	revealCamera = CFrame.lookAt(Vector3.new(0, 5.05, 4.5), Vector3.new(0, 4.05, 0.2)),
	-- Apertura exclusiva: más cerca y más baja, la pieza en el centro (cabe en un recorte vertical 9:16).
	exclusiveCamera = CFrame.lookAt(Vector3.new(-0.12, 5.3, 5.45), Vector3.new(-0.12, 4.5, 0.45)),
	hold = Vector3.new(0, 4.35, 1.0),
	boxSpot = CFrame.new(0, 3.0, 0.45),
	spot = CFrame.lookAt(Vector3.new(-0.3, 0, -1.85), Vector3.new(-0.3, 0, 10)),
	path = {Vector3.new(-5.9, 0, -14), Vector3.new(-5.9, 0, -7.2), Vector3.new(-5.2, 0, -3.6), Vector3.new(-0.3, 0, -1.85)},
	slots = {},
	pedestal = CFrame.new(-3.1, 3.05, -5.2),
}
-- Primero la fila central (a la altura de los ojos desde el mostrador), luego la de arriba y por último la de abajo:
-- el flexo y el monitor tapan parte de la fila inferior desde la cámara principal.
for _, row in ipairs({1, 2, 0}) do
	for _, colIndex in ipairs(row == 0 and {1, 0} or {0, 1}) do
		table.insert(T.points.slots, CFrame.new(5.9 + colIndex * 1.95, 3.07 + row * 1.4, -5.9) * CFrame.Angles(0, math.rad(-30), 0))
	end
end

function T.shop(tier, title)
	local m = Instance.new("Model")
	m.Name = "Tienda"
	m.Parent = workspace
	local function block(n, x, y, z, w, h, d, c, mat, props)
		return part(m, n, Vector3.new(w, h, d), CFrame.new(x, y, z), c, mat, props)
	end
	local wood = Enum.Material.WoodPlanks
	local wall = ({"2E4A3F", "2B3F4A", "2A2A3A"})[tier]
	local floorMat = ({Enum.Material.Concrete, SMOOTH, Enum.Material.Marble})[tier]
	local floorColor = ({"6F6A60", "D9D2C2", "2C2B33"})[tier]

	-- Suelo, techo y paredes con hueco de entrada a la izquierda.
	block("Suelo", 0, -0.25, 0.4, 30, 0.5, 15.2, floorColor, floorMat)
	if tier == 2 then
		for x = -7, 7 do
			for z = -1, 3 do
				if (x + z) % 2 == 0 then block("Baldosa", x * 2, 0.01, -3 + z * 2, 2, 0.02, 2, "2E2E35") end
			end
		end
	end
	block("Techo", 0, 10.2, 0.4, 30, 0.4, 15.2, "1E1E1E")
	for x = -12, 12, 4 do block("Viga", x, 9.85, 0.4, 0.5, 0.4, 15.2, "3B2B20", wood) end
	block("Pared izquierda", -11.2, 5, -7.2, 6.4, 10.4, 0.5, wall)
	block("Pared fondo", 5.2, 5, -7.2, 17.2, 10.4, 0.5, wall)
	block("Dintel", -5.8, 8.6, -7.2, 4.4, 3.2, 0.5, wall)
	block("Muro oeste", -14, 5, 0.4, 0.5, 10.4, 15.2, wall)
	block("Muro este", 14, 5, 0.4, 0.5, 10.4, 15.2, wall)
	local trim = ({"7A7F86", "C9A86A", "E4C27A"})[tier]
	block("Marco", -8.05, 3.5, -7.0, 0.25, 7, 0.3, trim, Enum.Material.Metal)
	block("Marco", -3.55, 3.5, -7.0, 0.25, 7, 0.3, trim, Enum.Material.Metal)
	if tier == 1 then
		block("Persiana", -5.8, 7.25, -7.0, 4.6, 0.5, 0.6, "8C9096", Enum.Material.DiamondPlate)
	else
		block("Cristal", -5.8, 6.6, -7.05, 4.3, 0.8, 0.08, "A9D3E0", Enum.Material.Glass, {Transparency = 0.6})
	end

	-- Listones de madera y letrero luminoso detrás del cliente.
	for i = -10, 22 do
		block("Listón", -2.5 + i * 0.24, 4.9, -6.9, 0.12, 9.4, 0.12, "8B5A36", wood)
	end
	local signLabel = sign(m, CFrame.new(2.9, 5.9, -6.7), Vector3.new(4.6, 1.1, 0.2), title)
	for k = 0, 1 do
		block("Logo", 2.65 + k * 0.5, 7.15 + k * 0.3, -6.72, 1.1, 0.26, 0.1, "FFD9A0", Enum.Material.Neon, {Orientation = Vector3.new(0, 0, 25)})
	end

	-- Estanterías iluminadas a la derecha: aquí se ve tu vitrina.
	for row = 0, 2 do
		local y = 3.0 + row * 1.4
		block("Balda", 6.85, y - 0.06, -6.1, 4.4, 0.12, 1.3, "9C6B43", wood)
		block("Luz balda", 6.85, y - 0.15, -5.55, 4.2, 0.05, 0.05, "FFD49A", Enum.Material.Neon)
		local holder = block("Foco balda", 6.85, y + 0.9, -6.4, 0.1, 0.1, 0.1, "FFD49A", nil, {Transparency = 1})
		light(holder, "PointLight", {Brightness = 0.9, Range = 4, Color = col("FFCB8A"), Shadows = false})
	end

	-- Mostrador
	block("Mueble", 0.3, 1.45, 0.6, 11, 2.9, 2.2, "33463E")
	for i = -12, 12 do block("Ranura", 0.3 + i * 0.44, 1.45, 1.71, 0.07, 2.5, 0.05, "263731") end
	block("Encimera", 0.3, 2.94, 0.6, 11.4, 0.12, 2.6, "A9A49A", Enum.Material.Slate)
	-- Lupa y móvil sobre el mostrador (como en la imagen de referencia).
	local loupe = part(m, "Lupa", Vector3.new(0.18, 0.8, 0.8), CFrame.new(-2.3, 3.09, 1.3) * CFrame.Angles(0, 0, math.rad(90)), "6B4A2E", Enum.Material.Metal, {Shape = Enum.PartType.Cylinder})
	part(m, "Lente", Vector3.new(0.2, 0.6, 0.6), loupe.CFrame, "B8E0E8", Enum.Material.Glass, {Shape = Enum.PartType.Cylinder, Transparency = 0.3})
	block("Móvil", 2.3, 3.03, 1.35, 0.55, 0.06, 1.05, "1E1A18", SMOOTH, {Orientation = Vector3.new(0, 22, 0)})
	-- Ordenador y lámpara a la derecha
	block("Monitor", 4.6, 4.05, 0.0, 1.9, 1.2, 0.1, "15191A", SMOOTH, {Orientation = Vector3.new(0, -28, 0)})
	local screen = block("Pantalla", 4.62, 4.05, 0.06, 1.75, 1.05, 0.02, "2F5E4E", Enum.Material.Neon, {Orientation = Vector3.new(0, -28, 0)})
	block("Pie", 4.6, 3.25, -0.05, 0.2, 0.5, 0.2, "15191A")
	block("Teclado", 4.1, 3.03, 0.8, 1.3, 0.05, 0.45, "26282A", SMOOTH, {Orientation = Vector3.new(0, -20, 0)})
	local lampHead = block("Lámpara", 3.1, 4.4, -0.1, 0.7, 0.35, 0.7, "C27C3E", Enum.Material.Metal)
	block("Brazo lámpara", 3.1, 3.7, -0.1, 0.1, 1.4, 0.1, "C27C3E", Enum.Material.Metal)
	light(lampHead, "SpotLight", {Face = Enum.NormalId.Bottom, Angle = 70, Range = 6, Brightness = 1.6, Color = col("FFC886")})
	light(screen, "SurfaceLight", {Face = Enum.NormalId.Back, Range = 3, Brightness = 0.6, Color = col("7FB8A0")})

	-- Lámpara colgante: luz principal sobre caja y cliente.
	block("Cable", 0.2, 9.2, -0.6, 0.05, 1.6, 0.05, "111111")
	local shade = part(m, "Pantalla lámpara", Vector3.new(1.0, 1.4, 1.4), CFrame.new(0.2, 8.25, -0.6) * CFrame.Angles(0, 0, math.rad(90)), "C27C3E", Enum.Material.Metal, {Shape = Enum.PartType.Cylinder})
	local bulb = block("Bombilla", 0.2, 7.85, -0.6, 0.45, 0.45, 0.45, "FFE2B0", Enum.Material.Neon, {Shape = Enum.PartType.Ball})
	light(bulb, "PointLight", {Brightness = 2.2, Range = 14, Color = col("FFC98A"), Shadows = true})
	shade.CastShadow = false
	-- Relleno frontal suave para que la cara del cliente se lea en móvil.
	local fill = block("Relleno", 0, 6.5, 3.6, 0.1, 0.1, 0.1, "FFFFFF", nil, {Transparency = 1})
	light(fill, "PointLight", {Brightness = 0.8, Range = 11, Color = col("FFE0C2"), Shadows = false})

	-- Guirnalda de bombillas sobre la entrada.
	for i = 0, 9 do
		local x = -8 + i * 0.5
		block("Guirnalda", x, 8.55 - math.sin(i / 9 * math.pi) * 0.45, -6.7, 0.16, 0.16, 0.16, "FFD58A", Enum.Material.Neon, {Shape = Enum.PartType.Ball})
	end

	-- Planta en la esquina
	part(m, "Maceta", Vector3.new(1.2, 1.2, 1.2), CFrame.new(-9.6, 0.6, -5.5) * CFrame.Angles(0, 0, math.rad(90)), "B4683C", nil, {Shape = Enum.PartType.Cylinder})
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		local leaf = block("Hoja", -9.6 + math.cos(a) * 0.5, 1.9 + (i % 3) * 0.45, -5.5 + math.sin(a) * 0.5, 0.25, 1.6, 0.7, "3E7A3C", Enum.Material.Grass)
		leaf.CFrame = leaf.CFrame * CFrame.Angles(math.sin(a) * 0.5, a, math.cos(a) * 0.5)
	end

	-- Decoración por local
	if tier == 1 then
		for i = 0, 2 do
			block("Cajas", -10.6 + i * 0.4, 0.5 + i * 0.95, -4.0 - i * 0.2, 1.6, 0.9, 1.2, ({"B8875A", "A27449", "C99A68"})[i + 1], Enum.Material.Cardboard)
		end
	else
		-- Vitrina de cristal y pedestal (boutique y galería)
		block("Pedestal", -3.1, 1.5, -5.2, 2.2, 3.0, 1.6, tier == 3 and "1E1E26" or "E8E0CF", tier == 3 and Enum.Material.Marble or SMOOTH)
		block("Urna", -3.1, 3.75, -5.2, 2.3, 1.5, 1.7, "CFE7F0", Enum.Material.Glass, {Transparency = 0.75})
		local spot = block("Foco urna", -3.1, 9.6, -5.2, 0.4, 0.2, 0.4, "222222")
		light(spot, "SpotLight", {Face = Enum.NormalId.Bottom, Angle = 35, Range = 9, Brightness = 2.5, Color = col(tier == 3 and "FFE3A0" or "E6D2FF")})
		block("Acento", 6.85, 8.3, -6.85, 4.6, 0.08, 0.08, tier == 3 and "FFD27A" or "B07BFF", Enum.Material.Neon)
	end
	if tier == 3 then
		for x = -10, 10, 4 do
			block("Luz galería", x, 9.95, -1, 1.4, 0.08, 1.4, "FFE6B0", Enum.Material.Neon)
		end
		local ring = block("Anillo", -3.1, 8.8, -5.2, 2.6, 0.15, 2.6, "FFD27A", Enum.Material.Neon)
		light(ring, "PointLight", {Brightness = 1.2, Range = 10, Color = col("FFD27A")})
	end

	-- Calle al anochecer vista por la entrada
	block("Acera", -4, -0.2, -12, 30, 0.4, 9, "5E5A56", Enum.Material.Concrete)
	block("Asfalto", -4, -0.3, -24, 40, 0.4, 16, "2E2C30", Enum.Material.Asphalt)
	for i = 0, 4 do
		local h = 8 + (i % 3) * 3
		local x = -18 + i * 6
		block("Edificio", x, h / 2, -26, 5.5, h, 5, ({"7A5A6A", "5E6A7A", "8A6A55"})[i % 3 + 1], Enum.Material.Brick)
		for wy = 2, h - 1.5, 2.2 do
			for wx = -1, 1 do
				if (wx + wy + i) % 3 ~= 0 then
					block("Ventana", x + wx * 1.5, wy, -23.45, 0.8, 1.0, 0.1, "FFD28A", Enum.Material.Neon)
				end
			end
		end
	end
	for _, x in ipairs({-10, -1.5}) do
		block("Farola", x, 3, -11, 0.2, 6, 0.2, "2A2A2A", Enum.Material.Metal)
		local lamp = block("Farol", x, 6.1, -11, 0.6, 0.5, 0.6, "FFD58A", Enum.Material.Neon)
		light(lamp, "PointLight", {Brightness = 1.5, Range = 12, Color = col("FFC070")})
	end
	for _, x in ipairs({-13, 3}) do
		block("Tronco", x, 1.5, -15, 0.6, 3, 0.6, "6B4A2E", wood)
		block("Copa", x, 3.8, -15, 2.6, 2.2, 2.6, "4E8A3E", Enum.Material.Grass)
	end
	return m, signLabel
end

-- Iluminación de atardecer cálido (objetivo: imagen del mostrador).
function T.lighting(tier)
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 18.3
	Lighting.Brightness = 1.4
	Lighting.Ambient = col("3A2C26")
	Lighting.OutdoorAmbient = col("6B5866")
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.ExposureCompensation = 0.15
	Lighting.GlobalShadows = true
	local function effect(class, props)
		local e = Lighting:FindFirstChild("LostPair" .. class) or Instance.new(class)
		e.Name = "LostPair" .. class
		for k, v in pairs(props) do e[k] = v end
		e.Parent = Lighting
	end
	effect("ColorCorrectionEffect", {Contrast = 0.08, Saturation = 0.06, TintColor = Color3.fromRGB(255, 241, 226)})
	effect("BloomEffect", {Intensity = tier == 3 and 0.8 or 0.55, Size = 22, Threshold = 1.1})
end

return T

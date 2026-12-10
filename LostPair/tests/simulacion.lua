-- Simulación de partida con los scripts reales (servidor + cliente) sobre el mock de Roblox.
-- Escenario elegido con la global ESCENARIO: "guardar" | "vender" | "aleatorio".
local M = loadstring(readfile("tests/mock_roblox.lua"), "mock")()
local escenario = ESCENARIO or "guardar"
local passed, failed = 0, 0
local function check(cond, msg)
	if cond then
		passed += 1
		print("  ok     " .. msg)
	else
		failed += 1
		print("  FALLO  " .. msg)
	end
end

math.randomseed(SEED or 7)
-- Los sonidos subidos llevan id; aquí se rellenan para oír (registrar) todos.
M.sourceFilter = function(path, src)
	if path == "src/Sonidos.lua" then return (src:gsub('id = ""', 'id = "1"')) end
	return src
end
M.boot({
	modules = {
		{name = "Catalogo", path = "src/Catalogo.lua"},
		{name = "Taller", path = "src/Taller.lua"},
		{name = "Locales", path = "src/Locales.lua"},
		{name = "Sonidos", path = "src/Sonidos.lua"},
		{name = "Reglas", path = "src/Reglas.lua", server = true},
	},
	scripts = {
		{name = "Servidor", class = "Script", path = "src/Servidor.lua", server = true},
		{name = "Juego", class = "LocalScript", path = "src/Juego.client.lua"},
	},
})
-- Vídeo aproximado: tests/video.lua define VIDEO para volcar fotogramas.
if VIDEO then M.onFrame = VIDEO(M) end
local Enum, V3 = M.Enum, M.Vector3
local gui = M.localPlayer.PlayerGui.LostPair
local workspace = M.game.Workspace
local function server() return M.serverState end
-- Vista previa: tests/vista_previa.lua define FOTO para volcar la escena en momentos clave.
local function snap(name)
	if FOTO then
		M.frames(45)
		FOTO(M, name)
	end
end

-- Igual que snap, pero sin dejar pasar tiempo (para momentos de una animación).
local function snapNow(name)
	if FOTO then FOTO(M, name) end
end
local function all(className, root)
	local out = {}
	for _, d in ipairs((root or gui):GetDescendants()) do
		if d:IsA(className) then table.insert(out, d) end
	end
	return out
end
-- Sólo cuenta lo que el jugador ve: un botón dentro de un marco oculto (p. ej. el dock en la colección) no se puede pulsar.
local function shown(o)
	while o and o ~= gui do
		if o:IsA("GuiObject") and not o.Visible then return false end
		o = o.Parent
	end
	return o == gui and gui.Enabled ~= false
end
local function findButton(text)
	for _, b in ipairs(all("TextButton")) do
		if b.Text:find(text, 1, true) and shown(b) then return b end
	end
	return nil
end
-- Salir de la colección (o de una pieza) por sus propios botones: «Volver» y la X.
local function closeCollection()
	local back = findButton("Back to collection") or findButton("Volver a la colección")
	if back then back.Activated:Fire() M.frames(2) end
	local x = gui:FindFirstChild("Cerrar", true)
	if x and shown(x) then x.Activated:Fire() M.frames(2) end
end
local function screenHas(text)
	for _, l in ipairs(all("GuiObject")) do
		if (l:IsA("TextLabel") or l:IsA("TextButton")) and l.Text:find(text, 1, true) then return true end
	end
	return false
end
local function waitFor(pred, maxFrames, what)
	for _ = 1, maxFrames or 900 do
		if pred() then return true end
		M.frames(1)
	end
	check(false, "esperando: " .. tostring(what))
	return false
end
local function press(text)
	local b = findButton(text)
	check(b ~= nil, "botón «" .. text .. "»")
	if b then
		b.Activated:Fire()
		M.frames(2)
	end
	return b
end
local function waitButton(text, frames)
	return waitFor(function() return findButton(text) ~= nil end, frames, "botón «" .. text .. "»")
end
local function dialogue()
	local name, line = "", ""
	for _, l in ipairs(all("TextLabel")) do
		if l.Name == "Nombre" then name = l.Text end
		if l.Name == "Linea" then line = l.Text end
	end
	return name, line
end
local function soundCount(name)
	local n = 0
	for _, e in ipairs(M.sounds) do if e.name == name then n += 1 end end
	return n
end
local function dragOn(surface, dx, dy, steps)
	local input = {UserInputType = Enum.UserInputType.Touch, Position = V3.new(400, 300, 0), UserInputState = Enum.UserInputState.Begin}
	surface.InputBegan:Fire(input)
	local uis = M.game:GetService("UserInputService")
	steps = steps or 10
	for _ = 1, steps do
		input.Position = V3.new(input.Position.X + dx / steps, input.Position.Y + dy / steps, 0)
		uis.InputChanged:Fire(input)
		M.frames(1)
	end
	uis.InputEnded:Fire(input)
	M.frames(1)
end
local function dragSurface()
	for _, b in ipairs(all("TextButton")) do
		if b.Name == "Girar" then return b end
	end
	return nil
end
local function shelfIds()
	local ids = {}
	for _, m in ipairs(workspace.Tienda:GetChildren()) do
		if m.Name == "Zapatilla" and m:GetAttribute("PairId") then
			local p = m:GetPivot().Position
			if p.X > 5 then table.insert(ids, m:GetAttribute("PairId")) end
		end
	end
	table.sort(ids)
	return table.concat(ids, ",")
end
-- Toca la pantalla en el centro de la caja (proyectado con la cámara real del juego).
local function tapBox()
	local box = workspace.Tienda:FindFirstChild("Caja")
	local cam = workspace.CurrentCamera
	local p = cam:WorldToViewportPoint(box:GetPivot().Position + V3.new(0, 0.45, 0))
	local uis = M.game:GetService("UserInputService")
	uis.InputBegan:Fire({UserInputType = Enum.UserInputType.Touch, Position = V3.new(p.X, p.Y, 0), UserInputState = Enum.UserInputState.Begin}, false)
	M.frames(1)
end
local function waitArrival()
	local ok = waitButton("Open the box", 900)
	M.frames(2)
	return ok
end
local function clueHighlighted()
	for _, m in ipairs(workspace.Tienda:GetChildren()) do
		if m.Name == "Zapatilla" and m:FindFirstChild("Pista") and m.Pista:FindFirstChildOfClass("Highlight") then return true end
	end
	return false
end
-- Lupa: la pista empieza oculta; se gira poco a poco con el dedo hasta encontrarla.
local function inspectAndFind(lift, expected)
	press("Inspect")
	M.frames(40)
	local cam = workspace.CurrentCamera
	check((cam.CFrame.Position - V3.new(0, 5.15, 4.6)).Magnitude < 0.3, "la cámara se acerca para la lupa")
	check(findButton("Buy ·") == nil, "en la lupa no hay botón de compra")
	if lift then
		press("Lift the insole")
		M.frames(30)
	end
	local surface = dragSurface()
	check(surface ~= nil, "superficie para girar con el dedo")
	local turned = 0
	local found = screenHas("Found: " .. expected)
	if lift then
		if surface then dragOn(surface, 0, 140) end
		M.frames(5)
		found = screenHas("Found: " .. expected)
	else
		check(not found, "la pista no se ve al coger la pieza: hay que girarla")
		while surface and not found and turned < 560 do
			dragOn(surface, 40, 0, 4)
			turned += 40
			M.frames(2)
			found = screenHas("Found: " .. expected)
		end
	end
	check(found, ("la pista aparece al girar (%d px): %s"):format(turned, expected))
	M.frames(30) -- el dedo se levanta; el siguiente toque ya es un toque
	check(clueHighlighted(), "la pista se resalta en el modelo 3D")
	return found
end

local cashStart = server().cash

---------------------------------------------------------------- Visita 1: Nilo y la Half Moon
print("Visita 1 · Nilo · Half Moon izquierda")
M.frames(1)
check(#M.errors == 0, "el juego arranca sin errores")
check(findButton("Skip") ~= nil, "durante la llegada se ofrece «Skip»")
-- El golpe de cartón suena exactamente en el fotograma en que la caja toca el mostrador.
local spot = V3.new(0, 3, 0.45)
local thudFrame, wasAbove = nil, false
for frame = 1, 600 do
	local before = soundCount("carton_madera")
	local box = workspace.Tienda:FindFirstChild("Caja")
	local prevPos = box and box:GetPivot().Position
	M.frames(1)
	if soundCount("carton_madera") > before then
		thudFrame = frame
		wasAbove = prevPos ~= nil and prevPos.Y > spot.Y + 0.005
		check((box:GetPivot().Position - spot).Magnitude < 0.01, "al sonar el golpe la caja ya está apoyada en el mostrador")
		break
	end
end
check(thudFrame ~= nil, ("suena cartón sobre madera al apoyar la caja (fotograma %s, %.2f s)"):format(tostring(thudFrame), (thudFrame or 0) / 60))
check(wasAbove, "en el fotograma anterior la caja aún estaba en el aire")
check(soundCount("paso") >= 4, "pasos de Nilo al entrar (" .. soundCount("paso") .. ")")
check(thudFrame and thudFrame / 60 < 4.6, "Nilo entra y apoya la caja en menos de 4,6 s")
waitArrival()
local arrivedAt = M.time
local who, line = dialogue()
check(who == "Nilo" and line:find("grandpa", 1, true), "Nilo habla en la tarjeta de diálogo: " .. line)
local hint = workspace.Tienda.Caja.Fondo:FindFirstChild("Toca")
check(hint and hint.Enabled and hint.Texto.Text == "Tap the box", "la caja indica «Tap the box»")
local mint = findButton("Open the box").BackgroundColor3
check(math.abs(mint.R - 0x7F / 255) < 0.01 and math.abs(mint.G - 0xE3 / 255) < 0.01, "la acción principal es menta")
snap("1_nilo_apoya_caja")
-- Abrir tocando la caja (no el botón).
tapBox()
local tapAt = M.time
check(server().opened, "tocar la caja la abre (el servidor la registra)")
check(soundCount("tapa") == 1, "suena la tapa al tocar")
local sawSkip = findButton("Skip") ~= nil
waitButton("Buy · €580", 200)
local revealTime = M.time - tapAt
check(revealTime <= 1.0, ("apertura común: de tocar a poder decidir en %.2f s (≤ 1 s)"):format(revealTime))
check(sawSkip, "la apertura también se puede saltar")
check(soundCount("papel") == 1, "suena el papel de seda")
check(findButton("Inspect") ~= nil and findButton("Pass") ~= nil, "aparecen Inspect, Buy · €580 y Pass")
check(screenHas("RARE") and screenHas("Nilo asks €580"), "ficha de oferta: rareza y precio")
local box = workspace.Tienda.Caja
check(box.Tapa:GetPivot().UpVector.Y < 0, "la tapa está abierta (girada sobre la bisagra hacia el cliente)")
local cam = workspace.CurrentCamera
check((cam.CFrame.Position - V3.new(0, 5.05, 4.5)).Magnitude < 0.2, "la cámara baja para ver la silueta")
check(arrivedAt - tapAt < 0, "orden correcto")
local Cat = loadstring(readfile("src/Catalogo.lua"), "Catalogo")()
for _, m in ipairs(workspace.Tienda:GetChildren()) do
	if m.Name == "Zapatilla" and m:GetAttribute("PairId") == 3 then
		local pv = m:GetPivot()
		local d = pv:VectorToObjectSpace((cam.CFrame.Position - pv.Position).Unit)
		local f = Cat.facing(3, d.X, d.Y, d.Z)
		check(f > 0.5, ("al abrir, el lateral de las tres puntadas mira a la cámara (%.2f)"):format(f))
	end
end
snap("2_half_moon_revelada")
-- Tocar la zapatilla también abre la lupa: aquí usamos el botón.
check(inspectAndFind(false, "Three copper stitches"), "Nilo: tres puntadas de cobre")
snap("3_lupa_puntadas")
-- Girar con el dedo nunca compra: un arrastre que termina sobre un botón no lo pulsa.
local surface = dragSurface()
local cashBefore = server().cash
dragOn(surface, 120, 0, 6)
local appraise = findButton("Appraise as authentic")
appraise.Activated:Fire()
M.frames(2)
check(server().opened and server().cash == cashBefore and server().turn == 1, "soltar el dedo tras girar no activa ningún botón")
M.frames(30)
-- Consultar su precio y volver a la misma oferta.
press("Check its last sale")
check(screenHas("Last sale: €1,020"), "archivo de precios: última venta de la Half Moon")
check(screenHas("Today's offer: Nilo asks €580"), "el archivo compara con la oferta de hoy")
local thumbs = 0
for _, vf in ipairs(all("ViewportFrame")) do
	for _, m in ipairs(vf:GetChildren()) do if m.Name == "Zapatilla" and m:GetAttribute("PairId") == 3 then thumbs += 1 end end
end
check(thumbs >= 1, "el archivo usa el mismo modelo 3D de la Half Moon")
snap("4_archivo_precio")
press("Back to the offer")
check(findButton("Buy · €580") ~= nil and server().id == 3 and server().opened, "volver lleva a la misma oferta")
check(server().cash == cashStart, "ver, girar y consultar no cobra nada")
press("Buy · €580")
check(server().cash == cashStart - 580, "compra de la Half Moon izquierda: 580 €")
check(soundCount("registradora") == 1, "suena la caja registradora")
check(server().case == "kept", "caso Media Luna: guardada")
waitFor(function() return shelfIds() == "3" end, 300, "la zapatilla vuela a la balda")
check(shelfIds() == "3", "la Half Moon izquierda está en la balda de la tienda")
waitButton("Keep it", 60)
check(screenHas("On your shelf: Half Moon · left"), "tarjeta «quedártela o venderla»")
snap("5_balda_y_decision")
press("Keep it")

if escenario == "aleatorio" then
	-- Paseo largo con decisiones aleatorias para buscar errores.
	local actions = 0
	for visit = 1, 40 do
		if not waitFor(function() return findButton("Open the box") ~= nil end, 1200, "visita " .. visit) then break end
		if math.random(2) == 1 then tapBox() else press("Open the box") end
		M.frames(3)
		local skip = findButton("Skip")
		if skip then skip.Activated:Fire() M.frames(2) end
		waitButton("Pass", 120)
		local r = math.random(4)
		if r == 1 then press("Pass")
		elseif r == 2 then
			local buy = findButton("Buy ·")
			if buy then buy.Activated:Fire() M.frames(2) end
			if server().opened then press("Pass") end
		else
			press("Inspect")
			M.frames(20)
			press(r == 3 and "Appraise as authentic" or "Appraise as a replica")
		end
		actions += 1
		if visit % 5 == 0 then
			press("Collection")
			local inspect = findButton("Inspect")
			if inspect then
				inspect.Activated:Fire()
				M.frames(2)
				if math.random(2) == 1 then press("Sell for") else press("Photograph for the feed") press("Post photo") end
			end
			closeCollection()
			if not findButton("Counter") then check(false, "el dock vuelve al salir de la colección") end
			press("Counter")
		end
		if visit == 20 then
			press("Español")
			M.frames(5)
			press("English")
		end
		if visit == 25 then
			press("Options")
			press("Reduced motion")
			press("Close")
		end
	end
	check(actions >= 30, "30+ visitas aleatorias completadas (" .. actions .. ")")
	check(#M.errors == 0, "sin errores en el paseo aleatorio")
	for _, e in ipairs(M.errors) do print(e) end
	print(("%d comprobaciones correctas, %d fallos"):format(passed, failed))
	if failed > 0 or #M.errors > 0 then error("simulación con fallos") end
	return
end

---------------------------------------------------------------- Foto en el móvil
print("Móvil · foto de las puntadas")
press("Phone")
press("Camera")
check(screenHas("Drag to frame the shot"), "visor con indicación de encuadre")
if escenario == "vender" then
	press("Post photo")
	check(server().lead == false, "una foto sin el detalle no atrae a Inés")
	check(screenHas("Nobody recognized it"), "el feed explica que falta un primer plano")
	press("Camera")
end
local finder = nil
for _, vf in ipairs(all("ViewportFrame")) do
	if vf.Name == "Visor" then finder = vf end
end
check(finder ~= nil, "visor de la cámara")
dragOn(finder, -math.pi / 0.012, 0)
M.frames(25)
press("+")
press("+")
check(screenHas("In focus: Three copper stitches"), "el visor confirma que las puntadas están en la foto")
snap("6_movil_camara")
press("Post photo")
check(soundCount("obturador") >= 1, "suena el obturador al publicar")
check(server().lead == true and server().case == "posted", "Inés ve la foto y anuncia su visita")
check(screenHas("I have the right shoe."), "comentario de Inés en el feed")
snap("7_movil_feed")
local avatars = 0
for _, vf in ipairs(all("ViewportFrame")) do
	if vf:FindFirstChild("Inés") then avatars += 1 end
end
check(avatars >= 1, "el avatar de Inés aparece en el feed (mismo modelo que en la tienda)")
press("News")
check(screenHas("Issue") and screenHas("Half Moon"), "las noticias del distrito")
press("Feed")

if escenario == "vender" then
	print("Rama: vender la izquierda antes de que llegue Inés")
	press("Collection")
	check(gui:FindFirstChild("Tarjeta3", true) ~= nil, "la colección muestra la Half Moon")
	press("Inspect")
	check(screenHas("Boutique"), "vender muestra el avance hacia la boutique")
	press("Sell for €960")
	M.frames(60)
	check(server().case == "soldLeft", "caso: vendida")
	check(gui:FindFirstChild("Coleccion", true) ~= nil and screenHas("Buy a sneaker at the counter"), "tras vender vuelves a la colección, ya vacía")
	check(shelfIds() == "", "la balda queda vacía")
	local tag = workspace.Tienda:FindFirstChild("Etiqueta")
	check(tag ~= nil and tag.SurfaceGui.TextLabel.Text:find("SOLD", 1, true), "etiqueta «SOLD» donde estaba la pieza")
	check(findButton("Counter") == nil, "en la colección el dock se oculta (se sale con la X)")
	closeCollection()
	M.frames(10)
	snap("v1_vendida_balda_vacia")
end

---------------------------------------------------------------- Visita 2: Uma (y saltar la apertura)
print("Visita 2 · Uma · Eclipse auténtica")
press("Counter")
waitArrival()
check(select(1, dialogue()) == "Uma", "llega Uma")
local soundsBefore = #M.sounds
local cashUma = server().cash
press("Open the box")
press("Skip")
waitButton("Inspect", 10)
check(server().opened and server().cash == cashUma and server().turn == 2, "saltar la apertura deja el mismo estado, sin cobros")
check(workspace.Tienda.Caja.Tapa:GetPivot().UpVector.Y < 0, "tras saltar, la caja queda abierta igual")
local extra = 0
for i = soundsBefore + 1, #M.sounds do if M.sounds[i].name == "papel" then extra += 1 end end
check(extra == 0, "saltar no repite sonidos")
inspectAndFind(true, "A star under the insole")
press("Appraise as authentic")
check(server().cash == cashUma + 550, "tasación correcta cobra 550 €")

---------------------------------------------------------------- Visita 3: Inés
print("Visita 3 · Inés vuelve por la foto")
waitArrival()
local name, says = dialogue()
check(name:find("From your feed", 1, true) ~= nil, "Inés llega marcada como «From your feed»: " .. name)
if escenario == "vender" then
	check(says:find("already sold", 1, true) ~= nil, "Inés sabe que vendiste la izquierda: " .. says)
	snap("v2_ines_llega_tarde")
	print(("%d comprobaciones correctas, %d fallos"):format(passed, failed))
	if failed > 0 or #M.errors > 0 then
		for _, e in ipairs(M.errors) do print(e) end
		error("simulación con fallos")
	end
	return
end
check(says:find("I commented on your photo", 1, true) ~= nil, "Inés recuerda tu foto: " .. says)
snap("8_ines_vuelve")

-- Cambio de idioma en mitad de la visita
press("Español")
check(workspace.Tienda.Letrero.SurfaceGui.TextLabel.Text == "PAR PERDIDO", "el letrero cambia de idioma")
local _, dice = dialogue()
check(dice:find("Te he comentado la foto", 1, true) ~= nil, "Inés habla en español: " .. dice)
check(findButton("Abrir la caja") ~= nil and findButton("Opciones") ~= nil, "botones en español")
check(workspace.Tienda.Caja.Fondo.Toca.Texto.Text == "Toca la caja", "la indicación de la caja en español")
snap("9_ines_en_espanol")
press("Abrir la caja")
waitButton("Comprar · 480 €", 400)
check(findButton("Inspeccionar") ~= nil and findButton("Dejarla") ~= nil, "oferta en español: Inspeccionar · Comprar · Dejarla")
snap("10_oferta_en_espanol")
press("English")

press("Buy · €480")
waitButton("Reunite the Half Moon pair", 200)
local before = server().cash
press("Reunite the Half Moon pair")
check(server().cash == before + 3200 and server().case == "reunited", "par reunido: prima de 3.200 €")
M.frames(120)
local onPedestal = 0
for _, m in ipairs(workspace.Tienda:GetChildren()) do
	if m.Name == "Zapatilla" and (m:GetPivot().Position - V3.new(-3.1, 3.6, -5.2)).Magnitude < 1.2 then onPedestal += 1 end
end
check(onPedestal == 2, "las dos Half Moon quedan juntas en el pedestal")
snap("11_par_reunido")

---------------------------------------------------------------- Ordenador: bolsa bloqueada y mudanza
print("Ordenador · archivo, bolsa y mudanza")
press("Computer")
press("Stocks")
check(screenHas("Stocks unlock at the Boutique."), "la bolsa explica cómo desbloquearse")
snap("12_bolsa_bloqueada")
server().cash = 20000
press("Price archive")
press("Move to Boutique")
check(server().tier == 2, "mudanza a la boutique")
M.frames(10)
check(workspace.Tienda:FindFirstChild("Urna") ~= nil, "la boutique tiene vitrina de cristal")
press("Stocks")
press("Buy 1 share")
check(server().shares[1] == 1, "compra de una acción de Nébula")
press("Counter")

---------------------------------------------------------------- Modo de prueba: apertura exclusiva
local CFrame = M.CFrame
local function exclusiveRun(label, reduced)
	print("Exclusiva · Midnight Arc" .. label)
	press("Test")
	check(screenHas("TEST MODE"), "panel de prueba (sólo Studio)")
	press("Exclusive opening · Midnight Arc")
	waitArrival()
	check(server().id == 8 and select(1, dialogue()) == "Rhea", "Rhea trae la Midnight Arc")
	local lighting = M.game:GetService("Lighting")
	local cc = lighting:FindFirstChild("LostPairColorCorrectionEffect")
	local baseBright = cc and cc.Brightness or 0
	local cashX = server().cash
	tapBox()
	local t0 = M.time
	local minBright, cleanStart, cleanEnd, glint, sawBanner = baseBright, nil, nil, false, false
	local camMoved = false
	local shots = {}
	local glintMin, glintMax = math.huge, -math.huge
	local camStart = workspace.CurrentCamera.CFrame.Position
	for _ = 1, 400 do
		M.frames(1)
		if cc then minBright = math.min(minBright, cc.Brightness) end
		if not sawBanner and screenHas("SOMETHING SPECIAL") then sawBanner = M.time end
		if not reduced and sawBanner and M.time - sawBanner > 0.7 and not shots.signal then
			shots.signal = true
			snapNow("13a_exclusiva_senal")
		end
		if not gui.Enabled and not cleanStart then
			cleanStart = M.time
			-- Encuadre vertical: la pieza entera cabe en la franja 9:16 del centro y la luna mira a cámara.
			local cam = workspace.CurrentCamera
			local vp = cam.ViewportSize
			local lo, hi = math.huge, -math.huge
			for _, m in ipairs(workspace.Tienda:GetChildren()) do
				if m:GetAttribute("PairId") == 8 and m:FindFirstChild("Brillo") then
					for _, part in ipairs(m:GetDescendants()) do
						if part:IsA("BasePart") and part.Name ~= "Brillo" then
							local cf, sz = part.CFrame, part.Size
							for _, c in ipairs({{-1, -1, -1}, {1, 1, 1}, {-1, 1, -1}, {1, -1, 1}, {1, -1, -1}, {-1, 1, 1}, {1, 1, -1}, {-1, -1, 1}}) do
								local p = cam:WorldToViewportPoint((cf * CFrame.new(c[1] * sz.X / 2, c[2] * sz.Y / 2, c[3] * sz.Z / 2)).Position)
								lo, hi = math.min(lo, p.X), math.max(hi, p.X)
							end
						end
					end
					local pv = m:GetPivot()
					local d = pv:VectorToObjectSpace((cam.CFrame.Position - pv.Position).Unit)
					local f = Cat.facing(8, d.X, d.Y, d.Z)
					check(f > 0.4, ("la luna dorada mira a cámara en el instante limpio (%.2f)"):format(f))
				end
			end
			local column = vp.Y * 9 / 16
			check(lo >= vp.X / 2 - column / 2 and hi <= vp.X / 2 + column / 2,
				("la zapatilla cabe en una franja vertical 9:16 (%.0f–%.0f de %.0f–%.0f)"):format(lo, hi, vp.X / 2 - column / 2, vp.X / 2 + column / 2))
			if not reduced then snapNow("13c_exclusiva_instante_limpio") end
		end
		if gui.Enabled and cleanStart and not cleanEnd then cleanEnd = M.time end
		local shoe
		for _, m in ipairs(workspace.Tienda:GetChildren()) do if m:GetAttribute("PairId") == 8 and m:FindFirstChild("Brillo") then shoe = m end end
		if shoe and shoe.Brillo.Transparency < 0.5 then
			if not reduced and not shots.sweep and shoe.Brillo.Transparency < 0.2 then
				shots.sweep = true
				snapNow("13b_exclusiva_barrido")
			end
			glint = true
			local x = shoe:GetPivot():PointToObjectSpace(shoe.Brillo.CFrame.Position).X
			glintMin, glintMax = math.min(glintMin, x), math.max(glintMax, x)
		end
		local p = workspace.CurrentCamera.CFrame.Position
		-- Una cámara que corta sólo pasa por las posiciones fijas: principal, exclusiva y revelación.
		local fixed = {camStart, V3.new(-0.12, 5.3, 5.45), V3.new(0, 5.05, 4.5)}
		local onFixed = false
		for _, q in ipairs(fixed) do if (p - q).Magnitude < 0.05 then onFixed = true end end
		if not onFixed then camMoved = true end
		if findButton("Buy · €2,600") then break end
	end
	local total = M.time - t0
	check(findButton("Buy · €2,600") ~= nil, "tras la apertura: Buy · €2,600")
	check(screenHas("LEGENDARY EXCLUSIVE"), "ficha «LEGENDARY EXCLUSIVE»")
	check(sawBanner, "señal «Something special…»")
	check(soundCount("especial") >= 1, "suena la señal especial")
	check(minBright < baseBright - 0.15, ("el taller se atenúa (brillo %.2f → %.2f)"):format(baseBright, minBright))
	local clean = cleanStart and cleanEnd and (cleanEnd - cleanStart) or 0
	check(clean >= (reduced and 1.15 or 1.45), ("instante limpio sin interfaz para grabar: %.2f s"):format(clean))
	check(total <= 5.0, ("de tocar a poder decidir en %.2f s (≤ 5 s)"):format(total))
	if reduced then
		check(not glint or glintMax - glintMin < 0.05, "movimiento reducido: la luz no recorre la pieza (brillo fijo)")
		check(not camMoved, "movimiento reducido: la cámara corta, no se desplaza")
	else
		check(glint and glintMax - glintMin > 0.5, ("la luz recorre la luna dorada (%.2f studs)"):format(glintMax - glintMin))
		check(soundCount("brillo") >= 1, "suena el destello")
		check(camMoved, "la cámara se acerca mientras gira")
	end
	M.frames(60)
	check(cc == nil or math.abs(cc.Brightness - baseBright) < 0.01, "la luz del taller vuelve a la normalidad")
	check(server().cash == cashX and server().opened, "abrir la exclusiva no cobra nada")
	return total
end
local full = exclusiveRun("", false)
snap("13d_exclusiva_oferta")
-- Saltar en cualquier momento da el mismo resultado.
press("Test")
press("Exclusive opening · Midnight Arc")
waitArrival()
tapBox()
M.frames(20)
press("Skip")
M.frames(3)
check(findButton("Buy · €2,600") ~= nil and gui.Enabled, "saltar la exclusiva lleva directo a la oferta")
local ccX = M.game:GetService("Lighting"):FindFirstChild("LostPairColorCorrectionEffect")
M.frames(60)
check(ccX == nil or math.abs(ccX.Brightness - (ccX and select(1, ccX.Brightness) or 0)) < 0.01, "la luz se restaura tras saltar")
-- Movimiento reducido
press("Options")
press("Reduced motion: Off")
check(findButton("Reduced motion: On") ~= nil, "opción de movimiento reducido")
press("Close")
local reduced = exclusiveRun(" · movimiento reducido", true)
print(("  (exclusiva completa %.2f s, reducida %.2f s)"):format(full, reduced))
press("Buy · €2,600")
check(server().inventory["8"] == 1, "comprar la exclusiva la lleva a la balda (una sola pieza)")

---------------------------------------------------------------- Colección: tarjetas, columnas, relieve y posición
print("Colección · tarjetas e inspección")
local inv = server().inventory
inv["1"], inv["4"], inv["6"], inv["7"], inv["2"] = 1, 2, 1, 1, 1
press("Computer")
press("Stocks")
press("Sell 1 share") -- cualquier acción sincroniza el estado
press("Collection")
local panel = gui:FindFirstChild("Coleccion", true)
check(panel ~= nil and screenHas("Collection"), "panel «Collection»")
local grid = panel and panel:FindFirstChild("Rejilla", true)
local cards = {}
for _, c in ipairs(grid:GetChildren()) do if c:GetAttribute("PairId") then cards[c:GetAttribute("PairId")] = c end end
local nCards = 0
for _ in pairs(cards) do nCards += 1 end
check(nCards == 6, "una tarjeta por modelo que tienes (" .. nCards .. ")")
local sameModel = true
for id, c in pairs(cards) do
	local vf = c:FindFirstChild("Modelo")
	local model = vf and vf:FindFirstChild("Zapatilla")
	sameModel = sameModel and model ~= nil and model:GetAttribute("PairId") == id
end
check(sameModel, "cada tarjeta lleva el modelo 3D de su pieza (el mismo de la tienda)")
check(cards[8] and cards[8].Rareza.Chip.Text == "Legendary" and cards[8].Rareza.Exclusiva.Text == "Exclusive", "Midnight Arc: chips Legendary y Exclusive")
check(cards[3] == nil and cards[4].Cantidad.Text == "×2", "contador ×2 en piezas repetidas")
check(cards[8].Edicion.Text == "Store exclusive · 50 pairs" and cards[1].Edicion.Text == "First edition · 2019", "edición en cada tarjeta")
check(grid:GetAttribute("Columnas") == 4, "móvil apaisado 844 pt: 4 columnas (" .. tostring(grid:GetAttribute("Columnas")) .. ")")
snap("14_coleccion")
local camera = workspace.CurrentCamera
local function columnsAt(w, h)
	M.setEngineProperty(camera, "ViewportSize", M.Vector2.new(w, h))
	M.frames(1)
	local g = gui:FindFirstChild("Rejilla", true)
	return g and g:GetAttribute("Columnas")
end
local c667, c390, c1280 = columnsAt(667, 375), columnsAt(390, 844), columnsAt(1280, 720)
check(c667 == 3 and c390 == 2 and c1280 == 5, ("columnas según el ancho: 667→%s, 390 vertical→%s, 1280→%s"):format(tostring(c667), tostring(c390), tostring(c1280)))
columnsAt(844, 390)
-- El botón tiene relieve y se hunde al pulsarlo.
grid = gui:FindFirstChild("Rejilla", true)
local face = grid:FindFirstChild("Tarjeta7"):FindFirstChild("Inspeccionar").Cara
local touch = {UserInputType = Enum.UserInputType.Touch, Position = V3.new(0, 0, 0)}
local y0 = face.Position.Y.Offset
face.InputBegan:Fire(touch)
local sunk = face.Position.Y.Offset
face.InputEnded:Fire(touch)
check(y0 == 0 and sunk == 4 and face.Position.Y.Offset == 0, "«Inspect» se hunde 4 px al pulsarlo y vuelve al soltar")
check(face.Parent.Base:FindFirstChildOfClass("UIStroke") ~= nil and face:FindFirstChildOfClass("UIStroke").Color.R < 0.1, "borde oscuro y base de relieve")
-- Desplazar el inventario, inspeccionar una pieza y volver al mismo sitio.
grid.CanvasPosition = M.Vector2.new(0, 150)
face.Activated:Fire()
M.frames(2)
local piece = gui:FindFirstChild("Pieza3D", true)
check(piece ~= nil and piece:FindFirstChild("Zapatilla"):GetAttribute("PairId") == 7, "Inspect abre la inspección de esa misma pieza (Jade Dragon)")
check(screenHas("Jade Dragon") and screenHas("Lunar New Year"), "ficha de la pieza con nombre y edición")
local turned, found = 0, false
while piece and not found and turned < 560 do
	dragOn(piece, 40, 0, 4)
	turned += 40
	found = screenHas("Found: Three jade panels")
end
check(found, ("girando la pieza aparece su pista (%d px)"):format(turned))
snap("15_coleccion_pieza")
M.frames(30)
press("Back to collection")
grid = gui:FindFirstChild("Rejilla", true)
check(grid ~= nil and grid.CanvasPosition.Y == 150, "al volver, el inventario conserva su posición (" .. tostring(grid and grid.CanvasPosition.Y) .. ")")
-- En español: «Inspeccionar» y los textos de la tarjeta salen del diccionario.
closeCollection()
check(findButton("Counter") ~= nil, "la X cierra la colección y vuelve el dock")
press("Español")
press("Colección")
check(screenHas("Colección") and findButton("Inspeccionar") ~= nil and screenHas("Exclusiva de tienda · 50 pares"), "tarjetas en español (Inspeccionar)")
snap("16_coleccion_es")
closeCollection()
press("English")

check(#M.errors == 0, "sin errores de ejecución en toda la partida")
for _, e in ipairs(M.errors) do print(e) end
print(("%d comprobaciones correctas, %d fallos"):format(passed, failed))
if failed > 0 or #M.errors > 0 then error("simulación con fallos") end

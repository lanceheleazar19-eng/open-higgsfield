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
M.boot({
	modules = {
		{name = "Catalogo", path = "src/Catalogo.lua"},
		{name = "Taller", path = "src/Taller.lua"},
		{name = "Locales", path = "src/Locales.lua"},
		{name = "Reglas", path = "src/Reglas.lua", server = true},
	},
	scripts = {
		{name = "Servidor", class = "Script", path = "src/Servidor.lua", server = true},
		{name = "Juego", class = "LocalScript", path = "src/Juego.client.lua"},
	},
})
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

local function all(className, root)
	local out = {}
	for _, d in ipairs((root or gui):GetDescendants()) do
		if d:IsA(className) then table.insert(out, d) end
	end
	return out
end
local function findButton(text)
	for _, b in ipairs(all("TextButton")) do
		if b.Text:find(text, 1, true) then return b end
	end
	return nil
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
local function bubble()
	local shop = workspace:FindFirstChild("Tienda")
	if not shop then return "", "", false end
	for _, b in ipairs(all("BillboardGui", shop)) do
		return b.Frame.Nombre.Text, b.Frame.Linea.Text, b.Enabled
	end
	return "", "", false
end
local function dragOn(surface, dx, dy)
	local input = {UserInputType = Enum.UserInputType.Touch, Position = V3.new(400, 300, 0), UserInputState = Enum.UserInputState.Begin}
	surface.InputBegan:Fire(input)
	local uis = M.game:GetService("UserInputService")
	local steps = 10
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
		if b.Text == "" and b.ZIndex == 0 then return b end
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
local function inspectAndFind(dx, dy, lift, expected)
	press("Inspect with loupe")
	M.frames(40)
	local cam = workspace.CurrentCamera
	check((cam.CFrame.Position - V3.new(0, 5.15, 4.6)).Magnitude < 0.3, "la cámara se acerca a la caja para la lupa")
	if lift then
		press("Lift the insole")
		M.frames(30)
	end
	local surface = dragSurface()
	check(surface ~= nil, "superficie para girar con el dedo")
	if surface then dragOn(surface, dx, dy) end
	M.frames(5)
	check(screenHas("Found: " .. expected), "la pista aparece al girar: " .. expected)
	snap("lupa_" .. expected:sub(1, 12):gsub("%W", "_"))
	local clue = nil
	for _, m in ipairs(workspace.Tienda:GetChildren()) do
		if m.Name == "Zapatilla" and m:FindFirstChild("Pista") and m.Pista:FindFirstChildOfClass("Highlight") then clue = m end
	end
	check(clue ~= nil, "la pista se resalta en el modelo 3D")
end

---------------------------------------------------------------- Visita 1: Uma
print("Visita 1 · Uma · Eclipse auténtica")
M.frames(1)
check(#M.errors == 0, "el juego arranca sin errores")
check(findButton("Skip") ~= nil, "durante la llegada se ofrece «Skip»")
waitButton("Open Uma’s box", 600)
local who, line, visible = bubble()
check(who == "Uma" and line:find("aunt", 1, true) and visible, "Uma habla al llegar: " .. line)
snap("1_llegada_uma")
local box = workspace.Tienda.Caja
check((box:GetPivot().Position - V3.new(0, 3, 0.45)).Magnitude < 0.05, "la caja queda apoyada en el mostrador")
press("Open Uma’s box")
local sawRarity = false
waitFor(function()
	sawRarity = sawRarity or screenHas("LEGENDARY")
	return findButton("Inspect with loupe") ~= nil
end, 400, "apertura")
check(sawRarity, "revelación de rareza (LEGENDARY)")
check(box.Tapa:GetPivot().UpVector.Y < 0, "la tapa está abierta (girada sobre la bisagra)")
inspectAndFind(0, 140, true, "A star under the insole")
press("Appraise as authentic")
check(server().cash == 2800 + 550, "tasación correcta cobra 550 €")

---------------------------------------------------------------- Visita 2: Teo
print("Visita 2 · Teo · réplica")
waitButton("Open Teo’s box", 900)
press("Open Teo’s box")
waitButton("Skip", 10)
press("Skip")
waitButton("Inspect with loupe", 60)
inspectAndFind(0, 140, true, "The insole has a diamond")
press("Appraise as a replica")
check(server().cash == 3900, "segunda tasación correcta")

---------------------------------------------------------------- Visita 3: Nilo y la Media Luna izquierda
print("Visita 3 · Nilo · Half Moon izquierda")
waitButton("Open Nilo’s box", 900)
press("Open Nilo’s box")
waitButton("Inspect with loupe", 400)
snap("3_caja_abierta_nilo")
inspectAndFind(math.pi / 0.012, 0, false, "Three copper stitches")
if escenario == "aleatorio" then
	-- Paseo largo con decisiones aleatorias para buscar errores.
	press("Buy for €580")
	local actions = 0
	for visit = 1, 40 do
		waitFor(function() return findButton("’s box") ~= nil end, 1200, "visita " .. visit)
		local opener = findButton("’s box")
		if not opener then break end
		opener.Activated:Fire()
		M.frames(3)
		press("Skip")
		waitButton("Next customer", 120)
		local r = math.random(4)
		if r == 1 then press("Next customer")
		elseif r == 2 then
			local buy = findButton("Buy for")
			if buy then buy.Activated:Fire() M.frames(2) end
			if not buy or server().opened then press("Next customer") end
		else
			press("Inspect with loupe")
			M.frames(20)
			press(r == 3 and "Appraise as authentic" or "Appraise as a replica")
		end
		actions += 1
		if visit % 5 == 0 then
			press("Display")
			local cell = nil
			for _, b in ipairs(all("TextButton")) do if b.Text == "" and b.ZIndex ~= 0 then cell = b end end
			if cell then
				cell.Activated:Fire()
				M.frames(2)
				if math.random(2) == 1 then press("Sell for") else press("Photograph for the feed") press("Post photo") end
			end
			press("Counter")
		end
		if visit == 20 then
			press("Español")
			M.frames(5)
			press("English")
		end
	end
	check(actions >= 30, "30+ visitas aleatorias completadas (" .. actions .. ")")
	check(#M.errors == 0, "sin errores en el paseo aleatorio")
	print(("%d comprobaciones correctas, %d fallos"):format(passed, failed))
	if failed > 0 or #M.errors > 0 then error("simulación con fallos") end
	return
end
press("Buy for €580")
check(server().cash == 3900 - 580, "compra de la Half Moon izquierda")
check(server().case == "kept", "caso Media Luna: guardada")
waitFor(function() return shelfIds() == "3" end, 300, "la zapatilla vuela a la balda")
check(shelfIds() == "3", "la Half Moon izquierda está en la balda de la tienda")
waitButton("Keep it", 60)
check(screenHas("On your shelf: Half Moon · left"), "tarjeta «quedártela o venderla»")
snap("4_balda_y_decision")
press("Keep it")

---------------------------------------------------------------- Foto en el móvil
print("Móvil · foto del bordado")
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
press("+")
press("+")
check(screenHas("In focus: Three copper stitches"), "el visor confirma que las puntadas están en la foto")
snap("5_movil_camara")
press("Post photo")
check(server().lead == true and server().case == "posted", "Inés ve la foto y anuncia su visita")
check(screenHas("I have the right shoe."), "comentario de Inés en el feed")
snap("6_movil_feed")
local avatars = 0
for _, vf in ipairs(all("ViewportFrame")) do
	if vf:FindFirstChild("Inés") then avatars += 1 end
end
check(avatars >= 1, "el avatar de Inés aparece en el feed (mismo modelo que en la tienda)")

if escenario == "vender" then
	print("Rama: vender la izquierda antes de que llegue Inés")
	press("Display")
	local cell = nil
	for _, b in ipairs(all("TextButton")) do if b.Text == "" and b.ZIndex ~= 0 then cell = b end end
	check(cell ~= nil, "la vitrina muestra la pieza")
	if not cell then for _, b in ipairs(all("TextButton")) do print("   [btn]", b.Text, b.ZIndex) end end
	if cell then cell.Activated:Fire() M.frames(2) end
	check(screenHas("Boutique"), "vender muestra el avance hacia la boutique")
	press("Sell for €960")
	M.frames(60)
	check(server().case == "soldLeft", "caso: vendida")
	check(shelfIds() == "", "la balda queda vacía")
	local tag = workspace.Tienda:FindFirstChild("Etiqueta")
	check(tag ~= nil and tag.SurfaceGui.TextLabel.Text:find("SOLD", 1, true), "etiqueta «SOLD» donde estaba la pieza")
	press("Counter")
	M.frames(10)
	snap("v1_vendida_balda_vacia")
end

---------------------------------------------------------------- Visita 4: Ada, después Inés
print("Visita 4 · Ada")
press("Counter")
waitButton("Open Ada’s box", 900)
press("Open Ada’s box")
waitButton("Next customer", 400)
press("Next customer")
print("Visita 5 · Inés vuelve por la foto")
waitButton("Open Inés’s box", 900)
local name, says = bubble()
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
snap("7_ines_vuelve")

-- Cambio de idioma en mitad de la visita
press("Español")
check(workspace.Tienda.Letrero.SurfaceGui.TextLabel.Text == "PAR PERDIDO", "el letrero cambia de idioma")
local _, dice = bubble()
check(dice:find("Te he comentado la foto", 1, true) ~= nil, "Inés habla en español: " .. dice)
check(findButton("Abrir la caja de Inés") ~= nil, "botones en español")
snap("8_ines_en_espanol")
press("English")

press("Open Inés’s box")
waitButton("Buy for €480", 400)
press("Buy for €480")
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
snap("9_par_reunido")

---------------------------------------------------------------- Ordenador y mudanza
print("Ordenador · archivo, mudanza y bolsa")
press("Computer")
check(screenHas("Price archive") and screenHas("Sales archive"), "terminal con archivo de ventas")
press("Stocks")
check(screenHas("Stock market unlocks"), "bolsa bloqueada en el garaje")
server().cash = 20000
press("Price archive")
press("Move to Boutique")
check(server().tier == 2, "mudanza a la boutique")
M.frames(10)
check(workspace.Tienda:FindFirstChild("Urna") ~= nil, "la boutique tiene vitrina de cristal")
press("Stocks")
press("Buy 1 share")
check(server().shares[1] == 1, "compra de una acción de Nébula")
snap("10_ordenador_bolsa")

check(#M.errors == 0, "sin errores de ejecución en toda la partida")
for _, e in ipairs(M.errors) do print(e) end
print(("%d comprobaciones correctas, %d fallos"):format(passed, failed))
if failed > 0 or #M.errors > 0 then error("simulación con fallos") end

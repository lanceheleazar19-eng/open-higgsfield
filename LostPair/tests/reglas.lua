-- Pruebas unitarias de src/Reglas.lua (sin Roblox).
local C = loadstring(readfile("src/Catalogo.lua"), "Catalogo")()
local makeRules = loadstring(readfile("src/Reglas.lua"), "Reglas")()
local passed, failed = 0, 0
local function check(cond, msg)
	if cond then passed += 1 else failed += 1 print("  FALLO  " .. msg) end
end
local function fresh(seq)
	-- Aleatoriedad controlada: devuelve los valores de seq en orden (o el mínimo).
	local i = 0
	local function rnd(a, b)
		i += 1
		local v = seq and seq[i]
		if v then return v end
		return b and a or 1
	end
	local R = makeRules(C, rnd)
	return R, R.create()
end

-- Primeros turnos fijos y economía básica: Nilo abre la partida con la Half Moon
do
	local R, s = fresh()
	check(s.id == 3 and s.visit.who == "Nilo", "turno 1: Nilo con la Half Moon izquierda")
	R.act(s, "buy", nil)
	check(s.cash == 2800 and s.id == 3, "no se puede comprar con la caja cerrada")
	R.act(s, "open")
	local v = s.version
	R.act(s, "open")
	check(s.opened and s.version == v and s.cash == 2800, "abrir dos veces no repite nada (saltar la animación es seguro)")
	R.act(s, "buy")
	check(s.cash == 2220 and R.owns(s, 3) and s.inventory["3"] == 1 and s.case == "kept", "comprar la izquierda por 580 €")
	check(s.event.kind == "bought" and s.event.id == 3, "evento de compra")
	R.act(s, "buy")
	check(s.cash == 2220 and s.inventory["3"] == 1, "no se cobra ni se duplica una segunda compra")
	check(s.turn == 2 and s.id == 1 and s.visit.who == "Uma", "turno 2: Uma")
	R.act(s, "open")
	R.act(s, "appraise", true)
	check(s.cash == 2770 and s.turn == 3 and s.id == 2, "tasación correcta +550 y pasa Teo")
	R.act(s, "open")
	R.act(s, "appraise", true)
	check(s.cash == 2845 and s.id == 4, "tasación errónea +75 y pasa Ada")
end

-- Modo de prueba: sólo con s.studio (el servidor lo activa en Roblox Studio)
do
	local R, s = fresh()
	R.act(s, "test", C.exclusiveId)
	check(s.id == 3 and s.turn == 1, "fuera de Studio el modo de prueba no hace nada")
	s.studio = true
	R.act(s, "test", 2)
	check(s.id == 3, "el modo de prueba sólo admite la exclusiva y la Half Moon")
	R.act(s, "test", C.exclusiveId)
	check(s.id == 8 and s.turn == 2 and s.visit.who == "Rhea" and not s.opened and s.cash == 2800, "prueba: Rhea trae la Midnight Arc")
	check(C.pairs[s.id].exclusive and C.rarityLabel(s.id) == "Legendary Exclusive", "la Midnight Arc es Legendaria Exclusiva")
	R.act(s, "open")
	R.act(s, "pass")
	R.act(s, "test", C.halfMoon.left)
	check(s.id == 3 and s.visit.who == "Nilo", "prueba: vuelve Nilo con la Half Moon")
end

-- La exclusiva aparece de vez en cuando tras la apertura fija
do
	local R, s = fresh({0, 0, 0, 1})
	s.turn = #C.opening
	s.opened = true
	R.act(s, "pass")
	check(s.id == C.exclusiveId and s.visit.who == "Rhea", "sorteo: la Midnight Arc llega con su coleccionista")
end

-- Foto: sólo un primer plano del lateral con las puntadas atrae a Inés
do
	local R, s = fresh()
	s.inventory["3"] = 1
	s.case = "kept"
	R.act(s, "post", 3, R.sanitizeShot({yaw = 0, pitch = 0.2, dist = 3}))
	check(not s.lead and s.feed[1].good == false, "foto del lateral equivocado: sin Inés")
	R.act(s, "post", 3, R.sanitizeShot({yaw = math.pi, pitch = 0.2, dist = 5.5}))
	check(not s.lead, "foto lejana: sin Inés")
	R.act(s, "post", 3, R.sanitizeShot({yaw = math.pi, pitch = 0.2, dist = 3.5}))
	check(s.lead and s.case == "posted" and s.feed[1].comment and s.feed[1].comment.who == "Inés", "primer plano: Inés comenta")
	R.act(s, "post", 3, R.sanitizeShot({yaw = math.pi, pitch = 0.2, dist = 3.5}))
	check(#s.feed == 4 and s.feed[1].comment == nil, "Inés no comenta dos veces")
	s.opened = true
	R.act(s, "pass")
	check(s.id == 5 and s.visit.kind == "lead" and s.visit.line == "ines_photo", "Inés llega tras el cliente actual")
	check(s.case == "arrived" and not s.lead, "caso: Inés ha llegado")
end

-- Vender la izquierda después de publicar: Inés lo sabe
do
	local R, s = fresh()
	s.inventory["3"] = 1
	s.case = "kept"
	R.act(s, "post", 3, {yaw = math.pi, pitch = 0.2, dist = 3.5})
	R.act(s, "sell", 3)
	check(s.case == "soldLeft" and s.cash == 2800 + 960 and s.sales[1].id == 3, "vender la izquierda")
	check(s.inventory["3"] == nil, "inventario sin claves vacías")
	s.opened = true
	R.act(s, "pass")
	check(s.id == 5 and s.visit.line == "ines_sold", "Inés llega sabiendo que la vendiste")
end

-- Inés a crédito si no llega el dinero; la prima paga la deuda
do
	local R, s = fresh()
	s.inventory["3"] = 1
	s.case = "kept"
	s.cash = 300
	R.act(s, "post", 3, {yaw = math.pi, pitch = 0.2, dist = 3.5})
	s.opened = true
	R.act(s, "pass")
	R.act(s, "open")
	R.act(s, "buy")
	check(R.owns(s, 5) and s.cash == 0 and s.owed == 180, "compra a crédito a Inés")
	R.act(s, "join")
	check(s.completed == 1 and s.case == "reunited" and s.owed == 0 and s.cash == 3200 - 180, "reunir paga primero a Inés")
	check(s.inventory["3"] == nil and s.inventory["5"] == nil, "el par sale de las baldas")
end

-- Crédito sólo para la visita de Inés
do
	local R, s = fresh()
	s.cash = 100
	R.act(s, "open")
	R.act(s, "buy")
	check(s.cash == 100 and s.turn == 1 and s.owed == 0, "sin dinero no hay compra normal")
end

-- Locales, escaparate, exposición y bolsa
do
	local R, s = fresh()
	R.act(s, "upgrade")
	check(s.tier == 1 and type(s.message) == "table", "mudanza sin dinero")
	s.cash = 10000
	R.act(s, "upgrade")
	check(s.tier == 2 and s.cash == 0, "mudanza a la boutique")
	R.act(s, "invest", 1)
	check(s.shares[1] == 0, "sin dinero no hay acciones")
	s.cash = 500
	R.act(s, "invest", 1)
	check(s.shares[1] == 1 and s.cash == 420, "comprar una acción")
	R.act(s, "divest", 1)
	check(s.shares[1] == 0 and s.cash == 500, "vender una acción")
	R.act(s, "invest", 9)
	check(s.cash == 500, "marca inexistente ignorada")
	s.inventory["3"] = 1
	R.act(s, "feature", 3)
	check(s.featured == 3, "escaparate")
	R.act(s, "exhibit")
	check(not s.exhibition, "sin galería no hay exposición")
	s.tier, s.completed = 3, 1
	R.act(s, "exhibit")
	check(s.exhibition, "exposición en la galería")
end

-- El escaparate atrae a su coleccionista (Inés por la izquierda)
do
	local R, s = fresh({0, 0, 0, 10})
	s.tier, s.turn, s.featured = 2, 6, 3
	s.inventory["3"] = 1
	s.opened = true
	R.act(s, "pass")
	check(s.id == 5 and s.visit.line == "ines_window", "la izquierda en el escaparate atrae a Inés")
end

-- Entradas de la exposición tras cada cliente
do
	local R, s = fresh()
	s.exhibition, s.completed, s.opened = true, 2, true
	R.act(s, "pass")
	check(s.income == 500 and s.cash == 3300, "entradas de exposición")
end

-- Validación de argumentos de red
do
	local R = fresh()
	check(R.validArg(nil) and R.validArg(true) and R.validArg(3), "argumentos válidos")
	check(not R.validArg(0) and not R.validArg(#C.pairs + 1) and not R.validArg(1.5) and not R.validArg("x") and not R.validArg({}), "argumentos inválidos")
	check(R.sanitizeShot({yaw = 0 / 0, pitch = 0, dist = 3}) == nil, "foto con NaN rechazada")
	check(R.sanitizeShot("x") == nil, "foto no tabla rechazada")
	local shot = R.sanitizeShot({yaw = 1, pitch = 9, dist = 0})
	check(shot.pitch == C.photoLimits.maxPitch and shot.dist == C.photoLimits.minDist, "foto acotada")
	local s = R.create()
	R.act(s, "post", 1, nil)
	check(#s.feed == 0, "publicar sin foto no hace nada")
	R.act(s, "sell", 4)
	check(s.cash == 2800, "no se vende lo que no tienes")
end

-- Muchos turnos aleatorios: el estado sigue siendo coherente
do
	math.randomseed(3)
	local R = makeRules(C)
	local s = R.create()
	local actions = {"open", "appraise", "buy", "pass", "sell", "post", "join", "upgrade", "feature", "exhibit", "invest", "divest"}
	for _ = 1, 5000 do
		local a = actions[math.random(#actions)]
		local n = a == "appraise" and (math.random(2) == 1) or math.random(1, #C.pairs)
		R.act(s, a, n, R.sanitizeShot({yaw = math.random() * 7, pitch = math.random(), dist = 2 + math.random() * 4}))
		assert(s.cash >= 0 and s.owed >= 0, "dinero negativo")
		for k, v in pairs(s.inventory) do assert(v > 0 and C.pairs[tonumber(k)], "inventario incoherente") end
		assert(C.pairs[s.id] and C.lines[s.visit.line], "visita incoherente")
		assert(#s.feed <= 8 and #s.sales <= 12 and #s.history[1] <= 24, "listas sin límite")
	end
	check(true, "5000 acciones aleatorias sin incoherencias")
end

print(("reglas: %d correctas, %d fallos"):format(passed, failed))
if failed > 0 then error("pruebas de reglas con fallos") end

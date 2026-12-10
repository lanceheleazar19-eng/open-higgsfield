-- Catalogo: datos compartidos por servidor y cliente.
-- Todo texto visible está en inglés (idioma fuente) y se traduce con Locales.lua.
local C = {}

C.brands = {"Nébula", "Marea", "Senda"}
C.stores = {"Garage", "Boutique", "Gallery"}
C.storePrice = {nil, 10000, 100000}

C.rarities = {"Common", "Rare", "Epic", "Legendary", "Mythic"}
C.rarityColor = {Common = "CDBFA6", Rare = "5FB3C4", Epic = "A879D6", Legendary = "E8B04A", Mythic = "52CC8F"}
-- Etiqueta visible de una pieza: las exclusivas añaden «Exclusive» a su rareza.
function C.rarityLabel(id)
	local p = C.pairs[id]
	return p.exclusive and (p.rarity .. " Exclusive") or p.rarity
end

-- clue: lo que la lupa permite descubrir en el modelo 3D.
--   normal = cara de la zapatilla donde está la pista (espacio local del modelo)
--   lift   = la pista está bajo la plantilla y hay que levantarla
-- side: "left"/"right" sólo para piezas sueltas de un par.
-- edition: línea corta para la tarjeta de colección (texto traducible).
-- exclusive: tiene apertura propia (Midnight Arc). Todas usan el mismo modelo en mostrador, lupa, vitrina, fotos y archivo.
C.pairs = {
	{name = "Eclipse 01", brand = 1, rarity = "Legendary", asking = 1450, value = 2700, authentic = true,
		color = "38455C", customer = "Uma", clue = "star", normal = {0, 1, 0}, lift = true,
		hint = "A star under the insole. Five stitches along the seam.", edition = "First edition · 2019",
		sales = {2580, 2700, 2810}},
	{name = "Eclipse 01", brand = 1, rarity = "Legendary", asking = 1900, value = 260, authentic = false,
		color = "38455C", customer = "Teo", clue = "diamond", normal = {0, 1, 0}, lift = true,
		hint = "The insole has a diamond. The label says first edition.", edition = "Sold as first edition",
		sales = {240, 260, 290}},
	{name = "Half Moon · left", brand = 2, rarity = "Rare", asking = 580, value = 960, authentic = true,
		color = "2F5E4E", customer = "Nilo", clue = "stitches", normal = {0, 0, -1}, side = "left",
		hint = "Three copper stitches. The right shoe is missing.", edition = "1998 · left shoe only",
		sales = {900, 960, 1020}},
	{name = "Solar Ribbon", brand = 3, rarity = "Common", asking = 420, value = 790, authentic = true,
		color = "D38449", customer = "Ada", clue = "ribbon", normal = {0, 0, 1},
		hint = "The amber sole and stripes match the archive.", edition = "General release · 2016",
		sales = {740, 790, 820}},
	{name = "Half Moon · right", brand = 2, rarity = "Rare", asking = 480, value = 900, authentic = true,
		color = "2F5E4E", customer = "Inés", clue = "stitches", normal = {0, 0, 1}, side = "right",
		hint = "Three copper stitches. This is the right shoe.", edition = "1998 · right shoe only",
		sales = {860, 900, 950}},
	{name = "Velvet Haze", brand = 1, rarity = "Epic", asking = 970, value = 1820, authentic = true,
		color = "926591", customer = "Vera", clue = "piping", normal = {0, 0, 1},
		hint = "Violet mesh with double cream piping.", edition = "Gallery capsule · 2021",
		sales = {1700, 1820, 1900}},
	{name = "Jade Dragon", brand = 3, rarity = "Mythic", asking = 2200, value = 4100, authentic = true,
		color = "397560", customer = "Sol", clue = "jade", normal = {0, 0, 1},
		hint = "Three jade panels and a gold tongue.", edition = "Lunar New Year · 2012",
		sales = {3900, 4100, 4350}},
	{name = "Midnight Arc", brand = 1, rarity = "Legendary", exclusive = true, asking = 2600, value = 5400, authentic = true,
		color = "1F2E66", accent = "D9A441", customer = "Rhea", clue = "moon", normal = {0, 0, -1},
		hint = "A gold crescent moon on the side. Gold eyelets, numbered heel.", edition = "Store exclusive · 50 pairs",
		sales = {5100, 5250, 5400}},
}

-- Orden de los primeros clientes: la partida abre con Nilo y la Half Moon izquierda.
C.opening = {3, 1, 2, 4}
-- Probabilidad (sobre 100) de que una visita al azar traiga la Midnight Arc.
C.exclusiveChance = 3
C.exclusiveId = 8

-- El par que se puede reunir y su prima de exposición.
C.halfMoon = {left = 3, right = 5, bonus = 3200}

-- Qué coleccionista atrae cada pieza expuesta en el escaparate (boutique).
C.attracts = {[1] = 6, [2] = 1, [3] = 5, [4] = 6, [5] = 3, [6] = 7, [7] = 1, [8] = 7}

-- Apariencia de cada cliente. hair: short | spiky | bun | long ; hat: beanie | cap
C.customers = {
	Uma = {skin = "E8B48A", hair = "5A3825", style = "short", hat = "beanie", hatColor = "2C2F4F", jacket = "2C2F4F", shirt = "E9E1D3"},
	Teo = {skin = "C68B5E", hair = "1E1A18", style = "spiky", hat = "cap", hatColor = "B8463A", jacket = "7A2E2E", shirt = "1E1A18"},
	Nilo = {skin = "F1C9A5", hair = "B9B2A6", style = "short", glasses = true, jacket = "5E6B45", shirt = "D8C8A6"},
	Ada = {skin = "8D5A3B", hair = "2A1B14", style = "bun", jacket = "D38449", shirt = "F3E3C2"},
	["Inés"] = {skin = "E9B892", hair = "151515", style = "long", goggles = "C9772F", jacket = "E7DCC8", shirt = "2F5E4E"},
	Vera = {skin = "F0D0B5", hair = "7B4A9A", style = "long", jacket = "926591", shirt = "F1E3C9"},
	Sol = {skin = "B9825A", hair = "0F0F0F", style = "short", chain = true, jacket = "397560", shirt = "141414"},
	Rhea = {skin = "A86E4B", hair = "D9A441", style = "bun", jacket = "1F2E66", shirt = "F3EBDD"},
}

-- Frases de los clientes al llegar. El servidor elige la clave según el contexto.
C.lines = {
	Uma = "My aunt queued all night for this one. Is it a real first edition?",
	Teo = "First edition Eclipse, label and everything. Make me an offer.",
	Nilo = "Found a single shoe in my grandpa's attic. Just the left one, sorry.",
	Ada = "I need cash for my next show. Want my old Solar Ribbons?",
	Vera = "Velvet Haze, worn once. To a gallery opening, of course.",
	Sol = "Dragon panels, gold tongue. You know what this is.",
	Rhea = "Store exclusive. Fifty were made. Don't open it too fast.",
	["Inés"] = "Just a lonely right shoe. Maybe someday it finds its pair.",
	ines_photo = "Hi! I'm Inés. I commented on your photo. I brought the right one.",
	ines_sold = "I saw your photo… but you already sold the left one? Oh. Here's mine anyway.",
	ines_window = "That Half Moon in your window… I've been looking for its left half for years.",
	ines_owner = "Wait, is that a left Half Moon on your shelf? I have the right one!",
}

C.news = {
	"CONFIRMED  /  Nébula launches Eclipse 01. Look for a star under the first edition’s insole.",
	"ARCHIVE  /  Marea made each Half Moon separately. Look for three copper stitches on each shoe.",
	"COLLECTORS  /  Lost halves rarely meet again. Collectors watch the neighborhood feed for close-ups.",
	"CULTURE  /  Dancer Ada is bringing back Solar Ribbon for her next show.",
	"RUMOR  /  A green Senda box was spotted at the night market. Its contents are still a mystery.",
	"LAUNCH  /  Nébula's Midnight Arc: fifty pairs, blue suede and a gold moon. Only in independent shops.",
}

-- Pistas visibles: ¿la cara con la pista mira hacia la cámara?
-- dir: vector unitario desde la zapatilla hacia la cámara, en espacio local de la zapatilla.
C.facingThreshold = 0.55
function C.facing(id, dx, dy, dz)
	local n = C.pairs[id].normal
	return n[1] * dx + n[2] * dy + n[3] * dz
end

-- Fotos: yaw/pitch en radianes alrededor de la zapatilla, dist en studs.
C.photoLimits = {minDist = 2.6, maxDist = 6, maxPitch = 1.2, closeUp = 4.2}
function C.photoDirection(yaw, pitch)
	return math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)
end
-- Devuelve true si la foto muestra el detalle que identifica la pieza (sin levantar plantilla).
function C.photoShowsDetail(id, yaw, pitch, dist)
	local p = C.pairs[id]
	if not p or p.lift then return false end
	local dx, dy, dz = C.photoDirection(yaw, pitch)
	return C.facing(id, dx, dy, dz) > C.facingThreshold and dist <= C.photoLimits.closeUp
end

return C

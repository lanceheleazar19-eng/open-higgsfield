-- Comprueba que cada idioma traduce todos los textos y conserva los marcadores de formato.
local C = loadstring(readfile("src/Catalogo.lua"), "Catalogo")()
local locales = loadstring(readfile("src/Locales.lua"), "Locales")()
local keys, order = {}, {}
local function add(k, where)
	if type(k) == "string" and k ~= "" and not keys[k] then
		keys[k] = where
		table.insert(order, k)
	end
end
-- Textos literales de la interfaz: L("...")
local client = readfile("src/Juego.client.lua")
for k in client:gmatch('L%("(.-)"') do add(k, "Juego") end
for k in client:gmatch('{"%w+", "(.-)"}') do add(k, "Juego (pestaña)") end
for a, b in client:gmatch('local verdict = [^\n]- and "(.-)" or "(.-)"\n') do add(a, "Juego") add(b, "Juego") end
-- Mensajes del servidor
local rules = readfile("src/Reglas.lua")
for k in rules:gmatch('message = {?"(.-)"') do add(k, "Reglas") end
for a, b in rules:gmatch('message = [^\n]- and "(.-)" or "(.-)"\n') do add(a, "Reglas") add(b, "Reglas") end
for k in rules:gmatch('text = "(.-)"') do add(k, "Reglas") end
-- Catálogo
for i, p in ipairs(C.pairs) do add(p.name, "Catalogo") add(p.hint, "Catalogo") add(p.rarity, "Catalogo") add(C.rarityLabel(i), "Catalogo") add(p.edition, "Catalogo") end
for _, k in ipairs(C.stores) do add(k, "Catalogo") end
for _, k in ipairs(C.news) do add(k, "Catalogo") end
for _, k in pairs(C.lines) do add(k, "Catalogo") end

local function placeholders(s)
	local out = {}
	for p in s:gsub("%%%%", ""):gmatch("%%[%-%d%.]*[sdf]") do table.insert(out, p) end
	return table.concat(out, " ")
end
local problems = 0
for i, lang in ipairs(locales) do
	assert(lang.name and lang.money and lang.thousands and lang.text, "idioma " .. i .. " incompleto")
	assert(lang.money:find("%s", 1, true), "formato de dinero sin %s en " .. lang.name)
	if i > 1 then
		for _, k in ipairs(order) do
			local v = lang.text[k]
			if not v then
				problems += 1
				print(("  FALTA  [%s] %s   (%s)"):format(lang.name, k, keys[k]))
			elseif placeholders(v) ~= placeholders(k) then
				problems += 1
				print(("  MARCADORES  [%s] %s -> %s"):format(lang.name, k, v))
			end
		end
		for k in pairs(lang.text) do
			if not keys[k] then print(("  (sin uso)  [%s] %s"):format(lang.name, k)) end
		end
	end
end
print(("locales: %d textos fuente, %d idiomas, %d problemas"):format(#order, #locales, problems))
if problems > 0 then error("traducciones incompletas") end

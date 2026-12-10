-- Ejecuta la partida principal y vuelca la escena en momentos clave para tests/vista_previa.py.
-- Uso: lrun run tests/vista_previa.lua   (escribe en la carpeta VOLCADOS o en tests/volcados)
local dir = VOLCADOS or "tests/volcados"
FOTO = function(M, name)
	M.dump(dir .. "/" .. name .. ".json")
	print("  volcado " .. name)
end
loadstring(readfile("tests/simulacion.lua"), "tests/simulacion.lua")()

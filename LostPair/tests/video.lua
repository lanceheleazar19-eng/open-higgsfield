-- Vuelca fotogramas (10 por segundo) de dos tramos de la partida simulada:
--   1. los primeros 30 s: Nilo entra, la caja, la Half Moon, la lupa, el archivo y la compra;
--   2. la apertura exclusiva de la Midnight Arc lanzada desde el modo de prueba (llegada de Rhea incluida, 14 s).
-- Uso: lrun run tests/video.lua  (escribe en VOLCADOS o tests/volcados/video) y después
--      python3 tests/vista_previa.py <carpeta> <salida> movil  y ffmpeg para unirlos.
-- Es una simulación aproximada (sin físicas, luces ni materiales reales de Roblox).
local dir = VOLCADOS or "tests/volcados/video"
local count, frame = 0, 0
local exclusiveFrom = nil
VIDEO = function(M)
	return function()
		frame += 1
		if frame % 6 ~= 0 then return end
		local s = M.serverState
		local record = M.time <= 30
		if s and s.id == 8 then
			exclusiveFrom = exclusiveFrom or M.time
			record = record or M.time - exclusiveFrom <= 14.2
		end
		if record then
			count += 1
			M.dump(("%s/f%04d.json"):format(dir, count))
		end
	end
end
loadstring(readfile("tests/simulacion.lua"), "tests/simulacion.lua")()
print("fotogramas volcados: " .. count)

-- Sonidos de LOST PAIR.
-- Los originales están en audio/*.ogg (creados por audio/generar_sonidos.py, sin muestras de terceros).
-- Para oírlos en el juego: súbelos a Roblox (Studio > Asset Manager > Bulk Import, o Creator Hub > Audio)
-- y pega aquí cada id numérico, sin "rbxassetid://". Después ejecuta python3 generar.py.
-- Mientras "id" esté vacío se usa "respaldo", un sonido que viene instalado con Roblox.
-- Sin id ni respaldo, ese momento queda en silencio (el juego funciona igual).
return {
	-- La caja toca el mostrador. Respaldo: el golpe de aterrizaje del avatar de Roblox.
	carton_madera = {id = "", respaldo = "rbxasset://sounds/action_jump_land.mp3", volumen = 0.8},
	-- Cada paso del cliente. El respaldo son varios pasos seguidos: se corta tras uno.
	paso = {id = "", respaldo = "rbxasset://sounds/action_footsteps_plastic.mp3", volumen = 0.22, corte = 0.2},
	tapa = {id = "", volumen = 0.7},
	papel = {id = "", volumen = 0.55},
	registradora = {id = "", volumen = 0.6},
	obturador = {id = "", volumen = 0.7},
	toque = {id = "", volumen = 0.3},
	especial = {id = "", volumen = 0.85},
	brillo = {id = "", volumen = 0.6},
	-- Bucle del taller: se atenúa durante la apertura exclusiva.
	ambiente = {id = "", volumen = 0.35, bucle = true},
}

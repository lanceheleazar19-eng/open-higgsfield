-- Compatibility layer: older modules call Sfx.play("click"|"ping"|"whoosh"|"boom"|"splash", pitch, volume).
-- New code calls Audio.play with the names from tools/audio/compose.py.
local Audio = require(script.Parent.Audio)

local Sfx = {}

local MAP = { click = "ui_click", ping = "good", whoosh = "throw_swing", boom = "land_ground", splash = "land_water" }

function Sfx.play(name: string, pitch: number?, volume: number?)
	Audio.play(MAP[name] or name, { pitch = pitch, volume = volume })
end

return Sfx

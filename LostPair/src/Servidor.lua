local Players = game:GetService("Players")
Players.CharacterAutoLoads = false
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local C = require(RS.Catalogo)
local R = require(script.Parent.Reglas)(C)
local api = RS.Mostrador
local sessions = {}

api.OnServerInvoke = function(player, a, n, version, shot)
	local s = sessions[player]
	if not s then
		s = R.create()
		-- El modo de prueba (apertura exclusiva a demanda) sólo existe dentro de Roblox Studio.
		s.studio = RunService:IsStudio()
		sessions[player] = s
	end
	if type(a) == "string" and a ~= "sync" and version == s.version and R.validArg(n) then
		R.act(s, a, n, R.sanitizeShot(shot))
		s.version += 1
	end
	return s
end

Players.PlayerRemoving:Connect(function(player)
	sessions[player] = nil
end)

-- Server entry point.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)

Net.setup()

local DataService = require(script.Parent.DataService)
local LaunchService = require(script.Parent.LaunchService)
local TrainingService = require(script.Parent.TrainingService)
local ShopService = require(script.Parent.ShopService)
local SanctuaryService = require(script.Parent.SanctuaryService)
local ProgressService = require(script.Parent.ProgressService)
local LobbyService = require(script.Parent.LobbyService)
local TrailService = require(script.Parent.TrailService)
local Sync = require(script.Parent.Sync)

DataService.start()
LaunchService.start()
TrainingService.start()
ShopService.start()
SanctuaryService.start()
ProgressService.start()
TrailService.start()
Net.get("GetProfile").OnServerInvoke = function(player)
	return Sync.snapshot(player)
end
LobbyService.start()

print("[Throw into Dimensions!] server ready")

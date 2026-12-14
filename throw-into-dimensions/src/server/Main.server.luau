-- Server entry point.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)

Net.setup()

local DataService = require(script.Parent.DataService)
local GameService = require(script.Parent.GameService)

DataService.start()
GameService.start()

print("[Throw into Dimensions!] server ready")

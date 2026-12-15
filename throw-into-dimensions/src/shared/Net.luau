-- Remote names. The server creates them in ReplicatedStorage.Net; the client waits for them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

Net.Functions = { "StartCharge", "Release", "Shop", "Sanctuary", "Train", "SetSetting", "Dev", "GetProfile", "ClaimOffline", "Claim", "Equip", "Trail" }
Net.Events = { "Profile", "Announce", "Toast", "ThrowReady" }

local folder: Folder

function Net.setup()
	assert(RunService:IsServer())
	folder = Instance.new("Folder")
	folder.Name = "Net"
	for _, n in Net.Functions do
		local r = Instance.new("RemoteFunction")
		r.Name = n
		r.Parent = folder
	end
	for _, n in Net.Events do
		local r = Instance.new("RemoteEvent")
		r.Name = n
		r.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

function Net.get(name: string): any
	if not folder then
		folder = ReplicatedStorage:WaitForChild("Net") :: Folder
	end
	return folder:WaitForChild(name)
end

return Net

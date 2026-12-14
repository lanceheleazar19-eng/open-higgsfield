-- Placeholder sound effects using sounds shipped with the Roblox client (0 € budget).
-- Replace with free Creator Store audio later (check each licence). Missing sounds fail silently.
local SoundService = game:GetService("SoundService")

local Sfx = {}

local IDS = {
	click = "rbxasset://sounds/clickfast.wav",
	ping = "rbxasset://sounds/electronicpingshort.wav",
	whoosh = "rbxasset://sounds/swoosh.wav",
	boom = "rbxasset://sounds/collide.wav",
	splash = "rbxasset://sounds/impact_water.mp3",
}

local cache = {}

function Sfx.play(name: string, pitch: number?, volume: number?)
	local id = IDS[name]
	if not id then
		return
	end
	local s = cache[name]
	if not s then
		s = Instance.new("Sound")
		s.SoundId = id
		s.Parent = SoundService
		cache[name] = s
	end
	local c = s:Clone()
	c.PlaybackSpeed = pitch or 1
	c.Volume = volume or 0.6
	c.Parent = SoundService
	c:Play()
	c.Ended:Once(function()
		c:Destroy()
	end)
	task.delay(6, function()
		if c.Parent then
			c:Destroy()
		end
	end)
end

return Sfx

-- Client copy of the player's profile (sent by the server) with change listeners.
local State = {}

State.profile = nil :: any
local listeners = {}

function State.apply(p)
	if p.partial and State.profile then
		for k, v in p do
			if k ~= "partial" then
				State.profile[k] = v
			end
		end
	else
		State.profile = p
	end
	for _, fn in listeners do
		task.spawn(fn, State.profile, p.partial == true)
	end
end

function State.onChanged(fn)
	table.insert(listeners, fn)
	if State.profile then
		task.spawn(fn, State.profile, false)
	end
end

-- the dimension the portal sends your throws to (its definition from Config)
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
function State.dimIndex(): number
	local p = State.profile
	return math.clamp((p and p.dimension) or 1, 1, Config.PlayableDimensions)
end
function State.dim(): any
	return Config.dimDef(State.dimIndex())
end

State.busy = false -- true while charging, flying or revealing
State.audioPreview = false -- DEV panel is auditioning music: the area loop waits

return State

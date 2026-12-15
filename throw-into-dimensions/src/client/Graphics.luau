-- v0.4.1 graphics settings, applied on this client only:
--   quality  "low" | "medium" | "high": shadows, bloom, sun rays and atmosphere haze
--   particles: every ParticleEmitter in the world (new ones included) on or off
--   cinematic: screen blur behind windows and the reveal's slow camera moves
local Lighting = game:GetService("Lighting")

local Graphics = {}

Graphics.quality = "high"
Graphics.particles = true
Graphics.cinematic = true

local defaults: { [Instance]: { [string]: any } } = {}
local function remember(obj: Instance, props: { string })
	if not defaults[obj] then
		local d = {}
		for _, k in props do
			d[k] = (obj :: any)[k]
		end
		defaults[obj] = d
	end
	return defaults[obj]
end

local function applyQuality(q: string)
	local low, med = q == "low", q == "medium"
	Lighting.GlobalShadows = not low
	for _, e in Lighting:GetChildren() do
		if e:IsA("BloomEffect") then
			local d = remember(e, { "Intensity" })
			e.Enabled = not low
			e.Intensity = if med then d.Intensity * 0.6 else d.Intensity
		elseif e:IsA("SunRaysEffect") then
			e.Enabled = not (low or med)
		elseif e:IsA("Atmosphere") then
			local d = remember(e, { "Density", "Haze" })
			e.Density = if low then d.Density * 0.5 else d.Density
			e.Haze = if low then 0 else d.Haze
		end
	end
end

local emitterWatch: RBXScriptConnection? = nil
local function setEmitter(e: Instance, on: boolean)
	if e:IsA("ParticleEmitter") then
		local d = remember(e, { "Enabled" })
		e.Enabled = on and d.Enabled
	end
end

local function applyParticles(on: boolean)
	for _, e in workspace:GetDescendants() do
		setEmitter(e, on)
	end
	if emitterWatch then
		emitterWatch:Disconnect()
		emitterWatch = nil
	end
	if not on then
		-- capsules, reveals and creatures create emitters later: keep them off too
		emitterWatch = workspace.DescendantAdded:Connect(function(e)
			if e:IsA("ParticleEmitter") then
				task.defer(setEmitter, e, false)
			end
		end)
	end
end

function Graphics.apply(st: any)
	local q = if st.quality == "low" or st.quality == "medium" then st.quality else "high"
	local particles = st.particles ~= false
	local cinematic = st.cinematic ~= false
	if q ~= Graphics.quality then
		Graphics.quality = q
		applyQuality(q)
	end
	if particles ~= Graphics.particles then
		Graphics.particles = particles
		applyParticles(particles)
	end
	Graphics.cinematic = cinematic
end

return Graphics

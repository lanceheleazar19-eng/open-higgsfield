-- Scriptable cinematic camera: chase with springs, orbit, FOV kicks and noise shake (GDD 12.4).
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local CameraRig = {}

local cam = workspace.CurrentCamera
local mode = "default"
local targetPos = Vector3.zero
local targetLook = Vector3.new(0, 0, -1)
local curPos: Vector3? = nil
local curFocus: Vector3? = nil
local fovTarget = 70
local shakeAmp, shakeUntil = 0, 0
local fixedCF: CFrame? = nil
local rawCF: CFrame? = nil
local orbit = { center = Vector3.zero, radius = 20, height = 6, angle = 0, speed = 0, lookY = 0 }
local followDist, followHeight = 24, 9

function CameraRig.reset()
	mode = "default"
	cam.CameraType = Enum.CameraType.Custom
	local hum = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
	fovTarget = 70
	curPos, curFocus = nil, nil
end

CameraRig.comfort = false -- Settings: cinematic effects off -> calmer camera
function CameraRig.kick(fov: number)
	-- FOV punches are kept short and soft so fast cuts never feel like a lurch
	local k = if CameraRig.comfort then 0.25 else 0.65
	cam.FieldOfView = 72 + (fov - 72) * k
	fovTarget = 72
end

function CameraRig.setFov(fov: number)
	fovTarget = fov
end

CameraRig.shakeOn = true -- Settings > Screen shake
function CameraRig.shake(amp: number, seconds: number)
	if not CameraRig.shakeOn then
		return
	end
	shakeAmp = math.max(shakeAmp, amp)
	shakeUntil = os.clock() + seconds
end

function CameraRig.follow(pos: Vector3, look: Vector3, dist: number?, height: number?)
	mode = "follow"
	cam.CameraType = Enum.CameraType.Scriptable
	targetPos = pos
	targetLook = Vector3.new(look.X, look.Y * 0.3, look.Z)
	if targetLook.Magnitude < 0.01 then
		targetLook = Vector3.new(0, 0, -1)
	end
	targetLook = targetLook.Unit
	followDist = dist or 24
	followHeight = height or 9
end

function CameraRig.fixed(cf: CFrame, snap: boolean?)
	mode = "fixed"
	cam.CameraType = Enum.CameraType.Scriptable
	fixedCF = cf
	if snap then
		curPos, curFocus = cf.Position, cf.Position + cf.LookVector * 10
	end
end

-- Direct control (reveal stage): the camera is exactly cf (plus shake), no smoothing.
function CameraRig.raw(cf: CFrame)
	mode = "raw"
	cam.CameraType = Enum.CameraType.Scriptable
	rawCF = cf
end

function CameraRig.mode(): string
	return mode
end

-- Orbit around a point (reveals). speed in radians/s.
function CameraRig.orbit(center: Vector3, radius: number, height: number, angle: number, speed: number, lookY: number?)
	mode = "orbit"
	cam.CameraType = Enum.CameraType.Scriptable
	orbit.center, orbit.radius, orbit.height, orbit.angle, orbit.speed = center, radius, height, angle, speed
	orbit.lookY = lookY or 0
end

function CameraRig.setOrbit(radius: number?, height: number?, speed: number?, lookY: number?)
	orbit.radius = radius or orbit.radius
	orbit.height = height or orbit.height
	orbit.speed = speed or orbit.speed
	orbit.lookY = lookY or orbit.lookY
end

local function damp(a: Vector3, b: Vector3, k: number, dt: number): Vector3
	return a:Lerp(b, 1 - math.exp(-k * dt))
end

RunService:BindToRenderStep("TIDCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	cam.FieldOfView += (fovTarget - cam.FieldOfView) * (1 - math.exp(-6 * dt))
	if mode == "default" then
		return
	end
	local wantPos, wantFocus
	if mode == "raw" and rawCF then
		local cf = rawCF
		local now = os.clock()
		if now < shakeUntil then
			local k = shakeAmp * (shakeUntil - now)
			cf *= CFrame.new(math.noise(now * 25, 1) * k, math.noise(now * 25, 2) * k, 0) * CFrame.Angles(0, 0, math.noise(now * 20, 3) * k * 0.03)
		end
		cam.CFrame = cf
		return
	end
	if mode == "follow" then
		wantPos = targetPos - targetLook * followDist + Vector3.new(0, followHeight, 0)
		wantFocus = targetPos + targetLook * 18
	elseif mode == "orbit" then
		orbit.angle += orbit.speed * dt
		local c = orbit.center
		wantPos = c + Vector3.new(math.sin(orbit.angle) * orbit.radius, orbit.height, math.cos(orbit.angle) * orbit.radius)
		wantFocus = c + Vector3.new(0, orbit.lookY, 0)
	elseif mode == "fixed" and fixedCF then
		wantPos = fixedCF.Position
		wantFocus = fixedCF.Position + fixedCF.LookVector * 10
	else
		return
	end
	curPos = if curPos then damp(curPos, wantPos, if mode == "follow" then 9 else 5, dt) else wantPos
	curFocus = if curFocus then damp(curFocus, wantFocus, 10, dt) else wantFocus
	local cf = CFrame.lookAt(curPos :: Vector3, curFocus :: Vector3)
	local now = os.clock()
	if now < shakeUntil then
		local k = shakeAmp * (shakeUntil - now)
		cf *= CFrame.new(math.noise(now * 25, 1) * k, math.noise(now * 25, 2) * k, 0)
			* CFrame.Angles(0, 0, math.noise(now * 20, 3) * k * 0.03)
	else
		shakeAmp = 0
	end
	cam.CFrame = cf
end)

return CameraRig

-- Entorno Roblox simulado para ejecutar los scripts reales fuera de Studio.
-- Valida clases, propiedades (nombre, sólo lectura y tipo), métodos, eventos y enums
-- contra tests/roblox_api.lua (generado desde @rbxts/types).
-- No reproduce el motor: no hay física, render ni red real. Sirve para detectar
-- errores de ejecución, nombres inexistentes y fallos de lógica en el flujo de juego.
local M = {}
local API = loadstring(readfile("tests/roblox_api.lua"), "roblox_api")()
M.errors = {}

local function typeName(v)
	local mt = type(v) == "table" and getmetatable(v)
	return (mt and mt.__type) or type(v)
end
M.typeof = typeName

------------------------------------------------------------------ Vector3 / Vector2
local V3 = {}
V3.__type = "Vector3"
local function v3(x, y, z) return setmetatable({X = x or 0, Y = y or 0, Z = z or 0}, V3) end
V3.__index = function(self, k)
	if k == "Magnitude" then return math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2) end
	if k == "Unit" then local m = math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2) return v3(self.X / m, self.Y / m, self.Z / m) end
	if k == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end end
	if k == "Cross" then return function(a, b) return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end end
	if k == "Lerp" then return function(a, b, t) return a + (b - a) * t end end
	error("Vector3 has no member " .. tostring(k), 2)
end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__mul = function(a, b)
	if type(a) == "number" then a, b = b, a end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b) return v3(a.X / b, a.Y / b, a.Z / b) end
V3.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3.__tostring = function(a) return string.format("%.3f, %.3f, %.3f", a.X, a.Y, a.Z) end
M.Vector3 = {new = v3, zero = v3(0, 0, 0)}

local V2 = {}
V2.__type = "Vector2"
local function v2(x, y) return setmetatable({X = x or 0, Y = y or 0}, V2) end
V2.__index = function(self, k)
	if k == "Magnitude" then return math.sqrt(self.X ^ 2 + self.Y ^ 2) end
	error("Vector2 has no member " .. tostring(k), 2)
end
V2.__add = function(a, b) return v2(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return v2(a.X - b.X, a.Y - b.Y) end
M.Vector2 = {new = v2}

------------------------------------------------------------------ CFrame (rotación por filas + posición)
local CF = {}
CF.__type = "CFrame"
local function cf(x, y, z, r)
	return setmetatable({x = x, y = y, z = z, r = r or {1, 0, 0, 0, 1, 0, 0, 0, 1}}, CF)
end
local function mulR(a, b)
	local r = {}
	for i = 0, 2 do
		for j = 0, 2 do
			r[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[3 + j + 1] + a[i * 3 + 3] * b[6 + j + 1]
		end
	end
	return r
end
local function rotV(r, x, y, z)
	return r[1] * x + r[2] * y + r[3] * z, r[4] * x + r[5] * y + r[6] * z, r[7] * x + r[8] * y + r[9] * z
end
local function transpose(r) return {r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9]} end
local function inverse(a)
	local t = transpose(a.r)
	local x, y, z = rotV(t, a.x, a.y, a.z)
	return cf(-x, -y, -z, t)
end
local function toQuat(r)
	local tr = r[1] + r[5] + r[9]
	if tr > 0 then
		local s = math.sqrt(tr + 1) * 2
		return (r[8] - r[6]) / s, (r[3] - r[7]) / s, (r[4] - r[2]) / s, 0.25 * s
	elseif r[1] > r[5] and r[1] > r[9] then
		local s = math.sqrt(1 + r[1] - r[5] - r[9]) * 2
		return 0.25 * s, (r[2] + r[4]) / s, (r[3] + r[7]) / s, (r[8] - r[6]) / s
	elseif r[5] > r[9] then
		local s = math.sqrt(1 + r[5] - r[1] - r[9]) * 2
		return (r[2] + r[4]) / s, 0.25 * s, (r[6] + r[8]) / s, (r[3] - r[7]) / s
	else
		local s = math.sqrt(1 + r[9] - r[1] - r[5]) * 2
		return (r[3] + r[7]) / s, (r[6] + r[8]) / s, 0.25 * s, (r[4] - r[2]) / s
	end
end
local function fromQuat(x, y, z, w)
	return {1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w),
		2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
		2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)}
end
local methodsCF = {
	Inverse = inverse,
	ToObjectSpace = function(a, b) return inverse(a) * b end,
	ToWorldSpace = function(a, b) return a * b end,
	VectorToObjectSpace = function(a, v) local x, y, z = rotV(transpose(a.r), v.X, v.Y, v.Z) return v3(x, y, z) end,
	VectorToWorldSpace = function(a, v) local x, y, z = rotV(a.r, v.X, v.Y, v.Z) return v3(x, y, z) end,
	PointToObjectSpace = function(a, v) return inverse(a) * v end,
	Lerp = function(a, b, t)
		local ax, ay, az, aw = toQuat(a.r)
		local bx, by, bz, bw = toQuat(b.r)
		local d = ax * bx + ay * by + az * bz + aw * bw
		if d < 0 then bx, by, bz, bw, d = -bx, -by, -bz, -bw, -d end
		local x, y, z, w
		if d > 0.9995 then
			x, y, z, w = ax + (bx - ax) * t, ay + (by - ay) * t, az + (bz - az) * t, aw + (bw - aw) * t
		else
			local th = math.acos(d)
			local s1, s2 = math.sin((1 - t) * th) / math.sin(th), math.sin(t * th) / math.sin(th)
			x, y, z, w = ax * s1 + bx * s2, ay * s1 + by * s2, az * s1 + bz * s2, aw * s1 + bw * s2
		end
		local n = math.sqrt(x * x + y * y + z * z + w * w)
		return cf(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t, fromQuat(x / n, y / n, z / n, w / n))
	end,
}
CF.__index = function(self, k)
	if k == "Position" or k == "p" then return v3(self.x, self.y, self.z) end
	if k == "X" then return self.x elseif k == "Y" then return self.y elseif k == "Z" then return self.z end
	if k == "LookVector" then return v3(-self.r[3], -self.r[6], -self.r[9]) end
	if k == "RightVector" then return v3(self.r[1], self.r[4], self.r[7]) end
	if k == "UpVector" then return v3(self.r[2], self.r[5], self.r[8]) end
	if k == "Rotation" then return cf(0, 0, 0, self.r) end
	if methodsCF[k] then return methodsCF[k] end
	error("CFrame has no member " .. tostring(k), 2)
end
CF.__mul = function(a, b)
	if typeName(b) == "Vector3" then
		local x, y, z = rotV(a.r, b.X, b.Y, b.Z)
		return v3(x + a.x, y + a.y, z + a.z)
	end
	assert(typeName(b) == "CFrame", "CFrame * " .. typeName(b))
	local x, y, z = rotV(a.r, b.x, b.y, b.z)
	return cf(x + a.x, y + a.y, z + a.z, mulR(a.r, b.r))
end
CF.__add = function(a, v) return cf(a.x + v.X, a.y + v.Y, a.z + v.Z, a.r) end
CF.__sub = function(a, v)
	assert(typeName(v) == "Vector3", "CFrame - " .. typeName(v))
	return cf(a.x - v.X, a.y - v.Y, a.z - v.Z, a.r)
end
local function rx(a) local c, s = math.cos(a), math.sin(a) return {1, 0, 0, 0, c, -s, 0, s, c} end
local function ry(a) local c, s = math.cos(a), math.sin(a) return {c, 0, s, 0, 1, 0, -s, 0, c} end
local function rz(a) local c, s = math.cos(a), math.sin(a) return {c, -s, 0, s, c, 0, 0, 0, 1} end
M.CFrame = {
	new = function(x, y, z)
		if x == nil then return cf(0, 0, 0) end
		if typeName(x) == "Vector3" then
			assert(y == nil, "CFrame.new(pos, lookAt) está obsoleto: usa CFrame.lookAt")
			return cf(x.X, x.Y, x.Z)
		end
		assert(type(x) == "number" and type(y) == "number" and type(z) == "number", "CFrame.new necesita 3 números")
		return cf(x, y, z)
	end,
	Angles = function(a, b, c) return cf(0, 0, 0, mulR(mulR(rx(a), ry(b)), rz(c))) end,
	fromOrientation = function(a, b, c) return cf(0, 0, 0, mulR(mulR(ry(b), rx(a)), rz(c))) end,
	lookAt = function(eye, target)
		local look = (target - eye).Unit
		local right = look:Cross(v3(0, 1, 0)).Unit
		local up = right:Cross(look)
		return cf(eye.X, eye.Y, eye.Z, {right.X, up.X, -look.X, right.Y, up.Y, -look.Y, right.Z, up.Z, -look.Z})
	end,
}

------------------------------------------------------------------ Tipos de valor simples
local function valueType(name, fields)
	local mt = {__type = name, __index = function(_, k) error(name .. " has no member " .. tostring(k), 2) end}
	return function(...) return setmetatable(fields(...), mt) end
end
local udim = valueType("UDim", function(s, o) return {Scale = s or 0, Offset = o or 0} end)
local udim2 = valueType("UDim2", function(a, b, c, d) return {X = udim(a, b), Y = udim(c, d), Width = udim(a, b), Height = udim(c, d)} end)
M.UDim = {new = udim}
M.UDim2 = {new = udim2, fromScale = function(x, y) return udim2(x, 0, y, 0) end, fromOffset = function(x, y) return udim2(0, x, 0, y) end}
local color
local function colorLerp(a, b, t) return color(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end
color = valueType("Color3", function(r, g, b) return {R = r, G = g, B = b, Lerp = colorLerp} end)
M.Color3 = {
	new = function(r, g, b) return color(r or 0, g or 0, b or 0) end,
	fromRGB = function(r, g, b) return color(r / 255, g / 255, b / 255) end,
	fromHex = function(h)
		assert(type(h) == "string" and h:match("^#?%x%x%x%x%x%x$"), "Color3.fromHex inválido: " .. tostring(h))
		h = h:gsub("#", "")
		return color(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255)
	end,
}
local function checked(name, check)
	return valueType(name, function(...) check(...) return {args = {...}} end)
end
M.ColorSequence = {new = checked("ColorSequence", function(a, b) assert(typeName(a) == "Color3" and (b == nil or typeName(b) == "Color3"), "ColorSequence.new") end)}
M.NumberSequence = {new = checked("NumberSequence", function(a, b) assert(type(a) == "number" and (b == nil or type(b) == "number"), "NumberSequence.new") end)}
M.NumberRange = {new = checked("NumberRange", function(a, b) assert(type(a) == "number" and (b == nil or type(b) == "number"), "NumberRange.new") end)}

------------------------------------------------------------------ Enum
local priority = {First = 0, Input = 100, Camera = 200, Character = 300, Last = 2000}
local enumItems = {}
M.Enum = setmetatable({}, {__index = function(_, enumName)
	local items = API.enums[enumName]
	if not items then error("Enum." .. tostring(enumName) .. " no existe", 2) end
	enumItems[enumName] = enumItems[enumName] or {}
	return setmetatable({}, {__index = function(_, item)
		if not table.find(items, item) then error("Enum." .. enumName .. "." .. tostring(item) .. " no existe", 2) end
		local cache = enumItems[enumName]
		cache[item] = cache[item] or setmetatable({Name = item, EnumType = enumName, Value = (enumName == "RenderPriority" and priority[item]) or table.find(items, item)}, {__type = "EnumItem"})
		return cache[item]
	end})
end})

------------------------------------------------------------------ Señales y planificador
M.time = 0
local timers = {}
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(M.errors, tostring(err))
		print("ERROR en corrutina: " .. tostring(err))
	end
end
local Signal = {}
Signal.__index = Signal
function Signal.new() return setmetatable({handlers = {}, waiters = {}}, Signal) end
function Signal:Connect(fn)
	local entry = {fn = fn}
	table.insert(self.handlers, entry)
	return {Disconnect = function() entry.dead = true end, Connected = true}
end
function Signal:Wait()
	local co = coroutine.running()
	table.insert(self.waiters, co)
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, h in ipairs(table.clone(self.handlers)) do
		if not h.dead then resume(coroutine.create(h.fn), ...) end
	end
	local waiters = self.waiters
	self.waiters = {}
	for _, co in ipairs(waiters) do resume(co, ...) end
end
M.Signal = Signal

M.task = {
	spawn = function(fn, ...)
		local co = type(fn) == "thread" and fn or coroutine.create(fn)
		resume(co, ...)
		return co
	end,
	defer = function(fn, ...)
		table.insert(timers, {at = M.time, fn = fn, args = {...}})
	end,
	delay = function(t, fn, ...)
		table.insert(timers, {at = M.time + (t or 0), fn = fn, args = {...}})
	end,
	wait = function(t)
		local co = coroutine.running()
		table.insert(timers, {at = M.time + (t or 0), co = co})
		return coroutine.yield()
	end,
}

------------------------------------------------------------------ Instancias
local classCache = {}
local function classInfo(name)
	if classCache[name] then return classCache[name] end
	if not API.classes[name] then error("La clase " .. tostring(name) .. " no existe", 3) end
	local info = {props = {}, methods = {}, events = {}, chain = {}}
	local n = name
	while n do
		local c = API.classes[n]
		if not c then break end
		table.insert(info.chain, n)
		for k, v in pairs(c.props) do if info.props[k] == nil then info.props[k] = v end end
		for _, m in ipairs(c.methods) do info.methods[m] = true end
		for _, e in ipairs(c.events) do info.events[e] = true end
		n = c.extends
	end
	classCache[name] = info
	return info
end

local Inst = {}
local impl = {}
local function isInstance(v) return getmetatable(v) == Inst end
M.isInstance = isInstance

-- Valores por defecto de Roblox que importan a la lógica (el resto: cero/vacío).
local knownDefaults = {ZIndex = 1, Visible = true, Enabled = true, ScrollingEnabled = true, AutoButtonColor = true, FieldOfView = 70}
local function defaultFor(t, key)
	if knownDefaults[key] ~= nil then return knownDefaults[key] end
	if t == "number" then return 0 elseif t == "boolean" then return false elseif t == "string" then return "" end
	if t == "CFrame" then return M.CFrame.new() elseif t == "Vector3" then return v3(0, 0, 0) end
	if t == "Color3" then return color(1, 1, 1) elseif t == "UDim2" then return udim2(0, 0, 0, 0) end
	return nil
end

local function checkType(className, key, t, value)
	if value == nil then return end
	local vt = typeName(value)
	if t:match("^%(") or t:match("=>") then
		assert(type(value) == "function", className .. "." .. key .. " espera una función")
		return
	end
	local enumName = t:match("^Enum%.(%w+)")
	if enumName then
		assert(vt == "EnumItem" and value.EnumType == enumName, ("%s.%s espera Enum.%s y recibió %s"):format(className, key, enumName, vt == "EnumItem" and ("Enum." .. value.EnumType) or vt))
		return
	end
	local simple = {number = "number", boolean = "boolean", string = "string", Color3 = "Color3", Vector3 = "Vector3", Vector2 = "Vector2",
		CFrame = "CFrame", UDim2 = "UDim2", UDim = "UDim", ColorSequence = "ColorSequence", NumberSequence = "NumberSequence", NumberRange = "NumberRange"}
	local base = t:gsub(" | undefined", "")
	if simple[base] then
		assert(vt == simple[base], ("%s.%s espera %s y recibió %s"):format(className, key, base, vt))
	elseif API.classes[base] then
		assert(isInstance(value) and value:IsA(base), ("%s.%s espera una instancia %s"):format(className, key, base))
	end
end

local function new(className, props)
	local info = classInfo(className)
	local self = setmetatable({}, Inst)
	rawset(self, "__class", className)
	rawset(self, "__info", info)
	rawset(self, "__props", {Name = className})
	rawset(self, "__children", {})
	rawset(self, "__events", {})
	rawset(self, "__attrs", {})
	for k, v in pairs(props or {}) do rawget(self, "__props")[k] = v end
	return self
end
M.new = new

Inst.__index = function(self, key)
	local props = rawget(self, "__props")
	local info = rawget(self, "__info")
	if key == "ClassName" then return rawget(self, "__class") end
	if key == "Parent" then return rawget(self, "__parent") end
	local v = props[key]
	if v ~= nil then return v end
	if info.props[key] then
		local d = defaultFor(info.props[key][1], key)
		if d ~= nil then return d end
	end
	if info.events[key] then
		local ev = rawget(self, "__events")
		ev[key] = ev[key] or Signal.new()
		return ev[key]
	end
	if impl[key] then
		if not info.methods[key] then error(("%s no es un método de %s"):format(key, rawget(self, "__class")), 2) end
		return impl[key]
	end
	for _, c in ipairs(rawget(self, "__children")) do
		if c.Name == key then return c end
	end
	if info.props[key] then return nil end
	error(("%s is not a valid member of %s \"%s\""):format(tostring(key), rawget(self, "__class"), tostring(props.Name)), 2)
end

Inst.__newindex = function(self, key, value)
	local className = rawget(self, "__class")
	if key == "Parent" then
		local old = rawget(self, "__parent")
		if old then
			local list = rawget(old, "__children")
			local i = table.find(list, self)
			if i then table.remove(list, i) end
		end
		assert(value == nil or isInstance(value), "Parent debe ser una instancia")
		rawset(self, "__parent", value)
		if value then table.insert(rawget(value, "__children"), self) end
		return
	end
	local info = rawget(self, "__info")
	local p = info.props[key]
	if not p then error(("%s is not a valid member of %s"):format(tostring(key), className), 2) end
	if p[2] and not (rawget(self, "__mockWritable")) then error(("%s.%s es de sólo lectura"):format(className, key), 2) end
	checkType(className, key, p[1], value)
	if key == "Orientation" and self:IsA("BasePart") then
		local pos = self.CFrame.Position
		local r = math.rad
		rawget(self, "__props").CFrame = M.CFrame.new(pos.X, pos.Y, pos.Z) * M.CFrame.fromOrientation(r(value.X), r(value.Y), r(value.Z))
	end
	local props = rawget(self, "__props")
	local changed = props[key] ~= value
	props[key] = value
	local watchers = rawget(self, "__watch")
	if changed and watchers and watchers[key] then watchers[key]:Fire() end
end
Inst.__tostring = function(self) return rawget(self, "__props").Name end

function impl.GetPropertyChangedSignal(self, key)
	assert(rawget(self, "__info").props[key], "GetPropertyChangedSignal: propiedad inexistente " .. tostring(key))
	local watchers = rawget(self, "__watch") or {}
	rawset(self, "__watch", watchers)
	watchers[key] = watchers[key] or Signal.new()
	return watchers[key]
end
-- Cambia una propiedad de sólo lectura como lo haría el motor (p. ej. ViewportSize al girar el móvil).
function M.setEngineProperty(o, key, value)
	rawset(o, "__mockWritable", true)
	o[key] = value
	rawset(o, "__mockWritable", nil)
end
function impl.IsA(self, name)
	return table.find(rawget(self, "__info").chain, name) ~= nil
end
function impl.GetChildren(self) return table.clone(rawget(self, "__children")) end
function impl.GetDescendants(self)
	local out = {}
	local function walk(x)
		for _, c in ipairs(rawget(x, "__children")) do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(self)
	return out
end
function impl.FindFirstChild(self, name, recursive)
	for _, c in ipairs(recursive and self:GetDescendants() or rawget(self, "__children")) do
		if c.Name == name then return c end
	end
	return nil
end
function impl.WaitForChild(self, name)
	local c = self:FindFirstChild(name)
	assert(c, "WaitForChild se quedaría esperando: " .. tostring(name))
	return c
end
function impl.FindFirstChildOfClass(self, name)
	classInfo(name)
	for _, c in ipairs(rawget(self, "__children")) do if c.ClassName == name then return c end end
	return nil
end
function impl.FindFirstChildWhichIsA(self, name)
	classInfo(name)
	for _, c in ipairs(rawget(self, "__children")) do if c:IsA(name) then return c end end
	return nil
end
function impl.FindFirstAncestorWhichIsA(self, name)
	classInfo(name)
	local p = rawget(self, "__parent")
	while p do
		if p:IsA(name) then return p end
		p = rawget(p, "__parent")
	end
	return nil
end
function impl.Destroy(self)
	for _, c in ipairs(self:GetChildren()) do c:Destroy() end
	self.Parent = nil
	rawset(self, "__destroyed", true)
end
function impl.ClearAllChildren(self)
	for _, c in ipairs(self:GetChildren()) do c:Destroy() end
end
function impl.SetAttribute(self, k, v) rawget(self, "__attrs")[k] = v end
function impl.GetAttribute(self, k) return rawget(self, "__attrs")[k] end
function impl.GetPivot(self)
	if self:IsA("BasePart") then return self.CFrame end
	return self.WorldPivot
end
function impl.PivotTo(self, target)
	assert(typeName(target) == "CFrame", "PivotTo espera un CFrame")
	if self:IsA("BasePart") then
		self.CFrame = target
		return
	end
	local delta = target * self.WorldPivot:Inverse()
	for _, d in ipairs(self:GetDescendants()) do
		if d:IsA("BasePart") then d.CFrame = delta * d.CFrame end
	end
	self.WorldPivot = target
end
function impl.Emit(self, n) assert(type(n) == "number") rawset(self, "__emitted", (rawget(self, "__emitted") or 0) + n) end
function impl.SetCoreGuiEnabled(_, kind, on) assert(typeName(kind) == "EnumItem" and type(on) == "boolean") end
function impl.BindToRenderStep(_, name, prio, fn)
	assert(type(name) == "string" and type(prio) == "number" and type(fn) == "function", "BindToRenderStep")
	table.insert(M.renderSteps, fn)
end
-- Sonidos: se registran en M.sounds para comprobar cuándo suenan.
M.sounds = {}
function impl.Play(self)
	table.insert(M.sounds, {name = self.Name, id = self.SoundId, time = M.time})
	rawget(self, "__props").IsPlaying = true
end
function impl.Stop(self) rawget(self, "__props").IsPlaying = false end
M.isStudio = true
function impl.IsStudio() return M.isStudio end
-- Proyección de la cámara (pantalla de móvil apaisado de 844×390 puntos).
function impl.WorldToViewportPoint(self, world)
	local vp = self.ViewportSize
	local rel = self.CFrame:PointToObjectSpace(world)
	local depth = -rel.Z
	local th = math.tan(math.rad(self.FieldOfView) / 2)
	local aspect = vp.X / vp.Y
	local x = (rel.X / math.max(depth, 1e-3)) / (th * aspect)
	local y = (rel.Y / math.max(depth, 1e-3)) / th
	return M.Vector3.new((x + 1) / 2 * vp.X, (1 - y) / 2 * vp.Y, depth), depth > 0
end
function impl.GetService(self, name)
	local svc = self:FindFirstChild(name)
	assert(svc, "Servicio no simulado: " .. name)
	return svc
end
function impl.InvokeServer(self, ...)
	local handler = rawget(self, "__props").OnServerInvoke
	assert(handler, "OnServerInvoke no asignado")
	local n = select("#", ...)
	local args = {}
	for i = 1, n do args[i] = M.network((select(i, ...)), "argumento " .. i) end
	local raw = handler(M.localPlayer, table.unpack(args, 1, n))
	M.serverState = raw
	return M.network(raw, "respuesta")
end

-- Copia profunda con las restricciones de los RemoteFunction (sin tablas mixtas ni huecos).
function M.network(v, what)
	if type(v) ~= "table" then return v end
	if getmetatable(v) then return v end
	local n, keys, strings = #v, 0, 0
	for k in pairs(v) do
		keys += 1
		if type(k) == "string" then strings += 1 end
	end
	if n > 0 then
		assert(keys == n, "Tabla mixta o con huecos enviada por red (" .. tostring(what) .. ")")
	else
		assert(strings == keys, "Diccionario con claves no textuales enviado por red (" .. tostring(what) .. ")")
	end
	local out = {}
	for k, x in pairs(v) do out[k] = M.network(x, what) end
	return out
end

M.Instance = {new = function(className, parent)
	local o = new(className)
	if parent then o.Parent = parent end
	return o
end}

------------------------------------------------------------------ Mundo
function M.boot(sources)
	M.renderSteps = {}
	local game = new("DataModel", {Name = "Game"})
	local function service(name)
		local s = new(name, {Name = name})
		s.Parent = game
		return s
	end
	local players = service("Players")
	local rs = service("ReplicatedStorage")
	local sss = service("ServerScriptService")
	service("RunService")
	service("UserInputService")
	service("StarterGui")
	service("Lighting")
	service("SoundService")
	service("GuiService")
	M.sounds = {}
	local workspace = service("Workspace")
	local cam = new("Camera", {Name = "Camera"})
	cam.Parent = workspace
	rawget(workspace, "__props").CurrentCamera = cam
	rawget(cam, "__props").ViewportSize = M.Vector2.new(844, 390)
	local player = new("Player", {Name = "Tester"})
	player.Parent = players
	new("PlayerGui", {Name = "PlayerGui"}).Parent = player
	rawget(players, "__props").LocalPlayer = player
	M.localPlayer = player
	for _, item in ipairs(sources.modules) do
		local mod = new("ModuleScript", {Name = item.name})
		rawset(mod, "__source", item.path)
		mod.Parent = item.server and sss or rs
	end
	new("RemoteFunction", {Name = "Mostrador"}).Parent = rs

	local env = {
		game = game, workspace = workspace, Instance = M.Instance, Vector3 = M.Vector3, Vector2 = M.Vector2,
		CFrame = M.CFrame, Color3 = M.Color3, UDim = M.UDim, UDim2 = M.UDim2, Enum = M.Enum, task = M.task,
		ColorSequence = M.ColorSequence, NumberSequence = M.NumberSequence, NumberRange = M.NumberRange,
		typeof = function(v) return isInstance(v) and "Instance" or typeName(v) end,
		os = {clock = function() return M.time end, date = os.date, time = os.time},
	}
	local loaded = {}
	local function run(path, scriptInstance)
		local source = readfile(path)
		if M.sourceFilter then source = M.sourceFilter(path, source) end
		local fn = loadstring(source, path)
		local scope = setmetatable({script = scriptInstance}, {__index = function(_, k)
			if env[k] ~= nil then return env[k] end
			return _G[k]
		end})
		scope.require = function(mod)
			if loaded[mod] == nil then
				loaded[mod] = run(rawget(mod, "__source"), mod)
			end
			return loaded[mod]
		end
		setfenv(fn, scope)
		return fn()
	end
	M.game, M.run = game, run
	for _, item in ipairs(sources.scripts) do
		local sc = new(item.class, {Name = item.name})
		sc.Parent = item.server and sss or player
		M.task.spawn(function() run(item.path, sc) end)
	end
	return game
end

-- Avanza la simulación n fotogramas.
function M.frames(n, dt)
	dt = dt or 1 / 60
	local rs = M.game:GetService("RunService")
	for _ = 1, n do
		M.time += dt
		if M.onFrame then M.onFrame() end
		for _, fn in ipairs(M.renderSteps) do
			resume(coroutine.create(fn), dt)
		end
		rs.RenderStepped:Fire(dt)
		local due = {}
		for i = #timers, 1, -1 do
			if timers[i].at <= M.time then table.insert(due, 1, table.remove(timers, i)) end
		end
		for _, t in ipairs(due) do
			if t.co then resume(t.co) else resume(coroutine.create(t.fn), table.unpack(t.args)) end
		end
	end
end

------------------------------------------------------------------ Volcado para la vista previa (tests/vista_previa.py)
local function json(v)
	local t = type(v)
	if t == "nil" then return "null" end
	if t == "boolean" or t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then return "0" end
		return tostring(v)
	end
	if t == "string" then
		return '"' .. v:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
	end
	local mt = getmetatable(v)
	if mt and mt.__type == "EnumItem" then return json(v.Name) end
	if #v > 0 or next(v) == nil then
		local out = {}
		for _, x in ipairs(v) do table.insert(out, json(x)) end
		return "[" .. table.concat(out, ",") .. "]"
	end
	local out = {}
	for k, x in pairs(v) do table.insert(out, json(tostring(k)) .. ":" .. json(x)) end
	return "{" .. table.concat(out, ",") .. "}"
end
local function cfData(c) return {c.x, c.y, c.z, table.unpack(c.r)} end
local function colorData(c) return c and {c.R, c.G, c.B} or nil end
local function partData(p)
	return {size = {p.Size.X, p.Size.Y, p.Size.Z}, cf = cfData(p.CFrame), color = colorData(p.Color),
		t = math.max(p.Transparency, p.LocalTransparencyModifier), material = p.Material and p.Material.Name or "Plastic",
		shape = p:IsA("Part") and p.Shape and p.Shape.Name or "Block", name = p.Name}
end
local function udim2Data(u) return u and {u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset} or {0, 0, 0, 0} end
local guiNode
local function partsOf(root)
	local parts, lights, surfaces = {}, {}, {}
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, partData(d))
		elseif d:IsA("Light") and d.Parent and d.Parent:IsA("BasePart") then
			table.insert(lights, {class = d.ClassName, pos = cfData(d.Parent.CFrame), color = colorData(d.Color), brightness = d.Brightness, range = d.Range,
				face = d:IsA("SpotLight") or d:IsA("SurfaceLight") and d.Face and d.Face.Name or nil})
		elseif d:IsA("SurfaceGui") and d.Parent and d.Parent:IsA("BasePart") then
			table.insert(surfaces, {part = partData(d.Parent), face = d.Face and d.Face.Name or "Front", pps = d.PixelsPerStud, gui = guiNode(d)})
		end
	end
	return parts, lights, surfaces
end
guiNode = function(o)
	local n = {class = o.ClassName, name = o.Name, children = {}}
	if o:IsA("LayerCollector") then n.enabled = o.Enabled end
	if o:IsA("GuiObject") then
		n.pos, n.size = udim2Data(o.Position), udim2Data(o.Size)
		local a = rawget(o, "__props").AnchorPoint
		n.anchor = a and {a.X, a.Y} or {0, 0}
		n.bg, n.bgt, n.z, n.visible, n.rot = colorData(o.BackgroundColor3), o.BackgroundTransparency, o.ZIndex, o.Visible, o.Rotation
		n.auto = rawget(o, "__props").AutomaticSize and o.AutomaticSize.Name or "None"
		if o:IsA("TextLabel") or o:IsA("TextButton") then
			local p = rawget(o, "__props")
			n.text, n.tcolor, n.tsize, n.scaled = o.Text, colorData(o.TextColor3), o.TextSize, o.TextScaled
			n.font = p.Font and p.Font.Name or "Gotham"
			n.xalign = p.TextXAlignment and p.TextXAlignment.Name or "Center"
			n.yalign = p.TextYAlignment and p.TextYAlignment.Name or "Center"
			n.ttrans, n.rich = o.TextTransparency, o.RichText
		end
		if o:IsA("ViewportFrame") then
			local cam = o.CurrentCamera
			n.camera = cam and {cf = cfData(cam.CFrame), fov = cam.FieldOfView}
			n.parts = (partsOf(o))
			n.ambient = colorData(o.Ambient)
		end
	elseif o:IsA("UIListLayout") then
		n.horizontal = o.FillDirection and o.FillDirection.Name == "Horizontal"
		n.padding = o.Padding and {o.Padding.Scale, o.Padding.Offset} or {0, 0}
		local p = rawget(o, "__props")
		n.halign = p.HorizontalAlignment and p.HorizontalAlignment.Name or "Left"
		n.valign = p.VerticalAlignment and p.VerticalAlignment.Name or "Top"
	elseif o:IsA("UIGridLayout") then
		n.cell, n.cellpad = udim2Data(o.CellSize), udim2Data(o.CellPadding)
	elseif o:IsA("UIPadding") then
		n.pad = {o.PaddingTop.Offset, o.PaddingBottom.Offset, o.PaddingLeft.Offset, o.PaddingRight.Offset}
	elseif o:IsA("UIAspectRatioConstraint") then
		n.ratio = o.AspectRatio
	elseif o:IsA("UITextSizeConstraint") then
		n.max = o.MaxTextSize
	elseif o:IsA("UIStroke") then
		n.color, n.thickness = colorData(o.Color), o.Thickness
	elseif o:IsA("UICorner") then
		n.radius = o.CornerRadius and o.CornerRadius.Offset or 8
	end
	if o:IsA("ViewportFrame") then return n end
	for _, c in ipairs(o:GetChildren()) do
		if not c:IsA("BasePart") and not c:IsA("Model") and not c:IsA("Camera") then table.insert(n.children, guiNode(c)) end
	end
	return n
end
function M.dump(path)
	local ws = M.game.Workspace
	local parts, lights, surfaces = partsOf(ws)
	local billboards = {}
	for _, d in ipairs(ws:GetDescendants()) do
		if d:IsA("BillboardGui") and d.Enabled and d.Adornee then
			local off = d.StudsOffsetWorldSpace
			table.insert(billboards, {at = cfData(d.Adornee.CFrame), offset = {off.X, off.Y, off.Z}, size = udim2Data(d.Size), gui = guiNode(d)})
		end
	end
	local cam = ws.CurrentCamera
	local cc = M.game.Lighting:FindFirstChild("LostPairColorCorrectionEffect")
	local grade = cc and {brightness = cc.Brightness, tint = colorData(cc.TintColor)} or nil
	local data = {camera = {cf = cfData(cam.CFrame), fov = cam.FieldOfView}, parts = parts, lights = lights, surfaces = surfaces, grade = grade,
		billboards = billboards, gui = guiNode(M.localPlayer.PlayerGui.LostPair)}
	writefile(path, json(data))
end

return M

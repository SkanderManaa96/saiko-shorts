-- A small stand-in for the parts of Roblox the rig uses, so the scripts can run and be drawn without Studio.
local function class(name, index, ops)
	local mt = ops or {}
	mt.__index = index
	mt.kind = name
	return mt
end
local realTypeof = typeof
local function typeof_(v)
	local mt = type(v) == "table" and getmetatable(v)
	return mt and mt.kind or realTypeof(v)
end
local V3
local function V(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3)
end
local VM = {}
function VM.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function VM.Cross(a, b) return V(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function VM.Lerp(a, b, k) return a + (b - a) * k end
V3 = class("Vector3", function(v, k)
	if k == "Magnitude" then return math.sqrt(VM.Dot(v, v)) end
	if k == "Unit" then return v * (1 / math.sqrt(VM.Dot(v, v))) end
	return VM[k] or error("Vector3 has no " .. tostring(k))
end, {
	__add = function(a, b) return V(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end,
	__sub = function(a, b) return V(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end,
	__unm = function(a) return V(-a.X, -a.Y, -a.Z) end,
	__mul = function(a, b)
		if type(a) == "number" then a, b = b, a end
		if type(b) == "number" then return V(a.X * b, a.Y * b, a.Z * b) end
		return V(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
	end,
	__div = function(a, b) return V(a.X / b, a.Y / b, a.Z / b) end,
})
local Vector3 = { new = V }
local C
local function mk(p, r) return setmetatable({ Position = p, r = r }, C) end
local ID = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function rot(r, v) return V(r[1] * v.X + r[2] * v.Y + r[3] * v.Z, r[4] * v.X + r[5] * v.Y + r[6] * v.Z, r[7] * v.X + r[8] * v.Y + r[9] * v.Z) end
local function tr(r) return { r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9] } end
local function mm(a, b)
	local o = {}
	for i = 0, 2 do for j = 1, 3 do o[i * 3 + j] = a[i * 3 + 1] * b[j] + a[i * 3 + 2] * b[3 + j] + a[i * 3 + 3] * b[6 + j] end end
	return o
end
local CM = {}
function CM.PointToObjectSpace(c, v) return rot(tr(c.r), v - c.Position) end
function CM.Inverse(c) local t = tr(c.r) return mk(rot(t, -c.Position), t) end
C = class("CFrame", function(c, k)
	if k == "Rotation" then return mk(V(), c.r) end
	if k == "LookVector" then return rot(c.r, V(0, 0, -1)) end
	if k == "UpVector" then return rot(c.r, V(0, 1, 0)) end
	if k == "RightVector" then return rot(c.r, V(1, 0, 0)) end
	return CM[k] or error("CFrame has no " .. tostring(k))
end, {
	__mul = function(a, b)
		if typeof_(b) == "Vector3" then return a.Position + rot(a.r, b) end
		return mk(a.Position + rot(a.r, b.Position), mm(a.r, b.r))
	end,
	__add = function(a, b) return mk(a.Position + b, a.r) end,
	__sub = function(a, b) return mk(a.Position - b, a.r) end,
})
local CFrame = {}
function CFrame.lookAt(p, l)
	local z = (p - l).Unit
	local x = V(0, 1, 0):Cross(z)
	x = x.Magnitude < 1e-6 and V(1, 0, 0) or x.Unit
	local y = z:Cross(x)
	return mk(p, { x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z })
end
function CFrame.new(a, b, c)
	if a == nil then return mk(V(), ID) end
	if typeof_(a) == "Vector3" then return b and CFrame.lookAt(a, b) or mk(a, ID) end
	return mk(V(a, b, c), ID)
end
function CFrame.Angles(x, y, z)
	local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
	return mk(V(), mm(mm({ 1, 0, 0, 0, cx, -sx, 0, sx, cx }, { cy, 0, sy, 0, 1, 0, -sy, 0, cy }), { cz, -sz, 0, sz, cz, 0, 0, 0, 1 }))
end
local C3
local function rgb(r, g, b) return setmetatable({ R = r, G = g, B = b }, C3) end
C3 = class("Color3", { Lerp = function(a, b, k) return rgb(a.R + (b.R - a.R) * k, a.G + (b.G - a.G) * k, a.B + (b.B - a.B) * k) end })
local Color3 = { new = rgb, fromRGB = function(r, g, b) return rgb(r / 255, g / 255, b / 255) end }
function Color3.fromHex(h)
	h = string.gsub(h, "#", "")
	assert(#h == 6 and tonumber(h, 16), "bad colour " .. h)
	return rgb(tonumber(string.sub(h, 1, 2), 16) / 255, tonumber(string.sub(h, 3, 4), 16) / 255, tonumber(string.sub(h, 5, 6), 16) / 255)
end
local function box(name) return function(...) return setmetatable({ ... }, { kind = name }) end end
local UDim2 = { fromScale = function(x, y) return { x = x, y = y } end }
local UDim = { new = function(s) return s end }
local Vector2 = { new = function(x, y) return { X = x, Y = y } end }
local NumberRange, NumberSequence, ColorSequence = { new = box("NumberRange") }, { new = box("NumberSequence") }, { new = box("ColorSequence") }
local RaycastParams = { new = function() return {} end }
local Enum = setmetatable({}, { __index = function(t, k)
	local e = setmetatable({}, { __index = function(q, n)
		if k == "Material" then assert(string.find(" SmoothPlastic Plastic Neon Grass Asphalt Concrete WoodPlanks Wood Glass Metal Fabric Brick Sand Snow Ice Marble Slate Cobblestone Foil LeafyGrass ", " " .. n .. " "), "no material " .. n) end
		local v = { Name = n, Value = 0 }
		q[n] = v
		return v
	end })
	t[k] = e
	return e
end })
local Random = { new = function(seed) math.randomseed(seed or 1) return { NextNumber = function(_, a, b) return (a or 0) + math.random() * ((b or 1) - (a or 0)) end, NextInteger = function(_, a, b) return math.random(a, b) end } end }
-- instances
local I, IM = nil, {}
local BASE = { Part = "BasePart", WedgePart = "BasePart", PointLight = "Light", SpotLight = "Light", BloomEffect = "PostEffect", ColorCorrectionEffect = "PostEffect" }
I = class("Instance", function(o, k)
	local m = IM[k]
	if m then return m end
	local p = rawget(o, "_p")
	if p[k] ~= nil then return p[k] end
	if k == "Parent" then return nil end
	if k == "Position" and p.CFrame then return p.CFrame.Position end
	for _, c in rawget(o, "_c") do if c._p.Name == k then return c end end
	return nil
end, { __newindex = function(o, k, v)
	local p = rawget(o, "_p")
	if k == "Parent" then
		if p.Parent then local c = rawget(p.Parent, "_c") local i = table.find(c, o) if i then table.remove(c, i) end end
		if v then table.insert(rawget(v, "_c"), o) end
	elseif k == "Position" and p.CFrame then k, v = "CFrame", mk(v, p.CFrame.r)
	elseif k == "CFrame" then assert(typeof_(v) == "CFrame", "CFrame expected, got " .. typeof_(v))
	elseif k == "Size" and BASE[p.ClassName] == "BasePart" then assert(typeof_(v) == "Vector3", "Vector3 expected")
	elseif (k == "Color") and not (type(v) == "table") then error("bad Color") end
	p[k] = v
end })
local Instance = { new = function(c)
	local p = { ClassName = c, Name = c }
	if BASE[c] == "BasePart" then p.CFrame = CFrame.new() p.Size = V(4, 1, 2) p.Transparency = 0 end
	if BASE[c] == "Light" then p.Enabled = true p.Brightness = 1 end
	return setmetatable({ _p = p, _c = {}, _a = {}, _s = {} }, I)
end }
function IM.IsA(o, c) return o._p.ClassName == c or BASE[o._p.ClassName] == c end
function IM.GetChildren(o) return table.clone(o._c) end
function IM.GetDescendants(o) local out = {} local function go(x) for _, c in x._c do out[#out + 1] = c go(c) end end go(o) return out end
function IM.ClearAllChildren(o) for _, c in table.clone(o._c) do c.Parent = nil end end
function IM.FindFirstChild(o, n) for _, c in o._c do if c._p.Name == n then return c end end return nil end
IM.WaitForChild = function(o, n) return IM.FindFirstChild(o, n) or error("nothing called " .. n) end
function IM.Destroy(o) o.Parent = nil end
function IM.GetFullName(o) return (o._p.Parent and IM.GetFullName(o._p.Parent) .. "." or "") .. o._p.Name end
function IM.GetPivot(o) if o._p.CFrame then return o._p.CFrame end return IM.GetDescendants(o)[1].CFrame end
function IM.PivotTo(o, cf) local c0 = IM.GetPivot(o):Inverse() for _, p in IM.GetDescendants(o) do if IM.IsA(p, "BasePart") then p.CFrame = cf * (c0 * p.CFrame) end end end
function IM.GetAttribute(o, k) return o._a[k] end
function IM.SetAttribute(o, k, v) o._a[k] = v for _, f in o._s[k] or {} do f() end end
function IM.GetAttributeChangedSignal(o, k) return { Connect = function(_, f) o._s[k] = o._s[k] or {} table.insert(o._s[k], f) end } end
function IM.Emit() end
function IM.FindFirstChildWhichIsA_(o, k) for _, c in o._c do if c._p.ClassName == k then return c end end return nil end
local workspace, Lighting = Instance.new("Workspace"), Instance.new("Lighting")
workspace.CurrentCamera = Instance.new("Camera")
local function parts() local o = {} for _, p in IM.GetDescendants(workspace) do if IM.IsA(p, "BasePart") then o[#o + 1] = p end end return o end
-- ray against a turned box
local function hits(p, from, dir)
	local o, d = p.CFrame:PointToObjectSpace(from), rot(tr(p.CFrame.r), dir)
	local a, b = 0, 1
	for _, k in { "X", "Y", "Z" } do
		local h = p.Size[k] / 2
		if math.abs(d[k]) < 1e-9 then if math.abs(o[k]) > h then return nil end
		else local t1, t2 = (-h - o[k]) / d[k], (h - o[k]) / d[k] if t1 > t2 then t1, t2 = t2, t1 end a, b = math.max(a, t1), math.min(b, t2) if a > b then return nil end end
	end
	return a
end
IM.Raycast = function(_, from, dir, params)
	local best, bp
	for _, p in parts() do
		local skip = p._p.CanQuery == false
		for _, f in params.FilterDescendantsInstances or {} do local q = p while q do if q == f then skip = true end q = q._p.Parent end end
		if not skip then local t = hits(p, from, dir) if t and (not best or t < best) then best, bp = t, p end end
	end
	return bp and { Instance = bp }
end
IM.GetPartBoundsInRadius = function(_, pos, r)
	local o = {}
	for _, p in parts() do
		local q = p.CFrame:PointToObjectSpace(pos)
		if p._p.CanQuery ~= false and math.abs(q.X) < p.Size.X / 2 + r and math.abs(q.Y) < p.Size.Y / 2 + r and math.abs(q.Z) < p.Size.Z / 2 + r then o[#o + 1] = p end
	end
	return o
end
local stepper
local services = { Players = { GetPlayerFromCharacter = function() return nil end }, Lighting = Lighting, RunService = { BindToRenderStep = function(_, _, _, f) stepper = f end } }
local game = { GetService = function(_, n) return services[n] or error("no service " .. n) end }
local now = 0
local os = { clock = function() return now end }

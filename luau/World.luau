-- Ready-made pieces for sets, all made from plain parts. Everything lands in the set folder, so the rig can put it back after each shot.
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local W = {}
local rng = Random.new(5)

local function part(size, cf, color, o)
	o = o or {}
	o.parent = o.parent or W.X.set
	return W.X.part(size, cf, color, o)
end
W.part = part

local function model(name, parent)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or W.X.set
	return m
end

-- flat ground whose top is at height 0
function W.ground(size, color, mat)
	return part(V(size, 1, size), V(0, -0.5, 0), color or "#7ccf6b", { name = "Ground", mat = mat or "Grass" })
end

-- a road along x: length, width, z of its middle
function W.road(length, width, z)
	part(V(length, 0.1, width), V(0, 0.05, z), "#4a4d58", { name = "Ground", mat = "Asphalt" })
	for i = -length / 2 + 3, length / 2 - 3, 8 do
		part(V(3.5, 0.06, 0.4), V(i, 0.1, z), "#ffe27a", { name = "Ground" })
	end
	for _, s in { -1, 1 } do
		part(V(length, 0.35, 3), V(0, 0.17, z + s * (width / 2 + 1.5)), "#c9ccd6", { name = "Ground", mat = "Concrete" })
	end
end

-- a house whose door looks towards -z. Returns {model, windows, door}. o = {w, h, d, roof, trim, door}
function W.house(pos, wall, o)
	o = o or {}
	local m = model("House")
	local w, h, d = o.w or 16, o.h or 11, o.d or 12
	local trim = o.trim or "#ffffff"
	part(V(w, h, d), pos + V(0, h / 2, 0), wall, { parent = m, name = "Wall" })
	for _, s in { -1, 1 } do
		part(V(w + 2, 0.7, d * 0.64), CF(pos + V(0, h + d * 0.17, s * d * 0.26)) * A(s * 0.62, 0, 0), o.roof or "#9c4a42", { parent = m, name = "Roof" })
	end
	part(V(w - 0.4, d * 0.17, d * 0.5), pos + V(0, h + d * 0.08, 0), wall, { parent = m, name = "Gable" })
	local front = pos.Z - d / 2
	local door = part(V(2.8, 5.4, 0.3), V(pos.X, 2.9, front - 0.1), o.door or "#7a4a2e", { parent = m, name = "Door" })
	part(V(3.5, 5.9, 0.2), V(pos.X, 3, front - 0.02), trim, { parent = m, name = "DoorFrame" })
	part(V(0.3, 0.3, 0.3), V(pos.X + 0.95, 2.8, front - 0.35), "#ffd65a", { parent = m, shape = "Ball", name = "Knob" })
	part(V(4.5, 0.4, 2.4), V(pos.X, 0.2, front - 1.2), "#d8dae2", { parent = m, name = "Step" })
	local windows = {}
	for _, s in { -1, 1 } do
		local x = pos.X + s * w * 0.31
		part(V(3.7, 3.5, 0.2), V(x, h * 0.55, front - 0.03), trim, { parent = m, name = "Frame" })
		windows[#windows + 1] = part(V(3.1, 2.9, 0.2), V(x, h * 0.55, front - 0.12), "#ffe28a", { parent = m, name = "Window", mat = "Neon" })
		part(V(0.2, 2.9, 0.1), V(x, h * 0.55, front - 0.26), trim, { parent = m, name = "Bar" })
	end
	return { model = m, windows = windows, door = door }
end

-- switch the windows of a house on or off
function W.lights(house, on)
	for _, p in house.windows do
		p.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		p.Color = Color3.fromHex(on and "#ffe28a" or "#1b2038")
	end
end

function W.tree(pos, size, color)
	local s = size or 1
	local m = model("Tree")
	W.X.tube(1.3 * s, 6 * s, pos + V(0, 3 * s, 0), "#7a5236", { parent = m, name = "Trunk" })
	for i, q in { V(0, 8, 0), V(2, 6.8, 0.6), V(-1.9, 7, -0.5), V(0.3, 6.6, -1.9) } do
		part(V(1, 1, 1) * (i == 1 and 5.6 or 4.2) * s, pos + q * s, color or "#4fae58", { parent = m, shape = "Ball", name = "Leaves" })
	end
	return m
end

-- a street lamp. Returns {bulb, light}; W.lamp(...) then W.switch(lamp, false)
function W.lamp(pos, h)
	h = h or 11
	local m = model("StreetLamp")
	W.X.tube(0.5, h, pos + V(0, h / 2, 0), "#3a3f52", { parent = m, name = "Post" })
	local bulb = part(V(1.5, 1.5, 1.5), pos + V(0, h + 0.6, 0), "#fff0b8", { parent = m, shape = "Ball", mat = "Neon", name = "Bulb" })
	local l = Instance.new("PointLight")
	l.Range = 26
	l.Brightness = 1.6
	l.Color = Color3.fromHex("#ffdf9a")
	l.Parent = bulb
	return { model = m, bulb = bulb, light = l }
end

function W.switch(lamp, on)
	lamp.light.Enabled = on
	lamp.bulb.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
	lamp.bulb.Color = Color3.fromHex(on and "#fff0b8" or "#3a3f52")
end

-- a big moon. Move the returned part, or switch it like a window
function W.moon(pos, size)
	return part(V(1, 1, 1) * (size or 40), pos, "#fff6d8", { shape = "Ball", mat = "Neon", name = "Moon", shadow = false })
end

function W.stars(n, radius)
	for _ = 1, n or 60 do
		local a, h = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.25, 1.2)
		local r = radius or 420
		part(V(1, 1, 1) * rng:NextNumber(1, 2.4), V(math.cos(a) * math.cos(h) * r, math.sin(h) * r, math.sin(a) * math.cos(h) * r), "#ffffff", { mat = "Neon", shape = "Ball", shadow = false, name = "Star" })
	end
end

-- a room with a ceiling, open on the -z side where the camera stands. pos = middle of the floor. Far from the street, so moods do not mix
function W.room(pos, w, h, d, wall, floor)
	local m = model("Room")
	part(V(w, 1, d + 14), pos + V(0, -0.5, -7), floor or "#c98f5a", { parent = m, name = "Ground", mat = "WoodPlanks" })
	part(V(w, h, 0.6), pos + V(0, h / 2, d / 2), wall, { parent = m, name = "BackWall" })
	part(V(w, 0.6, d + 14), pos + V(0, h + 0.3, -7), "#fff6e8", { parent = m, name = "Ceiling" })
	for _, s in { -1, 1 } do
		part(V(0.6, h, d + 14), pos + V(s * w / 2, h / 2, -7), wall, { parent = m, name = "SideWall" })
	end
	part(V(w, 0.6, 0.3), pos + V(0, 0.3, d / 2 - 0.4), "#ffffff", { parent = m, name = "Skirting" })
	return m
end

function W.table(pos, w, d, color)
	local m = model("Table")
	part(V(w, 0.4, d), pos + V(0, 2.8, 0), color or "#a86b3c", { parent = m, name = "Top" })
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			part(V(0.4, 2.7, 0.4), pos + V(x * (w / 2 - 0.4), 1.35, z * (d / 2 - 0.4)), color or "#a86b3c", { parent = m, name = "Leg" })
		end
	end
	return m
end

function W.sofa(pos, color)
	local m = model("Sofa")
	part(V(7, 1.4, 3), pos + V(0, 0.9, 0), color or "#5a7fd8", { parent = m })
	part(V(7, 2.6, 0.9), pos + V(0, 2.2, 1.2), color or "#5a7fd8", { parent = m })
	for _, s in { -1, 1 } do
		part(V(0.9, 2.2, 3), pos + V(s * 3.4, 1.3, 0), color or "#5a7fd8", { parent = m })
	end
	return m
end

function W.fence(from, to, color)
	local m = model("Fence")
	local d = to - from
	local n = math.max(1, math.floor(d.Magnitude / 1.6))
	for i = 0, n do
		part(V(0.6, 3, 0.25), from + d * (i / n) + V(0, 1.5, 0), color or "#ffffff", { parent = m })
	end
	for _, y in { 1, 2.2 } do
		part(V(0.2, 0.35, d.Magnitude), CF((from + to) / 2 + V(0, y, 0), to + V(0, y, 0)), color or "#ffffff", { parent = m })
	end
	return m
end

-- a sign on two legs that looks towards -z. Returns the text label
function W.sign(pos, words, w, h, color, ink)
	local m = model("Sign")
	local b = part(V(w or 8, h or 4, 0.4), pos + V(0, (h or 4) / 2 + 2.5, 0), color or "#ffffff", { parent = m, name = "Board" })
	for _, s in { -1, 1 } do
		part(V(0.5, 3, 0.4), pos + V(s * (w or 8) * 0.35, 1.4, 0.05), "#7a5236", { parent = m, name = "Leg" })
	end
	return W.X.write(b, "Front", words, ink or "#26203a"), b
end

return W

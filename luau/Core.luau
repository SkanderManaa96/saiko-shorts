-- Saiko Shorts: the film rig. Everything runs on the client while the game plays, driven by the clock of the current shot.
-- Characters are built from plain parts with drawn faces, so nothing has to be downloaded or uploaded.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local V, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local X = { actors = {}, t = 0, S = {} }
local setFolder, tmp, shot, frozen, startedAt
local events, updates, kept, shakes, texts = {}, {}, {}, {}, {}

local function hex(c)
	return typeof(c) == "Color3" and c or Color3.fromHex(c)
end
X.hex = hex

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
X.smooth = smooth

-- 0 to 1 between two times, eased. Use it for anything that grows, slides or fades.
function X.k(t, a, b)
	return smooth((t - a) / math.max(1e-3, b - a))
end

-- ===== parts ============================================================================================================
-- X.part(size, position or CFrame, colour, {mat=, shape="Ball|Cylinder|Block|Wedge", see=0..1, shadow=false, parent=, name=})
function X.part(size, cf, color, o)
	o = o or {}
	local p = Instance.new(o.shape == "Wedge" and "WedgePart" or "Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if o.shape == "Ball" or o.shape == "Cylinder" then
		p.Shape = Enum.PartType[o.shape]
	end
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CF(cf) or cf
	p.Color = hex(color or "#ffffff")
	p.Material = Enum.Material[o.mat or "SmoothPlastic"]
	p.Transparency = o.see or 0
	p.CastShadow = o.shadow ~= false
	p.Name = o.name or "Part"
	p.Parent = o.parent or tmp
	return p
end

-- a standing cylinder: diameter, height, centre
function X.tube(d, h, pos, color, o)
	o = o or {}
	o.shape = "Cylinder"
	return X.part(V(h, d, d), CF(pos) * A(0, 0, math.pi / 2), color, o)
end

-- writing on one side of a part. X.write(part, "Front", "HELLO", "#222222")
function X.write(p, face, words, color, o)
	o = o or {}
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId[face]
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = o.sharp or 60
	g.LightInfluence = o.lit or 0.3
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(0.92, 0.86)
	l.Position = UDim2.fromScale(0.04, 0.07)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = hex(color or "#222222")
	l.Text = words
	l.Parent = g
	g.Parent = p
	return l
end

-- ===== faces ============================================================================================================
-- eyes {height, lid}, brows {tilt, lift}, mouth {kind, size}
local FACE = {
	calm = { 1, 0, 0, 0, "smile", 0.55 },
	happy = { 1, 0, 0, 0.03, "smile", 1 },
	sad = { 0.9, 0.15, 16, 0.02, "frown", 0.7 },
	angry = { 0.85, 0.25, -20, -0.05, "frown", 0.75 },
	shock = { 1.35, 0, 4, 0.1, "open", 1 },
	scared = { 1.25, 0, 14, 0.07, "open", 0.55 },
	smug = { 0.7, 0.35, -8, 0.02, "smirk", 0.8 },
	yell = { 0.8, 0.1, -16, -0.02, "open", 1.35 },
	sleep = { 0.12, 0, 0, 0, "line", 0.4 },
	bored = { 0.55, 0.3, 0, -0.02, "line", 0.7 },
}
X.FACES = FACE

local function frame(parent, x, y, w, h, color, round)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = hex(color)
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(round, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end

local function buildFace(card)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(400, 400)
	g.LightInfluence = 0.8
	g.Parent = card
	local f = { eyes = {}, brows = {} }
	for i, x in { 0.3, 0.7 } do
		local e = frame(g, x, 0.44, 0.15, 0.25, "#1b1622", 0.5)
		frame(e, 0.36, 0.27, 0.36, 0.26, "#ffffff", 0.5)
		f.eyes[i] = e
		f.brows[i] = frame(g, x, 0.25, 0.2, 0.045, "#1b1622", 0.5)
	end
	-- the smile is the lower half of a ring, the frown is the upper half
	-- never turn this frame: Roblox stops clipping inside a rotated frame
	local clip = frame(g, 0.5, 0.74, 0.44, 0.13, "#ffffff")
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	local ring = frame(clip, 0.5, 0, 0.84, 1.55, "#ffffff", 0.5)
	ring.BackgroundTransparency = 1
	local s = Instance.new("UIStroke")
	s.Thickness = 11
	s.Color = hex("#1b1622")
	s.Parent = ring
	f.clip, f.ring = clip, ring
	f.line = frame(g, 0.5, 0.74, 0.26, 0.03, "#1b1622", 0.5)
	f.open = frame(g, 0.5, 0.75, 0.2, 0.18, "#3a1420", 0.5)
	frame(f.open, 0.5, 0.78, 0.7, 0.36, "#e0637a", 0.5)
	return f
end

local function drawFace(r, name, jaw, blink)
	local q = FACE[name]
	if not q then
		error("no face called " .. tostring(name))
	end
	local f = r.face
	for i = 1, 2 do
		f.eyes[i].Size = UDim2.fromScale(0.15, 0.25 * (blink and 0.08 or q[1] * (1 - q[2])))
		f.brows[i].Rotation = (i == 1 and -1 or 1) * q[3]
		f.brows[i].Position = UDim2.fromScale(i == 1 and 0.3 or 0.7, 0.25 - q[4])
	end
	local kind, size = q[5], q[6]
	local talking = jaw > 0.05
	f.open.Visible = talking or kind == "open"
	f.open.Size = UDim2.fromScale(0.16 + 0.08 * size, talking and 0.05 + 0.17 * jaw or 0.17 * size)
	f.line.Visible = not talking and kind == "line"
	f.clip.Visible = not talking and (kind == "smile" or kind == "smirk" or kind == "frown")
	f.clip.Size = UDim2.fromScale(0.2 + 0.24 * size, 0.13)
	f.clip.Position = UDim2.fromScale(kind == "smirk" and 0.57 or 0.5, 0.74)
	f.ring.Position = UDim2.fromScale(0.5, kind == "frown" and 1 or 0)
end

-- ===== characters =======================================================================================================
-- limb: size, where it turns, where its middle is from there
local BODY = {
	Torso = { V(2, 2, 1), V(0, 2, 0), V(0, 1, 0) },
	Head = { V(1.25, 1.25, 1.25), V(0, 2, 0), V(0, 0.62, 0) },
	RA = { V(0.98, 2, 0.98), V(1.5, 1.6, 0), V(0, -0.6, 0) },
	LA = { V(0.98, 2, 0.98), V(-1.5, 1.6, 0), V(0, -0.6, 0) },
	RL = { V(0.98, 2, 0.98), V(0.5, 2, 0), V(0, -1, 0) },
	LL = { V(0.98, 2, 0.98), V(-0.5, 2, 0), V(0, -1, 0) },
}
local HAIR = {
	short = { { "Ball", V(1.46, 0.9, 1.4), V(0, 0.54, 0.17) }, { "Block", V(1.32, 0.5, 0.4), V(0, 0.2, 0.52) } },
	messy = { { "Ball", V(1.48, 0.95, 1.42), V(0, 0.54, 0.17) }, { "Ball", V(0.6, 0.5, 0.6), V(-0.42, 0.88, -0.12) }, { "Ball", V(0.6, 0.55, 0.6), V(0.06, 1, 0) }, { "Ball", V(0.6, 0.5, 0.6), V(0.46, 0.84, -0.1) }, { "Block", V(1.32, 0.6, 0.4), V(0, 0.2, 0.52) } },
	long = { { "Ball", V(1.52, 0.95, 1.44), V(0, 0.54, 0.17) }, { "Block", V(1.5, 1.9, 0.42), V(0, -0.35, 0.62) }, { "Block", V(0.26, 1.4, 0.7), V(-0.72, -0.15, 0.3) }, { "Block", V(0.26, 1.4, 0.7), V(0.72, -0.15, 0.3) } },
	bun = { { "Ball", V(1.48, 0.92, 1.42), V(0, 0.54, 0.17) }, { "Ball", V(0.8, 0.8, 0.8), V(0, 1.15, 0.3) }, { "Block", V(1.32, 0.5, 0.4), V(0, 0.2, 0.52) } },
	afro = { { "Ball", V(2.2, 1.9, 2), V(0, 0.72, 0.42) } },
	none = {},
}
local WEAR = {
	cap = function(c) return { { "Head", "Ball", V(1.56, 1, 1.5), V(0, 0.62, 0.14), c }, { "Head", "Block", V(1.2, 0.12, 0.75), V(0, 0.62, -0.8), c } } end,
	crown = function(c)
		local o = { { "Head", "Tube", V(0.4, 1.4, 1.4), V(0, 0.85, 0), c } }
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			o[#o + 1] = { "Head", "Block", V(0.26, 0.42, 0.26), V(math.cos(a) * 0.58, 1.2, math.sin(a) * 0.58), c }
		end
		return o
	end,
	glasses = function(c)
		local o = { { "Head", "Block", V(0.14, 0.06, 0.06), V(0, 0.2, -0.74), c } }
		for _, x in { -0.27, 0.27 } do
			for _, y in { -0.06, 0.36 } do
				o[#o + 1] = { "Head", "Block", V(0.44, 0.05, 0.06), V(x, y, -0.74), c }
			end
			for _, z in { -0.2, 0.2 } do
				o[#o + 1] = { "Head", "Block", V(0.05, 0.42, 0.06), V(x + z, 0.15, -0.74), c }
			end
		end
		return o
	end,
	backpack = function(c) return { { "Torso", "Block", V(1.4, 1.6, 0.7), V(0, 0.1, 0.85), c }, { "Torso", "Block", V(1, 0.6, 0.25), V(0, -0.25, 1.25), c } } end,
	apron = function(c) return { { "Torso", "Block", V(1.5, 1.7, 0.1), V(0, -0.15, -0.54), c } } end,
	tie = function(c) return { { "Torso", "Block", V(0.32, 1.2, 0.1), V(0, 0.3, -0.54), c } } end,
	scarf = function(c) return { { "Torso", "Block", V(1.6, 0.4, 1.3), V(0, 0.95, 0), c } } end,
	skirt = function(c) return { { "Torso", "Block", V(2.2, 0.9, 1.3), V(0, -1.2, 0), c } } end,
}
X.HAIR, X.WEAR = HAIR, WEAR

-- spec = {skin="#..", top="#..", pants="#..", hair="messy", hairColor="#..", size=1, wear={cap="#.."}}
function X.actor(id, spec)
	local s = spec.size or 1
	local m = Instance.new("Model")
	m.Name = id
	m.Parent = workspace
	local r = { id = id, s = s, m = m, spec = spec, limbs = {}, extra = {}, jaw = 0 }
	local color = { Torso = spec.top or "#4d8dff", Head = spec.skin or "#f2c49b", RA = spec.sleeves or spec.top or "#4d8dff", LA = spec.sleeves or spec.top or "#4d8dff", RL = spec.pants or "#2f3650", LL = spec.pants or "#2f3650" }
	for n, b in BODY do
		local p = X.part(b[1] * s, V(0, -300, 0), color[n], { parent = m, name = n })
		if n == "Head" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Head
			mesh.Scale = V(1.05, 1.05, 1.05)
			mesh.Parent = p
		end
		r.limbs[n] = p
	end
	local function stick(limb, shape, size, off, c)
		local o = { parent = m, name = "Extra" }
		local turn = CF()
		if shape == "Tube" then
			o.shape = "Cylinder"
			turn = A(0, 0, math.pi / 2)
		end
		local p = X.part(size * s, V(0, -300, 0), c, o)
		if shape == "Ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		r.extra[#r.extra + 1] = { p, limb, CF(off * s) * turn }
		return p
	end
	r.stick = stick
	local hair = HAIR[spec.hair or "short"]
	if not hair then
		error(id .. ": no hair called " .. tostring(spec.hair))
	end
	for _, h in hair do
		stick("Head", h[1], h[2], h[3], spec.hairColor or "#3a2618")
	end
	for w, c in spec.wear or {} do
		if not WEAR[w] then
			error(id .. ": nothing to wear called " .. tostring(w))
		end
		for _, q in WEAR[w](c) do
			stick(q[1], q[2], q[3], q[4], q[5])
		end
	end
	for _, x in { "RA", "LA" } do
		stick(x, "Block", V(1, 0.5, 1), V(0, -0.77, 0), spec.skin or "#f2c49b")
	end
	for _, x in { "RL", "LL" } do
		stick(x, "Block", V(1.02, 0.4, 1.16), V(0, -0.81, -0.07), spec.shoes or "#f4f4f4")
	end
	local card = stick("Head", "Block", V(1.12, 1.12, 0.02), V(0, 0.02, -0.68), "#ffffff")
	card.Transparency = 1
	card.CanQuery = false
	card.CastShadow = false
	r.face = buildFace(card)
	r.seed = #id * 1.7 + string.byte(id, 1) * 0.31
	X.actors[id] = r
	return r
end

local function who(id)
	return X.actors[id] or error("no actor called " .. tostring(id))
end

-- every value of a character is a list of timed keys, so any moment can be shown alone
local function clear(r)
	r.on, r.path, r.poses, r.faces, r.turns, r.talk, r.lean = false, {}, {}, { { 0, "calm" } }, {}, {}, nil
	r.stops = {}
end

-- X.put("me", V(0,0,0), V(0,0,-10)): stand here (feet), look there
function X.put(id, pos, look)
	local r = who(id)
	r.on = true
	r.pos = pos
	r.yaw = math.atan2(-(look.X - pos.X), -(look.Z - pos.Z))
	return r
end

-- X.walk("me", V(10,0,0), 0.2, 1.5, "run"): go there between two times. Kinds: walk, run, slide, hop
function X.walk(id, to, a, b, kind)
	local r = who(id)
	r.path[#r.path + 1] = { a, b, to, kind or "walk" }
end

-- X.turn("me", V(0,0,10), 0.5, 0.25): turn to look at a place
function X.turn(id, look, a, d)
	local r = who(id)
	r.turns[#r.turns + 1] = { a or 0, d or 0.2, look }
end

function X.face(id, name, t)
	if not FACE[name] then
		error("no face called " .. tostring(name))
	end
	local r = who(id)
	r.faces[#r.faces + 1] = { t or 0, name }
	table.sort(r.faces, function(p, q) return p[1] < q[1] end)
end

-- Joints in degrees. RA LA RL LL = {forward, out}; H (head) and W (waist) = {down or forward, turn, tilt}
X.POSE = {
	rest = { RA = { 0, 4 }, LA = { 0, 4 }, RL = { 0, 0 }, LL = { 0, 0 }, H = { 0, 0, 0 }, W = { 0, 0, 0 } },
	cheer = { RA = { 165, 14 }, LA = { 165, 14 }, H = { -10, 0, 0 } },
	wave = { RA = { 165, 22 } },
	point = { RA = { 88, 0 } },
	hold = { RA = { 72, -6 }, LA = { 72, -6 } },
	lift = { RA = { 172, 2 }, LA = { 172, 2 }, H = { -12, 0, 0 } },
	push = { RA = { 88, -2 }, LA = { 88, -2 }, W = { 16, 0, 0 } },
	hips = { RA = { -12, 34 }, LA = { -12, 34 } },
	clap = { RA = { 86, -24 }, LA = { 86, -24 } },
	think = { RA = { 128, -22 }, H = { 6, 8, 6 } },
	shrug = { RA = { 34, 40 }, LA = { 34, 40 }, H = { 0, 0, 12 } },
	sad = { H = { 26, 0, 0 }, W = { 8, 0, 0 } },
	back = { RA = { 40, 34 }, LA = { 40, 34 }, W = { -14, 0, 0 }, H = { -6, 0, 0 } },
	sit = { RL = { 88, 4 }, LL = { 88, 4 }, RA = { 30, 2 }, LA = { 30, 2 } },
	lie = { RA = { 0, 8 }, LA = { 0, 8 } },
	cover = { RA = { 140, -26 }, LA = { 140, -26 }, H = { 14, 0, 0 } },
}
-- X.pose("me", "wave", 0.3) or X.pose("me", {RA={90,0}}, 0.3, 0.2): change to a pose at a time, over so many seconds
function X.pose(id, pose, t, d)
	local q = type(pose) == "string" and X.POSE[pose] or pose
	if not q then
		error("no pose called " .. tostring(pose))
	end
	local r = who(id)
	r.poses[#r.poses + 1] = { t or 0, d or 0.18, q }
	table.sort(r.poses, function(p, z) return p[1] < z[1] end)
end

-- move or tip the whole body: fn(t) gives an extra CFrame
function X.body(id, fn)
	who(id).lean = fn
end

-- the mouth moves by itself while this character's lines are spoken; this is for extra talking
function X.talk(id, a, b)
	local r = who(id)
	r.talk[#r.talk + 1] = { a, b }
end

-- X.freeze("mom", 0.8, 2): stops like a statue, in the middle of a step or a word; at the second time everything goes on from there
function X.freeze(id, a, b)
	local r = who(id)
	r.stops[#r.stops + 1] = { a or 0, b or math.huge }
end

local function state(r, t)
	local pos, yaw, kind, speed = r.pos, r.yaw, nil, 0
	for _, q in r.path do
		if t >= q[1] then
			local from = pos
			local d = (q[3] - from) * V(1, 0, 1)
			local k = math.clamp((t - q[1]) / math.max(1e-3, q[2] - q[1]), 0, 1)
			if q[4] == "slide" then
				k = smooth(k)
			elseif d.Magnitude > 0.05 then
				yaw = math.atan2(-d.X, -d.Z)
			end
			pos = from:Lerp(q[3], k)
			if t < q[2] then
				kind, speed = q[4], d.Magnitude / math.max(1e-3, q[2] - q[1])
			end
		end
	end
	for _, q in r.turns do
		if t >= q[1] then
			local goal = math.atan2(-(q[3].X - pos.X), -(q[3].Z - pos.Z))
			local diff = (goal - yaw + math.pi) % (2 * math.pi) - math.pi
			yaw += diff * smooth((t - q[1]) / math.max(1e-3, q[2]))
		end
	end
	local j = {}
	for n, q in X.POSE.rest do
		j[n] = { q[1], q[2], q[3] or 0 }
	end
	for _, p in r.poses do
		if t >= p[1] then
			-- a pose at the very start is simply how the shot begins
			local k = p[1] <= 0 and 1 or smooth((t - p[1]) / math.max(1e-3, p[2]))
			for n, rest in X.POSE.rest do
				local goal = p[3][n] or rest
				for i = 1, 3 do
					j[n][i] += ((goal[i] or 0) - j[n][i]) * k
				end
			end
		end
	end
	local lift = 0
	if kind == "walk" or kind == "run" or kind == "hop" then
		local run = kind == "run"
		local w = t * math.clamp(speed * (run and 0.9 or 1.15), 6, 20)
		local sw = math.sin(w) * (run and 52 or 34)
		if kind == "hop" then
			lift = math.abs(math.sin(t * 9)) * 1.1
		else
			j.RL[1] += sw
			j.LL[1] -= sw
			j.RA[1] -= sw * (run and 1.1 or 0.8)
			j.LA[1] += sw * (run and 1.1 or 0.8)
			lift = math.abs(math.cos(w)) * 0.12
		end
		if run then
			j.W[1] += 10
		end
	else
		local b = math.sin(t * 2.4 + r.seed)
		j.RA[2] += b * 1.6
		j.LA[2] += b * 1.6
		j.H[1] += math.sin(t * 1.7 + r.seed) * 1.5
	end
	return pos + V(0, lift, 0), yaw, j
end

local function pose(r, t)
	if not r.on then
		for _, p in r.limbs do
			p.CFrame = CF(0, -300, 0)
		end
		for _, q in r.extra do
			q[1].CFrame = CF(0, -300, 0)
		end
		return
	end
	local lost = 0
	for _, q in r.stops do
		if t > q[1] then
			lost += math.min(t, q[2]) - q[1]
		end
	end
	t -= lost
	local pos, yaw, j = state(r, t)
	local s = r.s
	local root = CF(pos) * A(0, yaw, 0)
	if r.lean then
		root = root * r.lean(t)
	end
	r.root = root
	local W, H = j.W, j.H
	local jaw = 0
	for _, q in r.talk do
		if t >= q[1] and t <= q[2] then
			jaw = 0.3 + 0.7 * math.abs(math.sin(t * 19) * math.cos(t * 7.3))
		end
	end
	local function limb(n, base, turn)
		local b = BODY[n]
		local cf = base * CF(b[2] * s) * turn
		r.limbs[n].CFrame = cf * CF(b[3] * s)
		return cf
	end
	local chest = limb("Torso", root, A(rad(-W[1]), rad(-W[2]), rad(W[3])))
	limb("Head", chest, A(rad(-H[1]), rad(-H[2]), rad(H[3])))
	limb("RA", chest, A(rad(j.RA[1]), 0, rad(j.RA[2])))
	limb("LA", chest, A(rad(j.LA[1]), 0, rad(-j.LA[2])))
	limb("RL", root, A(rad(j.RL[1]), 0, rad(j.RL[2])))
	limb("LL", root, A(rad(j.LL[1]), 0, rad(-j.LL[2])))
	for _, q in r.extra do
		q[1].CFrame = r.limbs[q[2]].CFrame * q[3]
	end
	local name = "calm"
	for _, q in r.faces do
		if t >= q[1] then
			name = q[2]
		end
	end
	drawFace(r, name, jaw, (t + r.seed) % 3.3 < 0.1 and name ~= "shock")
end

function X.head(id)
	return who(id).limbs.Head.Position
end

-- keep a thing in a hand: X.hold("me", part or model, CFrame offset, "RA" or "LA")
function X.hold(id, thing, off, hand)
	X.up(function()
		local cf = who(id).limbs[hand or "RA"].CFrame * CF(0, -1.05 * who(id).s, 0) * (off or CF())
		if thing:IsA("Model") then
			thing:PivotTo(cf)
		else
			thing.CFrame = cf
		end
	end)
end

-- ===== the shot clock ===================================================================================================
function X.at(t, fn)
	events[#events + 1] = { t, fn }
end

function X.up(fn)
	updates[#updates + 1] = fn
end

-- seconds into this shot when a word is spoken: X.w("cake") or X.w("cake", 2)
function X.w(word, n)
	local want = string.lower(word):gsub("[^%w']", "")
	local left = n or 1
	for _, q in shot.time and shot.time.words or {} do
		if q[1] == want then
			left -= 1
			if left == 0 then
				return q[2]
			end
		end
	end
	error('"' .. word .. '" is not spoken in shot ' .. shot.id)
end

function X.length()
	return shot.time and shot.time.dur or 3
end

-- ===== effects ==========================================================================================================
function X.shake(t, d, power)
	shakes[#shakes + 1] = { t, d or 0.35, power or 0.3 }
end

-- X.puff(V(0,3,0), 0.5, "smoke" or "sparkle", "#ffffff", 20, size)
function X.puff(pos, t, kind, color, n, size)
	local p = X.part(V(1, 1, 1), pos, "#ffffff", { see = 1, shadow = false })
	p.CanQuery = false
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Texture = kind == "smoke" and "rbxasset://textures/particles/smoke_main.dds" or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(hex(color or "#ffffff"))
	e.Size = NumberSequence.new(size or 1.2, kind == "smoke" and (size or 1.2) * 1.8 or 0.2)
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(4, 10)
	e.SpreadAngle = Vector2.new(180, 180)
	e.LightEmission = kind == "smoke" and 0 or 0.7
	e.Parent = p
	X.at(t, function()
		e:Emit(n or 18)
	end)
	return e
end

-- throw a part or model from where it is to p1, h studs high in the middle
function X.throw(thing, p1, a, b, h, spin)
	local model = thing:IsA("Model")
	local c0 = model and thing:GetPivot() or thing.CFrame
	X.up(function(t)
		if t >= a then
			local k = math.clamp((t - a) / (b - a), 0, 1)
			local s = (spin or V(4, 2, 0)) * k
			local cf = CF(c0.Position:Lerp(p1, k) + V(0, 4 * (h or 5) * k * (1 - k), 0)) * c0.Rotation * A(s.X, s.Y, s.Z)
			if model then
				thing:PivotTo(cf)
			else
				thing.CFrame = cf
			end
		end
	end)
end

function X.light(pos, range, power, color)
	local p = X.part(V(0.2, 0.2, 0.2), pos, "#ffffff", { see = 1, shadow = false })
	p.CanQuery = false
	local l = Instance.new("PointLight")
	l.Range = range or 20
	l.Brightness = power or 2
	l.Color = hex(color or "#ffe2b0")
	l.Parent = p
	return l
end

-- floating words in the world. Turned, because the camera lies on its side while filming
function X.label(pos, words, color, size)
	local p = X.part(V(0.1, 0.1, 0.1), pos, "#ffffff", { see = 1, shadow = false })
	p.CanQuery = false
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(size or 6, size or 6)
	g.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	l.Size = UDim2.fromScale(1, 0.3)
	l.Rotation = 90
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = hex(color or "#ffffff")
	l.Text = words
	local s = Instance.new("UIStroke")
	s.Thickness = 4
	s.Color = hex("#1a1230")
	s.Parent = l
	l.Parent = g
	g.Parent = p
	return l
end

-- ===== light moods ======================================================================================================
-- clock, sun, ambient, outdoor, exposure, tint, saturation, contrast, haze, haze colour
local MOOD = {
	day = { 14, 2.6, "#7f8590", "#8f96a4", 0, "#ffffff", 0.08, 0.05, 0.22, "#cfe4ff" },
	sunset = { 17.4, 2.6, "#7a5f66", "#9a7a80", 0.05, "#fff0dc", 0.12, 0.06, 0.34, "#ffb27a" },
	night = { 0, 1, "#3b4468", "#4a5580", 0.25, "#e6ecff", 0.05, 0.05, 0.25, "#1c2550" },
	dark = { 0, 0.3, "#1c2138", "#1c2138", 0.05, "#dfe6ff", -0.1, 0.08, 0.2, "#0c1024" },
	indoor = { 14, 1.2, "#a39a90", "#a39a90", 0.05, "#fffaf0", 0.06, 0.04, 0.1, "#ffffff" },
	spooky = { 0, 0.8, "#33553f", "#33553f", 0.15, "#dcffe6", -0.05, 0.1, 0.45, "#1d3a2a" },
}
X.MOODS = MOOD
local atmosphere, grade, bloom
local function lightUp()
	for _, e in Lighting:GetDescendants() do
		if e:IsA("PostEffect") then
			e.Enabled = false
		elseif e:IsA("Atmosphere") then
			e.Parent = nil
		end
	end
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Parent = Lighting
	grade = Instance.new("ColorCorrectionEffect")
	grade.Parent = Lighting
	bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 22
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	Lighting.GlobalShadows = true
end

-- X.mood("night") or a blend: X.mood("day", "night", 0.5)
function X.mood(a, b, k)
	local p, q = MOOD[a], MOOD[b or a]
	if not p or not q then
		error("no mood called " .. tostring(p and b or a))
	end
	k = k or 0
	local function n(i)
		return p[i] + (q[i] - p[i]) * k
	end
	local function c(i)
		return hex(p[i]):Lerp(hex(q[i]), k)
	end
	Lighting.ClockTime = n(1)
	Lighting.Brightness = n(2)
	Lighting.Ambient = c(3)
	Lighting.OutdoorAmbient = c(4)
	Lighting.ExposureCompensation = n(5)
	grade.TintColor = c(6)
	grade.Saturation = n(7)
	grade.Contrast = n(8)
	atmosphere.Density = n(9)
	atmosphere.Color = c(10)
	atmosphere.Decay = c(10)
end

function X.moodTo(a, b, t0, t1)
	X.up(function(t)
		X.mood(a, b, X.k(t, t0, t1))
	end)
end

-- ===== running a shot ===================================================================================================
local function remember()
	for _, p in setFolder:GetDescendants() do
		if p:IsA("BasePart") then
			kept[p] = { p.CFrame, p.Color, p.Material, p.Transparency, p.Size }
		elseif p:IsA("Light") then
			kept[p] = { p.Enabled, p.Brightness }
		elseif p:IsA("TextLabel") then
			texts[p] = p.Text
		end
	end
end

local function reset()
	events, updates, shakes = {}, {}, {}
	tmp:ClearAllChildren()
	for p, q in kept do
		if p:IsA("Light") then
			p.Enabled, p.Brightness = q[1], q[2]
		else
			p.Size, p.CFrame, p.Color, p.Material, p.Transparency = q[5], q[1], q[2], q[3], q[4]
		end
	end
	for l, s in texts do
		l.Text = s
	end
	for _, r in X.actors do
		clear(r)
	end
	X.mood("day")
end

-- camera keys: {time or word or "end", from, to, field of view}
local function when(q)
	if type(q) == "number" then
		return q
	end
	return q == "end" and X.length() or X.w(q)
end

local function camera(t)
	local k = shot.keys
	local a, b = k[1], k[#k]
	for i = 1, #k - 1 do
		if t >= k[i][1] then
			a, b = k[i], k[i + 1]
		end
	end
	if t <= k[1][1] then
		b = a
	end
	local e = math.clamp((t - a[1]) / math.max(1e-3, b[1] - a[1]), 0, 1)
	if not shot.steady then
		e = smooth(e)
	end
	local from, to = a[2]:Lerp(b[2], e), a[3]:Lerp(b[3], e)
	for _, q in shakes do
		if t >= q[1] and t < q[1] + q[2] then
			from += V(math.sin(t * 71), math.sin(t * 83), math.sin(t * 61)) * q[3] * (1 - (t - q[1]) / q[2])
		end
	end
	return CFrame.lookAt(from, to), a[4] + (b[4] - a[4]) * e
end

local function step(t)
	X.t = t
	while events[1] and events[1][1] <= t do
		table.remove(events, 1)[2]()
	end
	for _, r in X.actors do
		pose(r, t)
	end
	for _, u in updates do
		u(t)
	end
end

function X.begin(s, time)
	shot = s
	s.time = time
	reset()
	startedAt, frozen = nil, nil
	s.play(X, X.S)
	s.keys = {}
	for i, k in s.cam do
		s.keys[i] = { when(k[1]), k[2], k[3], k[4] or 45 }
	end
	for _, q in time and time.say or {} do
		if X.actors[q[1]] then
			X.talk(q[1], q[2], q[3])
		end
	end
	table.sort(events, function(a, b) return a[1] < b[1] end)
	step(0)
end

function X.roll(at)
	startedAt, frozen = os.clock(), at
end

-- ===== the camera check: is every named character in the picture and not hidden? =========================================
function X.check(s, time)
	local out, seen = {}, {}
	local function say(m, t)
		local kind = m:gsub("%b()", "")
		if not seen[kind] then
			seen[kind] = true
			out[#out + 1] = string.format("%s at %.1f s: %s", s.id, t, m)
		end
	end
	X.begin(s, time)
	local d = X.length()
	local look = RaycastParams.new()
	look.FilterType = Enum.RaycastFilterType.Exclude
	for i = 0, 8 do
		local t = d * i / 8
		step(t)
		local cam, fov = camera(t)
		local tanW = math.tan(rad(fov) / 2)
		for _, p in workspace:GetPartBoundsInRadius(cam.Position, 0.4) do
			if p.Transparency < 0.9 and p.Name ~= "Ground" then
				say("the camera is inside " .. p:GetFullName(), t)
			end
		end
		for _, id in s.who or {} do
			local r = who(id)
			local h = cam:PointToObjectSpace(r.limbs.Head.Position)
			if not r.on then
				say(id .. " was never placed (X.put)", t)
			elseif h.Z > -0.5 then
				say(id .. " is behind the camera", t)
			else
				-- the picture is 9 wide and 16 high; the field of view is measured across its width
				local x, y = h.X / (-h.Z * tanW), h.Y / (-h.Z * tanW * 16 / 9)
				if math.abs(x) > 0.9 or math.abs(y) > 0.94 then
					say(string.format("%s is out of the picture (%.1f, %.1f)", id, x, y), t)
				elseif y < -0.36 then
					say(id .. "'s head is behind the captions", t)
				end
				local size = 1.3 * r.s / (-h.Z * tanW * 2 * 16 / 9)
				if size < 0.035 and not s.wide then
					say(string.format("%s is tiny (head %.0f%% of the height)", id, size * 100), t)
				end
				local to = r.limbs.Head.Position - cam.Position
				look.FilterDescendantsInstances = { r.m }
				local hit = workspace:Raycast(cam.Position, to * 0.96, look)
				if hit and hit.Instance.Transparency < 0.9 then
					say(id .. "'s face is hidden by " .. hit.Instance:GetFullName(), t)
				end
			end
		end
	end
	return out
end

function X.start(folder, sets, cast)
	setFolder = Instance.new("Folder")
	setFolder.Name = "SaikoSet"
	setFolder.Parent = workspace
	tmp = Instance.new("Folder")
	tmp.Name = "SaikoTemp"
	tmp.Parent = workspace
	X.set = setFolder
	lightUp()
	local W = require(folder:WaitForChild("World"))
	W.X = X
	X.S = sets(X, W, setFolder) or {}
	-- while filming, everything else in the place is hidden on this screen only (a new place has a baseplate that would flicker through)
	if not X.keepWorld then
		for _, o in workspace:GetChildren() do
			local mine = o == setFolder or o == tmp or o:IsA("Terrain") or o:IsA("Camera")
			if not mine and not game:GetService("Players"):GetPlayerFromCharacter(o) then
				o.Parent = nil
			end
		end
	end
	for id, spec in cast do
		clear(X.actor(id, spec))
	end
	remember()
	local cam = workspace.CurrentCamera
	RunService:BindToRenderStep("SaikoShorts", Enum.RenderPriority.Camera.Value + 10, function()
		if not shot or not shot.keys then
			return
		end
		local t = startedAt and os.clock() - startedAt or 0
		if frozen then
			t = math.min(t, frozen)
		end
		step(t)
		local cf, fov = camera(t)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = fov
		-- the picture is filmed lying on its side, so a wide Studio window gives a tall video
		cam.CFrame = cf * A(0, 0, rad(90))
	end)
end

return X

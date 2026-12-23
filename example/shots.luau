-- One entry for every shot in story.json. cam = { {time, from, look at, field of view}, ... }; "end" is the last moment of the shot.
-- who = the people whose faces must be seen (film.py check tests it). X.w("light") = the second when "light" is spoken in the shot.
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local K = V(1000, 0, 0)

local function crumbs(X, r)
	for _, q in { { -0.36, -0.28 }, { 0.32, -0.34 }, { 0.05, -0.45 } } do
		local p = X.part(V(0.09, 0.08, 0.06), V(0, 0, 0), "#fff4e0", { shape = "Ball" })
		p.CanQuery = false
		X.up(function()
			p.CFrame = r.limbs.Head.CFrame * CF(q[1] * r.s, q[2] * r.s, -0.7 * r.s)
		end)
	end
end

local function switches(X, S)
	S.dark = function(i)
		local l, h = S.lamps[i], S.houses[i]
		if l then
			l.light.Enabled = false
			l.bulb.Material = Enum.Material.SmoothPlastic
			l.bulb.Color = X.hex("#3a3f52")
		end
		for _, w in h and h.windows or {} do
			w.Material = Enum.Material.SmoothPlastic
			w.Color = X.hex("#1b2038")
		end
	end
	S.lampOff = function(i)
		local l = S.lamps[i]
		l.light.Enabled = false
		l.bulb.Material = Enum.Material.SmoothPlastic
		l.bulb.Color = X.hex("#3a3f52")
	end
end

local function kitchen(X, S, lit)
	switches(X, S)
	X.mood(lit and "indoor" or "dark")
	X.light(K + V(0, 11, -5), 34, lit and 1.2 or 0.9, lit and "#ffe9c8" or "#8fa4ff")
	if not lit then
		S.bulb.Material = Enum.Material.SmoothPlastic
		S.bulb.Color = X.hex("#3a3f52")
	end
end

return {
	{
		id = "a1", wide = true, who = { "me" },
		cam = { { 0, V(5, 4.6, -13), V(4, 5.6, 0), 56 }, { "end", V(2.8, 4.2, -10), V(2.6, 5.2, 0), 52 } },
		play = function(X, S)
			switches(X, S)
			X.mood("night")
			local r = X.put("me", V(1.8, 0.35, -2.6), V(4, 0, -14))
			crumbs(X, r)
			X.face("me", "happy")
			X.pose("me", "shrug", X.w("lie"))
			X.at(X.w("light"), function()
				S.dark(3)
			end)
			X.face("me", "shock", X.w("light"))
		end,
	},
	{
		id = "a2", who = { "me" },
		cam = { { 0, V(-1.6, 3.8, -8), V(-1, 3.4, -0.6), 40 }, { "end", V(-1.4, 3.8, -6.6), V(-1, 3.5, -0.6), 38 } },
		play = function(X, S)
			switches(X, S)
			X.mood("night")
			X.light(V(-2, 6, -6), 16, 1.2)
			crumbs(X, X.put("me", V(-1, 0.35, -0.6), V(-1.5, 0, -14)))
			X.face("me", "smug")
			X.pose("me", "hips", 0)
		end,
	},
	{
		id = "b1", who = { "mom", "me" },
		cam = { { 0, K + V(-1, 6, -15), K + V(0, 4.4, 0), 46 }, { "end", K + V(-0.5, 5.8, -12.6), K + V(0, 4.4, 0), 44 } },
		play = function(X, S)
			kitchen(X, S, true)
			X.put("mom", K + V(-2.3, 0, -1.6), K + V(1.5, 0, -7))
			crumbs(X, X.put("me", K + V(2.2, 0, -2.2), K + V(-1, 0, -8)))
			X.face("mom", "angry")
			X.pose("mom", { RA = { 82, -4 }, LA = { -10, 30 } }, 0)
			X.hold("mom", X.part(V(0.2, 2.2, 2.2), V(0, 0, 0), "#ffffff", { shape = "Cylinder" }), CF(0, -0.3, -0.3) * A(math.rad(90), 0, math.rad(90)))
			X.face("me", "scared")
			X.turn("me", K + V(-2.3, 0, -5), X.w("whole"), 0.2)
		end,
	},
	{
		id = "b2", who = { "me" },
		cam = { { 0, K + V(1.7, 4.2, -8.2), K + V(2.2, 3.6, -2.2), 36 }, { "end", K + V(1.9, 4, -6.8), K + V(2.2, 3.7, -2.2), 34 } },
		play = function(X, S)
			kitchen(X, S, true)
			crumbs(X, X.put("me", K + V(2.2, 0, -2.2), K + V(1.8, 0, -9)))
			X.face("me", "smug")
			X.pose("me", "shrug", 0.05)
		end,
	},
	{
		id = "a3", wide = true, who = {},
		cam = { { 0, V(4, 6, -12), V(11, 9.5, 1), 52 }, { "end", V(5, 6.5, -10), V(11, 10, 1), 48 } },
		play = function(X, S)
			switches(X, S)
			X.mood("night")
			X.at(0.2, function()
				S.lampOff(3)
			end)
		end,
	},
	{
		id = "b2x", who = { "me" },
		cam = { { 0, K + V(1, 5, -11), K + V(0.6, 4.2, -2), 42 }, { "end", K + V(1, 4.9, -9.8), K + V(0.6, 4.2, -2), 40 } },
		play = function(X, S)
			kitchen(X, S, true)
			X.put("mom", K + V(-1.6, 0, -1.6), K + V(-9, 0, 2))
			X.face("mom", "bored")
			X.pose("mom", "hips", 0)
			crumbs(X, X.put("me", K + V(2.2, 0, -2.2), K + V(1.4, 0, -9)))
			X.face("me", "scared")
			X.face("me", "smug", 0.45)
			X.pose("me", { RA = { 150, -24 } }, 0.35)
		end,
	},
	{
		id = "b3", who = { "mom" },
		cam = { { 0, K + V(2.6, 5.2, -9), K + V(-1.2, 4.8, -1.6), 42 }, { "end", K + V(2.2, 5.2, -7.6), K + V(-1.2, 4.9, -1.6), 40 } },
		play = function(X, S)
			kitchen(X, S, true)
			X.put("mom", K + V(-1.2, 0, -1.6), K + V(1.8, 0, -7))
			X.face("mom", "smug")
			X.pose("mom", { RA = { 86, 0 }, LA = { -12, 34 }, W = { 14, 0, 0 } }, X.w("face") - 0.25)
		end,
	},
	{
		id = "b4", who = { "me" },
		cam = { { 0, K + V(2, 3.9, -7), K + V(2.2, 3.6, -2.2), 38 }, { "end", K + V(2.1, 3.8, -5.6), K + V(2.2, 3.7, -2.2), 36 } },
		play = function(X, S)
			kitchen(X, S, true)
			crumbs(X, X.put("me", K + V(2.2, 0, -2.2), K + V(2.1, 0, -9)))
			X.face("me", "scared")
			X.pose("me", { RA = { 0, 16 }, LA = { 0, 16 }, H = { 0, 14, 0 } }, 0.1)
			X.face("me", "happy", X.w("toothpaste") + 0.5)
			X.pose("me", "shrug", X.w("toothpaste") + 0.35)
		end,
	},
	{
		id = "a4", wide = true, who = {},
		cam = { { 0, V(-70, 8, -9), V(0, 7.5, 7), 40 }, { "end", V(-62, 8, -9), V(4, 7.5, 7), 40 } },
		play = function(X, S)
			switches(X, S)
			X.mood("night")
			S.lampOff(3)
			for i, t in { 0.2, 0.5, 0.8, 1.1, 1.35 } do
				X.at(t, function()
					S.dark(i)
				end)
			end
		end,
	},
	{
		id = "b5", who = { "mom" },
		cam = { { 0, K + V(1.6, 4.6, -10), K + V(-0.6, 4.8, -1.6), 42 }, { "end", K + V(1, 4.6, -7.8), K + V(-0.6, 5, -1.6), 38 } },
		play = function(X, S)
			kitchen(X, S, false)
			X.put("mom", K + V(-0.6, 0, -1.6), K + V(1.4, 0, -9))
			X.face("mom", "bored")
			X.pose("mom", "hips", 0)
			X.face("mom", "angry", X.w("homework"))
		end,
	},
	{
		id = "b6", who = { "me" },
		cam = { { 0, K + V(2.1, 3.8, -6.4), K + V(2.2, 3.7, -2.2), 36 }, { "end", K + V(2.2, 3.8, -5.5), K + V(2.2, 3.65, -2.2), 34 } },
		play = function(X, S)
			kitchen(X, S, false)
			crumbs(X, X.put("me", K + V(2.2, 0, -2.2), K + V(2.2, 0, -9)))
			X.face("me", "happy")
			X.face("me", "scared", X.w("yes") + 0.6)
			X.pose("me", { H = { 0, 0, 6 }, RA = { 0, 14 }, LA = { 0, 14 } }, 0.1)
		end,
	},
	{
		id = "a5", wide = true, who = {},
		cam = { { 0, V(-1, 4, -20), V(20, 62, 120), 54 }, { "end", V(-1, 4, -20), V(20, 50, 120), 54 } },
		play = function(X, S)
			switches(X, S)
			X.mood("night")
			for i = 1, 5 do
				S.dark(i)
			end
			local home = S.moon.CFrame
			X.at(0.15, function()
				S.moon.Material = Enum.Material.SmoothPlastic
				S.moon.Color = X.hex("#59607c")
			end)
			X.up(function(t)
				local k = math.clamp((t - 0.6) / 0.75, 0, 1)
				S.moon.CFrame = home - V(0, 170 * k * k, 0)
			end)
			X.shake(1.35, 0.4, 0.5)
		end,
	},
	{
		id = "a6", who = { "me" },
		cam = { { 0, V(-1.2, 3.7, -8.4), V(-1, 3.4, -0.6), 42 }, { "end", V(-1.1, 3.7, -7), V(-1, 3.4, -0.6), 40 } },
		play = function(X, S)
			switches(X, S)
			X.mood("dark")
			for i = 1, 5 do
				S.dark(i)
			end
			S.moon.CFrame -= V(0, 260, 0)
			crumbs(X, X.put("me", V(-1, 0.35, -0.6), V(-1.1, 0, -14)))
			X.pose("me", { RA = { 70, -10 }, LA = { 0, 10 } }, 0)
			local bulb = X.part(V(0.8, 0.8, 0.8), V(0, 0, 0), "#fff0b8", { shape = "Ball", mat = "Neon" })
			X.hold("me", bulb, CF(0, -0.35, 0))
			local l = X.light(V(-0.8, 3, -2.8), 14, 2.4)
			X.face("me", "scared")
			X.face("me", "happy", X.w("your"))
			X.up(function(t)
				l.Brightness = 2.2 + math.sin(t * 23) * 0.25
			end)
		end,
	},
}

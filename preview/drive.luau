-- loads the rig with the mock, checks every shot, and returns pictures as lists of parts
local loaded = {}
local folder = Instance.new("Folder")
for n in MODS do local m = Instance.new("ModuleScript") m.Name = n m.Parent = folder end
local function require(m) local n = m._p.Name if loaded[n] == nil then loaded[n] = MODS[n](require) end return loaded[n] end
local X, time, out = require(folder.Core), require(folder.Time), {}
X.start(folder, require(folder.Sets), require(folder.Cast))
local shots = require(folder.Shots)
local ids = {}
for i, s in shots do
	ids[#ids + 1] = s.id
	assert(time[s.id], "shots.luau has " .. s.id .. " but story.json does not")
	local rep = X.check(s, time[s.id])
	for _, l in rep do out[#out + 1] = "CHECK " .. l end
end
local n = 0
for id in time do n += 1 assert(table.find(ids, id), "story.json has " .. id .. " but shots.luau does not") end
local f = string.format
local function hx(c) return f("%d,%d,%d", math.clamp(c.R, 0, 1) * 255, math.clamp(c.G, 0, 1) * 255, math.clamp(c.B, 0, 1) * 255) end
-- FILM: every frame of every shot; a part is written again only when something about it changed
if FILM then
	local function num(q) return f("%.3f,%.3f,%.3f", q.X, q.Y, q.Z) end
	local function cfs(q) local r = q.r return num(q.Position) .. f(",%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f", r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9]) end
	local bursts = {}
	IM.Emit = function(e, count) bursts[#bursts + 1] = e; e._p.Count = count end
	for _, s in shots do
		if #ONLY == 0 or table.find(ONLY, s.id) then
			local total = math.ceil(time[s.id].dur * 30) + 4
			X.begin(s, time[s.id]) X.roll()
			local t0, ids_, last, nextId = now, {}, {}, 0
			out[#out + 1] = "SHOT " .. s.id .. " " .. total
			for i = 0, total - 1 do
				now = t0 + i / 30 stepper()
				local c, L = workspace.CurrentCamera, Lighting
				local G, At = L:FindFirstChildWhichIsA_("ColorCorrectionEffect"), L:FindFirstChildWhichIsA_("Atmosphere")
				out[#out + 1] = f("T %s %.3f %.2f %.3f %s %s %.3f %s %.3f %.3f %.3f %s", cfs(c.CFrame), c.FieldOfView, L.ClockTime, L.Brightness, hx(L.Ambient), hx(L.OutdoorAmbient), L.ExposureCompensation, hx(G.TintColor), G.Saturation, G.Contrast, At.Density, hx(At.Color))
				local seen = {}
				for _, p in parts() do
					local gui, bill, lamp = p:FindFirstChild("SurfaceGui"), p:FindFirstChild("BillboardGui"), p:FindFirstChild("PointLight")
					if (p._p.Transparency < .97 or gui or bill or lamp) and p.Position.Y > -200 then
						local id = ids_[p]
						if not id then nextId += 1 id = nextId ids_[p] = id end
						seen[id] = true
						local mesh = p:FindFirstChild("SpecialMesh")
						local shape = mesh and (mesh.MeshType.Name == "Sphere" and "Ball" or "Head") or p._p.ClassName == "WedgePart" and "Wedge" or p._p.Shape and p._p.Shape.Name or "Block"
						local line = f("P %d %s %s %s %s %.2f %s %d", id, shape, hx(p.Color), num(p.Size), cfs(p.CFrame), p.Transparency, p.Material and p.Material.Name or "SmoothPlastic", p._p.CastShadow == false and 0 or 1)
						if lamp and lamp.Enabled then line ..= f("\nL %d %.2f %.2f %s", id, lamp.Range, lamp.Brightness, hx(lamp.Color)) end
						if gui or bill then
							local g = {}
							local function go(o, x0, y0, w0, h0, clip)
								for _, e in o._c do
									if e._p.ClassName == "TextLabel" then g[#g + 1] = "T~" .. hx(e.TextColor3) .. "~" .. string.gsub(e.Text, "[~|\n]", " ")
									elseif e._p.ClassName == "Frame" and e._p.Visible ~= false then
										local w, h = e.Size.x * w0, e.Size.y * h0
										local x, y = x0 + e._p.Position.x * w0 - w / 2, y0 + e._p.Position.y * h0 - h / 2
										local st = e:FindFirstChild("UIStroke")
										local me = e._p.ClipsDescendants and f("%.4f,%.4f,%.4f,%.4f", x, y, w, h) or clip
										if e._p.BackgroundTransparency ~= 1 then g[#g + 1] = f("F~%s~%.4f,%.4f,%.4f,%.4f~%.1f~0~%s", hx(e.BackgroundColor3), x, y, w, h, e._p.Rotation or 0, clip)
										elseif st then g[#g + 1] = f("F~%s~%.4f,%.4f,%.4f,%.4f~0~%d~%s", hx(st.Color), x, y, w, h, st.Thickness, clip) end
										go(e, x, y, w, h, me)
									end
								end
							end
							go(gui or bill, 0, 0, 1, 1, "-")
							line ..= "\nG " .. id .. " " .. (bill and "Bill" .. bill.Size.x or gui.Face.Name) .. " " .. table.concat(g, "|")
						end
						if last[id] ~= line then last[id] = line out[#out + 1] = line end
					end
				end
				for id in last do if not seen[id] then last[id] = nil out[#out + 1] = "X " .. id end end
				for _, e in bursts do out[#out + 1] = f("E %s %s %s %d", num(e.Parent.Position), string.find(e.Texture, "smoke") and "smoke" or "sparkle", hx(e.Color[1]), e.Count) end
				bursts = {}
			end
		end
	end
	return table.concat(out, "\n")
end
for _, s in shots do
	for _, k in AT do
		local d = time[s.id].dur
		X.begin(s, time[s.id]) X.roll() local t0 = now
		for i = 1, 20 do now = t0 + d * k * i / 20 stepper() end
		local c = workspace.CurrentCamera
		out[#out + 1] = f("SHOT %s %.2f %.3f %s %s", s.id, d * k, c.FieldOfView, hx(Lighting.Ambient), tostring(Lighting.ClockTime))
		local function cf(q) local r = q.r return f("%.3f,%.3f,%.3f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f", q.Position.X, q.Position.Y, q.Position.Z, r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9]) end
		out[#out + 1] = "CAM " .. cf(c.CFrame)
		for _, p in parts() do
			local gui = p:FindFirstChild("SurfaceGui")
			if (p._p.Transparency < .95 or gui) and p.Position.Y > -200 then
				local mesh = p:FindFirstChild("SpecialMesh")
				local shape = mesh and (mesh.MeshType.Name == "Sphere" and "Ball" or "Head") or p._p.Shape and p._p.Shape.Name or "Block"
				out[#out + 1] = f("P %s %s %.3f,%.3f,%.3f %s %.2f %s", shape, hx(p.Color), p.Size.X, p.Size.Y, p.Size.Z, cf(p.CFrame), p.Transparency, p.Material and p.Material.Name or "SmoothPlastic")
				if gui then
					local function go(o, x0, y0, w0, h0, clip)
						for _, g in o._c do
							if g._p.ClassName == "TextLabel" then out[#out + 1] = "T " .. hx(g.TextColor3) .. " " .. g.Text
							elseif g._p.ClassName == "Frame" and g._p.Visible ~= false then
								local w, h = g.Size.x * w0, g.Size.y * h0
								local x, y = x0 + g._p.Position.x * w0 - w / 2, y0 + g._p.Position.y * h0 - h / 2
								local st = g:FindFirstChild("UIStroke")
								local me = g._p.ClipsDescendants and f("%.4f,%.4f,%.4f,%.4f", x, y, w, h) or clip
								if g._p.BackgroundTransparency ~= 1 then out[#out + 1] = f("F %s %.4f,%.4f,%.4f,%.4f %.1f 0 %s", hx(g.BackgroundColor3), x, y, w, h, g._p.Rotation or 0, clip)
								elseif st then out[#out + 1] = f("F %s %.4f,%.4f,%.4f,%.4f 0 %d %s", hx(st.Color), x, y, w, h, st.Thickness, clip) end
								go(g, x, y, w, h, me)
							end
						end
					end
					go(gui, 0, 0, 1, 1, "-")
				end
			end
		end
	end
end
return table.concat(out, "\n")

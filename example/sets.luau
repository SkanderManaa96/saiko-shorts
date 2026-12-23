-- The places. X = the rig, W = ready-made pieces (luau/World.luau). What is returned here arrives in every shot as S.
return function(X, W)
	local V = Vector3.new
	local S = { lamps = {}, houses = {} }

	-- the street runs along x, houses look towards -z
	W.ground(500, "#5fae5a")
	W.road(260, 14, -8)
	local walls = { "#ff9f7a", "#7ac4ff", "#ffe08a", "#b79bff", "#8fe0b0" }
	for i = 1, 5 do
		S.houses[i] = W.house(V((i - 3) * 24, 0, 14), walls[i], { h = 10 + i % 2 * 2 })
		S.lamps[i] = W.lamp(V((i - 3) * 24 + 11, 0.35, 0.8))
		W.tree(V((i - 3) * 24 - 11, 0, 24), 1.1)
	end
	S.moon = W.moon(V(36, 150, 220), 54)
	W.stars(70)

	-- the kitchen is 1000 studs away
	S.kitchen = V(1000, 0, 0)
	W.room(S.kitchen, 26, 15, 14, "#ffd9b0")
	W.table(S.kitchen + V(0, 0, 1.4), 9, 3, "#b9743f")
	W.part(V(8, 5, 0.4), S.kitchen + V(-6, 10, 6.6), "#ffffff", { name = "Cupboard" })
	W.part(V(8, 3.6, 2.4), S.kitchen + V(-6, 1.8, 5.4), "#7ac4c4", { name = "Counter" })
	local window = W.part(V(5, 4, 0.2), S.kitchen + V(6, 9, 6.6), "#1c2550", { name = "KitchenWindow", mat = "Neon" })
	W.part(V(0.2, 4, 0.2), window.Position - V(0, 0, 0.15), "#ffffff", { name = "Bar" })
	S.bulb = W.part(V(1.4, 1.4, 1.4), S.kitchen + V(0, 13, 0), "#fff0b8", { shape = "Ball", mat = "Neon", name = "KitchenBulb" })
	return S
end

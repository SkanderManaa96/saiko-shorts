# The scene: cast, sets, shots

Three files in the video folder. They run on the client during a playtest, so the saved place is not changed by the story: `push` adds only the folder `ReplicatedStorage.SaikoShorts` and the script `SaikoFilm`.
Units are studs. A grown-up is about 5 studs high. Sets and houses face **-z**, so the camera usually stands at a negative z and looks towards +z. Seen from there, **+x is on the left**.

## cast.luau
```lua
return {
	me = { size = 0.8, skin = "#f2c49b", top = "#ffcf33", pants = "#3d5bd6", hair = "messy", hairColor = "#4a2c1a", wear = { backpack = "#d8433b" } },
}
```
Hair: short, messy, long, bun, afro, none. Wear: cap, crown, glasses, backpack, apron, tie, scarf, skirt. Give everybody one strong colour of their own.
More pieces: in `sets.luau` you cannot reach actors, but in a shot `X.put` returns the actor, and a part can follow `r.limbs.Head.CFrame` in `X.up` (see `crumbs` in the example).

## sets.luau
`return function(X, W) ... return S end`. Everything in `S` reaches the shots. Ready pieces (`luau/World.luau`): `W.ground(size, colour, material)`, `W.road(length, width, z)`, `W.house(pos, wall, {w,h,d,roof,trim,door})`, `W.lights(house, on)`, `W.tree(pos, size, colour)`, `W.lamp(pos, height)`, `W.switch(lamp, on)`, `W.moon(pos, size)`, `W.stars(n)`, `W.room(pos, w, h, d, wall, floor)`, `W.table(pos, w, d)`, `W.sofa(pos)`, `W.fence(from, to)`, `W.sign(pos, words, w, h)`, `W.part(size, pos, colour, options)`.
Put separate places 1000 studs apart. Anything a shot changes (colour, position, light, text) is put back before the next shot.
To film in a set the person built by hand, write `X.keepWorld = true` at the top of the function.

## shots.luau
```lua
{
	id = "b2", who = { "me" },                                            -- the same id as in story.json; whose face must be seen
	cam = { { 0, V(0,4,-9), V(0,4,0), 42 }, { "end", V(0,4,-7), V(0,4,0), 38 } },   -- time, from, look at, field of view
	play = function(X, S)
		X.mood("night")
		X.put("me", V(0,0,0), V(0,0,-10))
		X.face("me", "scared", X.w("light"))
	end,
}
```
Camera times are seconds, `"end"` or a spoken word. The field of view is measured across the **narrow** side of the tall picture: 34 to 44 for people, 50 to 62 for places. `wide = true` allows small people. `steady = true` moves at an even speed.

| Command | What it does |
|---|---|
| `X.put(id, pos, look)` | stand here (feet), look there. Everybody else stays out of the picture |
| `X.walk(id, to, a, b, kind)` | go there between two times: walk, run, hop, slide |
| `X.turn(id, look, t, seconds)` | turn towards a place |
| `X.face(id, name, t)` | calm happy sad angry shock scared smug yell sleep bored |
| `X.pose(id, name or table, t, seconds)` | rest cheer wave point hold lift push hips clap think shrug sad back sit lie cover, or your own: `{RA={90,0}, H={0,20,0}}` in degrees |
| `X.freeze(id, a, b)` | stop like a statue between two times, even in the middle of a step |
| `X.body(id, fn)` | tip or move the whole body: `fn(t)` returns a CFrame |
| `X.hold(id, thing, offset, "LA")` | keep a part or model in a hand |
| `X.w("cake")`, `X.w("cake", 2)` | the second in this shot when the word is spoken |
| `X.at(t, fn)`, `X.up(fn)` | do something once at a time; every frame with `fn(t)` |
| `X.k(t, a, b)` | 0 to 1 between two times, smooth. For growing, sliding, fading |
| `X.part(size, pos, colour, {mat=, shape=, see=})` | a thing for this shot only |
| `X.throw(thing, to, a, b, height)` | throw a part or model |
| `X.write(part, "Front", words, colour)` | writing on a part |
| `X.label(pos, words, colour, size)` | floating words in the world |
| `X.light(pos, range, power, colour)` | a lamp for this shot |
| `X.puff(pos, t, "smoke" or "sparkle", colour)` | a burst of particles |
| `X.shake(t, seconds, power)` | the camera shakes |
| `X.mood(name)`, `X.moodTo(a, b, t0, t1)` | day sunset night dark indoor spooky |

The mouth of the speaker moves by itself. A pose or a face at time 0 is how the shot begins.

## Framing
- One person: camera 5 to 8 studs in front of the face at the height of the face, field of view 34 to 40. Two people: 10 to 14 studs, 42 to 46.
- Look at the chest, not at the head, so the face sits above the captions (the captions are at 72 % of the height).
- In a tall picture a wide view has a lot of sky and floor. Go closer, lower the camera, or put something there.
- Slow pushes in feel alive. Do not swing around people. Do not cross walls.
- Dark places need a lamp near the face: `X.light(face + V(0,3,-5), 16, 1.5)`.

The preview does not draw written words, particles, glow or real shadows. Check those in Studio stills.

## Every shot, ask
Can I tell what happens with the sound off? Is the face readable on a phone? Is anything in front of it? Is it different from the picture before?

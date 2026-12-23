// Run by "film.py preview": the real rig and shots inside mock.luau, checked and written out as lists of parts for draw.py
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath, pathToFileURL } from 'node:url'; import { createRequire } from 'node:module'
const here = path.dirname(fileURLToPath(import.meta.url)), [dir, out, at, only] = process.argv.slice(2), film = at === 'film'
const { LuauState } = await import(pathToFileURL(createRequire(path.join(process.cwd(), 'x.js')).resolve('luau-web')).href)
const rd = (f) => fs.readFileSync(f, 'utf8'), st = await LuauState.createAsync()
const mods = ['Core', 'World', 'Time', 'Cast', 'Sets', 'Shots']
for (const m of [...mods.map((x) => [x, path.join(dir, x + '.luau')]), ['Film', path.join(here, '../luau/Film.luau')]]) { const r = st.loadstring(rd(m[1]), m[0]); if (typeof r === 'string') { console.log('SYNTAX', m[0], r); process.exitCode = 1 } }
if (!process.exitCode) {
  const src = rd(path.join(here, 'mock.luau')) + '\nlocal typeof = typeof_\nlocal MODS = {}\n' + mods.map((m) => `MODS.${m} = function(require)\n${rd(path.join(dir, m + '.luau'))}\nend\n`).join('') + `local AT, FILM, ONLY = {${film ? '' : at || '.5'}}, ${film}, {${(only || '').split(',').filter(Boolean).map((x) => JSON.stringify(x)).join(',')}}\n` + rd(path.join(here, 'drive.luau'))
  fs.writeFileSync(path.join(dir, 'all.luau'), src)
  const f = st.loadstring(src, 'rig'); if (typeof f === 'string') { console.log('SYNTAX', f); process.exitCode = 1 }
  else { const r = await f(); const t = Array.isArray(r) ? r[0] : r; fs.writeFileSync(out, t); const c = t.split('\n').filter((l) => l.startsWith('CHECK')); console.log(c.join('\n') || 'camera check: fine'); console.log(t.split('\n').filter((l) => l.startsWith('SHOT')).length, 'pictures') }
}
process.exit()

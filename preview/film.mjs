// node film.mjs <parts.txt> <takes folder> <ffmpeg> : draws every shot in a hidden browser and writes <takes>/<shot>.mp4
import fs from 'node:fs'; import http from 'node:http'; import path from 'node:path'; import { spawn } from 'node:child_process'; import { fileURLToPath } from 'node:url'; import puppeteer from 'puppeteer'
const [file, out, ff, w = 1080, h = 1920] = process.argv.slice(2), here = path.dirname(fileURLToPath(import.meta.url)), skill = path.dirname(here), three = path.join(here, 'node_modules', 'three')
const srv = http.createServer((q, r) => { const u = decodeURIComponent(q.url.split('?')[0]), f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/fonts/') ? path.join(skill, u) : path.join(here, 'film.html'); if (!f.startsWith(skill) || !fs.existsSync(f)) { r.writeHead(404); return r.end() } r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : f.endsWith('.html') ? 'text/html' : 'font/ttf' }); fs.createReadStream(f).pipe(r) }); await new Promise((ok) => srv.listen(0, '127.0.0.1', ok))
const shots = []; for (const l of fs.readFileSync(file, 'utf8').split('\n')) { if (l.startsWith('SHOT ')) { const [, id, n] = l.split(' '); shots.push({ id, n: +n, f: [] }) } else if (l.startsWith('T ')) shots.at(-1).f.push([l]); else if (/^[PLGXE] /.test(l)) shots.at(-1).f.at(-1).push(l) }
const b = await puppeteer.launch({ headless: true, args: ['--enable-webgl', '--ignore-gpu-blocklist', '--enable-gpu', ...(process.platform === 'win32' ? ['--use-angle=d3d11'] : []), '--disable-renderer-backgrounding'] })
try {
  const p = await b.newPage(); p.on('pageerror', (e) => { console.error('STOP: page: ' + e.message); process.exitCode = 1 }); p.on('console', (m) => m.type() === 'error' && !/404/.test(m.text()) && console.error('page:', m.text())); await p.goto(`http://127.0.0.1:${srv.address().port}/?w=${w}&h=${h}`); await p.waitForFunction('window.ready', { timeout: 60000 }); fs.mkdirSync(out, { recursive: true })
  for (const s of shots) {
    await p.evaluate('reset()'); const o = path.join(out, s.id + '.mp4'), enc = spawn(ff, ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-c:v', 'mjpeg', '-framerate', '30', '-i', '-', '-vf', 'scale=in_range=pc:out_range=tv,format=yuv420p', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '15', '-threads', '4', o], { stdio: ['pipe', 'inherit', 'inherit'] })
    for (const f of s.f) { const d = Buffer.from(await p.evaluate((x) => frame(x), f), 'base64'); if (!enc.stdin.write(d)) await new Promise((ok) => enc.stdin.once('drain', ok)) }
    enc.stdin.end(); const c = await new Promise((ok) => enc.on('close', ok)); if (c) throw new Error('ffmpeg failed on ' + s.id); console.log(`${s.id} ${(s.n / 30).toFixed(2)} s`)
  }
} finally { await b.close(); srv.close() }

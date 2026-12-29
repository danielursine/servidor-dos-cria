// Reduz triângulos guardando textura, normal e peso (o vértice que sobra é sempre um original). meshoptimizer, MIT.
import fs from 'fs'; import { createRequire } from 'module'; import { pathToFileURL } from 'url'
const [,, mod, arq] = process.argv; const { MeshoptSimplifier: M } = await import(pathToFileURL(mod)); await M.ready
const d = JSON.parse(fs.readFileSync(arq)); const s = {}
for (const k in d) { const p = new Float32Array(d[k].P), a = new Float32Array(d[k].A), i = new Uint32Array(d[k].F); s[k] = Array.from(M.simplifyWithAttributes(i, p, 3, a, d[k].n, d[k].w, null, d[k].alvo * 3, d[k].erro ?? 0.05, [])[0]) }
fs.writeFileSync(arq, JSON.stringify(s))

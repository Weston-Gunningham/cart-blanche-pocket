// Makes the small copies of the big files that the server sends. The host runs this after fetching the repo: npm run squeeze
import fs from 'node:fs'; import path from 'node:path'; import zlib from 'node:zlib'; import { fileURLToPath } from 'node:url';
export function squeeze(O, make = true) {
  for (const f of fs.readdirSync(O)) if (/\.(br|gz)$/.test(f)) fs.rmSync(path.join(O, f));
  let tot = 0; if (make) for (const f of fs.readdirSync(O)) {
    const p = path.join(O, f); if (!/\.(js|html|wasm|pck|webmanifest)$/.test(f)) continue; const b = fs.readFileSync(p), C = zlib.constants;
    const q = zlib.brotliCompressSync(b, { params: { [C.BROTLI_PARAM_QUALITY]: f.endsWith('wasm') ? 9 : 10, [C.BROTLI_PARAM_LGWIN]: 24, [C.BROTLI_PARAM_SIZE_HINT]: b.length } });
    fs.writeFileSync(p + '.br', q); fs.writeFileSync(p + '.gz', zlib.gzipSync(b, { level: 9 })); tot += q.length; if (b.length > 2e5) console.log(f, (b.length / 1048576).toFixed(2), 'MB ->', (q.length / 1048576).toFixed(2), 'MB');
  }
  return tot;
}
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const O = path.join(path.dirname(fileURLToPath(import.meta.url)), '../build/web'); let b = {}; try { b = JSON.parse(fs.readFileSync(path.join(O, 'build.json'), 'utf8')); } catch {}
  if (b.debug !== false) { console.error('build/web is missing or is a test version. Run: npm run build'); process.exit(1); } // a test version must never go live
  console.log('download', (squeeze(O) / 1048576).toFixed(1), 'MB');
}

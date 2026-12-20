import { readFileSync } from 'node:fs';
const src = process.argv[2] || 'service/src/magic-link-routes.mjs';
const table = process.argv[3] || 'service/ROUTE-COVERAGE.tsv';
const text = readFileSync(src, 'utf8');
const handlers = [...text.matchAll(/export\s+(?:async\s+)?function\s+([A-Za-z0-9_]+)/g)].map(m => m[1]);
const rows = readFileSync(table, 'utf8').trim().split('\n').slice(1).map(l => l.split('\t'))
  .map(c => ({ handler: c[0], state: c[1], note: c[2] || '' }));
const byName = new Map(rows.map(r => [r.handler, r]));
let tested = 0, written = 0, bad = 0;
for (const h of handlers) {
  const r = byName.get(h);
  if (!r) { console.log(`no row ${h}`); bad++; continue; }
  if (r.state === 'tested') { if (!r.note) { console.log(`tested without a test file ${h}`); bad++; } else tested++; }
  else if (r.state === 'untested') { if (!r.note) { console.log(`untested without a reason ${h}`); bad++; } else written++; }
  else { console.log(`unknown state ${h}: ${r.state}`); bad++; }
}
for (const r of rows) if (!handlers.includes(r.handler)) { console.log(`row names a handler that is gone ${r.handler}`); bad++; }
const pass = bad === 0;
console.log(`${pass ? 'ROUTES_OK' : 'ROUTES_FAIL'} ${handlers.length}/${handlers.length} (${tested} tested, ${written} written down)`);
process.exit(pass ? 0 : 1);

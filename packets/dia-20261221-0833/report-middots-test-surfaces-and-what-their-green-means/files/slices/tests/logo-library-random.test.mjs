import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import vm from 'node:vm';
import { webcrypto } from 'node:crypto';
test('existing phrase library works with new synchronous random API', async () => {
    const context = vm.createContext({ crypto: webcrypto, TextEncoder, AbortController, setTimeout, clearTimeout, fetch: async () => { throw new Error('offline'); }, Intl, Date });
    const r = new vm.SourceTextModule(await readFile(new URL('../random.js', import.meta.url), 'utf8'), { context });
    const l = new vm.SourceTextModule(await readFile(new URL('../logo-library.js', import.meta.url), 'utf8'), { context });
    await r.link(() => {}); await l.link(() => r); await l.evaluate();
    const lib = l.namespace;
    assert.equal(lib.logoPool([]).length, 0); assert.equal(lib.drawLogo([]), null);
    const row = lib.newPhrase('test only'); lib.setLibrary({ version: 1, phrases: [row] });
    for (const [name, [lo, hi]] of Object.entries(row.ranges)) {
        assert.ok(lo <= hi); assert.ok(lo >= lib.RANGE_LIMITS[name][0]); assert.ok(hi <= lib.RANGE_LIMITS[name][1]);
    }
    const a = lib.drawLogo([]), b = lib.drawLogo([]);
    assert.equal(a.word, 'test only'); assert.equal(a.custom, true);
    assert.notEqual(JSON.stringify(a.birth), JSON.stringify(b.birth));
    for (const name of lib.DEATH_NAMES) assert.equal(lib.generateDeath(a, name).at(-1).text, '');
    lib.setLibrary({ version: 1, phrases: [] });
    const legacy = { word: 'middots', birth: [] }; assert.equal(lib.drawLogo([legacy]), legacy);
});


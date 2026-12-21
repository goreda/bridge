import test from 'node:test';
import assert from 'node:assert/strict';
import { webcrypto } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import vm from 'node:vm';
const source = await readFile(new URL('../random.js', import.meta.url), 'utf8');
async function load({ crypto = webcrypto, fetch = async () => { throw new Error('offline'); }, document, setTimeout: timeout = setTimeout } = {}) {
    const context = vm.createContext({ crypto, fetch, document, setTimeout: timeout, clearTimeout, TextEncoder, AbortController,
        Uint8Array, Uint32Array, DataView, Date, performance });
    const mod = new vm.SourceTextModule(source, { context });
    await mod.link(() => {}); await mod.evaluate();
    return mod.namespace;
}
const anu = { success: true, data: [1, 2, 3, 4, 5, 6, 7, 8] };
const pulse = () => ({ statusCode: 0, outputValue: 'ab'.repeat(64), chainIndex: 2, pulseIndex: 77, timeStamp: new Date().toISOString() });
const response = (value) => ({ ok: true, json: async () => value });
function fakeCrypto(words = [], digest) {
    return { subtle: digest ? { digest } : webcrypto.subtle, getRandomValues(bytes) {
        const n = words.length ? words.shift() : 0;
        new Uint8Array(bytes.buffer).fill(0);
        if (bytes.length === 4) new DataView(bytes.buffer).setUint32(0, n, false);
        return bytes;
    } };
}
test('synchronous API is usable before network or background seed', async () => {
    const r = await load();
    for (let i = 0; i < 10000; i++) {
        const n = r.unit(); assert.ok(n >= 0 && n < 1);
        const v = r.integer(-7, 19); assert.ok(v >= -7 && v <= 19);
    }
    assert.equal(r.range(10, 20, () => .25), 12.5);
    assert.equal(r.choose([]), undefined); assert.equal(r.chance(0), false); assert.equal(r.chance(1), true);
    for (const args of [[3, 2], [0, 2 ** 32], [.5, 4]]) assert.throws(() => r.integer(...args));
    assert.throws(() => r.range(0, Infinity)); assert.throws(() => r.chance(1.1));
});
test('integer rejects high tail instead of falling back to modulo', async () => {
    const r = await load({ crypto: fakeCrypto([0xffffffff, 7]) });
    assert.equal(r.integer(0, 5), 1); assert.equal(r.provenance().draws, 2);
});
test('offline and malformed inputs fall back without weak random', async () => {
    const r = await load(); await r.refreshEntropy();
    assert.equal(r.provenance().sources.anu, 'local fallback'); assert.equal(r.provenance().sources.nist, 'local fallback');
    assert.ok(r.unit() < 1); const pool = await r.createPool('episode'); assert.ok(await pool.pick(14) < 14);
    const broken = await load({ fetch: async (url) => response(url.includes('anu') ? { ...anu, data: [-1] } : { pulse: { ...pulse(), outputValue: 'xx' } }) });
    await broken.refreshEntropy(); assert.equal(broken.provenance().pulse, null);
});
test('live-shaped sources validate and concurrent refresh deduplicates', async () => {
    let calls = 0;
    const r = await load({ fetch: async (url) => { calls++; return response(url.includes('anu') ? anu : { pulse: pulse() }); } });
    const a = r.refreshEntropy(), b = r.refreshEntropy(); assert.equal(a, b); await a;
    assert.equal(calls, 2); assert.equal(r.provenance().sources.anu, 'remote');
    assert.equal(r.provenance().sources.nist, 'public pulse'); assert.equal(r.provenance().pulse.signatureVerified, false);
    assert.equal(r.provenance().proof, false);
    const pool = await r.createPool('quote'); await pool.pick(7);
    const log = r.drawLog(); assert.equal(log[0].domain, 'quote'); assert.equal(log[0].pulse.pulseIndex, 77);
    log[0].pulse.pulseIndex = 0; assert.equal(r.drawLog()[0].pulse.pulseIndex, 77);
});
test('stale pulse cannot be labelled current', async () => {
    const r = await load({ fetch: async (url) => response(url.includes('anu') ? anu : { pulse: { ...pulse(), timeStamp: '2000-01-01T00:00:00Z' } }) });
    await r.refreshEntropy(); assert.equal(r.provenance().sources.nist, 'local fallback'); assert.equal(r.provenance().pulse, null);
});
test('pool exhaustion rehashes and concurrent picks never reuse bytes', async () => {
    let calls = 0;
    const r = await load({ crypto: fakeCrypto([], async () => {
        calls++; return Uint8Array.from({ length: 64 }, (_, i) => calls === 2 ? 255 : i).buffer;
    }) });
    const pool = await r.createPool('season');
    assert.equal(await pool.pick(3), 0); // all 64 bytes rejected; next block starts at zero
    assert.equal(calls, 3);
    const result = await Promise.all([pool.pick(256), pool.pick(256), pool.pick(256)]);
    assert.equal(result.join(','), '1,2,3');
    await assert.rejects(pool.pick(257)); await assert.rejects(pool.pick(0));
    await assert.rejects(r.createPool(''));
});
test('domains and block counters are included in hash input', async () => {
    const inputs = [];
    const r = await load({ crypto: fakeCrypto([], async (name, bytes) => {
        inputs.push(new TextDecoder().decode(bytes)); return new Uint8Array(64).buffer;
    }) });
    const season = await r.createPool('season'), episode = await r.createPool('episode'), quote = await r.createPool('quote');
    await season.pick(256); await episode.pick(256); await quote.pick(256);
    assert.ok(inputs.some((s) => s.includes(':6:season:0')));
    assert.ok(inputs.some((s) => s.includes(':7:episode:0')));
    assert.ok(inputs.some((s) => s.includes(':5:quote:0')));
    for (let i = 0; i < 64; i++) await season.pick(256);
    assert.ok(inputs.some((s) => s.includes(':6:season:1')));
});
test('page startup collects only trusted timing, not text, and never blocks draws', async () => {
    const handlers = {};
    const r = await load({ document: { addEventListener(name, fn) { handlers[name] = fn; } }, fetch: async () => { throw new Error('offline'); } });
    assert.ok(r.unit() >= 0);
    handlers.keydown({ isTrusted: false, key: 'secret' });
    r.addTiming(10); r.addTiming(26); r.addTiming(NaN); r.addTiming(51);
    await new Promise((resolve) => setTimeout(resolve, 180));
    assert.equal(r.provenance().sources.human, 'timing hash');
});
test('bounded pool log contains no secret seed or timing', async () => {
    const r = await load(); const pool = await r.createPool('quote');
    for (let i = 0; i < 140; i++) await pool.pick(256);
    assert.equal(r.drawLog().length, 128);
    assert.ok(!JSON.stringify(r.drawLog()).includes('seed'));
});
test('timeout settles even if fetch ignores cancellation', async () => {
    const r = await load({ fetch: () => new Promise(() => {}), setTimeout(fn) { return setTimeout(fn, 5); } });
    await r.refreshEntropy(); assert.equal(r.provenance().sources.anu, 'local fallback');
});
test('Wada quadruplets use the shared bounded chooser and reject non-four sets', async () => {
    const sets = JSON.parse(await readFile(new URL('../wada-combinations.json', import.meta.url), 'utf8')).combinations;
    assert.equal(sets.length, 108);
    const r = await load({ crypto: fakeCrypto([0]) });
    assert.equal(r.chooseWadaSet(sets), sets[0]);
    assert.equal(r.chooseWadaSet([]), undefined);
    assert.equal(r.chooseWadaSet([{colorCount:3, colors:[{}, {}, {}]}]), undefined);
    for(let i=0;i<500;i++) assert.ok(sets.includes(r.chooseWadaSet(sets)));
});


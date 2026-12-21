import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile, readdir } from 'node:fs/promises';
import vm from 'node:vm';
import { webcrypto } from 'node:crypto';
const root = new URL('../', import.meta.url);
test('every first-party browser randomness call routes through random.js', async () => {
    for (const file of await readdir(root)) {
        if (!file.endsWith('.js') || file === 'vendor.js' || file === 'brotli.js') continue;
        const text = await readFile(new URL(file, root), 'utf8');
        assert.doesNotMatch(text, /Math\.random\s*\(/, file);
        if (file !== 'random.js') {
            assert.doesNotMatch(text, /getRandomValues\s*\(/, file);
            assert.doesNotMatch(text, /https:\/\/(?:qrng\.anu\.edu\.au|beacon\.nist\.gov)/, file);
        }
    }
});
test('audio noise and random era stay on the shared route', async () => {
    const text = await readFile(new URL('audio.js', root), 'utf8');
    const context = vm.createContext({});
    let calls = 0;
    const random = new vm.SyntheticModule(['unit', 'choose'], function () {
        this.setExport('unit', () => { calls++; return .25; });
        this.setExport('choose', (values) => values[values.length - 1]);
    }, { context });
    const audio = new vm.SourceTextModule(text + '\nexport { makeNoise, r, j, v };', { context });
    await audio.link((path) => { assert.match(path, /random\.js/); return random; });
    await audio.evaluate();
    const samples = new Float32Array(24000);
    audio.namespace.makeNoise({ sampleRate: 48000, createBuffer(channels, length, rate) {
        assert.equal(channels, 1); assert.equal(length, samples.length); assert.equal(rate, 48000);
        return { getChannelData: () => samples };
    } });
    assert.equal(calls, 24000); assert.ok(samples.every(n => n === -.5));
    assert.equal(audio.namespace.r(10), 9.6);
    assert.equal(audio.namespace.j(), -.0015);
    assert.ok(Math.abs(audio.namespace.v() - .91) < 1e-12);
    assert.match(text, /eraId === 'random' \? choose\(ERAS\)\.id/);
});
test('eye-score draw avoids repeats and preserves pause bounds', async () => {
    const text = await readFile(new URL('app-view.js', root), 'utf8');
    assert.match(text, /integer\(0, EYE_SCORES\.length - 2\)/);
    assert.match(text, /range\(850, 2250\)/);
    for (let last = 0; last < 20; last++) {
        const picks = new Set(Array.from({ length: 19 }, (_, n) => (last + 1 + n) % 20));
        assert.equal(picks.size, 19); assert.ok(!picks.has(last));
    }
});
test('mail artwork uses shared rejection sampling, not a second RNG', async () => {
    const text = await readFile(new URL('../service/src/verification-logo.mjs', import.meta.url), 'utf8');
    assert.match(text, /from '\.\.\/\.\.\/random\.js'/);
    assert.match(text, /integer\(0, MAIL_LOGO_COUNT - 1\)/);
    assert.doesNotMatch(text, /getRandomValues/);
});
test('Wada palette draw routes to random.js and does not create another entropy engine', async () => {
    const text=await readFile(new URL('palette.js',root),'utf8');
    assert.match(text,/import \{ chooseWadaSet \} from '\.\/random\.js/);
    assert.match(text,/chooseWadaSet\(combinations\)/);
    assert.doesNotMatch(text,/Math\.random|getRandomValues/);
    const random=await readFile(new URL('random.js',root),'utf8');
    assert.match(random,/function chooseWadaSet/);assert.match(random,/return choose\(sets\)/);
});


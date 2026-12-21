/* Shared randomness. Ranges constrain outcomes, not the entropy.
 * Draws stay synchronous and always use fresh local crypto. External sources
 * enrich background pools; neither the page nor a draw waits for the network.
 * Source provenance is not proof that a draw was not selected or retried.
 */
const ANU_URL = 'https://qrng.anu.edu.au/API/jsonI.php?length=8&type=uint8&size=1';
const NIST_URL = 'https://beacon.nist.gov/beacon/2.0/pulse/last';
const encoder = new TextEncoder();
const local = (length) => crypto.getRandomValues(new Uint8Array(length));
const hash = async (bytes) => new Uint8Array(await crypto.subtle.digest('SHA-512', bytes));
const join = (...parts) => {
    const bytes = new Uint8Array(parts.reduce((n, part) => n + part.length, 0));
    let at = 0;
    for (const part of parts) { bytes.set(part, at); at += part.length; }
    return bytes;
};
const xor = (...parts) => Uint8Array.from(parts[0], (_, i) => parts.reduce((n, part) => n ^ part[i], 0));
let seed, reservoir = new Uint8Array(0), cursor = 0, counter = 0, filling, refreshing;
let timing = [], lastTiming, timingTimer;
let anuBytes, nistBytes, pulse;
let sources = { anu: 'pending', nist: 'pending', human: 'unavailable' };
const sourceFallbackReasons = { anu: null, nist: null };
// Tag only errors made here. Untagged errors use a fixed category, not their text or data.
const fallbackReasonByError = new WeakMap();
function taggedSourceError(message, reason) {
    const error = new Error(message);
    fallbackReasonByError.set(error, reason);
    return error;
}
const sourceFallbackReason = (error) => fallbackReasonByError.get(error) ?? 'request-failed';
let generation = 0, draws = 0;
let reseeding = Promise.resolve();
const poolDraws = [];
export const drawLog = () => poolDraws.map((row) => ({ ...row, sources: { ...row.sources }, pulse: row.pulse ? { ...row.pulse } : null }));
export function provenance() {
    return { generation, draws, sources: { ...sources, local: 'crypto.getRandomValues' },
        pulse: pulse ? { ...pulse } : null, proof: false, sourceFallbackReasons: { ...sourceFallbackReasons } };
}
async function request(url) {
    const controller = new AbortController();
    let timer;
    try {
        return await Promise.race([
            fetch(url, { signal: controller.signal, credentials: 'omit', cache: 'no-store', referrerPolicy: 'no-referrer' })
                .then((r) => { if (!r.ok) throw taggedSourceError('entropy source unavailable', 'unavailable'); return r.json(); }),
            new Promise((_, reject) => { timer = setTimeout(() => { controller.abort(); reject(taggedSourceError('entropy source timeout', 'timeout')); }, 4000); }),
        ]);
    } finally { clearTimeout(timer); }
}
function parseAnu(value) {
    if (value?.success !== true || !Array.isArray(value.data) || value.data.length !== 8 ||
        value.data.some((n) => !Number.isInteger(n) || n < 0 || n > 255)) throw taggedSourceError('invalid ANU bytes', 'invalid-payload');
    return Uint8Array.from(value.data);
}
function parseNist(value) {
    const p = value?.pulse, timestamp = Date.parse(p?.timeStamp);
    if (!p || p.statusCode !== 0 || typeof p.outputValue !== 'string' || !/^[a-fA-F0-9]{128}$/.test(p.outputValue) ||
        !Number.isFinite(timestamp) || Date.now() - timestamp > 300000 || timestamp - Date.now() > 60000 ||
        !Number.isSafeInteger(p.chainIndex) || !Number.isSafeInteger(p.pulseIndex)) throw taggedSourceError('invalid or stale NIST pulse', 'invalid-or-stale-pulse');
    return { bytes: Uint8Array.from(p.outputValue.slice(0, 16).match(/../g), (hex) => parseInt(hex, 16)),
        record: { chainIndex: p.chainIndex, pulseIndex: p.pulseIndex, timeStamp: p.timeStamp, outputValue: p.outputValue,
            signatureVerified: false } };
}
async function expand(value, domain, block) {
    // SHA3-512 is not exposed by native Web Crypto. SHA-512 is the supported
    // hash here; neither hash manufactures entropy. Labels separate pools.
    return hash(join(value, encoder.encode(`middots/random/v1:${domain.length}:${domain}:${block}`)));
}
function fill() {
    if (filling || !seed) return filling;
    const current = seed, epoch = generation;
    filling = (async () => {
        const blocks = [];
        for (let i = 0; i < 8; i++) blocks.push(await expand(current, 'shared', counter++));
        if (epoch !== generation) return;
        reservoir = join(reservoir.slice(cursor), ...blocks); cursor = 0;
    })().catch(() => {}).finally(() => { filling = null; });
    return filling;
}
function word() {
    const bytes = local(4);
    if (cursor + 4 <= reservoir.length) {
        for (let i = 0; i < 4; i++) bytes[i] ^= reservoir[cursor++];
    }
    if (reservoir.length - cursor < 64) void fill();
    draws++;
    return new DataView(bytes.buffer).getUint32(0, false);
}
function reseed() {
    const next = reseeding.then(reseedNow);
    reseeding = next.catch(() => {});
    return next;
}
async function reseedNow() {
    const samples = timing; timing = [];
    const human = samples.length ? (await hash(encoder.encode(samples.join(':')))).slice(0, 8) : local(8);
    if (samples.length) sources.human = 'timing hash';
    // Fresh local bytes carry the draw even when an external source is public,
    // absent or bad. That guarantee requires independence of the sources.
    const merged = xor(anuBytes ?? local(8), nistBytes ?? local(8), local(8), human);
    seed = await hash(join(merged, seed ?? new Uint8Array(0)));
    generation++; counter = 0; reservoir = new Uint8Array(0); cursor = 0;
    if (filling) await filling;
    await fill();
}
export function refreshEntropy() {
    if (refreshing) return refreshing;
    refreshing = (async () => {
        await Promise.all([
            request(ANU_URL).then(parseAnu).then((bytes) => { anuBytes = bytes; sources.anu = 'remote'; sourceFallbackReasons.anu = null; })
                .catch((error) => { anuBytes = undefined; sources.anu = 'local fallback'; sourceFallbackReasons.anu = sourceFallbackReason(error); }),
            request(NIST_URL).then(parseNist).then(({ bytes, record }) => { nistBytes = bytes; pulse = record; sources.nist = 'public pulse'; sourceFallbackReasons.nist = null; })
                .catch((error) => { nistBytes = undefined; pulse = undefined; sources.nist = 'local fallback'; sourceFallbackReasons.nist = sourceFallbackReason(error); }),
        ]);
        await reseed();
        return provenance();
    })().finally(() => { refreshing = null; });
    return refreshing;
}
export function addTiming(now) {
    if (!Number.isFinite(now)) return;
    if (lastTiming !== undefined && now > lastTiming) {
        timing.push(now - lastTiming);
        if (timing.length > 32) timing.shift();
        if (!timingTimer) timingTimer = setTimeout(() => {
            timingTimer = undefined;
            // Finish a remote reseed first; do not race two reservoir writers.
            Promise.resolve(refreshing).then(reseed).catch(() => {});
        }, 100);
    }
    lastTiming = now;
}
export function unit() { return word() / 4294967296; }
export function range(min, max, source = unit) {
    if (!Number.isFinite(min) || !Number.isFinite(max) || max < min) throw new RangeError('invalid random range');
    return min + source() * (max - min);
}
export function integer(min, max) {
    if (!Number.isSafeInteger(min) || !Number.isSafeInteger(max) || max < min || max - min >= 4294967296) throw new RangeError('invalid integer range');
    const width = max - min + 1;
    const limit = Math.floor(4294967296 / width) * width;
    let value;
    do { value = word(); } while (value >= limit);
    return min + value % width;
}
export function choose(values) { return values.length ? values[integer(0, values.length - 1)] : undefined; }
export const chance = (probability) => {
    if (!Number.isFinite(probability) || probability < 0 || probability > 1) throw new RangeError('invalid probability');
    return unit() < probability;
};
export async function createPool(domain) {
    if (typeof domain !== 'string' || !domain.length || domain.length > 80) throw new RangeError('invalid pool domain');
    // A snapshot with fresh local bytes, even before remote setup finishes.
    const origin = provenance();
    const value = await hash(join(seed ?? new Uint8Array(0), local(8)));
    let bytes = new Uint8Array(0), at = 0, block = 0;
    // Serialize concurrent consumers so a byte is never reused.
    let pending = Promise.resolve();
    return { pick(limit) {
        if (!Number.isInteger(limit) || limit < 1 || limit > 256) return Promise.reject(new RangeError('pool limit must be 1 to 256'));
        const next = pending.then(async () => {
            const threshold = limit * Math.floor(256 / limit);
            for (;;) {
                if (at === bytes.length) { bytes = await expand(value, domain, block++); at = 0; }
                const n = bytes[at++];
                if (n < threshold) {
                    const result = n % limit;
                    poolDraws.push({ ...origin, domain, limit, result, time: new Date().toISOString() });
                    if (poolDraws.length > 128) poolDraws.shift();
                    return result;
                }
                // An exhausted block is rehashed with a new counter. Never
                // return a rejected byte modulo limit, including offline.
            }
        });
        pending = next.catch(() => {});
        return next;
    } };
}
if (typeof document !== 'undefined') {
    const collectTiming = (event) => { if (event.isTrusted) addTiming(performance.now()); };
    document.addEventListener('pointerdown', collectTiming, { passive: true });
    document.addEventListener('keydown', collectTiming, { passive: true });
    void refreshEntropy().catch(() => {});
}

/* Wada combinations are selected only from the supplied four-colour collection.
 * This route shares the house entropy engine with the logo and motion. */
export function chooseWadaSet(sets) {
    if (!Array.isArray(sets) || !sets.length || sets.some(row => row.colorCount !== 4 || !Array.isArray(row.colors) || row.colors.length !== 4)) return undefined;
    return choose(sets);
}

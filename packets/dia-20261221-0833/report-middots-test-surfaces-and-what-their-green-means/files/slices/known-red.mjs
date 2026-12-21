#!/usr/bin/env node
/* known-red.mjs - regenerate service/Known-RED.md from a real run, instead of writing the claim by hand.
 *
 * Counted at TEST level, the way the suite is read: `node --test service/test/*.test.mjs`. Counting files instead
 * reported 20 red where the suite reports 3, because a file can print "not ok" for its own harness while every
 * test inside it passes (measured 2026-12-17). The file name is looked up case-insensitively: the tree has
 * `Known-RED.md`, and a hardcoded `KNOWN-RED.md` found nothing.
 *
 * Run: node service/tools/known-red.mjs [--check]
 */
import { execFileSync } from 'node:child_process';
import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

/* The write path is derived from where THIS FILE sits, so a copy run from anywhere else used to write to a
 * sibling `service/` that is not the checkout - the run printed "-> <path>" and the checkout's file stayed stale
 * (measured 2026-12-18). Resolve the repo by walking up for service/wrangler.toml and refuse to guess. */
const here = dirname(fileURLToPath(import.meta.url));
function findServiceDir(start) {
    let dir = start;
    for (let i = 0; i < 8; i++) {
        if (existsSync(join(dir, 'service', 'wrangler.toml'))) return join(dir, 'service');
        const up = dirname(dir);
        if (up === dir) break;
        dir = up;
    }
    return null;
}
const serviceDir = findServiceDir(here);
if (!serviceDir) {
    console.error(`no checkout found above ${here}: looked for service/wrangler.toml in it and 8 parents. Run this from service/tools/ inside the repo.`);
    process.exit(1);
}
const repoRoot = resolve(serviceDir, '..');
const testDir = join(serviceDir, 'test');
const checkOnly = process.argv.includes('--check');

/* Two files that differ only in case are two files on a case-sensitive disk: the run writes one and a reader
 * (or `cat`) shows the other, which is exactly how a "1 red, 150 green" stdout line came with a file saying
 * "2 red, 124 green" (measured 2026-12-18). Refuse to guess which one is meant. */
const candidates = readdirSync(serviceDir).filter((f) => /^known-red\.md$/i.test(f));
if (candidates.length > 1) {
    console.error(`two case-variant known-red files in ${serviceDir}: ${candidates.join(', ')} - keep one, delete the other`);
    process.exit(1);
}
const existing = candidates[0];
const OUT = join(serviceDir, existing || 'Known-RED.md');

const files = readdirSync(testDir).filter((f) => /\.test\.mjs$/.test(f)).sort().map((f) => `service/test/${f}`);
let tap = '';
try {
    tap = execFileSync(process.execPath, ['--test', '--test-reporter=tap', ...files], { cwd: repoRoot, stdio: 'pipe', timeout: 1800000 }).toString();
} catch (e) { tap = `${e.stdout || ''}${e.stderr || ''}`.toString(); }

const reds = [], greens = [];
/* Counted the way the suite is read: one line per test FILE, unindented, from `node --test`. A file that prints
   "not ok" for its own harness while its tests pass is exactly the false red this replaces (20 measured that way
   against the suite's own 3). */
/* Counted at BOTH levels and labelled: `node --test` reports top-level tests unindented and nested subtests
 * indented, and its own summary adds them (measured 2026-12-18 on a 4-file fixture: TAP 7 unindented + 2 indented
 * = the summary's 9 tests). Counting only the unindented ones is what made this report 137 green against the
 * suite's 151. Container lines (the file the reporter names for itself) are skipped by NAME, not by indentation,
 * because a container is not a test. */
const containers = [];
for (const line of tap.split('\n')) {
    const m = line.match(/^\s*(not ok|ok) \d+ - (.+?)(?:\s*#.*)?$/);
    if (!m) continue;
    const name = m[2].trim();
    if (/\.mjs$/.test(name) || /^service\//.test(name)) { containers.push(name); continue; }
    if (m[1] === 'not ok') reds.push(name); else greens.push(name);
}
/* node's own summary, read from the same TAP output rather than a second run: it counts tests plus nested
 * subtests and it is the number the suite is quoted with. */
const num = (re) => { const m = tap.match(re); return m ? Number(m[1]) : null; };
const suiteTotal = num(/^# tests (\d+)/m), suitePass = num(/^# pass (\d+)/m), suiteFail = num(/^# fail (\d+)/m);
if (!reds.length && !greens.length) { console.error('no TAP results parsed: the suite printed nothing usable'); process.exit(1); }

/* One source for the table and the counters (2026-12-18): the stdout line and the written file disagreed
 * ("1 red, 150 green" printed while the file said "2 red, 124 green"), which can only happen when the counter
 * and the rows are computed separately. `rows` is the only list; both the table and every count read from it. */
const rows = reds.map((name) => ({ name }));
const summary = { red: rows.length, tests: greens.length, containers: containers.length, total: suiteTotal, pass: suitePass, fail: suiteFail };
const body = [
    '# Known red, generated',
    '',
    'Written by `node service/tools/known-red.mjs` on ' + new Date().toISOString().slice(0, 10) + ' from',
    '`node --test service/test/*.test.mjs`, counted at test level. A row leaves this file when its test goes green;',
    'a red that is not listed is drift, and `--check` exits 1 on it.',
    '',
    '| test |',
    '| --- |',
    ...rows.map((r) => `| \`${r.name}\` |`),
    '',
    `${summary.red} red; ${summary.tests} tests and nested subtests; ${summary.containers} container lines skipped; node --test total ${summary.total ?? 'unmeasured'} (pass ${summary.pass ?? 'unmeasured'}, fail ${summary.fail ?? 'unmeasured'}).`,
    '',
].join('\n');

if (checkOnly) {
    let now = '';
    try { now = readFileSync(OUT, 'utf8'); } catch { /* missing file is drift */ }
    /* Rows in the real file carry more than one cell (`| \`name\` | why it is red |`), so read the first backticked
       cell of any row instead of insisting on a one-column row: a one-column regex matched nothing there and
       reported "file lists 0" against a file that lists 3 (measured 2026-12-17). */
    const listedNames = [...now.matchAll(/^\|\s*`([^`]+)`/gm)].map((m) => m[1].trim()).sort();
    const actualNames = rows.map((r) => r.name).sort();
    /* Only the RED SET is compared (2026-12-18): the file's table is a list of red test names, and totals are not
       comparable across counters - this one counts 105 tests + 46 container lines where node's summary says 151.
       Comparing totals is what turned a matching gate into a mismatch. */
    const sameReds = listedNames.join('|') === actualNames.join('|');
    console.log(`${summary.red} red; ${summary.tests} tests and nested subtests; ${summary.containers} container lines; file lists ${listedNames.length} red (${OUT})`);
    if (!sameReds) {
        const missing = actualNames.filter((n) => !listedNames.includes(n));
        const stale = listedNames.filter((n) => !actualNames.includes(n));
        if (missing.length) console.log(`  red not in file: ${missing.join(', ')}`);
        if (stale.length) console.log(`  listed but no longer red: ${stale.join(', ')}`);
    }
    process.exit(sameReds ? 0 : 1);
}
writeFileSync(OUT, body);
/* Read it back: "wrote" without the bytes on disk is the failure mode that started this (a run said it wrote and
   the checkout's file was still the previous one). */
const written = readFileSync(OUT, 'utf8');
if (written !== body) { console.error(`write did not land: ${OUT} differs from what was written`); process.exit(1); }
console.log(`${summary.red} red; ${summary.tests} tests and nested subtests; ${summary.containers} container lines; node --test total ${summary.total ?? 'unmeasured'} -> ${OUT} (verified on disk, ${written.split('\n').length} lines)`);


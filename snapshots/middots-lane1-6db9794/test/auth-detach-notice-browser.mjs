/* test/auth-detach-notice-browser.mjs - the reason line for a detached session (owner decision 2026-12-12).
 *
 * Two events end a joined session on this device and both used to end it silently: a 401 (the code was changed on
 * another device) and a sign-out in another tab. The contract measured here:
 *   - the reset page says why it is empty, in one line next to the sync status anchor;
 *   - each event has its own sentence;
 *   - it is printed once per fresh mount, not again on a view change, and it closes with the x;
 *   - a JOIN in another tab is not a sign-out: no line, no reset;
 *   - a 401 keeps the unsent aside and still states the reason.
 *
 * Expected on the pre-change client: no line at all, so the notice assertions fail. Exit 1 on any miss.
 */
import { chromium } from 'playwright';
import './check-gate.mjs';
import assert from 'node:assert/strict';
import { serveTree, guardWorkingTree } from './serve-tree.mjs';

const root = new URL('..', import.meta.url).pathname;
const tree = await serveTree(root);
const browser = await chromium.launch({ executablePath: '/usr/bin/google-chrome', headless: true, args: ['--no-sandbox'] });
const failures = [];
const guards = [];
const check = (name, fn) => fn().then(() => console.log(`ok - ${name}`)).catch((e) => { failures.push(name); console.log(`FAIL - ${name}: ${e.message.split('\n')[0]}`); });
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

const CODE_CHANGED = 'the sync code was changed on another device';
const SIGNED_OUT = 'this session was signed out in another tab';
const PIECE = { id: 'p1', title: 'a piece to keep', date: '2026-12-11', blocks: ['line one'] };
const STATE = { pieces: [PIECE], folders: [{ id: 'f1', title: 'folder one', pieces: ['p1'] }], view: 'f1', mode: 'read' };

/* one stub for the whole test; `stateStatus` decides what the boot pull answers, so a 401 can be staged */
async function open({ stateStatus = () => 200, token = 'fixture-owner', seed = {} } = {}) {
    const ctx = await browser.newContext({ serviceWorkers: 'block', viewport: { width: 1280, height: 900 }, hasTouch: true });
    await ctx.addInitScript(({ token, seed }) => {
        try {
            if (token && !localStorage.getItem('middots-sync-token')) localStorage.setItem('middots-sync-token', token);
            for (const [k, v] of Object.entries(seed)) localStorage.setItem(k, v);
        } catch { }
    }, { token, seed });
    const page = await ctx.newPage();
    guards.push(guardWorkingTree(page, { base: tree.base, root }));
    let stateHits = 0;
    await page.route('https://middots-sync.middots.workers.dev/**', async (route) => {
        const path = new URL(route.request().url()).pathname;
        const ok = (body) => route.fulfill({ status: 200, contentType: 'application/json', headers: { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'Authorization,Content-Type' }, body: JSON.stringify(body) });
        if (path === '/state' && route.request().method() === 'GET') {
            stateHits += 1;
            const status = stateStatus(stateHits);
            if (status !== 200) return route.fulfill({ status, contentType: 'application/json', headers: { 'Access-Control-Allow-Origin': '*' }, body: JSON.stringify({ error: 'fixture' }) });
            return ok({ rev: 1, state: STATE });
        }
        if (path === '/whoami') return ok({ accountId: '0'.repeat(47) + '1', kind: 'email', generation: 0 });
        if (path === '/archive') return ok({ pieces: [PIECE], folders: [{ id: 'f1', title: 'folder one', pieces: ['p1'] }] });
        if (path === '/public') return ok({ slots: {} });
        if (path.startsWith('/public') || path === '/fonts') return ok({ fonts: [] });
        if (path === '/auth/config') return ok({ email: true });
        if (path === '/repo/drafts') return ok({ drafts: [] });
        return route.fulfill({ status: 404, contentType: 'application/json', headers: { 'Access-Control-Allow-Origin': '*' }, body: JSON.stringify({ error: 'fixture' }) });
    });
    await page.goto(`${tree.base}/`, { waitUntil: 'load' });
    await page.waitForTimeout(1200);
    return { ctx, page };
}

const noteText = (page) => page.evaluate(() => {
    const n = document.querySelectorAll('#session-reset-note');
    return { count: n.length, text: n[0]?.innerText?.replace(/\s+/g, ' ').trim() ?? '' };
});

/* ---- A: a 401 resets the page and says why ---- */
{
    /* the first pull answers 401; the reloaded page's pull answers 200 */
    const { ctx, page } = await open({ stateStatus: (n) => (n === 1 ? 401 : 200) });
    await page.waitForTimeout(1500);
    await check('A1 the reset page shows the reason line', async () => {
        const n = await noteText(page);
        assert.equal(n.count, 1, `found ${n.count} reason lines`);
        assert.ok(n.text.length > 0, 'the reason line is empty');
    });
    await check('A2 it names the 401 cause', async () => {
        const n = await noteText(page);
        assert.match(n.text, new RegExp(CODE_CHANGED), `line reads ${JSON.stringify(n.text)}`);
    });
    await check('A3 the reason is consumed, not left for the next load', async () => {
        const left = await page.evaluate(() => sessionStorage.getItem('middots-session-note'));
        assert.equal(left, null, `sessionStorage still holds ${JSON.stringify(left)}`);
    });
    await check('A4 a view change does not print it again', async () => {
        const btn = page.locator('.folder-jump-button').first();
        if (await btn.count()) await btn.click().catch(() => { });
        else await page.locator('button[aria-label="home"]').first().click().catch(() => { });
        await page.waitForTimeout(800);
        const n = await noteText(page);
        assert.equal(n.count, 1, `after the view change there are ${n.count} reason lines`);
        assert.match(n.text, new RegExp(CODE_CHANGED), `line reads ${JSON.stringify(n.text)}`);
    });
    await check('A5 the x closes it', async () => {
        const x = page.locator('#session-reset-note button[aria-label="dismiss notice"]').first();
        assert.ok(await x.count(), 'the reason line has no x to close it');
        await x.click();
        await page.waitForTimeout(400);
        const n = await noteText(page);
        assert.equal(n.count, 0, 'the reason line is still there after the x');
    });
    await check('A6 and it stays closed across a view change', async () => {
        const btn = page.locator('.folder-jump-button').first();
        if (await btn.count()) await btn.click().catch(() => { });
        await page.waitForTimeout(800);
        const n = await noteText(page);
        assert.equal(n.count, 0, 'the reason line came back after a view change');
    });
    await check('A7 a later load does not print it again', async () => {
        await page.reload({ waitUntil: 'load' });
        await page.waitForTimeout(1500);
        const n = await noteText(page);
        assert.equal(n.count, 0, 'the reason line was printed again on a later load');
    });
    await ctx.close();
}

/* ---- B: a sign-out in another tab is the same outcome, with its own sentence ---- */
{
    const { ctx, page } = await open();
    await page.waitForTimeout(1200);
    const other = await ctx.newPage();
    await other.goto(`${tree.base}/`, { waitUntil: 'domcontentloaded' });
    await check('B1 a sign-out in another tab prints its own reason', async () => {
        await other.evaluate(() => localStorage.removeItem('middots-sync-token'));
        await page.waitForTimeout(2500);
        const n = await noteText(page);
        assert.equal(n.count, 1, `found ${n.count} reason lines`);
        assert.match(n.text, new RegExp(SIGNED_OUT), `line reads ${JSON.stringify(n.text)}`);
    });
    await ctx.close();
}

/* ---- N: a join in another tab is not a sign-out ---- */
{
    const { ctx, page } = await open();
    await page.waitForTimeout(1200);
    const other = await ctx.newPage();
    await other.goto(`${tree.base}/`, { waitUntil: 'domcontentloaded' });
    await check('N1 a join in another tab writes no reason and does not reset the page', async () => {
        await page.evaluate(() => { window.__alive = 1; });
        await other.evaluate(() => localStorage.setItem('middots-sync-token', 'another-device-token'));
        await page.waitForTimeout(2000);
        const alive = await page.evaluate(() => window.__alive === 1).catch(() => false);
        const n = await noteText(page);
        assert.ok(alive, 'the page reloaded on a join in another tab');
        assert.equal(n.count, 0, 'a join in another tab printed a reason line');
        const kept = await page.evaluate(() => localStorage.getItem('middots-sync-token'));
        assert.equal(kept, 'another-device-token', `the joined code was not taken: ${JSON.stringify(kept)}`);
    });
    await ctx.close();
}

/* ---- R: a 401 with an unsent aside keeps it and still states the reason ---- */
{
    const seed = { 'middots-unsent-401-0': JSON.stringify({ at: 0, state: { pieces: [PIECE] } }) };
    const { ctx, page } = await open({ stateStatus: (n) => (n === 1 ? 401 : 200), seed });
    await page.waitForTimeout(1800);
    await check('R1 a 401 keeps the unsent aside', async () => {
        const kept = await page.evaluate(() => localStorage.getItem('middots-unsent-401-0'));
        assert.ok(kept, 'the unsent aside was removed by the reset');
    });
    await check('R2 and still states the reason', async () => {
        const n = await noteText(page);
        assert.equal(n.count, 1, `found ${n.count} reason lines`);
        assert.match(n.text, new RegExp(CODE_CHANGED), `line reads ${JSON.stringify(n.text)}`);
    });
    await ctx.close();
}

/* ---- W: a wipe in another tab looks exactly like a sign-out here (the card's known limit) ---- */
{
    const { ctx, page } = await open();
    await page.waitForTimeout(1200);
    const other = await ctx.newPage();
    await other.goto(`${tree.base}/`, { waitUntil: 'domcontentloaded' });
    await check('W1 a wipe in another tab reads as a sign-out in this tab (known limit)', async () => {
        /* the whole-device wipe removes every middots key, this page's code included */
        await other.evaluate(() => {
            for (const k of Object.keys(localStorage)) if (k.startsWith('middots')) localStorage.removeItem(k);
        });
        await page.waitForTimeout(2500);
        const n = await noteText(page);
        assert.equal(n.count, 1, `found ${n.count} reason lines`);
        assert.match(n.text, new RegExp(SIGNED_OUT), `line reads ${JSON.stringify(n.text)} - the limit on the card is that a wipe and a sign-out are not told apart here`);
    });
    await ctx.close();
}

await browser.close();
await tree.close?.();
for (const g of guards) await g.assert?.();
if (failures.length) { console.log(`\n${failures.length} FAILED: ${failures.join(', ')}`); process.exit(1); }
console.log('auth detach notice: all checks passed');

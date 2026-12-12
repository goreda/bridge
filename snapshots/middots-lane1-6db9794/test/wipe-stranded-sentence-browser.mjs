/* test/wipe-stranded-sentence-browser.mjs - what the page says when a cleanup stopped part way.
 *
 * Owner decision 2026-12-12, from the measured stranded case: part of a profile can be deleted while the rest is
 * unreachable, and the sentence the user meets has to carry three facts - something was already removed, the
 * profile is locked by a cleanup that did not finish, and there is a way to finish it. It also has to be on the
 * page the reset lands on, not only inside the account panel.
 *
 * The marker is seeded the way the client writes it after a 500 resumable: {v:2, kind:'wipe-unknown', at,
 * account, resumable:true}. Expected on the current client: no such line on the page, so these checks are red.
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

const PIECE = { id: 'p1', title: 'a piece', date: '2026-12-11', blocks: ['line one'] };
const STATE = { pieces: [PIECE], folders: [{ id: 'f1', title: 'folder one', pieces: ['p1'] }], view: 'f1', mode: 'read' };

async function boot({ resumable = true } = {}) {
    const ctx = await browser.newContext({ serviceWorkers: 'block', viewport: { width: 1280, height: 900 }, hasTouch: true });
    await ctx.addInitScript(async ({ resumable }) => {
        try {
            localStorage.setItem('middots-sync-token', 'fixture-owner');
            const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode('fixture-owner'));
            const account = [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, '0')).join('');
            localStorage.setItem('unknown-wipe-v1', JSON.stringify({ v: 2, kind: 'wipe-unknown', at: new Date().toISOString(), account, resumable }));
        } catch { }
    }, { resumable });
    const page = await ctx.newPage();
    guards.push(guardWorkingTree(page, { base: tree.base, root }));
    await page.route('https://middots-sync.middots.workers.dev/**', async (route) => {
        const path = new URL(route.request().url()).pathname;
        const ok = (body) => route.fulfill({ status: 200, contentType: 'application/json', headers: { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'Authorization,Content-Type' }, body: JSON.stringify(body) });
        if (path === '/state' && route.request().method() === 'GET') return ok({ rev: 1, state: STATE });
        if (path === '/whoami') return ok({ accountId: '0'.repeat(47) + '1', kind: 'email', generation: 0 });
        if (path === '/archive') return ok({ pieces: [PIECE], folders: [{ id: 'f1', title: 'folder one', pieces: ['p1'] }] });
        if (path === '/public') return ok({ slots: {} });
        if (path.startsWith('/public') || path === '/fonts') return ok({ fonts: [] });
        if (path === '/auth/config') return ok({ email: true });
        if (path === '/repo/drafts') return ok({ drafts: [] });
        return route.fulfill({ status: 404, contentType: 'application/json', headers: { 'Access-Control-Allow-Origin': '*' }, body: JSON.stringify({ error: 'fixture' }) });
    });
    await page.goto(`${tree.base}/`, { waitUntil: 'load' });
    await page.waitForTimeout(1500);
    return { ctx, page };
}

/* the line the reset lands on, read from the page itself - the account panel is never opened here */
const pageLine = (page) => page.evaluate(() => {
    const n = document.querySelector('#wipe-stranded-note');
    return n ? n.innerText.replace(/\s+/g, ' ').trim() : '';
});

{
    const { ctx, page } = await boot();
    await check('S1 the page itself carries a line about the unfinished cleanup', async () => {
        const line = await pageLine(page);
        assert.ok(line.length > 0, 'no #wipe-stranded-note on the page (the sentence lives only in the account panel)');
    });
    await check('S2 it says part of the profile was already deleted', async () => {
        const line = await pageLine(page);
        assert.match(line, /deleted|gone|removed/i, `line reads ${JSON.stringify(line)}`);
    });
    await check('S3 it says the profile is locked until the cleanup finishes', async () => {
        const line = await pageLine(page);
        assert.match(line, /lock|cannot be opened|closed/i, `line reads ${JSON.stringify(line)}`);
    });
    await check('S4 it says how to finish it', async () => {
        const line = await pageLine(page);
        assert.match(line, /finish/i, `line reads ${JSON.stringify(line)}`);
        assert.match(line, /wipe again|same code|try the wipe/i, `line reads ${JSON.stringify(line)}`);
    });
    await check('S5 it does not claim nothing is confirmed while deletion happened', async () => {
        const line = await pageLine(page);
        assert.equal(/physical deletion is not confirmed/i.test(line), false, `line still says ${JSON.stringify(line)}`);
    });
    await ctx.close();
}

/* a marker with no resumable outcome is the old unknown shape: the page must not claim a partial deletion */
{
    const { ctx, page } = await boot({ resumable: false });
    await check('S6 without a resumable outcome the page does not claim a partial deletion', async () => {
        const line = await pageLine(page);
        assert.equal(/deleted|gone|removed/i.test(line), false, `line reads ${JSON.stringify(line)}`);
    });
    await ctx.close();
}

await browser.close();
await tree.close?.();
for (const g of guards) await g.assert?.();
if (failures.length) { console.log(`\n${failures.length} FAILED: ${failures.join(', ')}`); process.exit(1); }
console.log('wipe stranded sentence: all checks passed');

/* Presentation recovery only. Server authorization remains authoritative.
 * Three automatic retries per mounted probe, no writes and no persisted grant.
 *
 * A refusal is read as three different facts, never as one:
 * - 401 'not joined': the service does not accept this session's credential. The FIRST one gets one
 *   quick second look (a page that loaded mid-rotation must not lose the credential); the SECOND
 *   consecutive one is the revocation the caller may act on.
 * - 403 'not admin': the session is valid, it is simply not the admin session. Never a revocation,
 *   never a retry: the same session stays, and a later join re-verifies it.
 * - 5xx / 408 / a thrown network error: the server or the network, not the session. Retried on the
 *   probe's own budget, honoring Retry-After.
 * - anything else that is not ok: a refusal whose word this file does not know. It is neither a revocation
 *   nor a dead server, so it must not be dropped. Before, it was neither retried nor reported, and the probe
 *   went silent for the rest of the mount. It takes the retrying path now, inside the same budget.
 * 429 is deliberately not retried here: a server budget signal is not a transient-network hint.
 */
export function startAdminProbe({ token, current, request, onResult, onError,
    schedule = setTimeout, cancel = clearTimeout }) {
    const delays = [5000, 15000, 45000];
    let stopped = false, timer = null, retry = 0, controller = null, refusals = 0, quick = false;
    const valid = () => !stopped && token() === current;
    function again(minimumDelay = 0) {
        if (!valid() || retry >= delays.length) return;
        timer = schedule(() => { timer = null; void run(); }, Math.max(delays[retry++], minimumDelay));
    }
    function soon() { // one quick second look at a refused session, outside the probe's own retry budget
        if (!valid() || quick) return;
        quick = true;
        timer = schedule(() => { timer = null; void run(); }, 3000);
    }
    async function run() {
        if (!valid()) return;
        controller = new AbortController();
        const active = controller;
        const timeout = schedule(() => active.abort(), 10000);
        try {
            const response = await request(active.signal);
            if (!valid()) return;
            let denial = null;
            if (!response.ok && (response.status === 401 || response.status === 403))
                denial = await response.json().catch(() => null);
            if (!valid()) return;
            const notJoined = response.status === 401 && denial?.error === 'not joined';
            const notAdmin = response.status === 403 && denial?.error === 'not admin';
            const temporary = !response.ok && !notJoined && !notAdmin && (response.status >= 500 || response.status === 408);
            /* An unclassified refusal is an answer we cannot read: it is its own fact and it is retried.
             * 429 keeps the exclusion below, it is a budget signal and not a transient hint. */
            const unclassified = !response.ok && !notJoined && !notAdmin && !temporary && response.status !== 429;
            const retryable = temporary || unclassified;
            const revoked = notJoined && refusals >= 1; // the second consecutive refusal, never the first
            refusals = notJoined ? refusals + 1 : 0;
            onResult({ allowed: response.ok, revoked, notJoined, notAdmin, temporary, unclassified, retryable, status: response.status, refusals });
            if (notJoined && !revoked) soon();
            else if (retryable) {
                const hint = response.headers?.get('Retry-After');
                const seconds = hint && /^\d+$/.test(hint) ? Number(hint) * 1000 : 0;
                const until = hint && !seconds ? Date.parse(hint) - Date.now() : 0;
                again(Math.max(0, seconds || until || 0));
            }
            // 429 is deliberately not retried here: a server budget signal is not a
            // transient-network hint. A separate scoped design must honor Retry-After.
        } catch {
            if (valid()) { onError(); again(); }
        } finally {
            cancel(timeout);
            if (controller === active) controller = null;
        }
    }
    if (current) void run();
    return () => { stopped = true; if (timer !== null) cancel(timer); controller?.abort(); };
}

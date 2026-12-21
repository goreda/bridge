        import('./admin-transcribe-budget.js?v=20261219-dispatch-subreason-r1').then((m) => {
            if (canceled || token() !== current) return null;
            probeBudget = m.createRequestBudget({ scope: probeScope });
            return probeBudget.reserve('other').then(() => {
                if (canceled || token() !== current || (localStorage.getItem('middots-sync-base-scope') || 'unknown-profile') !== probeScope) return null;
                return fetch(`${SYNC_URL}/api/transcribe/v1/counters`, { headers: { Authorization: `Bearer ${current}` } });
            });
        })
            .then((r) => (r?.ok ? import('./transcribe-mount.js?v=20261219-dispatch-subreason-r1') : null))

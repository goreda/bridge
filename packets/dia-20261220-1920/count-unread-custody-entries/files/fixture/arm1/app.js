        return H.map(x => (x >>> 0).toString(16).padStart(8, '0')).join('');
    };
    const heldHash = sha256Hex;
    const loadAdminCustody = (scope = custodyScope()) => {
        const c = { local: [], base: [] };
        const add = (slot, raw) => { if (c[slot] && !c[slot].some(x => JSON.stringify(x) === JSON.stringify(raw))) c[slot].push(raw); };
        try {
            const prefix = HELD_PREFIX + scope + ':';
            for (const k of Object.keys(localStorage)) {
                if (!k.startsWith(prefix)) continue;
                try { const p = JSON.parse(localStorage.getItem(k)); if (p && p.v === 1 && p.scope === scope) add(p.slot, p.raw); } catch { c.unread = (c.unread || 0) + 1; }
            }
        } catch { }
        for (const p of adminCustodyPending.current) if (p.scope === scope) add(p.slot, p.raw);
        return c;
    };
    // write one raw value under its own key; true only when the stored value reads back identical (or is already there)
    const writeHeld = (scope, slot, raw) => {
        const value = JSON.stringify({ v: 1, scope, slot, raw });
        const key = HELD_PREFIX + scope + ':' + slot + ':' + heldHash(JSON.stringify(raw));
        const cur = localStorage.getItem(key);
        if (cur === value) return true;
        if (cur != null) return false; // occupied by different content (needs a SHA-256 collision): fail closed, never overwrite
        localStorage.setItem(key, value);
        return localStorage.getItem(key) === value;
    };
    const flushAdminCustody = () => {
        const left = [];
        for (const p of adminCustodyPending.current) { let ok = false; try { ok = writeHeld(p.scope, p.slot, p.raw); } catch { } if (!ok) left.push(p); }
        adminCustodyPending.current = left;
        adminCustodyDirty.current = left.length > 0;
        return left.length === 0;
    };
    const holdAdminRaw = (slot, raw, scope = custodyScope()) => {
        const text = JSON.stringify(raw);
        if (loadAdminCustody(scope)[slot].some(x => JSON.stringify(x) === text)) return false;
        let ok = false;
        try { ok = writeHeld(scope, slot, JSON.parse(text)); } catch { }
        if (!ok) { adminCustodyPending.current = [...adminCustodyPending.current, { scope, slot, raw: JSON.parse(text) }]; adminCustodyDirty.current = true; }
        return true;

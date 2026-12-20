    };
    /* after leaving sync: clear everything this page keeps in the browser (its own keys only - the
       github.io origin is shared) and reload into a fresh page, as a first visit would see it */
    const resetDevice = ({ preserveLegacy = true } = {}) => {
        wiping.current = true;
        const gone = [];
        try {
            for (const k of Object.keys(localStorage))
                if (resetRemoves(k, preserveLegacy)) { localStorage.removeItem(k); gone.push(k); }
        } catch {
        }
        void forgetAllFonts().finally(() => {
            location.replace(location.pathname + location.search);
        });
    };
    const wipeDevice = () => {
        // The closing curtain precedes the fresh-visit logo; the page may not write
        // a provisional empty state while it waits to reload.

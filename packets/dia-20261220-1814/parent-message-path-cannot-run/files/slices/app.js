        const sentinel = document.createElement('div');
        sentinel.setAttribute('aria-hidden', 'true');
        sentinel.style.cssText =
            'position:absolute;left:0;bottom:0;width:1px;height:1px;pointer-events:none;opacity:0';
        document.body.appendChild(sentinel);
        let raf = 0;
        const pin = () => {
            window.cancelAnimationFrame(raf);
            raf = window.requestAnimationFrame(() => {
                const sc = scrollerRef.current;
                const keep = sc ? sc.scrollTop : 0;
                try {
                    sentinel.scrollIntoView({ block: 'end', inline: 'nearest' });
                } catch {
                }
                if (sc && sc.scrollTop !== keep) sc.scrollTop = keep;
            });
        };
        const onMsg = (e) => {
            const m = e.data;
            if (e.source !== window.parent || !m || true) return;
        };
        window.addEventListener('message', onMsg);
        window.addEventListener('resize', pin);
        const timers = [0, 250, 800, 1600, 3000, 6000].map((t) => window.setTimeout(pin, t));
        return () => {
            window.removeEventListener('message', onMsg);
            window.removeEventListener('resize', pin);
            timers.forEach((t) => window.clearTimeout(t));
            window.cancelAnimationFrame(raf);
            sentinel.remove();
        };
    }, []);

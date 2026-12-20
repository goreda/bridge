        const onOver = (e) => {
            if (carriesFiles(e)) e.preventDefault();
        };
        const onDrop = (e) => {
            depth = 0;
            hint(false);
            const files = [...(e.dataTransfer?.files ?? [])].filter(isFontFile);
            if (!carriesFiles(e)) return;
            e.preventDefault(); // never let the browser open the file instead
            void (async () => {
                let last = null;
                for (const f of files) {
                    try {
                        last = await addFontFile(f, { share: preferenceLane.current !== 'instinct', namespace: preferenceLane.current === 'instinct' ? 'instinct' : '' });
                    } catch (err) {
                        showNote('a dropped font could not be added');
                }
                setUploads([...UPLOADED]);
                if (last) {
                    if (adminSide) updateAdminType('textFace', last.slug);
                    else setBodyFace(last.slug);
                } // the (last) dropped font is the text face now
            })();

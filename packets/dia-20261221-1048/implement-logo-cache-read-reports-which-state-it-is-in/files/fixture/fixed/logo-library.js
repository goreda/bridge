import { readHomeLogo } from './public-logo.js?v=20261219-dispatch-subreason-r1';
import { unit as randomUnit, range } from './random.js?v=20261219-dispatch-subreason-r1';
/* Logo tango library: data validation, random lives and shared preview state.
 * Existing marks remain in reading.js; this module only supplies additions.
 * The JSON is public display copy, never profile data or credentials.
 */
export const LIBRARY_PATH = 'logo-phrases.json';
export const RANGE_LIMITS = {
    key: [25, 700], seam: [0, 3000], slip: [0, .22], notice: [0, 900],
    erase: [25, 250], rest: [2500, 17000], deathMul: [.5, 1.6],
};
export const DEFAULT_RANGES = {
    key: [70, 180], seam: [150, 650], slip: [.02, .12], notice: [250, 600],
    erase: [55, 150], rest: [4500, 11000], deathMul: [.65, 1.3],
};
export const DEATH_NAMES = ['steady', 'held', 'cut', 'selectall', 'front', 'growsel'];
export { unit as randomUnit } from './random.js?v=20261219-dispatch-subreason-r1';
const split = (text) => Array.from(new Intl.Segmenter(undefined, { granularity: 'grapheme' }).segment(text), (s) => s.segment);
const sample = ([lo, hi], random = randomUnit) => range(lo, hi, random);
export function normalizeLibrary(value) {
    if (!value || value.version !== 1 || !Array.isArray(value.phrases) || value.phrases.length > 200) throw new Error('invalid phrase library');
    const ids = new Set();
    return { version: 1, homeLogo: value.homeLogo === 'beta' ? 'beta' : 'main', phrases: value.phrases.map((row) => {
        if (!row || typeof row.id !== 'string' || !/^[a-zA-Z0-9-]{1,80}$/.test(row.id) || ids.has(row.id)) throw new Error('invalid phrase id');
        ids.add(row.id);
        if (typeof row.text !== 'string' || !row.text.trim() || split(row.text).length > 80 || /[\u0000-\u001f\u007f]/.test(row.text)) throw new Error('phrase needs 1 to 80 characters on one line');
        const ranges = {};
        for (const [key, bounds] of Object.entries(RANGE_LIMITS)) {
            const range = row.ranges?.[key] ?? DEFAULT_RANGES[key];
            if (!Array.isArray(range) || range.length !== 2 || range.some((n) => typeof n !== 'number' || !Number.isFinite(n)) || range[0] < bounds[0] || range[1] > bounds[1] || range[0] > range[1]) throw new Error(`invalid ${key} range`);
            ranges[key] = [...range];
        }
        const deaths = row.deaths ?? DEATH_NAMES;
        if (!Array.isArray(deaths) || !deaths.length || deaths.some((d) => !DEATH_NAMES.includes(d))) throw new Error('choose at least one ending');
        return { id: row.id, text: row.text, logo: row.logo === 'main' || row.logo === 'admin' || row.logo === 'beta' ? row.logo : 'both', ranges, deaths: [...new Set(deaths)] };
    }) };
}
export function newPhrase(text, random = randomUnit, logo = 'both') {
    // New phrases start with their own random envelope, then remain editable.
    const ranges = Object.fromEntries(Object.entries(DEFAULT_RANGES).map(([key, range]) => {
        const span = range[1] - range[0];
        return [key, [range[0] + random() * span * .35, range[1] - random() * span * .35].map((n) => key === 'slip' || key === 'deathMul' ? +n.toFixed(3) : Math.round(n))];
    }));
    return normalizeLibrary({ version: 1, phrases: [{ id: crypto.randomUUID(), text, ranges, logo }] }).phrases[0];
}
export function generateLife(row, random = randomUnit) {
    const phrase = normalizeLibrary({ version: 1, phrases: [row] }).phrases[0];
    const h = Object.fromEntries(Object.entries(phrase.ranges).map(([key, range]) => [key, sample(range, random)]));
    h.rest = [h.rest, h.rest];
    h.deaths = phrase.deaths;
    const letters = split(phrase.text), birth = [];
    let typed = [];
    const frame = (wait, extra = {}) => ({ text: typed.join(''), caret: typed.join('').length, wait: Math.max(24, Math.round(wait)), ...extra });
    for (const c of letters) {
        if (random() < h.slip && /[a-z]/i.test(c)) {
            typed.push('abcdefghijklmnopqrstuvwxyz'[Math.floor(random() * 26)]);
            birth.push(frame(h.key + h.notice));
            typed.pop(); birth.push(frame(h.erase));
        }
        typed.push(c); birth.push(frame(c === ' ' ? h.seam : h.key * (.7 + random() * .6)));
    }
    return { word: phrase.text, hand: h, birth, custom: true, letters };
}
export function generateDeath(life, name, random = randomUnit) {
    const letters = life.letters, word = life.word;
    const wait = (ms) => Math.max(24, Math.round(ms * life.hand.deathMul * (.7 + random() * .6)));
    const empty = { text: '', caret: 0, wait: wait(200) };
    if (name === 'cut') return [empty];
    if (name === 'selectall') return [{ text: word, caret: word.length, sel: [0, word.length], wait: wait(650) }, empty];
    if (name === 'growsel') return [...letters.map((_, i) => ({ text: word, caret: word.length, sel: [letters.slice(0, letters.length - i - 1).join('').length, word.length], wait: wait(70) })), empty];
    return letters.map((_, i) => {
        const text = (name === 'front' ? letters.slice(i + 1) : letters.slice(0, letters.length - i - 1)).join('');
        return { text, caret: name === 'front' ? 0 : text.length, wait: wait(name === 'held' ? i === 0 ? 430 : 30 : 85) };
    });
}
// Cache only the public selector, never profile content. Storage can be unavailable.
const HOME_LOGO_CACHE_KEY = 'middots-home-logo-v1';
let cacheState = 'absent';
const cachedHomeLogo = (() => {
    try {
        const value = localStorage.getItem(HOME_LOGO_CACHE_KEY);
        if (value === null) { cacheState = 'absent'; return null; }
        if (value === 'main' || value === 'beta') { cacheState = 'stored'; return value; }
        cacheState = 'invalid'; return null;
    } catch { cacheState = 'unreadable'; return null; }
})();
export const homeLogoCacheState = () => cacheState;
let library = { version: 1, phrases: [], homeLogo: cachedHomeLogo ?? 'main' }, loading;
let ready = cachedHomeLogo !== null;
export const libraryReady = () => ready;
const listeners = new Set();
export const getLibrary = () => library;
export function setLibrary(value) {
    library = normalizeLibrary(value);
    ready = true;
    try { localStorage.setItem(HOME_LOGO_CACHE_KEY, library.homeLogo); cacheState = 'stored'; }
    catch { cacheState = 'write-failed'; }
    for (const cb of listeners) cb(library);
    return library;
}
export const subscribeLibrary = (cb) => { listeners.add(cb); return () => listeners.delete(cb); };
export function loadLibrary() {
    if (!loading) loading = Promise.all([
        fetch(new URL(LIBRARY_PATH, import.meta.url), { cache: 'no-store' })
            .then((r) => { if (!r.ok) throw new Error('phrase library did not load'); return r.json(); }),
        readHomeLogo(null),
    ]).then(([value, live]) => setLibrary({ ...value, homeLogo: live ?? value.homeLogo }))
        .catch(() => {
            ready = true;
            for (const cb of listeners) cb(library);
            return library;
        });
    return loading;
}
/* a phrase belongs to the middots logo ('main'), the middots admin logo ('admin'), or both (the older phrases) */
export const forLogo = (row, scope) => !scope || (row.logo === 'both' && scope !== 'beta') || row.logo === scope;
export function logoPool(originals, scope) { return [...originals, ...(scope === 'beta' ? BETA_PHRASES.map((row) => ({ word: row.text, row })) : []), ...library.phrases.filter((row) => forLogo(row, scope)).map((row) => ({ word: row.text, row }))]; }
export function drawLogo(originals, random = randomUnit, scope) {
    const pool = logoPool(originals, scope);
    if (!pool.length) return null;
    const selected = pool[Math.floor(random() * pool.length)];
    return selected.row ? generateLife(selected.row, random) : selected;
}

/* Beta has its own additive repertoire; the original main/admin marks stay frozen. */
export const BETA_PHRASES = [
  {
    "id": "beta-01",
    "text": "middots beta",
    "logo": "beta",
    "ranges": {
      "key": [
        55,
        105
      ],
      "seam": [
        200,
        500
      ],
      "slip": [
        0,
        0.02
      ],
      "notice": [
        280,
        500
      ],
      "erase": [
        50,
        95
      ],
      "rest": [
        4500,
        7500
      ],
      "deathMul": [
        0.65,
        1.0
      ]
    },
    "deaths": [
      "steady",
      "held"
    ]
  },
  {
    "id": "beta-02",
    "text": "middots \u00b7 beta",
    "logo": "beta",
    "ranges": {
      "key": [
        59,
        112
      ],
      "seam": [
        217,
        523
      ],
      "slip": [
        0,
        0.03
      ],
      "notice": [
        280,
        509
      ],
      "erase": [
        53,
        99
      ],
      "rest": [
        4650,
        7720
      ],
      "deathMul": [
        0.675,
        1.02
      ]
    },
    "deaths": [
      "selectall",
      "cut"
    ]
  },
  {
    "id": "beta-03",
    "text": "middots beta \u00b7 \u00b7",
    "logo": "beta",
    "ranges": {
      "key": [
        63,
        119
      ],
      "seam": [
        234,
        546
      ],
      "slip": [
        0,
        0.04
      ],
      "notice": [
        280,
        518
      ],
      "erase": [
        56,
        103
      ],
      "rest": [
        4800,
        7940
      ],
      "deathMul": [
        0.7000000000000001,
        1.04
      ]
    },
    "deaths": [
      "growsel",
      "steady"
    ]
  },
  {
    "id": "beta-04",
    "text": "middots (beta)",
    "logo": "beta",
    "ranges": {
      "key": [
        67,
        126
      ],
      "seam": [
        251,
        569
      ],
      "slip": [
        0,
        0.05
      ],
      "notice": [
        280,
        527
      ],
      "erase": [
        59,
        107
      ],
      "rest": [
        4950,
        8160
      ],
      "deathMul": [
        0.7250000000000001,
        1.06
      ]
    },
    "deaths": [
      "front",
      "held"
    ]
  },
  {
    "id": "beta-05",
    "text": "middots [beta]",
    "logo": "beta",
    "ranges": {
      "key": [
        71,
        133
      ],
      "seam": [
        268,
        592
      ],
      "slip": [
        0,
        0.06
      ],
      "notice": [
        280,
        536
      ],
      "erase": [
        62,
        111
      ],
      "rest": [
        5100,
        8380
      ],
      "deathMul": [
        0.75,
        1.08
      ]
    },
    "deaths": [
      "steady",
      "held"
    ]
  },
  {
    "id": "beta-06",
    "text": "middots beta\u2026",
    "logo": "beta",
    "ranges": {
      "key": [
        75,
        140
      ],
      "seam": [
        285,
        615
      ],
      "slip": [
        0,
        0.02
      ],
      "notice": [
        280,
        545
      ],
      "erase": [
        65,
        115
      ],
      "rest": [
        5250,
        8600
      ],
      "deathMul": [
        0.775,
        1.1
      ]
    },
    "deaths": [
      "selectall",
      "cut"
    ]
  },
  {
    "id": "beta-07",
    "text": "middots / beta",
    "logo": "beta",
    "ranges": {
      "key": [
        79,
        147
      ],
      "seam": [
        302,
        638
      ],
      "slip": [
        0,
        0.03
      ],
      "notice": [
        280,
        554
      ],
      "erase": [
        68,
        119
      ],
      "rest": [
        5400,
        8820
      ],
      "deathMul": [
        0.8,
        1.12
      ]
    },
    "deaths": [
      "growsel",
      "steady"
    ]
  },
  {
    "id": "beta-08",
    "text": "middots : beta",
    "logo": "beta",
    "ranges": {
      "key": [
        83,
        154
      ],
      "seam": [
        319,
        661
      ],
      "slip": [
        0,
        0.04
      ],
      "notice": [
        280,
        563
      ],
      "erase": [
        71,
        123
      ],
      "rest": [
        5550,
        9040
      ],
      "deathMul": [
        0.8250000000000001,
        1.1400000000000001
      ]
    },
    "deaths": [
      "front",
      "held"
    ]
  },
  {
    "id": "beta-09",
    "text": "middots beta?",
    "logo": "beta",
    "ranges": {
      "key": [
        87,
        161
      ],
      "seam": [
        336,
        684
      ],
      "slip": [
        0,
        0.05
      ],
      "notice": [
        280,
        572
      ],
      "erase": [
        74,
        127
      ],
      "rest": [
        5700,
        9260
      ],
      "deathMul": [
        0.8500000000000001,
        1.16
      ]
    },
    "deaths": [
      "steady",
      "held"
    ]
  },
  {
    "id": "beta-10",
    "text": "middots beta.",
    "logo": "beta",
    "ranges": {
      "key": [
        91,
        168
      ],
      "seam": [
        353,
        707
      ],
      "slip": [
        0,
        0.06
      ],
      "notice": [
        280,
        581
      ],
      "erase": [
        77,
        131
      ],
      "rest": [
        5850,
        9480
      ],
      "deathMul": [
        0.875,
        1.18
      ]
    },
    "deaths": [
      "selectall",
      "cut"
    ]
  },
  {
    "id": "beta-11",
    "text": "middots beta \u00b7",
    "logo": "beta",
    "ranges": {
      "key": [
        95,
        175
      ],
      "seam": [
        370,
        730
      ],
      "slip": [
        0,
        0.02
      ],
      "notice": [
        280,
        590
      ],
      "erase": [
        80,
        135
      ],
      "rest": [
        6000,
        9700
      ],
      "deathMul": [
        0.9,
        1.2
      ]
    },
    "deaths": [
      "growsel",
      "steady"
    ]
  },
  {
    "id": "beta-12",
    "text": "middots \u00b7 \u00b7 beta",
    "logo": "beta",
    "ranges": {
      "key": [
        99,
        182
      ],
      "seam": [
        387,
        753
      ],
      "slip": [
        0,
        0.03
      ],
      "notice": [
        280,
        599
      ],
      "erase": [
        83,
        139
      ],
      "rest": [
        6150,
        9920
      ],
      "deathMul": [
        0.925,
        1.22
      ]
    },
    "deaths": [
      "front",
      "held"
    ]
  },
  {
    "id": "beta-13",
    "text": "middots <beta>",
    "logo": "beta",
    "ranges": {
      "key": [
        103,
        189
      ],
      "seam": [
        404,
        776
      ],
      "slip": [
        0,
        0.04
      ],
      "notice": [
        280,
        608
      ],
      "erase": [
        86,
        143
      ],
      "rest": [
        6300,
        10140
      ],
      "deathMul": [
        0.9500000000000001,
        1.24
      ]
    },
    "deaths": [
      "steady",
      "held"
    ]
  },
  {
    "id": "beta-14",
    "text": "middots beta_",
    "logo": "beta",
    "ranges": {
      "key": [
        107,
        196
      ],
      "seam": [
        421,
        799
      ],
      "slip": [
        0,
        0.05
      ],
      "notice": [
        280,
        617
      ],
      "erase": [
        89,
        147
      ],
      "rest": [
        6450,
        10360
      ],
      "deathMul": [
        0.9750000000000001,
        1.26
      ]
    },
    "deaths": [
      "selectall",
      "cut"
    ]
  },
  {
    "id": "beta-15",
    "text": "middots beta /",
    "logo": "beta",
    "ranges": {
      "key": [
        111,
        203
      ],
      "seam": [
        438,
        822
      ],
      "slip": [
        0,
        0.06
      ],
      "notice": [
        280,
        626
      ],
      "erase": [
        92,
        151
      ],
      "rest": [
        6600,
        10580
      ],
      "deathMul": [
        1.0,
        1.28
      ]
    },
    "deaths": [
      "growsel",
      "steady"
    ]
  },
  {
    "id": "beta-16",
    "text": "middots beta :",
    "logo": "beta",
    "ranges": {
      "key": [
        115,
        210
      ],
      "seam": [
        455,
        845
      ],
      "slip": [
        0,
        0.02
      ],
      "notice": [
        280,
        635
      ],
      "erase": [
        95,
        155
      ],
      "rest": [
        6750,
        10800
      ],
      "deathMul": [
        1.025,
        1.3
      ]
    },
    "deaths": [
      "front",
      "held"
    ]
  },
  {
    "id": "beta-17",
    "text": "middots {beta}",
    "logo": "beta",
    "ranges": {
      "key": [
        119,
        217
      ],
      "seam": [
        472,
        868
      ],
      "slip": [
        0,
        0.03
      ],
      "notice": [
        280,
        644
      ],
      "erase": [
        98,
        159
      ],
      "rest": [
        6900,
        11020
      ],
      "deathMul": [
        1.05,
        1.32
      ]
    },
    "deaths": [
      "steady",
      "held"
    ]
  },
  {
    "id": "beta-18",
    "text": "middots beta +",
    "logo": "beta",
    "ranges": {
      "key": [
        123,
        224
      ],
      "seam": [
        489,
        891
      ],
      "slip": [
        0,
        0.04
      ],
      "notice": [
        280,
        653
      ],
      "erase": [
        101,
        163
      ],
      "rest": [
        7050,
        11240
      ],
      "deathMul": [
        1.0750000000000002,
        1.34
      ]
    },
    "deaths": [
      "selectall",
      "cut"
    ]
  },
  {
    "id": "beta-19",
    "text": "middots beta 01",
    "logo": "beta",
    "ranges": {
      "key": [
        127,
        231
      ],
      "seam": [
        506,
        914
      ],
      "slip": [
        0,
        0.05
      ],
      "notice": [
        280,
        662
      ],
      "erase": [
        104,
        167
      ],
      "rest": [
        7200,
        11460
      ],
      "deathMul": [
        1.1,
        1.3599999999999999
      ]
    },
    "deaths": [
      "growsel",
      "steady"
    ]
  },
  {
    "id": "beta-20",
    "text": "middots beta \u2197",
    "logo": "beta",
    "ranges": {
      "key": [
        131,
        238
      ],
      "seam": [
        523,
        937
      ],
      "slip": [
        0,
        0.06
      ],
      "notice": [
        280,
        671
      ],
      "erase": [
        107,
        171
      ],
      "rest": [
        7350,
        11680
      ],
      "deathMul": [
        1.125,
        1.38
      ]
    },
    "deaths": [
      "front",
      "held"
    ]
  }
];
export const BETA_WORDS = BETA_PHRASES.map((row) => row.text);
export const homeLogo = () => library.homeLogo === 'beta' ? 'beta' : 'main';

export function setHomeLogo(scope) {
    if (!['main', 'beta'].includes(scope)) throw new Error('invalid home logo');
    return setLibrary({ ...library, homeLogo: scope });
}

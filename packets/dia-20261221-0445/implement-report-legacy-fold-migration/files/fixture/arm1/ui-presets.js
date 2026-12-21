import { r as React } from './vendor.js?v=20261219-dispatch-subreason-r1';
import { cleanUiPresetsV2, getUiPresetDoc, withUiPresetDoc } from './ui-presets-devices.js?v=20261219-dispatch-subreason-r1';
// UI choices belong to the viewing profile, not to a shelf being viewed.
const UI_DEFAULTS = { owner: {}, admin: {}, instinctViewer: {} };
const UiPresetsContext = React.createContext(null);
/* v2 (device-split) is THE shape; the cleaner accepts v1/v2/mixed/garbage and always returns complete v2. */
const cleanUiPresets = cleanUiPresetsV2;
function migrateAdminFolds(value, storage = globalThis.localStorage) {
    const next = cleanUiPresets(value);
    if (next.admin.legacyFoldsMigrated) return next;
    let raw;
    try { raw = storage?.getItem('middots-admin-folds'); } catch { return { ...next, migration: 'unreadable' }; }
    if (raw == null) return next;
    let legacy;
    try { legacy = JSON.parse(raw); } catch { return next; }
    if (!legacy || typeof legacy !== 'object' || Array.isArray(legacy)) return next;
    const allowed = new Set(['shelf', 'logo', 'code', 'mailing', 'changes', 'history']);
    const folds = {};
    for (const [id, flag] of Object.entries(legacy)) {
        if (allowed.has(id) && typeof flag === 'boolean') folds[id] = flag;
    }
    // Only missing leaves inherit the durable device choices - in BOTH device lanes. Never alter the old key.
    for (const device of ['desktop', 'mobile', 'tablet'])
        next.admin[device] = { ...next.admin[device], folds: { ...folds, ...next.admin[device].folds } };
    next.admin.legacyFoldsMigrated = true;
    return next;
}
export { UiPresetsContext, cleanUiPresets, migrateAdminFolds, getUiPresetDoc, withUiPresetDoc };

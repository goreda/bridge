import { ADMIN_PROFILE_STATE_VERSION, cleanLane, cleanAdminProfileState } from './admin-profile-state.js?v=20261219-dispatch-subreason-r1';
import { createAdminHydration } from './admin-hydration.js?v=20261219-dispatch-subreason-r1';
import { durability } from './admin-transcribe-durability.js?v=20261219-dispatch-subreason-r1';
import { startAdminProbe } from './admin-probe.js?v=20261219-dispatch-subreason-r1';
import { cleanPalette, applyPalette } from './palette.js?v=20261219-dispatch-subreason-r1';
import { unit as randomUnit } from './random.js?v=20261219-dispatch-subreason-r1';
import { UiPresetsContext, cleanUiPresets, migrateAdminFolds, getUiPresetDoc, withUiPresetDoc } from './ui-presets.js?v=20261219-dispatch-subreason-r1';
import { InstinctShelf } from './bridge.js?v=20261219-dispatch-subreason-r1';
import { FOLDERS, PIECES, STATE_KEY, SYNC_URL, closingInText, deletePrivate, folderOf, loadPrivate, token$1 } from './pieces.js?v=20261219-dispatch-subreason-r1';
import { UPLOADED, doorFaces, faceBySlug, loadFace, variationSettings } from './faces.js?v=20261219-dispatch-subreason-r1';
import { onConflictSeen, currentWrite, retryMerged, syncReady, acceptArchive, currentRead, isJoined, onNewer, onSignedOut, onUnsentKeep, onBefore401Reset, onBeforeLeave, pull, pushNow, acceptRemote, pushMerged, getBase, schedulePush, syncAvailable, token, noteAdminProbe, currentAttempt, recoveryRecords, clearPending, setBase } from './sync.js?v=20261219-dispatch-subreason-r1';
import { mountConflictBanner } from './conflict-banner.js?v=20261219-dispatch-subreason-r1';
import { mergeStates } from './state-merge.js?v=20261219-dispatch-subreason-r1';
import { wipeRecovery, strandedText } from './wipe-recovery.js?v=20261219-dispatch-subreason-r1';
import { keepUnsent, resetRemoves } from './unsent-keep.js?v=20261219-dispatch-subreason-r1';
import { scopeForToken, cachedScope, packState, readScopedState, unsentPresetSnapshot } from './state-scope.js?v=20261219-dispatch-subreason-r1';

/* The identity this page booted under. The live library's provenance: content the page holds
 * was loaded for THIS identity, so it may only ever be written back under it. After a leave /
 * wipe mid-session the token disappears; without this gate a debounced save would re-pack the
 * gone profile's library as an ANONYMOUS copy - readable by every later session here, the exact
 * leak card 20261024-001 closes. An anonymous boot keeps the empty sentinel: its content may be
 * written under a later join (the designed first-join import). (card 20261024-001 rider) */
const bootStateToken = token();

/* Cross-device sign-out notice (owner decision 2026-12-12): the reset reloads the page, so the reason for it is
 * handed to the fresh page through sessionStorage and shown once next to the sync status anchor, in the same muted
 * mono style as a sync note. Two events, two sentences, one surface: the 401 (this device's code stopped working
 * because it changed elsewhere) and a sign-out in another tab. No new dialog, toast or storage layer. */
const SESSION_NOTE_KEY = 'middots-session-note';
const SESSION_NOTE_CODE_CHANGED = 'code-changed';
const SESSION_NOTE_SIGNED_OUT_ELSEWHERE = 'signed-out-elsewhere';
const SESSION_NOTE_TEXT = {
    [SESSION_NOTE_CODE_CHANGED]: 'the sync code was changed on another device \u00b7 this page was reset',
    [SESSION_NOTE_SIGNED_OUT_ELSEWHERE]: 'this session was signed out in another tab \u00b7 this page was reset',
};
const takeSessionNote = () => { try { const v = sessionStorage.getItem(SESSION_NOTE_KEY) || ''; sessionStorage.removeItem(SESSION_NOTE_KEY); return v; } catch { return ''; } };
const writeSessionNote = (reason) => { try { sessionStorage.setItem(SESSION_NOTE_KEY, reason); } catch { } };
import { cleanPresentation, isShareEntry } from './share.js?v=20261219-dispatch-subreason-r1';
import { findActiveShare, folderPayloadOf, folderShareUrl, forgetShareUrl, mintShare, piecePayloadOf, recalledShareUrl, registerShareRef, rememberShareUrl, revokeShareOp } from './share-ops.js?v=20261219-dispatch-subreason-r1';
import { loadShare, parseShareHash } from './share-view.js?v=20261219-dispatch-subreason-r1';
import { offerUnsentRestores } from './unsent-restore-ui.js?v=20261219-dispatch-subreason-r1';
import { clearSyncNotes, handleMergeReceipt, saveRecovery, showNote, piecesOf } from './sync-recovery.js?v=20261219-dispatch-subreason-r1';
import { addFontFile, forgetAllFonts, removeFont, restoreFonts, shareLocalFonts } from './uploads.js?v=20261219-dispatch-subreason-r1';
import { PDF_LIVE, collect, exportPdf, saveBytes, toDocx, toTxt } from './export.js?v=20261219-dispatch-subreason-r1';

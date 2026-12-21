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
import { wipeRecovery, strandedText, clearLocal, localCleanupText } from './wipe-recovery.js?v=20261219-dispatch-subreason-r1';
import { keepUnsent, resetRemoves } from './unsent-keep.js?v=20261219-dispatch-subreason-r1';
import { scopeForToken, cachedScope, packState, readScopedState, unsentPresetSnapshot, readHeldRecords, heldReadText } from './state-scope.js?v=20261219-dispatch-subreason-r1';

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
const takeSessionNote = () => { try { const v = sessionStorage.getItem(SESSION_NOTE_KEY) || ''; sessionStorage.removeItem(SESSION_NOTE_KEY); return SESSION_NOTE_TEXT[v] || v; } catch { return ''; } }; // a known code becomes its sentence; a ready sentence (the partial-cleanup line) passes through
const writeSessionNote = (reason) => { try { sessionStorage.setItem(SESSION_NOTE_KEY, reason); } catch { } };
import { cleanPresentation, isShareEntry } from './share.js?v=20261219-dispatch-subreason-r1';
import { findActiveShare, folderPayloadOf, folderShareUrl, forgetShareUrl, mintShare, piecePayloadOf, recalledShareUrl, registerShareRef, rememberShareUrl, revokeShareOp } from './share-ops.js?v=20261219-dispatch-subreason-r1';
import { loadShare, parseShareHash } from './share-view.js?v=20261219-dispatch-subreason-r1';
import { offerUnsentRestores } from './unsent-restore-ui.js?v=20261219-dispatch-subreason-r1';
import { clearSyncNotes, handleMergeReceipt, saveRecovery, showNote, piecesOf } from './sync-recovery.js?v=20261219-dispatch-subreason-r1';
import { addFontFile, forgetAllFonts, removeFont, restoreFonts, shareLocalFonts, dropRejectedText } from './uploads.js?v=20261219-dispatch-subreason-r1';
import { PDF_LIVE, collect, exportPdf, saveBytes, toDocx, toTxt } from './export.js?v=20261219-dispatch-subreason-r1';
import { AddPlus, ArchiveEnd, Cover, LOGO_ROAMING, Logo, Story, logoMode } from './reading.js?v=20261219-dispatch-subreason-r1';
import { ControlGroup, HorizonControl, INDEX_PT, INDEX_W, IndexHide, IndexTick, MeasureTick, PdfPick, SNAP_MAX, SizeField, TEXT_PT, WIDTH_EM, clampHz, clampPt, flatLines, hzMax, nowStamp, sameLines, withSnap } from './controls.js?v=20261219-dispatch-subreason-r1';
import { ERA_TIPS, FxPalette, WorkStory, pieceSnapshots, attachCommit, attachTypeSound, readParas, readTitle, storeGet, storeSet } from './draft.js?v=20261219-dispatch-subreason-r1';
import { FacePicker, findInElement } from './faces-ui.js?v=20261219-dispatch-subreason-r1';
import { LAYOUTS, LAYOUT_DEFAULT } from './layout-ui.js?v=20261219-dispatch-subreason-r1';
import { SearchControl } from './search.js?v=20261219-dispatch-subreason-r1';
import { SyncControl, readFolders, viewFromHash } from './account.js?v=20261219-dispatch-subreason-r1';
import { ADMIN_TOKEN_KEY, AudioMigrationPage, LogoLibraryPage, AdminPage, HistoryPage, adminToken } from './admin.js?v=20261219-dispatch-subreason-r1';
import { ChangesPage, EditorPage } from './admin-code.js?v=20261219-dispatch-subreason-r1';
import { MailingPage } from './admin-mailing.js?v=20261219-dispatch-subreason-r1';

import {
    r as reactExports,
    j as jsxRuntimeExports,
    R as React,
    c as createRoot,
} from './vendor.js?v=20261219-dispatch-subreason-r1';
import { ERAS, warmAudio, playSound, classifyKeydown, calibrateSound } from './audio.js?v=20261219-dispatch-subreason-r1';
import { installUIMotion } from './ui-motion.js?v=20261219-dispatch-subreason-r1';
import { MOBILE_QUERY, TABLET_QUERY, LANES, layoutDevice, layoutOnly, sharedFields, envOnly, sharedOnly, migrateLayouts, cleanPieceLayouts, effectivePieceLayout, inheritedPieceLane, payloadPieceLayouts, withPieceLayoutField, withoutPieceLayoutField, withoutPieceLayoutLane } from './layout-profile.js?v=20261219-dispatch-subreason-r1';
import { renderApp } from './app-view.js?v=20261219-dispatch-subreason-r1';
import { makeImporter, makeSettingsImporter } from './app-import.js?v=20261219-dispatch-subreason-r1';
import './tip-type.js?v=20261219-dispatch-subreason-r1';
import './hover-icon.js?v=20261219-dispatch-subreason-r1';
import './button-set.js?v=20261219-dispatch-subreason-r1';
import './release-watch.js?v=20261219-dispatch-subreason-r1';

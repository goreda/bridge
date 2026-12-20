#!/usr/bin/env python3
"""Source-shape guard for the export detail log. NOT a behaviour test (native run NOT_RUN). Pinned: one diagRow writer with a size cap and
the app.log fallback for low-rate rows; rows for plan, colour, capability, start-refused, start-inputs, encoder, plan-read,
started, progress detail and the existing terminal row; the readback-contract refusal reason is captured, not dropped. Mutants must go RED."""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
SRC = (R / 'Sources/gor/Export/UI.swift').read_text()

NEEDLES = [
 'static let diagDetailCap = 16384', 'if d.utf8.count > diagDetailCap', 'if !DiagSessionSink.append(row), fallback { _ = SessionLogPaths.appendAppRow(row) }',
 'diagRow("plan", p.joined', 'diagRow("colour", "sourceTag=', 'diagRow("capability", capabilityText(capability))',
 '"start-refused"', 'ExportAsSeenAction.diagRow("start-inputs", "refused: " + why)', 'refused("source transfer verdict is not SDR (sourceTag=', 'ExportAsSeenAction.diagRow("encoder", "encoder start',
 'ExportAsSeenAction.diagRow("plan-read", "source pts plan read failed',
 'logColour($0) }) { result in', 'logPlan(result)', 'note("started", "export run started: output=', '| frames \\(s.framesWritten)/\\(s.plannedFrames) bytes',
 'note("terminal", text, controller: controller, hud: text)', 'fallback: stage != "progress"',
]
def check(s): return [n for n in NEEDLES if n not in s]
errs = check(SRC)
muts = {
 'no cap': ('if d.utf8.count > diagDetailCap', 'if false'),
 'no fallback': ('if !DiagSessionSink.append(row), fallback { _ = SessionLogPaths.appendAppRow(row) }', '_ = DiagSessionSink.append(row)'),
 'progress falls back': ('fallback: stage != "progress"', 'fallback: true'),
 'verdict reason dropped': ('refused("source transfer verdict is not SDR (sourceTag=\\(evidence.decodedSignal?.sourceTag ?? "<none>")', 'refused("x (sourceTag=\\(evidence.decodedSignal?.sourceTag ?? "<none>")'),
 'no plan row': ('logPlan(result)', ''),
 'no encoder row': ('ExportAsSeenAction.diagRow("encoder", "encoder start', 'ExportAsSeenAction.noop("encoder start'),
}
for n, (a, b) in muts.items():
    assert a in SRC, 'mutant anchor missing: ' + n
    if not check(SRC.replace(a, b, 1)): errs.append('mutant not caught: ' + n)
# redaction guard: the cap is the only cut; no "redact" or "<hidden>" in the writer
w = SRC[SRC.index('static func diagRow'):SRC.index('static func note(')]
if 'redact' in w.lower() or 'hidden' in w.lower(): errs.append('writer must not redact')
if errs: print('FAIL', errs); sys.exit(1)
print('ok: detail log pinned, %d mutants caught' % len(muts))

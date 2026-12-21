#!/usr/bin/env node
// gorav: the geometry bind refusal names itself - text arms only.
// The desk runs Linux: Metal does not build here, so nothing in this file executes the renderer. These checks read the
// two source files this card names and assert the shape of the change; the witness for behaviour is the lab's own run.
// Usage: node files/check.mjs <MetalRenderer.swift> <StagePass.swift> [baseline|patched]
import fs from 'node:fs';

const renderer = fs.readFileSync(process.argv[2], 'utf8');
const stage = fs.readFileSync(process.argv[3], 'utf8');
const mode = process.argv[4] || 'baseline';
let fails = 0, checks = 0;
const say = (n, ok, d) => { checks++; if (!ok) fails++; console.log(`CHECK ${n} ${ok ? 'PASS' : 'FAIL'} ${d}`); };
const count = (s, needle) => s.split(needle).length - 1;
const span = (s, from, to) => { const i = s.indexOf(from); if (i < 0) return ''; const j = s.indexOf(to, i); return j < 0 ? s.slice(i) : s.slice(i, j + to.length); };

const structSpan = span(renderer, 'public struct RendererCounters', '\n}');
const catchBlock = span(renderer, '} catch StagePassError.unsupportedParameters {', '} catch { return false }');
const bindSpan = span(stage, 'public static func bindGeometry(', '\n    }');
const encodeSig = span(renderer, 'private func encode(encoder enc: MTLRenderCommandEncoder', '-> Bool {');
const presentCount = count(renderer, 'presentErrors += 1');
const readbackCount = count(renderer, 'readbackErrors += 1');
const throwsInBind = count(bindSpan, 'throw ');

say('the-binding-throws-one-named-reason', throwsInBind === 1 && bindSpan.includes('StagePassError.unsupportedParameters'),
  `bindGeometry throws exactly one error and it is StagePassError.unsupportedParameters (throws=${throwsInBind})`);

if (mode === 'baseline') {
  say('the-catch-swallows-the-refusal', count(renderer, '} catch { return false }') === 1 && !renderer.includes('geometryRefusals'),
    'the bind failure is caught by a bare catch that returns false, and nothing counts it');
  say('the-counters-struct-has-no-geometry-field', !structSpan.includes('geometryRefusals'),
    'RendererCounters carries no geometry refusal field');
  say('the-counts-this-card-leaves-alone', presentCount === 5 && readbackCount === 15,
    `presentErrors is incremented at ${presentCount} sites and readbackErrors at ${readbackCount}, the counts this card must not move`);
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('the-refusal-is-counted', catchBlock.includes('geometryRefusals += 1'),
  'the named catch counts the geometry refusal before it returns false');
say('the-counters-struct-carries-the-field', structSpan.includes('public var geometryRefusals = 0'),
  'RendererCounters carries the field the catch counts into');
say('the-count-is-under-the-lock', catchBlock.includes('countersAdd { $0.geometryRefusals += 1 }'),
  'the count goes through countersAdd, which takes the counter lock');
say('the-encode-signature-is-unchanged', encodeSig.length > 0 && encodeSig.includes('-> Bool {'),
  'encode stays private and keeps returning Bool');
say('the-counts-this-card-leaves-alone', presentCount === 5 && readbackCount === 15,
  `presentErrors is still incremented at ${presentCount} sites and readbackErrors at ${readbackCount}`);
say('another-error-still-returns-false', renderer.includes('} catch { return false }'),
  'a future error from the same call still returns false without being counted as a geometry refusal');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);

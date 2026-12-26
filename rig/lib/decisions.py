"""The gate's decisions, as pure functions with tests that run on Linux.

Item 4b of BLOCK 2538: a gate that can only fail with a number cannot be argued with. These two functions
take what the stages measured and return a decision, with no filesystem, no subprocess and no clock, so a
test can call them directly and a disagreement about a verdict becomes a failing test rather than a
conversation. They were moved out of rig/verdict unchanged - the numbers they read and the words they
return are the ones that produced the verdicts of 2026-12-25.

Why it matters here: on 2026-12-25 six stages were red and only one of them was the product (three were the
packet's shape, two were modules the rig never built). A reader who cannot tell them apart reads six
defects, and the delivery criterion was blocking on a count that meant "unclassified" rather than "broken".
"""

import re


def red_class(stage, status, detail, excluded):
    """One word for a red stage: packet, unmeasured, or product.

    "RED" alone says nothing: on 2026-12-25 six stages were red and three were the packet's shape, two were
    modules the rig never built, and one was the product (main, 2026-12-25). A reader who cannot tell them
    apart reads all six as defects.
    """
    if status == "NOTRUN":
        return "unmeasured"
    for path in excluded:
        if path and path in detail:
            return "packet"
    for mark in ("no such module", "no coverage", "could not build", "never built"):
        if mark in detail:
            return "unmeasured"
    m = re.search(r"modules=(\d+)/(\d+)", detail)
    if stage == "typecheck" and m and m.group(1) != m.group(2):
        return "unmeasured"
    return "product"


def delivery_disposition(stages, results, context):
    """(ready, blocking, not_run) under the delivery criterion, from the numbers the stages already printed.

    Each clause is answered by a measurement that is already in the verdict, never by a second opinion:

      architecture   must be PASS. It is the tree's own record check, it measures this tree, and a gap cannot
                     make it pass.
      syntax         must be PASS. A file that does not parse is a product defect, not a rig gap.
      typecheck      owners[real] must be 0 and must be present. The gate already separates a stub, platform,
                     objc or cascade error from a product one; that count is the whole question. A line without
                     it does not establish zero, so it blocks rather than passing quietly.
      testtarget     a red target counts as NOT_RUN only when its diagnostic is "no such module 'X'" and no
                     module X was built; anything else is a test defect and blocks.
      portable       a suite that FAILs, or a suite the runner never reported, blocks: these are the tree's own
                     suites compiling real product sources. A tree with no portable runner is NOT_RUN with that
                     named as the reason, because a missing runner is not a failing suite.
      replay         a run whose scenarios have no records is NOT_RUN with the corpus named as the reason; a red
                     scenario blocks.

    A stage that is not PASS and does not fit one of those is blocking, and it is named with its own line.
    """
    blocking, not_run = [], []
    update_status, update_detail = context.get("update_path", ("NOTRUN", "the update path was not measured"))
    if update_status == "FAIL":
        blocking.append("update-path: %s" % update_detail)
    elif update_status != "PASS":
        not_run.append("update-path: %s" % update_detail)
    for s in stages:
        status, detail = results.get(s, ("NOTRUN", "stage not run"))
        # A PASS is only a pass for the clause it is being read against. A typecheck line that does not carry
        # owners[real] does not establish zero product errors, so it blocks - and it says which line it read,
        # rather than inventing a count (main, 2026-12-25: "absence blocks, and the reason is named").
        if s == "typecheck" and status == "PASS" and not re.search(r"owners\[real=(\d+)", detail):
            blocking.append("TYPECHECK_NO_OWNERS typecheck: %s" % detail[:200])
            continue
        if status == "PASS":
            continue
        if s in ("architecture", "syntax"):
            blocking.append("%s %s: %s" % (s, status, detail[:200]))
            continue
        if s == "typecheck":
            real = re.search(r"owners\[real=(\d+)", detail)
            diagnostics = re.search(r"diagnostics=(\d+)", detail)
            modules = re.search(r"modules=\S+", detail)
            if not real:
                blocking.append("typecheck %s and its line carries no real-error count, so zero real product "
                                "errors is not established: %s" % (status, detail[:160]))
            elif int(real.group(1)) > 0:
                blocking.append("typecheck: real product errors=%s of %s diagnostics: %s"
                                % (real.group(1), diagnostics.group(1) if diagnostics else "?", detail[:160]))
            else:
                not_run.append("typecheck: real=0; its %s diagnostics are stub, platform, objc or cascade (%s)"
                               % (diagnostics.group(1) if diagnostics else "?", modules.group(0) if modules else "modules=?"))
            continue
        if s == "testtarget":
            # A test target that cannot be built because the rig could not construct a module it imports has not
            # been measured, and the module is the reason. Everything else - a type error, a wrong signature, a
            # test that no longer matches the code - is the test's own defect and blocks. The three shapes a
            # module wall takes here: the module was never built, the module map names a dependency that is not
            # there, or clang refused to build a C module (the provider wall).
            reds = context.get("testtarget_reds") or []
            # THREE STATES, NOT TWO. "the module was not built" and "the scan that would have told us never ran"
            # read the same if the scan's result is only a list: an absent collector or an empty one makes every
            # red look unmeasured, and a broken collector then converts every real test defect into a rig gap -
            # the empty-scope-is-not-a-pass failure, one layer below this function (main, 2026-12-25). So the
            # scan reports whether it ran, separately from what it found.
            scan_ran = context.get("appmod_scan")
            built = context.get("appmod_modules") or ()
            gaps, other, unmeasured_by_scan = [], [], []
            for line in reds:
                m = re.search(r"(no such module|missing required module|could not build C module) '([^']+)'", line)
                if not m:
                    other.append(line)
                elif m.group(1) == "no such module" and not scan_ran:
                    unmeasured_by_scan.append(line)
                elif m.group(1) == "no such module" and not built:
                    unmeasured_by_scan.append(line)
                elif m.group(1) == "no such module" and m.group(2) in built:
                    other.append(line)
                else:
                    gaps.append((m.group(1), m.group(2)))
            if unmeasured_by_scan:
                # Loud and distinct: this is the instrument failing to measure, not the tree failing a test.
                why = ("the module scan did not run" if not scan_ran
                       else "the module scan ran and found no compiled module")
                blocking.append("unmeasured: testtarget: %s, so a red target cannot be classified as a rig gap "
                                "or a test defect: %s" % (why, unmeasured_by_scan[0][:200]))
            elif other:
                blocking.append("testtarget: %s" % other[0][:200])
            elif gaps:
                mods = sorted({"%s (%s)" % (name, why) for why, name in gaps})
                not_run.append("testtarget: %d target(s) red only on a module the rig could not build - %s; %s"
                               % (len(reds), ", ".join(mods), detail))
            else:
                not_run.append("testtarget %s: %s" % (status, detail[:200]))
            continue
        if s == "portable":
            if status == "NOTRUN":
                not_run.append("portable %s: %s" % (status, detail[:200]))
            else:
                blocking.append("portable %s: %s" % (status, detail[:200]))
            continue
        if s == "replay":
            if re.search(r"no coverage (\d+)", detail) and not re.search(r"red [1-9]", detail):
                not_run.append("replay: %s" % detail[:200])
            else:
                blocking.append("replay %s: %s" % (status, detail[:200]))
            continue
        blocking.append("%s %s: %s" % (s, status, detail[:200]))
    # An unmeasured stage blocks delivery, whether it is one of six or the only one that ran: NOTRUN is not a
    # pass, and a run that measured one stage is not a delivery (main, 2026-12-25). The reason still travels in
    # not_run as well, so the reader is told WHAT was not measured, not only that something was not.
    blocking.extend("unmeasured: %s" % n for n in not_run)
    return (not blocking), blocking, not_run

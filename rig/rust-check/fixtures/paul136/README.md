# paul136 lane manifest

`run-iou.txt` is the manifest the paul136 lane needs, kept here because the engine tree does not
carry it and `goreda/kni` cannot be committed to: its CI runs on push to main on self-hosted macOS
runners (`runs-on: [self-hosted, macOS, ARM64, gorci-mac-kni]`), and this box may not start a Mac run.

Derivation, one time, from the engine tree (`source/native/engine` at `goreda/kni` HEAD 9f08c68f):

    sed 's#core/tests/fixtures/paul136/##' manifest-paulnew-repro.txt > core/tests/fixtures/paul136/run-iou.txt
    printf 'iou_ink_threshold 128\niou_flatten_steps 16\n' >> core/tests/fixtures/paul136/run-iou.txt

The manifest has to sit inside `core/tests/fixtures/paul136/`, beside the .jpg fixtures it names, and
the run needs `--allow-partial`: the manifest carries no `.notdef` row, and the engine refuses a full
run without notdef pixel evidence. That exclusion is the engine's own declared state.

Run (measured 2026-12-24 on this box, 1 core, so `--jobs 1`; the box refuses a job count above its
available parallelism):

    ./target/release/kni-pipeline core/tests/fixtures/paul136/run-iou.txt /tmp/oiou \
        --style-id PaulNew-Regular --jobs 1 --allow-partial

Expected line, reproduced on two separate boxes:

    iou summary all total=133 measured=132 failed=0 excluded=1 mean=0.988056385 median=0.988114624 min=0.969553664 target=NA below_target=NA

A different number is not a rig failure by itself: it is a difference between the trees or the
fixtures, and the honest next step is to name which bytes differ rather than to re-run until it agrees.

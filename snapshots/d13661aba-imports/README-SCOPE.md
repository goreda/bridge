# Import-gate capture: goreda/instinct at d13661aba8fb109fc00a4f427696f753d50756ed

Ref: `refs/heads/mac-source-sync-20261103`. Captured 2026-12-20 07:04 +03 by the desk.

Gate files only: `archive/gor/tools/check-import-order.py` (the checker, with branch-aware and
string-literal-aware scanning) and `archive/gor/tools/land-check.sh` (the chain that runs it second).
The Sources tree it judges is at `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5`, unchanged by this
landing except seven import lines, and a 23 MB second copy would buy nothing.

Why a separate capture: the card for the widened gate must find every file it names here. The earlier
capture carries the flat checker, which reported ten findings where the branch-aware one reports none.

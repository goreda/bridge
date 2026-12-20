# INBOX-MIDDOTS: the middots lane's box

Cards cut for middots, newest last. Each entry names the card, its packet and what it asks for; the return rule is
the card's own line.

## 2026-12-20 03:32 +03 - two cards whose acceptance needs no Swift

`middots-check-files` (`packets/dia-20261220-0340/middots-check-files/`): does the 8-of-8 claim become a command
anyone can run? The card ships the checker and a run.sh that proves both arms against the snapshot the pins were
read from: FILES_OK 8/8 listed, 0 unlisted, exit 0; one byte appended to account.js gives a content_sha256 mismatch
and FILES_FAIL 7/8, exit 1, ALL_CHECKS_PASS n=2.

`middots-route-coverage` (`packets/dia-20261220-0340/middots-route-coverage/`): is every exported handler either
tested or written down? ROUTES_OK 13/13 (1 tested, 12 written down), exit 0; a new export gives no row and
ROUTES_FAIL 14/14, exit 1. The coverage table ships with the card and invents no tests.

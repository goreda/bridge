# W-gdb-054 return-to-lab: W-0286/B7 transport kit test_wire startup-race flake (1nstinct) [rev 2]
state: candidate
solver lab: 1nstinct
reviewer lab: gdb integrator (gorav lane)
id: W-gdb-054

```packet-json
[product source removed 2026-12-25: 195 lines of product code; BLOCK 2536(a)]
```

## problem (what fails)
W-0286/B7 rev2 kit e2e has a startup-race flake observed by the integrator at ingest: first `sh tests/run_e2e.sh` gave WIRE RESULT: FAIL (6), immediate retry passed. This packet returns the kit WITH the failing test executable, not a prose description.

## observed cause vs hypothesis (separated, per gate ruling)
- OBSERVED (reproduced here, mutant A): with nothing listening on the port, tests/test_wire fails at exactly six sites - tests/test_wire.c:49, 61, 66 (W2/W3 server fetches), 75, 77, 82 (W4) - and prints WIRE RESULT: FAIL (6). W1 and both connect-bounds checks pass without a server. The six-site signature of the original flake and of the no-server run are identical.
- HYPOTHESIS (plausible, not proven): the original first-run flake came from the fixed `sleep 1` startup window in run_e2e.sh (source1) expiring before synth_server.py was listening. No port-reuse evidence exists; no second mechanism is claimed.

## carrier pin (verbatim from the G0746 archive, 1nstinct)
kits/b7-transport-flake/ carries src/ + tests/ + Makefile byte-verbatim (CARRIER.sha256 in the kit; run_e2e.sh sha256 3b43b5a1dddf9722cd0b1ca92f1113aaf4f9a65bd8b0b9fa0355d3619f16152d, test_wire.c c90a4d81cc8987d95437ac85a142d69fd5fe6fa7cf959c2cdf63025857d0d3a6, synth_server.py b174dff104e976b39a9f22d9e124dedb44395c07d002f7cc24af8537bd72c37c).

## fix contract for the owning lab
replace the fixed `sleep 1` with a bounded readiness poll on the port (mutant B in gen_mutants.py shows one: 100ms interval, 5.0s deadline, named readiness-timeout error). The kit closes when the upstream run_e2e.sh itself carries the bounded poll and two consecutive runs PASS under host load.

## acceptance test (executable, bounded)
cd kits/b7-transport-flake && python3 check.py exits 0: builds the carrier (gcc), runs mutant A (bounded 60s) expecting exactly the six FAIL sites, generates and runs mutant B (bounded 180s) expecting WIRE+E2E PASS.

## pinned excerpts
### kits/b7-transport-flake/tests/run_e2e.sh (carrier, full file; the fixed `sleep 1` window is the flake locus)
```sh id=source1
#!/bin/sh
# W-0286 e2e: synthetic server + posix-wire client. No real endpoints.
set -u
cd "$(dirname "$0")"
if [ "${RT_SAN:-0}" = 1 ]; then alias_true=1; fi
CLI=./e2e_client; WIRE=./test_wire
if [ "${RT_SAN:-0}" = 1 ]; then CLI=./e2e_client_san; WIRE=./test_wire_san; fi
PORT=8971
python3 synth_server.py $PORT & SRV=$!
sleep 1
F=0
run() { echo "== $*"; "$@" || F=1; }
run $CLI http://127.0.0.1:$PORT/full    full   1048576
run $CLI http://127.0.0.1:$PORT/drop    full   300000
run $CLI http://127.0.0.1:$PORT/dribble full   200000
run $CLI http://127.0.0.1:$PORT/norange full   150000
run $CLI http://127.0.0.1:$PORT/chunked full   120000
run $CLI http://127.0.0.1:$PORT/full    seek   1048576
run $CLI http://127.0.0.1:$PORT/dribble cancel 100000
run $WIRE $PORT
kill $SRV 2>/dev/null
[ $F -eq 0 ] && echo "E2E RESULT: PASS" || echo "E2E RESULT: FAIL"
exit $F
```
### kits/b7-transport-flake/tests/test_wire.c (carrier, lines 41-90: W2/W3/W4 - the six failing assertion sites)
```c id=source2
[product source removed 2026-12-25: 50 lines of product code; BLOCK 2536(a)]
```
### kits/b7-transport-flake/gen_mutants.py (executable mutant generator, full file)
```python id=source3
[product source removed 2026-12-25: 37 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: 1nstinct. reviewer lab: gdb integrator. Returned with the failing test per arch-196q item 3; the kit stays out of the merge set until the flake closes upstream.

secret scan: clean

```json id=fixtures1
[{"check": "mutant A no-server", "expect": "exactly FAIL tests/test_wire.c:49,61,66,75,77,82 + WIRE RESULT: FAIL (6)"}, {"check": "mutant B fixed e2e", "expect": "WIRE RESULT: PASS + E2E RESULT: PASS, rc 0"}, {"check": "carrier integrity", "expect": "all CARRIER.sha256 entries match"}]
```

```text id=kit1
fd488446854d939b67665f4d2996ab8be3ebfc3306058e43a7cae963ca519dac  src/rt_avformat_adapter.h
ea4692c2f63bc7571c2f7abb72bfc59ff0d27594b9af0068f0558ac9d21aecb5  src/rt_transport.c
ed33bee406971ef98c3aa6f85df2258779e366e7844070426e3322a8782005f5  src/rt_transport.h
c7b370d7bc2456c48cc5fbeb9e40f306770c00371e2a61a6181b61b7ae8a58e1  src/rt_wire_posix.c
4c3dab7f21d66abe1b0de46abc0bb50d4d31752cd9df14b8f0ebe280db002a0b  src/rt_wire_posix.h
154bd0da32bec852363c41dc359e98637fe843571ce12ec2fc72a657415ecadc  tests/e2e_client.c
3b43b5a1dddf9722cd0b1ca92f1113aaf4f9a65bd8b0b9fa0355d3619f16152d  tests/run_e2e.sh
b174dff104e976b39a9f22d9e124dedb44395c07d002f7cc24af8537bd72c37c  tests/synth_server.py
c90a4d81cc8987d95437ac85a142d69fd5fe6fa7cf959c2cdf63025857d0d3a6  tests/test_wire.c
c3ba8326f754c6a9f550641b39adbb231d19ba8d20c5ea46d7a3b03cbb3ff305  Makefile

```

```text id=kit2
CC ?= gcc
CFLAGS ?= -std=gnu11 -O2 -Wall -Wextra -Werror -I src
SRC = src/rt_transport.c src/rt_wire_posix.c

all: tests/test_engine tests/e2e_client tests/test_wire

tests/test_engine: tests/test_engine.c src/rt_transport.c src/rt_transport.h
	$(CC) $(CFLAGS) -o $@ tests/test_engine.c src/rt_transport.c

tests/e2e_client: tests/e2e_client.c $(SRC) src/rt_transport.h src/rt_wire_posix.h
	$(CC) $(CFLAGS) -o $@ tests/e2e_client.c $(SRC)

tests/test_wire: tests/test_wire.c $(SRC) src/rt_transport.h src/rt_wire_posix.h
	$(CC) $(CFLAGS) -o $@ tests/test_wire.c $(SRC)

check: all
	./tests/test_engine
	sh tests/run_e2e.sh

check-san:
	$(CC) $(CFLAGS) -fsanitize=address,undefined -g -o tests/test_engine_san tests/test_engine.c src/rt_transport.c
	$(CC) $(CFLAGS) -fsanitize=address,undefined -g -o tests/e2e_client_san tests/e2e_client.c $(SRC)
	$(CC) $(CFLAGS) -fsanitize=address,undefined -g -o tests/test_wire_san tests/test_wire.c $(SRC)
	./tests/test_engine_san
	RT_SAN=1 sh tests/run_e2e.sh

clean:
	rm -f tests/test_engine tests/e2e_client tests/test_wire tests/*_san
.PHONY: all check check-san clean

```

```python id=kit3
[product source removed 2026-12-25: 73 lines of product code; BLOCK 2536(a)]
```

```python id=kit4
[product source removed 2026-12-25: 37 lines of product code; BLOCK 2536(a)]
```

```text id=kit5
[product source removed 2026-12-25: 75 lines of product code; BLOCK 2536(a)]
```

```text id=kit6
[product source removed 2026-12-25: 327 lines of product code; BLOCK 2536(a)]
```

```text id=kit7
[product source removed 2026-12-25: 100 lines of product code; BLOCK 2536(a)]
```

```text id=kit8
[product source removed 2026-12-25: 254 lines of product code; BLOCK 2536(a)]
```

```text id=kit9
[product source removed 2026-12-25: 23 lines of product code; BLOCK 2536(a)]
```

```text id=kit10
[product source removed 2026-12-25: 73 lines of product code; BLOCK 2536(a)]
```

```bash id=kit11
#!/bin/sh
# W-0286 e2e: synthetic server + posix-wire client. No real endpoints.
set -u
cd "$(dirname "$0")"
if [ "${RT_SAN:-0}" = 1 ]; then alias_true=1; fi
CLI=./e2e_client; WIRE=./test_wire
if [ "${RT_SAN:-0}" = 1 ]; then CLI=./e2e_client_san; WIRE=./test_wire_san; fi
PORT=8971
python3 synth_server.py $PORT & SRV=$!
sleep 1
F=0
run() { echo "== $*"; "$@" || F=1; }
run $CLI http://127.0.0.1:$PORT/full    full   1048576
run $CLI http://127.0.0.1:$PORT/drop    full   300000
run $CLI http://127.0.0.1:$PORT/dribble full   200000
run $CLI http://127.0.0.1:$PORT/norange full   150000
run $CLI http://127.0.0.1:$PORT/chunked full   120000
run $CLI http://127.0.0.1:$PORT/full    seek   1048576
run $CLI http://127.0.0.1:$PORT/dribble cancel 100000
run $WIRE $PORT
kill $SRV 2>/dev/null
[ $F -eq 0 ] && echo "E2E RESULT: PASS" || echo "E2E RESULT: FAIL"
exit $F

```

```bash id=kit12
[product source removed 2026-12-25: 36 lines of product code; BLOCK 2536(a)]
```

```python id=kit13
[product source removed 2026-12-25: 100 lines of product code; BLOCK 2536(a)]
```

```text id=kit14
[product source removed 2026-12-25: 110 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
PASS carrier-integrity
PASS build
PASS mutant-A-no-server (exactly the 6 observed sites)
PASS mutant-B-fixed-e2e
b7-transport-flake: 4/4 checks PASS
```

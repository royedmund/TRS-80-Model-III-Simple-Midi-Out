# GMIDI v0.9 performance review

Baseline: commit d0c1f9ed36100f35f93985f011f5f78b8ea39b42 (v0.8). Updated player v0.9. One player, one firmware, four original GM/GM2 test files retained. No legacy source trees added or deleted; current repository already consolidated.

## Restricted Z80/FreHD mock benchmark

All four supplied demo files were run in modes 2, 6 and 8, with the same simulated timer and always-ready UART. Counts include conversion, initialization, screen drawing, playback and exit. They are instruction-dispatch counts, not Z80 cycles or elapsed time. The simulation does not model physical UART, disk or interrupts.

| Demo pair | Mode | v0.8 instructions | v0.9 instructions | Reduction |
| --- | --- | ---: | ---: | ---: |
| GM1FMT0 / GM2FMT0 | 2 | 251711 | 156081 | 38.0% |
| GM1FMT0 / GM2FMT0 | 6 | 266700 | 170950 | 35.9% |
| GM1FMT0 / GM2FMT0 | 8 | 266700 | 170980 | 35.9% |
| GM1FMT1 / GM2FMT1 | 2 | 349397 | 250618 | 28.3% |
| GM1FMT1 / GM2FMT1 | 6 | 364386 | 265487 | 27.1% |
| GM1FMT1 / GM2FMT1 | 8 | 364386 | 265517 | 27.1% |

All twelve comparisons matched complete serial byte streams and their simulated timing positions (286 intervals each; 475 bytes raw, 818 framed, including transport/cleanup). Draw calls reduced 4608 to 120 per demo (97.4%). Actual audio timing and throughput depend on UART readiness, FreHD access, NeoSWSerial and Nano scheduling. The mock does not test physical transfer, actual peak latency, full UART recovery or electrical behavior. No Nano code change; existing firmware retains v0.5 reset semantics and 80 ms nominal clock lead.

## Reproduce

From repository root:
```sh
git show d0c1f9ed36100f35f93985f011f5f78b8ea39b42:player/gmidi/GMIDI.CMD > baseline.CMD
git show d0c1f9ed36100f35f93985f011f5f78b8ea39b42:player/gmidi/GMIDI.MAP > baseline.MAP
cd player/gmidi
python build.py
node test_gmidi.js ../../baseline.CMD ../../baseline.MAP
```

The benchmark validates exact wire and tick equivalence and prints instruction and redraw counts. The normal test command without baseline runs 87 functional cases and 12 demo executions.

## Remaining constraints

9600/19200 baud require matching firmware; 19200 remains experimental. Keep original 25/30Hz selection. Frame cap 127 bytes; one-way host link has no ACK/flow control. The SD merger is still limited to 16 tracks and 65535 input/output bytes, and retains create-new protection. No physical tests in this revision. Previous version remains accessible by commit; no unrelated code removed.

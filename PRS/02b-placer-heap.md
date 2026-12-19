# placer_heap: legalise effort and give-up diagnostic, solver seeding, a critical-arc term (all opt-in)

Branch: `pr252-02b-placer-heap` (3 commits on `main`). Prerequisites: none. This is the common-code half of part 2 of the split of #252 (see `pr252-02a-xilinx-diagnostics`). It touches only `common/kernel/command.cc` and `common/place/placer_heap.{cc,h}`, so it can also go the YosysHQ upstream route.

## What changed
| Commit | From #252 | What |
|---|---|---|
| ec5a4012 | cb19171d | `--placer-heap-legalise-effort N`: the legaliser's rip-up budget, max(5000, N x cells), default 8 as before. When the legaliser gives up, it lists the unplaced cells by type and region. |
| 10172b9f | 8f2aa2d3 | `--placer-heap-seed FILE` starts the solver from external tile positions. `--placer-heap-legalise-only` only spreads, legalises and refines those positions. |
| 2b44ffb8 | 41798a03 (placer_heap part) | `NPNR_HEAP_ARC_WEIGHT` (unset or 0: off) adds a driver-to-sink two-pin term for each sink with criticality of at least `NPNR_HEAP_ARC_CRIT` (default 0.5). It is not divided by the fanout, so on a high-fanout net the critical sink stays in the objective. |

## Inert / default-on
All of it is off by default. The default legalise effort is the existing constant.

## Test evidence
- Every commit builds; xilinx unit tests 43/43.
- A/B against main: see "A/B" below.

## A/B

Local runs on the same chipdb base, vc707 designs with `-o hold-fix --placer-heap-timingweight 60`; "placement" runs stop after placement. Main's runs and 01's are identical, so "main" below is either.

Defaults:

| Design | FASM vs main | Placement vs main | Fmax main → branch |
|---|---|---|---|
| arty blinky | same | same | 372.72 → 372.72 MHz |
| vc707-carry | same | same | 275.41 → 275.41 MHz |
| vc707-dsp | same | same | 809.06 → 809.06 MHz |
| vc707-bram | same | same | 261.99 → 261.99 MHz |
| vc707-johnson | same | same | 531.35 → 531.35 MHz |
| vc707-litex-linux (placement) | – | same | 155.76 → 155.76 MHz |
| Sonata hnv (placement) | – | same | 42.87 → 42.87 MHz |

# xilinx: macro-region, BUFHCE region sinks, -o arc-delays, -o place-metrics

Branch: `pr252-02a-xilinx-diagnostics` (7 commits on `main`). Prerequisites: none. This is the Xilinx-only half of part 2 of the split of #252. The common placer_heap pieces are in `pr252-02b-placer-heap`, so part 2 became two PRs.

## Summary
Floorplanning and measurement options for the Xilinx uarch. Each acts only when its option (or a LOC'd BUFHCE) is given.

## What changed
| Commit | From #252 | What |
|---|---|---|
| 4cf31500 | f8ee3557 (timing part) | `TimingAnalyser::get_arrival_slack`: a const accessor in `common/kernel/timing.{h,cc}`, with no caller in common code. `pr252-08` and `pr252-11` carry the same commit; whichever lands first, the others drop it. |
| e60e8b84 | ab526a47 | A placed BUFHCE keeps its sinks in its clock region, as BUFIO/BUFR already did. An unplaced BUFHCE constrains nothing. |
| 200e177e, 8ebe836c | dad8ae43, 2acd68cf | `-o macro-region=<prefix>:<buffer>[:<rows>]` confines every cell under a name prefix to the clock region of a placed regional buffer, with an optional row margin. |
| 95587573 | 633bad94 + 77849269 (arc-delays parts) | `-o arc-delays=<file>`: each connection's routed delay and setup slack after routing. |
| 16cc4c85 | 41798a03 (xilinx part) | `-o place-metrics=<file>` (+ `-paths/-arcs/-hops`): a figure of merit for a placement (detour ratio of the worst paths, critical wire length, long hops). |
| 939b1958 | ef12314e (macro-region part) | The macro-region margin is clipped to the die, and a cell already constrained to another region is an error. |

## Inert / default-on
Without the options nothing changes. The only default behaviour change is the BUFHCE one, which applies only to designs with a LOC on a BUFHCE. The common-code change is one const accessor with no caller in common code.

## Test evidence
- Every commit builds; xilinx unit tests 43/43 at the tip.
- A/B against main with no options: see "A/B" below.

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

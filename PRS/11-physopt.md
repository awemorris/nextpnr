# xilinx: critical-path re-mapping (ABC) and move passes, routing probe with placement relief (all opt-in)

Branch: `pr252-11-physopt` (2 commits on `pr252-05-router2-speedup`). **Prerequisite: pr252-05** (the probe is written against its router2). Part 11 of the split of #252. Common code: `common/kernel/timing.{h,cc}` (the accessor commit, the same as in pr252-02a/08) and `common/route/router2.{cc,h}` (`router2_probe` and `Router2Overflow`).

## What changed
- e029e5e2: `TimingAnalyser::get_arrival_slack` (see pr252-02a).
- 03b40e69 (f8ee3557 **without its timing rip-up in rounds**, which 8e6fcd23 removed again):
  - `-o physopt[=rounds]`: ABC re-mapping of critical cones for the arrival times the placement gives.
  - `-o physopt-move`: a timing-driven incremental move pass.
  - `-o route-probe`: a few router iterations first; free-standing LUTs beside contested wires move away. `router2_probe` binds nothing.
  - `-o physopt-margin`.
  - ABC is linked only when `PHYSOPT_ABC_DIR` names a berkeley-abc checkout built with `ABC_USE_NAMESPACE=abc`. Otherwise `-o physopt` reports that it is not built in.

## Inert / default-on
Every pass is off unless its option is given. In router2 the probe is a member pointer that is null in a normal run, so router2 changes only by one log line choice.

## Test evidence
- Measured on legend64 (c100, 10 ns): the probe gave 70.89 MHz against 68.23.
- The review did not benchmark this. Not rerun here.
- Builds without ABC; unit tests 43/43. The ABC build was not tried in this split.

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

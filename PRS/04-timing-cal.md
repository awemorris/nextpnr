# xilinx: gen --timing-cal (silicon/Vivado-calibrated delays), and DSP48E1 arcs from its table

Branch: `pr252-04-timing-cal` (on `main`). Prerequisites: none. Part 4 of the split of #252.

## Summary
`xilinx_gen.py --timing-cal <json>` applies measured corrections to the chipdb's timing:
- a per-wire-class factor (single/double/quad/hex/LVB/LV/LH) on pip intrinsic delay, pip output resistance and node resistance;
- a fixed delay for fan and bypass pips, which prjxray prices at about 0 ps;
- a per-physical-pin LUT stage cost (`LUTPIN<j>`), with LUT route-throughs priced by input pin (`LUTRT<j>`);
- with a `"dsp48e1"` table, DSP48E1 timing arcs. Without it the DSP has no arcs, as on main. There are four variants: multiplier or adder alone, each with a combinational or P-registered product. `assign_cell_tags` picks the variant from USE_MULT/PREG.

## What changed
- 11d90216 (ec1b4ed9), c89b2d56 (fd494aee): generator only. Conflicts with `main` came from #252's window code (`--window`, `pr252-03`) and from the route-through `out=` argument (`pr252-09b`). They were resolved so that this branch stands alone on `main`.
- f6819a23 (DSP part of 8e6fcd23): the generator's DSP48E1 arcs and the variant choice in `assign_cell_tags`. **Changed from #252:** the variants are found by name among the chipdb's cell timings once. On a chipdb without them, nothing is done and no IdString is made. #252 called `ctx->id("X_DSP_PREG")` etc. for every DSP.
- 256b6a67-amended tip (new, review 1.F): `gen/timing-cal/xc7vx485t-2.slow.cal.json` and a README with its schema. The commit message of ec1b4ed9 (here 33590d98) said the file was in openXC7/prjxray-db, which it is not; the message is corrected. The generator runs with it (`--timing-cal` on xc7vx485t).

## Inert / default-on
Without `--timing-cal`, the generator output is byte-identical to main's: the xc7a50t and xc7vx485t `.bba` sha256 equal main's. The `assign_cell_tags` change does nothing on such a chipdb.

## Test evidence
- With the calibration (VC707, legend64, json2dcp import of nextpnr's route into Vivado, all 34,778 endpoints matched by placement), nextpnr/Vivado-slow-corner = 1.02 overall (0.95 to 1.12 for 10% to 90%). The worst path is 17.98 ns in nextpnr and 18.28 ns in Vivado. The DSP arcs took a board build of the same netlist and seed from 62.5 to 71.4 MHz. Only A->P and B->P in the DSP table are read off Vivado; the rest are data-sheet estimates.
- Every commit builds; unit tests 43/43.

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

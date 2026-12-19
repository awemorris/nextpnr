# xilinx: reconfigurable windows for partial reconfiguration with an open flow, and docs

Branch: `pr252-03-pr-windows` (3 commits on `main`). Prerequisites: none. Part 3 of the split of #252.

## Summary
`-o pr-window=x0,y0,x1,y1` with `-o pr-cells=<prefix>` reserves a rectangle of the tile grid. The named cells go inside and nothing else does. A static net may not use a pip inside the window, and an internal net may not use one outside it, so the window's frames can be rewritten while the static design runs. `-o pr-interface` writes the boundary crossings. `gen/xilinx_gen.py --window` writes a chipdb of the window alone, with PARTPIN_IN/PARTPIN_OUT bels on every boundary node. `-o pr-reserve` withholds the nodes the static design drives; router2 honours it through one `checkWireAvail` hook.

## What changed
- 849358fe (5556a4de): `pr_window.cc`, plus option hooks in `xilinx.cc`, `xilinx_place.cc`, `pack_clocking.cc` and `hold_fix.cc`. In `common/route/router2.cc`, one `checkWireAvail` test per wire at setup. `gen/xilinx_gen.py` gains `--window`.
- acf5c5da, 163652c9 (febc9be6, 40a69de5): `docs/xilinx-partial-reconfiguration.md` and a README pointer.

The conflict with `main`'s `init()` (it had moved since) was resolved to `init_pr_window()` alone, without the dense-index tables that belong to `pr252-05`.

## Inert / default-on
Without `-o pr-window`, nothing acts apart from router2's per-wire check at setup, which passes on every wire. Without `--window`, the generator's output is byte-identical to main's: the xc7a50t and xc7vx485t `.bba` have the same sha256 as main's (see "A/B").

## Test evidence
- On a VC707, a SoC's CPU fetched images over Ethernet and swapped two circuits through ICAPE2 with no JTAG, and Linux boots afterwards. A swap while Linux runs is not tested. The ICAP needs `pr252-01-icap`.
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

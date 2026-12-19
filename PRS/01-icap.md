# xilinx: ICAPE2 writes ICAP.IN_USE and defaults to the top site

Branch: `pr252-01-icap` (1 commit on `main` 8ec8c95d). Prerequisites: none. Part 1 of the split of #252.

## Summary
Bitstreams from this flow had a dead ICAP: readback returned zeros, IPROG was ignored and frame writes had no effect. Compared with a Vivado build of the same design, the difference was the ICAP "in use" bits in CFG_CENTER_MID.

## What changed
- `fasm.cc`: a used ICAPE2 writes `ICAP.IN_USE`. This needs a prjxray-db that has the feature. On one without it, fasm2frames rejects the design, but that only concerns designs that instantiate an ICAPE2.
- `pack_clocking.cc`: an ICAPE2 without a BEL goes to `ICAP_X0Y1`, the top site, which the configuration logic listens to by default. The first free site, the bottom one, reads only zeros. A BEL constraint still wins.

Commit: f7fd04c2, which is 3f2cee38 of #252 unchanged.

## Inert / default-on
This is on by default, but only for designs with an ICAPE2. Other designs get the same FASM.

## Test evidence
- Review, section B (Vivado 2026.1, locked placement): `IN_USE` and the top site matched 1/1 on x32. `ICAP_WIDTH_X16` and `IN_USE` matched on x16. A `DNA_PORT`-only neighbour has 0 `ICAP.*` bits.
- On hardware (xc7vx485t VC707 and xc7a50t Sonata), IDCODE, STAT and CTL0 read correctly through the ICAP.
- Builds; xilinx unit tests 43/43.

## A/B

Local runs on the same chipdb base, vc707 designs with `-o hold-fix --placer-heap-timingweight 60`; "placement" runs stop after placement. Main's runs and 01's are identical, so "main" below is either.

Identical to main on every design (FASM and placement checked against main's own runs; these figures are main's):

| Design | FASM vs main | Placement vs main | Fmax main → branch |
|---|---|---|---|
| arty blinky | same | same | 372.72 → 372.72 MHz |
| vc707-carry | same | same | 275.41 → 275.41 MHz |
| vc707-dsp | same | same | 809.06 → 809.06 MHz |
| vc707-bram | same | same | 261.99 → 261.99 MHz |
| vc707-johnson | same | same | 531.35 → 531.35 MHz |
| vc707-litex-linux (placement) | – | same | 155.76 → 155.76 MHz |
| Sonata hnv (placement) | – | same | 42.87 → 42.87 MHz |

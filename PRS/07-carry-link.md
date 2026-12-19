# xilinx: the carry chain's COUT->CIN link costs nothing (SITE_ZERO)

Branch: `pr252-07-carry-link` (1 commit on `main`). Prerequisites: none. Part 7 of the split of #252. Chipdb generator only.

## Summary
The generator gave the slice-to-slice carry link the 20 ps site stub at each end, on the COUT site exit and the CIN site entrance: 40 ps per CARRY4 of a chain. Vivado reports a zero net delay for that link. On legend64 a 64-bit compare was 0.9 ns slower in nextpnr's analysis than in Vivado's. The two pips now have class SITE_ZERO (0 ps).

Commit: 8c0c1690, which is the generator hunk of 77849269. The rest of that commit is in pr252-06 (join rule) and pr252-10b (replicate).

## Inert / default-on
This changes the chipdb, which has to be regenerated. Only the delay of the carry-link pips changes. Review: bit-identical FASM on 82/102 non-carry designs. On carry-dominated designs the reported Fmax is +5% to +14%.

## Against Vivado
This answers the review's request to check against Vivado's timing for the same placement. Evidence from the VC707 (xc7vx485t-2), without new board runs:
- nextpnr's route of legend64 was imported into Vivado (json2dcp) and Vivado's endpoint report compared with nextpnr's, endpoint by endpoint (all 34,778 matched by placement). Vivado puts a zero net delay on COUT->CIN, and with the link at 0 the overall ratio nextpnr/Vivado-slow is 1.02 (worst path 17.98 vs 18.28 ns). That fit (2026-11-25, `synthgui/timing/README.md` in the legend64 repository) was made with a generator that already had this change (it went into the physopt branch at 04:45 that day, and the fit was committed at 14:32), on the `--timing-cal` chipdb of pr252-04. With the stub delays (prjxray), nextpnr is optimistic overall; on the Sonata xc7a50t, Vivado gives 48.5 MHz for a placement where nextpnr reports 57.9 MHz.
- So this commit removes a pessimism that Vivado does not have, but on an uncalibrated chipdb the rest of the model is optimistic. Making the carry link exact makes carry paths look faster on such a chipdb, which is the reviewer's concern with kalj's Cmod A7 silicon result. Taking this together with a calibrated chipdb, or after one exists for the part, is reasonable. The xc7a35t/xc7a50t has no calibration yet.

## Test evidence
- Builds; unit tests 43/43. The xc7a50t `.bba` differs from main's, as expected.
- Local A/B: see "A/B" below.

## A/B

Local runs on the same chipdb base, vc707 designs with `-o hold-fix --placer-heap-timingweight 60`; "placement" runs stop after placement. Main's runs and 01's are identical, so "main" below is either.

Defaults:

| Design | FASM vs main | Placement vs main | Fmax main → branch |
|---|---|---|---|
| arty blinky | same | same | 372.72 → 402.74 MHz |
| vc707-carry | differs | same | 275.41 → 282.17 MHz |
| vc707-dsp | same | same | 809.06 → 809.06 MHz |
| vc707-bram | same | same | 261.99 → 261.99 MHz |
| vc707-johnson | same | same | 531.35 → 531.35 MHz |
| vc707-litex-linux (placement) | – | same | 155.76 → 155.76 MHz |
| Sonata hnv (placement) | – | same | 42.87 → 42.87 MHz |

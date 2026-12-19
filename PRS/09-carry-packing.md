# xilinx: carry packing and the slice output-mux model as Vivado packs them; review bugs 1 and 2 fixed

Branch: `pr252-09-carry-packing` (12 commits on `main`). Prerequisites: none. `pr252-09b` and `pr252-08` are based on it. Part 9 of the split of #252, without its chipdb generator change, which is `pr252-09b-lut-routethru-o6`.

## What changed
| Commit | From #252 | What |
|---|---|---|
| 881bb93a | 083a4e0e | S-input LUT duplicates are named after their carry, not a counter. |
| e007bf02 | d2109e63 (no generator part) | A fabric DI takes the position's bypass pin (`DI_BYPASS`) instead of a 5LUT buffer. FF route-through legality applies only on a chipdb that has the O6 route-through form (pr252-09b). Tests. |
| b233c8f3 | 0f6b4fc7 (no generator part) | CYINIT keeps the bypass pin. `-o carry-di-bypass=off` and `-o ff-routethru=off` are registered. |
| bbb59829 | 84d2940a | `pack_carries` pairs S and DI LUTs by pins, as the slice model does. |
| d8e1cec6 | 633bad94 (pack_carry part) | `-o carry-di-share=1`: a DI net already on an S-LUT pin passes through the 5LUT. |
| 11ede204 | 134bc4d8 | `carry-s-keep` (S LUT incl. LUT6 keeps its position) and `carry-co-out` (fabric loads leave by CO). Unused sum/F7F8/5LUT outputs claim no OUTMUX, and CO into its own FF needs none. |
| 38e3e761 | c4fe84c0 | `carry-cyinit-const` (constant carry-in from PRECYINIT 0/1). S LUTs follow a reference placement's carry position. |
| e15112b0 | 52ed31eb | The carry packer's `pins_fit` counts distinct nets, not pairs of equal nets. A net on two pins of each LUT had counted four times, so six nets passed as five. The slice model's half of this is already on `main` (daa27b9b). |
| **d5c45b5a** | new (review) | `DI_BYPASS` is no longer a constid. It is named when the packer first bypasses a DI and read only if it exists, so the chipdb is main's again and a run without bypassed DIs makes no IdString. |
| **c04bbc63** | new (review bug 1) | carry-s-keep: a constant DI beside a five-input S LUT takes the bypass pin. Before, it got a feed-through 5LUT, a sixth net that no slice holds (picosoc_s7 `replace_alu$9089`, exit 125; `preplaced-share` too). Test `carry_s_keep_sends_a_constant_di_beside_a_five_input_s_lut_to_the_bypass_pin` failed before the fix (six nets in the position, no bypass) and passes now. |
| **5e85560a** | new (review bug 2) | carry-co-out: a carry net with fabric loads stays in the chain only where its position's sum O[z] is unread. Otherwise the chain is broken as without the option. Before, at z=0..2 both O[z] and CO[z] claimed the OUTMUX (picosoc_s7 `replace_alu$9137`, z=1; litex_k7 timeout). Test `carry_co_out_leaves_a_position_whose_sum_is_read_to_the_feed_out` failed at position 1 before the fix and passes now. |
| b2a2def9 | ef12314e (test part) | DI-mux/FF-mux leg tests from the bypass pin; the SLICEM walk; the four CYINIT legs. |

## Inert / default-on
- **Default-on:** `carry-di-bypass` (DI on the bypass pin, as Vivado does). The review measured -2% to -9.5% LUTs (sonata-linux -1,888, vc707-ocaml -1,943). Whether it stays on by default is the maintainers' call. `-o carry-di-bypass=off` gives main's packing.
- **Default-on, chipdb-dependent:** `ff-routethru`. On main's chipdb, which has no O6 route-through, it cannot act. It acts with pr252-09b.
- **Unconditional slice-model changes (11ede204):** an output nothing reads no longer claims an OUTMUX. This only makes legal some configurations that were refused, which can move a placement where they occur. See the A/B below for whether they occur in the test designs.
- `carry-s-keep`, `carry-co-out`, `carry-cyinit-const`, `carry-di-share`: off unless asked for, or `-o preplaced-share` (pr252-08).
- The chipdb is main's (no generator change, no constids change).

## Test evidence
- Every commit builds. Tip: 57/57 unit tests, including the two new regression tests.
- Vivado encoding checks (review, section B): CO output, PRECYINIT.C0/C1 with an active A6LUT, PRECYINIT.AX + CIN, DI on the bypass pin, and the OUTMUX model: 0 unknown bits, 0 mismatches.
- A/B against main, defaults and with `-o carry-di-bypass=off`: see "A/B" below.
- Not rerun: picosoc_s7 and litex_k7 with `-o carry-s-keep=1 -o carry-co-out=1` (the designs that showed the bugs). Those netlists are not here.

## A/B

Local runs on the same chipdb base, vc707 designs with `-o hold-fix --placer-heap-timingweight 60`; "placement" runs stop after placement. Main's runs and 01's are identical, so "main" below is either.

Defaults:

| Design | FASM vs main | Placement vs main | Fmax main → branch |
|---|---|---|---|
| arty blinky | same | same | 372.72 → 372.72 MHz |
| vc707-carry | differs | differs | 275.41 → 286.70 MHz |
| vc707-dsp | same | same | 809.06 → 809.06 MHz |
| vc707-bram | same | same | 261.99 → 261.99 MHz |
| vc707-johnson | same | same | 531.35 → 531.35 MHz |
| vc707-litex-linux (placement) | – | differs | 155.76 → 148.50 MHz |
| Sonata hnv (placement) | – | differs | 42.87 → 50.60 MHz |

With `-o carry-di-bypass=off -o ff-routethru=off`:

| Design | FASM vs main | Placement vs main | Fmax main → branch |
|---|---|---|---|
| arty blinky | same | same | 372.72 → 372.72 MHz |
| vc707-carry | same | same | 275.41 → 275.41 MHz |
| vc707-dsp | same | same | 809.06 → 809.06 MHz |
| vc707-bram | same | same | 261.99 → 261.99 MHz |
| vc707-johnson | same | same | 531.35 → 531.35 MHz |
| vc707-litex-linux (placement) | – | differs | 155.76 → 153.94 MHz |

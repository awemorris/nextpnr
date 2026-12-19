# xilinx: import an external (Vivado) placement where legal, with refusal reasons, ff-o5-pass and bram-place=best

Branch: `pr252-08-placement-import` (6 commits on `pr252-09-carry-packing`). **Prerequisite: pr252-09** (the ff-o5-pass legality builds on pr252-09's FF route-through slice model). Part 8 of the split of #252. Touches `common/place/placer_heap.cc` and `common/kernel/basectx.cc`.

## What changed
| Commit | From #252 | What |
|---|---|---|
| 5f379892 | f8ee3557 (timing part) | `TimingAnalyser::get_arrival_slack`, the same commit as in pr252-02a and pr252-11. `-o bram-place=best` uses it. |
| 27058e61 | 574dfd8b | HeAP: fully pinned placements (an unresolvable BEL names the cell; a pinned cluster member whose bel is taken is released from the cluster; the control-set table is sized from all FF bels); legaliser displacement log. |
| 2460b256 | 633bad94 (import parts) | `-o preplaced-share=1` takes another tool's placement where legal (`placer/dropBadConstraints`: a cluster is kept only if it fits whole). With `-o preplaced` or `-o carry-both-slices=1`, carry chains may use a tile's second slice and cross the rows without logic. A LUT and a flip-flop pinned apart are not paired. `-o bram-place=best`. **Changed from #252:** main's `bel_name_from_site_form` still resolves the names (IOB bels in NEXTPNR_BEL form), and the lookup among all site bels is a fallback used only with preplaced-share. HeAP finds `placer/dropBadConstraints` by name, so no IdString is made without it. |
| 67181500 | e0412870 | Imports kept to 98.7%: `-o ff-o5-pass` (D through the idle 5LUT), DRAM grouping by reference site, free cells dropped before whole clusters; `-o preplaced-why=<file>` (one line per refused cell with the exact rule); `-o placed-dump`; `-o lut-pair` (experimental); `NPNR_OVERUSE_DUMP` in router2. **Changed from #252:** `placer/preplacedWhy` is also looked up by name. The router2 placement probe of the same commit is in pr252-11. |
| 58a5c88d | 04bb5e49 | ff-o5-pass buffers get flat indices before their tags; HeAP drops a bad tile's free cells together before freeing a cluster; fixup warns when a 5LUT/6LUT pair needs six pins. |
| 1fa51abe | ef12314e (placer_heap part) | A pinned cluster member released from its cluster also leaves `cluster2cells`. |

`-o arc-delays` (originally 633bad94) is in pr252-02a. In #252, `-o preplaced` also turned router2's join rule on. That needs pr252-06, so here it is left to `-o join-rule=on`.

## Inert / default-on
Without `-o preplaced*`, `-o ff-o5-pass`, `-o lut-pair`, `-o bram-place=best` or the env variables, nothing acts. `-o preplaced-share` turns on carry-s-keep, carry-co-out, carry-cyinit-const, carry-di-share and ff-o5-pass, each overridable.

## Test evidence
- Review, section E: Vivado placements of arx32_r4, picosoc_s7 and litex_k7 kept 94.5-98.9% (refusals 1,058->133, 889->159, 1,732->166). Fmax 56.97->90.03, 93.30->112.69 (PASS), 128.49->132.22 MHz. For the last two the review needed `-o carry-s-keep=0 -o carry-co-out=0` because of bugs 1 and 2, now fixed in pr252-09 (not rerun here).
- Sonata (xc7a50t, 31k LUT6): 99.9% of Vivado's placement kept. The bitstream boots Linux at 50 MHz (#252's description).
- Every commit builds; unit tests 57/57.
- A/B against pr252-09 (its base) and main: see "A/B" below.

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

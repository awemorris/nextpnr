# router2: dense wire index, per-tile-type pip tables, quadtree/strip partitions, progress statistics

Branch: `pr252-05-router2-speedup` (5 commits on `main`). Prerequisites: none. Best merged together with `pr252-06-router2-join`, which is based on it. Part 5 of the split of #252. Common code: `common/kernel/{arch_api.h,base_arch.h,command.cc}`, `common/route/router2.cc`, `himbaechel/arch.{h,cc}`, plus `himbaechel/uarch/xilinx/xilinx.{h,cc}`.

## What changed
| Commit | From #252 | What |
|---|---|---|
| c6eb5bfa | 2a2e644f **+ the xilinx.h declarations from 12200efd** | The arch numbers wires densely (`getWireDenseCount/Index`; an arch returning 0 keeps the maps). The xilinx estimateDelay pin-location cache becomes a flat table, and the BUFR-path/BUFGCTRL name tests in `is_pip_unavail` are resolved once per tile type. **This fixes the broken bisect (review bug 4)**: 2a2e644f used `PinLoc`, `pin_loc_idx`, `tt_is_clk_bufg_r` and `init_pip_avail_tables()`, which were declared only three commits later. |
| 450f9527 | 7ca55053 | Progress and search statistics. Each quadrant is cut again into a quadtree by its pin medians (`--router2-partition-depth`, default from the thread count). |
| d9ca9e65 | e658f9ec | The halves are cut into strips along the axis their nets do not cross. |
| 56744c0b | ef12314e (router2 part) | `widx()` falls back to `wire_to_idx` on an arch without a dense index (it called itself). The progress timestamp is atomic. |
| 75f22fa1 | 7f4d761f | A wire reserved for its own net is entered only through its bound pip. |

## Inert / default-on
This is on by default. It is not bit-identical on large designs, because the sub-partitions change the routing order once a design crosses the sub-partitioning threshold. Review, section C: `main` vs router2 without the join rule gave 288/304 identical canonical FASM, with all 16 diffs on the larger designs. 0 diffs on arch-CI, Apio, both regression suites and E2E. Router time was 30-54% lower on all 8 stretch SoCs.

On its own it regressed `picosoc_s7` on all 5 seeds (mean -4.2% Fmax). With the join rule of `pr252-06` (`-o join-rule=on`), the same seeds gave +6.9% over main, which is why the two are best taken together.

## Test evidence
- Every commit builds; unit tests 43/43.
- Local A/B: see "A/B" below.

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

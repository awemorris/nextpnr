Thank you for the measurements and the split; we have followed it. The branches are listed below; each has its own description. A few parts differ from the proposal, as noted.

**Split** (base `main` 8ec8c95d unless stated; every commit builds, and the xilinx unit tests pass at every tip):
01 icap · 02a xilinx diagnostics (macro-region, arc-delays, place-metrics) · 02b placer_heap (common) · 03 PR windows · 04 timing-cal + DSP48E1 · 05 router2 speedup · 06 join rule (on 05) · 07 COUT->CIN · 09 carry packing · 09b chipdb LUT route-through to O6 (on 09) · 08 placement import (on 09) · 10a sparse-refine · 10b replicate · 10c sweep · 11 physopt (on 05) · 12 fasm2netlist · 13 porting docs.

That is 17 branches rather than 12:
- Part 2 is split into Xilinx-only and common pieces, as you suggested.
- The generator change of part 9 is its own PR (09b).
- Part 10 is three PRs, each opt-in.
- The docs part of ef12314e did not belong to any one part, so it is a small PR of its own.

Part 8 is based on part 9, because ff-o5-pass builds on the FF route-through slice model.

**Bugs**
1. Fixed in 09, c04bbc63. A constant DI beside a kept five-input S LUT now takes the bypass pin instead of a sixth-net feed-through. The new pack test fails before the fix (six nets in the position) and passes after.
2. Fixed in 09, 5e85560a. A carry net with fabric loads stays in the chain (to leave by CO) only where the position's sum is unread; otherwise the chain is broken as without the option. The new pack test fails at position 1 before the fix and passes after.
3. See below.
4. Fixed in 05, c6eb5bfa. The xilinx.h declarations from 12200efd now go with 2a2e644f.
5. The new descriptions start from the current diff. RAMB36 arcs and the vc707-heavyhash4 entry are not claimed; be408c30 only adds `-o replicate=off`. The `--timing-cal` file is now in the tree with its schema (04), since it is not in prjxray-db as ec1b4ed9 had said.

We did not rerun picosoc_s7 or litex_k7 with carry-s-keep/carry-co-out after the two fixes; we do not have those netlists here.

**Inertia**
- `DI_BYPASS` and `MERGED_EQUIV` are no longer constids. They are named when first used, and read only if they exist. The chipdb is main's again on 09, 10b and 08.
- `router2/seedDelayWeight` is no longer created in pack(). `-o join-rule=on` sets the router configuration directly, and router2 reads the setting by scanning `ctx->settings` by name. `placer/dropBadConstraints` and `placer/preplacedWhy` are found the same way.
- The DSP variant lookup (04) creates nothing on a chipdb without those variants.
- sweep, sparse-refine and replicate are opt-in (`-o ...=on`), so sweep's 23 ids are made only when it runs. If you would rather keep any of them on by default, the opt-in commit is the last one on each branch.
- The LUT_ROUTETHRU -> O6 generator change is only in 09b. With it, `-o ff-routethru=off` restores main's slice legality but not main's FASM, because the route-through is different pips.
- Still default-on, and your call: carry-di-bypass (09), and the slice-model change that an unread output claims no OUTMUX.

Generator: the 03 and 04 `.bba` files for xc7a50t and xc7vx485t are byte-identical to main's without `--window`/`--timing-cal`. So is 09's xc7a50t `.bba`. 07 and 09b differ, as intended.

Local A/B with no options, FASM against main (vc707-carry/dsp/bram/johnson with `-o hold-fix --placer-heap-timingweight 60`, plus arty blinky): 01, 02a, 02b, 03, 04 and 05 are identical on all five. 01 also has an identical placement on vc707-litex-linux. The rest, with no options (each PR's description has its table):
- 06, 10a, 10b, 10c and 11 are also identical to main on all five designs, on the vc707-litex-linux placement and on the Sonata hnv placement. 02a to 05 are identical on those two placements too.
- 07 (COUT->CIN) changes only vc707-carry (275.41 -> 282.17 MHz reported).
- 09 with its defaults changes vc707-carry (275.41 -> 286.70), the vc707-litex-linux placement (155.76 -> 148.50 MHz estimated) and the Sonata placement (42.87 -> 50.60). With `-o carry-di-bypass=off -o ff-routethru=off` it is identical to main on the five designs, but the vc707-litex-linux placement still differs (153.94): that is the unconditional slice-model change (an unread output no longer claims an OUTMUX). 08 behaves the same as 09.
- 09b changes every design's FASM, as a generator change must, also with `-o ff-routethru=off`; placements of the small designs are unchanged.

**Issue 3 (887 cells)**
They are unread in the netlist as given. No earlier packer step makes them so: the sweep is the first thing pack() does. That netlist is Verilator's structural backend, not Yosys (see the example's README).
- The sweep's rule on the raw JSON gives exactly the same 887 cells, with the same breakdown.
- Yosys `opt_clean` on that JSON removes the same 887 cells, plus 2 unused IBUFs.
- The 64 registers bram_fom.py reported are LiteEth's writer-buffer read registers (`mac_sram_writer_slot0/1_dat0`). They drive memory dat_r outputs that nothing reads, and their D LUTs also feed the BRAM DIADI.
- The rest is RTL logic nothing reads: VexRiscv mcycle/minstret/rspCounter, which have no CSR read path; bit 0 of LiteDRAM's bitslip registers; FIFO first/last bits; the SGMII pcstx counter.
- The mapper now drops such logic itself.

So the check was wrong and the sweep was right. It is opt-in now all the same, since it changes what is placed.

**COUT->CIN (07)**
Vivado reports zero net delay on the carry link. A json2dcp import of nextpnr's legend64 route into Vivado (VC707, all 34,778 endpoints matched by placement) gives nextpnr/Vivado-slow = 1.02, with worst paths 17.98 vs 18.28 ns. That was with the link at zero and the `--timing-cal` chipdb. We ran no new board tests.

Your concern stands for uncalibrated parts: the stub delays are otherwise optimistic. On the Sonata xc7a50t, Vivado gives 48.5 MHz for a placement where nextpnr reports 57.9. A zero carry link there makes carry paths look faster still. We would be fine merging 07 together with, or after, a calibration for the part, or keeping it to calibrated chipdbs.

**#252**
We'd leave it open as the umbrella until the split PRs are up, then close it pointing to them. Tell us if you prefer it closed now.

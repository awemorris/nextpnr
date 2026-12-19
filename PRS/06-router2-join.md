# router2: the join rule (a critical arc joins its net only within a delay budget), off by default

Branch: `pr252-06-router2-join` (3 commits on `pr252-05-router2-speedup`). **Prerequisite: pr252-05.** Part 6 of the split of #252. Common code: `common/route/router2.{cc,h}`, plus one option in the xilinx uarch.

## Summary
router2 starts every arc's search for free from any wire its net already has, so the loads of a large net chain onto each other. A 528-load address net reached its far block RAMs in 5-7 ns where the placement predicted 1 ns. With a seed-delay weight > 0, a critical arc (criticality above 0.5) pays for the delay already spent at the wire it starts from. It may also join its net only where delay-so-far plus the estimate to the sink stays within a budget over the direct estimate. If nothing is found that way, the arc is routed again without the rule.

## What changed
| Commit | From #252 | What |
|---|---|---|
| f41a341c | join-rule hunks of 633bad94, 77849269, a99158e2 | The rule, off by default. On with `router2/seedDelayWeight` or `NPNR_SEED_DELAY`. The timing-round experiments in the same commits of #252 (NPNR_TMG_DETOUR, the rounds) were removed again by 8e6fcd23 and are left out. |
| e80ef522 | a99158e2 (option) | `-o join-rule=on`. **Changed from #252** (review comment): a99158e2 made the IdString `router2/seedDelayWeight` in `pack()` on every run. The option now sets `cfg.seed_delay_weight` in `configureRouter2`, and router2 reads the setting by scanning `ctx->settings` by name rather than calling `ctx->setting()`. A run without the option makes no new IdString. An explicit setting or `NPNR_SEED_DELAY` still wins. |
| 411ac536 | 77849269 | A start wire the net no longer has is skipped. `NPNR_ARC_DBG` logs what blocks an arc that is still searching after 5M iterations. |

In #252, an imported placement (`-o preplaced`) also turned the rule on. Since `pr252-08` is not based on this branch, that coupling is left out; with both merged, use `-o join-rule=on` with an import.

## Inert / default-on
Off by default, so this branch's default routing equals `pr252-05`'s.

## Test evidence (review, section D)
- Single seed, join rule on vs off: Fmax up on 8/8 stretch SoCs (+0.15% to +4.6%).
- Multi-seed: picosoc_s7 mean 102.12 MHz vs 91.52 (no join) vs 95.49 (main), 5/5 wins; litex_k7 129.64 vs 126.94/126.09, 4/5; vc707-litex-linux 130.57 vs 125.46/125.85, 3/3.
- It was made off by default in a99158e2 because the demos gate's sonata-linux (nextpnr's own placement, `--freq 25`) stopped converging with it: overuse went from 72 at iteration 31 to over 600. In the review's runs sonata-linux converged with it on main's placement and with all of #252, so the non-convergence may be specific to the placement that runner produced. Not settled.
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

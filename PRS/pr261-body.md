Branch: `pr252-06-router2-join` (6 commits on `pr252-05-router2-speedup`, #260). **Prerequisite: #260.** Part 6 of the split of #252. Common code: `common/route/router2.{cc,h}`, plus one option in the xilinx uarch.

> [!IMPORTANT]
> **Maintainer attention: this PR now changes default routing on xilinx.** Following the review on #252, the join rule is on by default in the xilinx uarch, with a safeguard: if overuse sets no new low for 10 iterations the rule is dropped for the rest of the route. `-o join-rule=off` gives FASM identical to main's (checked on all five A/B designs). Other uarches keep the generic default (off). Please confirm you want it on by default; if not, dropping the last commit (41864d6e) keeps the safeguard with the rule off.

## Summary
router2 starts every arc's search for free from any wire its net already has, so the loads of a large net chain onto each other. A 528-load address net reached its far block RAMs in 5-7 ns where the placement predicted 1 ns. With a seed-delay weight > 0, a critical arc (criticality above 0.5) pays for the delay already spent at the wire it starts from. It may also join its net only where delay-so-far plus the estimate to the sink stays within a budget over the direct estimate. If nothing is found that way, the arc is routed again without the rule.

## What changed
| Commit | From #252 | What |
|---|---|---|
| 20045e4e | join-rule hunks of 633bad94, 77849269, a99158e2 | The rule, off in common code. On with `router2/seedDelayWeight` or `NPNR_SEED_DELAY`. The timing-round experiments in the same commits of #252 (NPNR_TMG_DETOUR, the rounds) were removed again by 8e6fcd23 and are left out. |
| 9f97d6f1 | a99158e2 (option) | `-o join-rule=on`. **Changed from #252** (review comment): a99158e2 made the IdString `router2/seedDelayWeight` in `pack()` on every run. The option now sets `cfg.seed_delay_weight` in `configureRouter2`, and router2 reads the setting by scanning `ctx->settings` by name rather than calling `ctx->setting()`. A run without the option makes no new IdString. An explicit setting or `NPNR_SEED_DELAY` still wins. |
| a86b5c53 | 77849269 | A start wire the net no longer has is skipped. `NPNR_ARC_DBG` logs what blocks an arc that is still searching after 5M iterations. |
| fcc747ad | new (review) | The rule refuses a branch where `delay_to` hit its 1000-pip guard; `-o join-rule` takes on/1/off/0 only. |
| 33dbb73a | new (#252 review) | The safeguard: with the rule on, overuse that sets no new low for `Router2Cfg::join_rule_patience` iterations (default 10) turns the rule off for the rest of routing. `NPNR_JOIN_PATIENCE` overrides it, 0 disables it. No IdString is made. |
| 41864d6e | new (#252 review) | The xilinx uarch turns the rule on unless `-o join-rule=off` (or the weight is set explicitly). |

In #252, an imported placement (`-o preplaced`) also turned the rule on; with this PR it is on for every xilinx run anyway.

## Inert / default-on
**Default-on for xilinx** (see the note at the top). `-o join-rule=off` restores #260's routing exactly. Other uarches: unchanged.

## Test evidence (review, section D)
- Single seed, join rule on vs off: Fmax up on 8/8 stretch SoCs (+0.15% to +4.6%).
- Multi-seed: picosoc_s7 mean 102.12 MHz vs 91.52 (no join) vs 95.49 (main), 5/5 wins; litex_k7 129.64 vs 126.94/126.09, 4/5; vc707-litex-linux 130.57 vs 125.46/125.85, 3/3.
- It was made off by default in a99158e2 because the demos gate's sonata-linux (nextpnr's own placement, `--freq 25`) stopped converging with it: overuse went from 72 at iteration 31 to over 600. In the review's runs sonata-linux converged with it on main's placement and with all of #252, Settled since (see below): the gate's prjxray-db pin gives a placement on which the rule stalls; the safeguard fixes it.
- Every commit builds; unit tests 43/43.

## The safeguard and the default (measured after the #252 review)
- **sonata-linux, the gate's prjxray-db (b12466df):** a local build of 52ed31eb reproduces the cancelled CI job exactly (same HeAP figures, same overuse sequence 55073, 18153, 5937, ...). With the safeguard the rule is dropped at iteration 35 (lowest overuse 63 at iteration 25) and the route reaches zero overuse at iteration 87: 63.37 MHz, no hold violations (59.88 MHz with the rule off from the start; without the safeguard over 600 overuse at iteration 200). On main's placement the rule converges at iteration 34, 69.40 MHz, against 59.55 MHz at iteration 32 with it off (CI's run of #260); the safeguard would not fire there.
- **picosoc_s7** (demo-projects/picosoc, arty_s7, Yosys 0.52, `--freq 100`, 5 seeds): main and #260 83.88 MHz mean (FASM identical); this branch by default 89.14 MHz (+6.3%, 5/5 seeds), FASM identical to the rule on without the safeguard (it never fires).
- The review's prjxray-db (ceff7e3a) is 28 commits ahead of the gate's pin, which is why its sonata-linux placements converged.

## A/B

Local runs on the same chipdb base, vc707 designs with `-o hold-fix --placer-heap-timingweight 60`. Main's runs and 01's are identical, so "main" below is either.

Defaults (join rule on):

| Design | FASM vs main | Placement vs main | Fmax main → branch |
|---|---|---|---|
| arty blinky | differs | same | 372.72 → 372.72 MHz |
| vc707-carry | differs | same | 275.41 → 281.53 MHz |
| vc707-dsp | differs | same | 809.06 → 809.06 MHz |
| vc707-bram | same | same | 261.99 → 261.99 MHz |
| vc707-johnson | differs | same | 531.35 → 531.35 MHz |

With `-o join-rule=off`: FASM identical to main on all five. Placement is unchanged by this PR (the rule is in the router), so the vc707-litex-linux and hnv placement runs are unchanged as before.

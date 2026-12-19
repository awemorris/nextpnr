# xilinx: replicate flip-flops whose sinks the placement spread apart (opt-in, -o replicate=on)

Branch: `pr252-10b-replicate` (8 commits on `main`). Prerequisites: none. `pr252-12-fasm2netlist` updates the CI LVS reader to know the copies. Second of the three PRs from part 10 of the split of #252.

## Summary
After placement, each flip-flop's placed sinks are clustered (k-means on the tile grid, up to one copy more than the synthesis merged into it per `MERGED_EQUIV`, else two). When the clusters' wirelength is well below the single net's, the flip-flop is copied once per extra cluster. Each copy (`<cell>$dup<n>`, same D/clock/enable/reset/INIT and region) takes its cluster's sinks and a free site beside them.

## What changed
- c3439e28 (e4acf7ef): the pass and its test. **Changed:** the test has its own fixture (`XilinxReplicateTest`), so it does not need pr252-09's. `assign_cell_tags` is made public as in pr252-09 (identical hunk).
- 9acc151f (0003e0ea): only for a substantial saving.
- 9ca8b082 (ef12314e part): copies stay inside a region; a copy with no site is undone.
- 8ed6b0ff (77849269 part): replication keeps its driver's slice legal.
- 8843f651 (313dd1c5): undoing a copy leaves nothing naming its net.
- 75ecb037 (be408c30): CI: `-o replicate=off` on vc707-heavyhash4. This is redundant now that the pass is opt-in, but harmless. #252's description said this commit added the entry; the entry was already in main.
- **30df5fb5 (new, review):** `MERGED_EQUIV` is no longer a constid. The pass makes the name when it runs, so the chipdb is main's again.
- **0895f11f (new, review):** opt-in. `-o replicate=on` runs it; the test asks for it.

## Inert / default-on
Off by default, so it is inert.

## Test evidence
- Every commit builds; unit tests 44/44, including `spread_flip_flop_is_split_towards_its_far_sinks`.
- A/B against main: see "A/B" below.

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

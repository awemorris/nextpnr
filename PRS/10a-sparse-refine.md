# xilinx: post-placement refinement of DSP and block RAM sites (opt-in, -o sparse-refine=on)

Branch: `pr252-10a-sparse-refine` (2 commits on `main`). Prerequisites: none. First of three PRs from part 10 of the split of #252, which the review suggested splitting or making opt-in. This does both.

## Summary
DSP and BRAM bels sit in a few columns, five rows apart. HeAP's spreading moves a DSP one column at a time, and the annealer's shrinking radius rarely reaches the next free site. On the 4-lane miner each DSP ended up 27-38 tiles from the adder tree reading its product (Vivado: 5-10). After placement, each such cell is offered every free bel of its type within 80 tiles, inside its region if it has one, and takes the one that minimises the HPWL of its nets. Passes repeat while anything moves.

## What changed
- 6f5cef9b: 12200efd, with the sparse_refine.cc parts of d2109e63 and ef12314e and the option. The xilinx.h declarations that 12200efd also carried belong to the dense wire index, and are in pr252-05 (bug 4).
- 7df5a027 (new, review): **opt-in.** #252 had it on by default (`-o sparse-refine=off`). Now `-o sparse-refine=on` runs it.

## Inert / default-on
Off by default, so it is inert.

## Test evidence
- Every commit builds; unit tests 43/43.
- A/B against main: see "A/B" below.
- Not measured separately here: the placement-time increase and Fmax dips the review attributed to the default-on bundle (vc707-litex-rocket, -linux-smp, cdc6000, -linux-1gb). They have not been split by pass, which is why the pass is opt-in.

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

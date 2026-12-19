# xilinx: remove logic nothing reads before packing (opt-in, -o sweep=on)

Branch: `pr252-10c-sweep` (3 commits on `main`). Prerequisites: none. Third of the three PRs from part 10 of the split of #252.

## What changed
- a6c077f0 (8e6fcd23 sweep part): `sweep_unread_logic` removes flip-flops, LUTs, carry chains and LUT-RAMs whose outputs reach nothing (no port, no non-logic cell). A KEEP/DONT_TOUCH cell and what feeds it are kept.
- deb3b7ab (1a18dc18): `bram_fom.py` builds its read cones from live registers only.
- **d1b79ee7 (new, review):** opt-in. #252 ran it by default, and it made 23 IdStrings before packing on every run. Off, it makes none.

## Why 887 cells were unread on vc707-litex-romlinux (review issue 3)
They are unread in the netlist as given. No earlier packer step makes them so: the sweep is the first thing `pack()` does. That netlist is not Yosys's; it comes from Verilator's structural backend (jrrk2/verilator, see the example's README).
- The sweep's rule applied to the raw `xilinx_vc707.json.gz` with a standalone script gives exactly 887 cells, with the same breakdown: 686 FDRE, 2 FDPE, 57 CARRY4, 16 RAM64X1D, 126 LUT1-6. 335 of them have no reader on any output, and the other 552 feed only those.
- Yosys 0.52 `opt_clean` on the same JSON removes the same 887 cells, plus 2 unused IBUFs: 32,360 -> 31,471.
- Where they come from in the RTL (LiteX/VexRiscv logic that nothing reads, which the mapper of that date did not remove):
  - The 64 registers `bram_fom.py` missed are `wire_39812_*`/`wire_39822_*`: LiteEth's writer-buffer read registers (`mac_sram_writer_slot0/1_dat0`). They drive `..._writer_memory0/1_dat_r`, which nothing reads, and their D LUTs also feed the block RAM DIADI, which is why they sat in a read cone.
  - VexRiscv `CsrPlugin_mcycle`/`minstret` and `IBusCachedPlugin_rspCounter`: self-incrementing counters with no CSR read path in this configuration (176 cells with their CARRY4s).
  - Bit 0 of LiteDRAM's bitslip shift registers, `main_v7ddrphy_bitslip<N>_r<k>_0`: 144 FDRE that are never selected.
  - Bits 22-23 of the bank-machine command FIFOs (16 RAM64X1D, unused `fifo_out_first/last`).
  - The SGMII PCS `pcstx_count1` (7 FDRE feeding a dead `pcstx_done`).
- The mapper now drops such logic itself (vsynth commit ee67fd5), so a regenerated netlist would not have these cells.

So the sweep was right about them and the check was wrong, which 1a18dc18 fixes. It still changes what gets placed, hence opt-in.

## Test evidence
- Every commit builds; unit tests 43/43.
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

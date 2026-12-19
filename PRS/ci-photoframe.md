# ci: sonata-photoframe, the legend64 Sonata SoC as a stretch entry on the static placer

Branch: `ci-sonata-photoframe-static` (1 commit, 575bf4bc, on `static-legalise` b93ffb5b). Prerequisites: #253 (and through it #252). It uses `-o static-legaliser` and `-o static-refine`, which only #253 has, so it lands after #253.

## What the job covers
A new `stretch` netlist entry in `.github/workflows/demos.yml`, `sonata-photoframe`: the legend64 photo-frame SoC for the lowRISC Sonata (xc7a50tcsg324-1). One RV64GC core with FPU and sv39 MMU, HyperRAM cache, KSZ8851 Ethernet over SPI, LCD frame buffer, SPI flash and SD.

- 41 666 cells: 11 554 FFs, 28 265 LUTs, 1 239 CARRY4, 344 RAM64X1D, 93 MUXF7, 33 DSP48E1, 55 of 75 RAMB36E1, one MMCM.
- The netlist comes from a Verilator-based technology mapper, not yosys. Its 49 KB boot ROM is in RAMB36 `INIT` words. The step's existing INIT check counts 30 238 non-zero words.
- It is the only entry placed with `--placer static`. The window legaliser and the detailed optimiser from #253 run on a full SoC with LUT RAM, carry chains, MUXF trees, DSP and 73 % of the block RAM.
- The steps are the existing netlist ones: P&R with `--timing-allow-fail -o hold-fix`, then fasm2frames and xc7frames2bit. There is no LVS, as for the other netlist entries.

Files: `himbaechel/uarch/xilinx/examples/sonata-photoframe/` (`legend64_sonata.json.gz` 0.96 MB, `legend64_sonata.xdc`, `README.md` with provenance and the measurements below).

## Why the static placer
HeAP does not finish this netlist on a hosted runner. With the board build's HeAP flags (`--placer-heap-timingweight 100 --placer-heap-congestion-spread --router2-cong-mult 1.0 --seed 2`):
- On main 8ec8c95d, router2 had **not converged after 5.7 h** and was killed. It was at iteration 260, with overuse oscillating between 40 and 115 wires.
- On a development branch it converged, but router2 alone took 3162 s.

With the static placer it routes to zero overuse in 2 to 4 minutes of router2.

Hardware: HeAP builds of this netlist have run on a Sonata at 50 MHz (self-test, DHCP, photo frame, Linux). So have static-placer builds made with a chipdb option that is not on any pushed branch. With the chipdb this tree generates, the static `dp+sa` flags give a FASM feature-for-feature identical to the local reference run (43.56 MHz). The `dp` placement the entry uses has not been on a board. The entry checks completion and reports Fmax, like the other stretch entries.

## Flags
The entry: `--threads 4 --placer static -o static-legaliser=window -o static-refine=dp --seed 2`. The step adds `--router router2 --timing-allow-fail -o hold-fix`.

Sweep, run with the workflow step's exact command on 4 cores (taskset). The chipdb was generated as CI generates it, at prjxray-db b12466df:

| static-refine | router2-cong-mult | seed | wall | peak RSS | router2 | iterations | `clk` Fmax |
|---|---|---|---|---|---|---|---|
| dp+sa | 1.0 | 2 | 503 s | 1.23 GiB | 248 s | 77 | 43.56 MHz |
| dp | 1.0 | 2 | 376 s | 1.22 GiB | 230 s | 46 | 38.19 MHz |
| dp | 1.0 | 1 | 326 s | 1.21 GiB | 176 s | 49 | 37.54 MHz |
| **dp** | **2.0 (default)** | **2** | **353 s** | **1.21 GiB** | **206 s** | **71** | **38.88 MHz** |
| dp | 2.0 (default) | 1 | 271 s | 1.20 GiB | 132 s | 34 | 36.88 MHz |
| none | 2.0 (default) | 2 | 505 s | 1.23 GiB | 411 s | 95 | 37.57 MHz |

Every run routed to zero overuse.
- `dp+sa` costs about 100 s more simulated annealing than `dp` alone, for 43.6 MHz instead of about 38.5 MHz. The job gates on completion, not Fmax, so it takes `dp`.
- `none` doubles router2's time.
- `--router2-cong-mult 1.0`, which the HeAP flow needed, was slower than the default on both seeds.
- `--threads 4` matches the runner's 4 vCPUs.

Removed from the board build's command line because they change nothing here:
- `--placer-heap-timingweight 100 --placer-heap-congestion-spread`: the static placer does not read them.
- `-o clock-tree=on -o bram-place=on`: both are defaults, and both do nothing on xc7a50t, which has no measured clock delays.
- `-o hold-fix=8`: 8 is the default, and the step passes `-o hold-fix` itself.
- `NPNR_SEED_DELAY=0`: the join rule is off by default.

A `dp+sa` run with and without all of these gives the same FASM, feature for feature.

## The job, run locally
A script that mirrors the job's steps: a fresh nextpnr build including chipdb generation, the prjxray tools at `PRJXRAY_REV`, the netlist P&R step with the flags read out of `demos.yml`, then FASM → frames → bitstream.

| step | time |
|---|---|
| nextpnr + xc7a50t chipdb build | 142 s |
| prjxray tools | 28 s |
| P&R | 404 s, 1.22 GiB peak |
| fasm2frames + xc7frames2bit | 138 s |
| **total** | **713 s** |

- P&R reached zero overuse at router2 iteration 71. `clk` was 38.88 MHz against 50, `clk_rd` 186.85 MHz and `clk_ref` 300.66 MHz.
- fasm2frames and xc7frames2bit succeeded. `sonata-photoframe.bit` is 2 192 127 bytes, and the frames sha256 is `325a7f2c…f033`.
- The timeout is 45 minutes, about 3× the local job, to leave room for the runner's setup steps and a slower CPU.

## prjxray-db bump (#272)
#272 moves `PRJXRAY_DB_REV` to 6ce4c9ce. That changes the xc7a50t chipdb: MONITOR_BOT and GTP_COMMON pips get bit data. This netlist has no XADC, DNA_PORT, ICAP or GTP. Built against 6ce4c9ce, the entry gives the same FASM (feature for feature), the same router2 iteration count and Fmax, and byte-identical frames. The two PRs are independent and can land in either order.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_01K8G5YL72VhgZ8TZmgyfzaH

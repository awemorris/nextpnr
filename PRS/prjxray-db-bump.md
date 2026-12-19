# ci: pin prjxray-db to 6ce4c9ce (master) in demos and regression

Branch: `ci-prjxray-db-bump` (1 commit on `main` 8ec8c95d). Prerequisites: none. Needed by #255.

## Summary
The demos gate builds its chipdbs and bitstreams from prjxray-db `b12466df`. That revision is 13 commits before 008fd15e "cfg_center_mid: ICAP.IN_USE". #255 makes an ICAPE2 write `ICAP.IN_USE`, so with the current pin fasm2frames rejects any design that has an ICAPE2 (`FasmLookupError: Segment DB CFG_CENTER_MID, key CFG_CENTER_MID.ICAP.IN_USE not found`). This PR moves the pin to the current master, `6ce4c9ce` (2026-11-30, merge of prjxray-db#53).

## What changed
- `.github/workflows/demos.yml`: `PRJXRAY_DB_REV` b12466df → 6ce4c9ce. The chipdb cache key contains `PRJXRAY_DB_REV`, so the first run generates every chipdb again.
- `.github/workflows/regression.yml`: `PRJXRAY_DB_REV` a8b09269 → 6ce4c9ce, so both gates use one database.
- `.github/ci/build_himbaechel.sh` (arch_ci) is not changed. It clones prjxray-db master without a pin, so it already uses 6ce4c9ce.
- No thresholds, timeouts or recorded failures change. Nothing in the measurements below needed it.

## prjxray-db b12466df..6ce4c9ce
29 commits, 170 files. By family:
- **all five families**: `CFG_CENTER_MID.ICAP.IN_USE` (008fd15e artix7 and virtex7; a6063936 kintex7, spartan7 and zynq7).
- **artix7, kintex7, spartan7, zynq7**: `CFG_CENTER_MID.DNA_PORT.IN_USE` (69fff19, 1564d8a). `LIOB33`/`RIOB33` `IOB_Y0.LVDS_25.DIFF_TERM`. The IOB33 `IN_ONLY` row no longer clears bits 38_100 and 39_97, which are the DIFF_TERM bits (687ae23, 6cb1472). That row's `!` bits only clear bits, so frames do not change unless DIFF_TERM is set.
- **artix7**: `MONITOR_BOT` gets a segbits database (515 rows, XADC configuration) and 71 ppips (add8b85). `GTP_COMMON_MID_LEFT/RIGHT` get `GTPE2_COMMON.GTGREFCLK0_USED` (bf80cb4). The `IBUFDS_GTPE2` ODIV2 → MGTCLKOUT select becomes a real bit instead of an `always` ppip (0b8b4aa).
- **kintex7**: the same ODIV2 select in `GTX_COMMON` (0b8b4aa).
- **zynq7**: the CLKIN2 bit 28_1015 is removed from the MMCM CLKFBIN pip rows (100b2e5). A new `xc7z015` fabric and parts (c9b76e6, 14477c3, 5d5b19e). The xc7z045 HR bank pins are restored (9a2fbf8). Part directories for 30 parts that had none.
- **spartan7**: real part files for xc7s25csga225 and part directories for the other xc7s25 packages (b524146, 0b1187d).
- **virtex7**: only the ICAP.IN_USE row.
- prjxray-db's own CI: checkdb is required for artix7, spartan7 and zynq7 (c615427).

Effect on the chipdbs these gates generate, with main's generator:

| Die | old pin | old → new `.bba` sha256 (16) | Why |
|---|---|---|---|
| xc7vx485t | b12466df | fb72ebf6da481d25, same | |
| xc7k325t | b12466df | 18f452cf4499d1dd, same | |
| xc7s50 | b12466df | f9b1a390dd393d90, same | |
| xc7a50t | b12466df and a8b09269 (same chipdb) | 721f4eb836afbcaf → 0e6586e81062c416 | MONITOR_BOT now has a bit database. Its 117 tile pips are checked now: 71 have bits and 46 do not, so those 46 are flagged as having no bits and are not used |
| xc7a200t | a8b09269 | 6b8dbbef9638c57c → 997a957f43255402 | the same 117 / 71 / 46 MONITOR_BOT pips |
| xc7z010, xc7z030 | a8b09269 | 1ad9822274303f1b, 39eafd3ed2c5dd22, same | |

## Test evidence

### ICAPE2 (#255)
A small design with one ICAPE2 driven by a counter was placed and routed with #255's branch (`pr252-01-icap`, f7fd04c2), then assembled with fasm2frames and xc7frames2bit from prjxray 54fea88c, against both pins:

| Part | FASM has ICAP.IN_USE | old pin | new pin |
|---|---|---|---|
| xc7vx485t (virtex7) | yes | FasmLookupError | frames + .bit ok |
| xc7a35t (artix7) | yes | FasmLookupError | frames + .bit ok |
| xc7k325t (kintex7) | yes | FasmLookupError | frames + .bit ok |
| xc7s50 (spartan7) | yes | FasmLookupError | frames + .bit ok |

With main's binary, the same design gives identical frames under both pins. No entry in demos.yml or regression.yml has an ICAPE2, DNA_PORT or XADC, and none uses LVDS_25.

### A/B
The workflow's steps were run locally: the same nextpnr (openxc7/main 8ec8c95d, Eigen 3.4.0, Release) and the entry's flags (`--router router2 -o hold-fix` and the placer flags). Then fasm2frames and xc7frames2bit from prjxray 54fea88c, the frames hash, the bram_fom check where the entry has one, lvs-equiv.sh with tileverilog/lvs_equiv from the fasm2netlist submodule (d344bbd; this lvs_equiv has no `--jobs`, so it runs single-threaded), and the VC707 IOB parity check. Old and new ran side by side, each with 2 cores. Yosys was 0.52 for both, so Fmax figures are local and not CI's.

"Same" for FASM means the sorted FASM is identical. For frames it means the files are identical. Bitstreams are identical apart from the date/time field in the .bit header.

Essential tier (blocking):

| Entry | Fmax old → new (MHz) | Router iters | P&R time old / new | FASM, frames | bitstream | LVS old → new |
|---|---|---|---|---|---|---|
| vc707-johnson | 531.35 → 531.35 | 5 / 5 | 17.3 / 17.5 s | same | ok / ok | 44 proved → 44 proved; IOB parity ok / ok |
| vc707-hp-diffio | 866.55 → 866.55 | 2 / 2 | 17.8 / 18.0 s | same | ok / ok | 11 → 11 proved |
| vc707-idelay | 1644.74 → 1644.74 | 1 / 1 | 17.2 / 17.3 s | same | ok / ok | 4 → 4 proved |
| vc707-multibufg | 860.59 / 860.59 / 914.91 → same | 2 / 2 | 17.4 / 17.6 s | same | ok / ok | 27 → 27 proved |
| vc707-carry | 275.41 → 275.41 | 4 / 4 | 18.0 / 18.0 s | same | ok / ok | (no LVS) |
| vc707-bram | 261.99 → 261.99 | 6+5 / 6+5 (hold-fix reroute) | 29.7 / 29.9 s | same | ok / ok | 192 → 192 proved |
| vc707-mmcm | 648.93 / 645.58 / 618.05 → same | 2 / 2 | 17.5 / 17.6 s | same | ok / ok | 75 → 75 proved |
| vc707-dsp | 809.06 → 809.06 | 3 / 3 | 17.8 / 17.9 s | same | ok / ok | 175 proved, 2 differ → same (blocked at 2, passes) |
| blinky-digilent-arty | 387.60 → 387.60 | 1 / 1 | 4.3 / 4.4 s* | same | ok / ok | 26 → 26 proved |
| blinky-qmtech | 403.39 → 403.39 | 2 / 2 | 13.6 / 13.7 s* | same | ok / ok | 26 → 26 proved |
| litex-minimal-arty-s7 | sys 113.91, idelay 404.53, clkin 971.82 → same | 12 / 12 | 75.7 / 78.6 s* | same | ok / ok | 6572 proved, 4 differ → same (blocked at 4, passes) |
| litex-ddr-arty-s7 | sys 104.29, idelay 423.55, clkin 822.37 → same | 14 / 14 | 110.1 / 110.9 s* | same | ok / ok | 7028 proved, 4 differ → same (blocked at 4, passes) |
| litex-ddr-qmtech-kintex7 | sys 120.95, idelay 524.11, clkin 1128.67 → same | 15 / 15 | 206.5 / 205.9 s* | same | ok / ok | 12889 proved, 14 differ → same (blocked at 14, passes) |

\* demo projects: the whole `make all` (P&R, fasm2frames, xc7frames2bit).

Stretch tier (non-blocking). The xc7vx485t chipdb is byte-identical under both pins and the nextpnr binary is the same, so the VC707 netlists were placed and routed once. The FASM was then assembled against both databases. sonata-linux (xc7a50t, whose chipdb changes) ran twice.

| Entry | P&R runs | Fmax (MHz), sys clock / eth_tx_clk | Router iters | P&R time | FASM, frames old vs new | bitstream old / new | bram_fom |
|---|---|---|---|---|---|---|---|
| sonata-linux (xc7a50t) | 2 | 59.55 @50 / – (jtag 160.10, buf1 215.80) → same | 32 / 32 | 5029 / 5113 s | same | ok / ok | – |
| vc707-ocaml | 1 | 60.54 @50 / 242.95 | 17 | 707 s | frames same | ok / ok | – |
| vc707-cdc6000 | 1 | 56.46 @50 / 249.07 | 16 | 1974 s | frames same | ok / ok | – |
| vc707-litex-linux | 1 | 142.61 @100 / 213.40 | 14 | 359 s | frames same | ok / ok | – |
| vc707-litex-rocket | 1 | 45.26 FAIL @75 / 209.07 | 26+1 | 1618 s | frames same | ok / ok | – |
| vc707-litex-linux-smp | 1 | 112.66 @100 / 172.77 | 17 | 584 s | frames same | ok / ok | – |
| vc707-litex-linux-1gb | 1 | 121.32 @100 / 192.83 | 14 | 596 s | frames same | ok / ok | – |
| vc707-litex-romlinux | 1 | 89.59 FAIL @100 / 172.38 | 10+1 | 827 s | frames same | ok / ok | worst 4524 ≤ 5730, p95 3579 ≤ 5030: pass; clock-tree and bram-place lines present |

The two FAILs are the same under both pins, because there is one P&R run. Stretch entries run with `--timing-allow-fail` and are not gated on Fmax. Times are on 2 cores, with another entry running on two other cores. vc707-heavyhash4 (the manual job, about 6 h) was not run. It has the same xc7vx485t chipdb, and its database differences reach fasm2frames only through the CFG_CENTER_MID ICAP row, which it does not use.

regression.yml (a8b09269 → 6ce4c9ce, chipdbs xc7a50t, xc7a200t, xc7z010, xc7z030): 52/52 blocking cases ok on both. The 42 cases that write a FASM write an identical one. The three #56 cases (lutram-ram32x1s, -x2s, -x1s-x4) fail on both with "no BELs remaining", as recorded.

## Thresholds
None changed. `fom_max_worst`/`fom_max_p95` for vc707-litex-romlinux are computed from the placement and the xc7vx485t tilegrid. Neither changes with the pin.

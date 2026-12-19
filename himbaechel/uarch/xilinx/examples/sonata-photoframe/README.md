# legend64 photo-frame SoC on the Sonata (xc7a50tcsg324-1)

An RV64GC SoC on the lowRISC Sonata ONE, from
[legend64](https://github.com/jrrk2/legend64): one in-order legend64 core
(RV64IMAFDC, sv39 MMU, FPU), a direct-mapped cache in front of 8 MB of
HyperRAM, a boot ROM in block RAM, the on-board KSZ8851 Ethernet controller
(SPI), the 160x128 LCD with a frame buffer, SPI flash and an SD card
interface.  The core and the bus run at 50 MHz from the board's 25 MHz
oscillator through one MMCM.  The boot monitor in the ROM runs a self-test,
gets an address by DHCP, shows a photo frame on the LCD and boots Linux
from the flash or the network.

Like the other netlist entries this ships a **netlist**, not sources.
Unlike them it is not yosys output: `legend64_sonata.json.gz` is written
by the technology mapper in a Verilator fork (`verilator --map-only-output`,
github.com/jrrk2/verilator, branch fix-sweep at ee67fd5, which removes logic
nothing reads before writing the netlist).  It is the second netlist in the
gate from a front end other than yosys (vc707-litex-romlinux is the first).
The ROM is resolved into RAMB36 `INIT` words: 16 RAMB36E1 in x4 mode hold
the 49 KB boot monitor, so the netlist needs no compiler.  15.2 MB raw,
0.96 MB gzipped.

| | |
|---|---|
| cells in the netlist | 41 666 (FD* 11 554, LUT 28 265, CARRY4 1 239, RAM64X1D 344, DSP48E1 33, RAMB36E1 55, MMCME2_ADV 1) |
| RAMB36E1 | 55 / 75 (73 %) |
| DSP48E1 | 33 / 120 (27 %) |
| clocks | `clk` 50 MHz (core and bus), `clk_rd` 50 MHz (HyperRAM read), `clk_ref` 25 MHz |

`legend64_sonata.xdc` is the pin and clock file the board build used
(only the 25 MHz input clock is constrained; the MMCM outputs are derived).

## Provenance

- Build id 0x50a70f02, `-GCLK_HZ=50000000`, boot monitor `boot_sonata.hex`;
  legend64 sources at its sonata-openflow-h work (1466305).
- Netlist sha256 `c1f27fbcae2b15e633d7e3258464fa5c5b0ccafccef7401b4a6fe270fc75438d`
  (before gzip); the boot ROM's `INIT` words were checked byte for byte
  against the hex file.
- Mapper options: `--map-only-timing-iterations 2 --map-only-max-fanout 1000
  --map-only-bram-x2-x4 --map-only-no-wide-lut`.

## Hardware status

**Proved on a board.**  The bitstream placed and routed from this netlist
(called sw_heap2 where it was built) is in flash slot 3 of a Sonata and, at
50 MHz, passes its self-test, gets a DHCP lease, shows the photo frame on
the LCD and boots Linux.  It was built with

    NPNR_SEED_DELAY=0 nextpnr-himbaechel --device xc7a50tcsg324-1 --threads 4 \
        -o xdc=legend64_sonata.xdc --json legend64_sonata.json -o fasm=... \
        --placer-heap-timingweight 100 --placer-heap-congestion-spread \
        -o clock-tree=on -o bram-place=on --router router2 -o hold-fix=8 \
        --timing-allow-fail --router2-cong-mult 1.0 --seed 2

on a development branch, which reported 48.87 MHz for `clk` against its
50 MHz constraint; it routed to zero overuse at router2 iteration 60.

The margin is thin, and this is why the entry is here.  Taken through
Vivado's timer (json2dcp), the same route's worst register endpoint is
34.84 ns at the slow corner, against a 20 ns period: it works because a
part at room temperature is 1.7 to 1.9 times faster than the slow corner.
A netlist with one more register in it (the timer interrupt), placed and
routed with the same options, met the same estimate (48.90 MHz) and made
occasional arithmetic errors on the board, its multiplier 25 % slower once
re-timed with calibrated DSP delays.  So nextpnr's Fmax for this design is
a measurement worth watching, not a pass/fail line.

## What the CI entry runs

The board build's options, less the ones openXC7/nextpnr main does not
have or does not need:

- `-o clock-tree=on`, `-o bram-place=on` and `-o hold-fix=8` are main's
  defaults (the first two do nothing on xc7a50t, which has no measured clock
  delays); the workflow passes `-o hold-fix` itself.
- `NPNR_SEED_DELAY=0` is main's default (the join rule is off unless asked for).
- `--threads 4` and the diagnostic dumps (`place-metrics`, `placed-dump`,
  `arc-delays`, `--write`) are dropped.

That leaves `--placer-heap-timingweight 100 --placer-heap-congestion-spread
--router2-cong-mult 1.0 --seed 2`.  `--seed 2` is the board build's seed;
main's placer and packer are not the board branch's, so this does not
reproduce the board placement, only the same recipe.  `--router2-cong-mult
1.0` is the slower congestion growth that keeps router2 from diverging on
this design.

Measured locally on openXC7/nextpnr main (8ec8c95d), Eigen 3.4.0, prjxray-db
b12466df, with exactly the workflow step's command:

RESULTS_PLACEHOLDER

## Regenerating

In a legend64 checkout, `synthgui/` holds the Sonata open-flow project
(`make_sonata_project.py`); the mapper command is in the project's run
script.  The netlist is `legend64_sonata.json` and the constraints
`legend64_sonata_hnv_open.xdc`.

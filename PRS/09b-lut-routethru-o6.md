# xilinx chipdb: the LUT route-through ends at the 6LUT's O6 site wire (enables ff-routethru)

Branch: `pr252-09b-lut-routethru-o6` (1 commit on `pr252-09-carry-packing`). **Prerequisite: pr252-09.** This is the generator change of part 9 of the split of #252, on its own branch as the review suggested.

## Summary
The LUT route-through pseudo-pip now runs from the input to the 6LUT's O6 site wire. From there the site's own pips reach the output pin (a fabric buffer, as before) and the flip-flop mux. That is how Vivado feeds a main flip-flop beside a bypass-fed 5FF through an idle LUT. Ending at O6 keeps both uses on one resource, so one LUT never carries two route-throughs whose INITs could not coexist (LVS caught that on johnson). Bit 0 of the pip config marks the form. The uarch detects it, and pr252-09's FF route-through legality then takes effect. The FASM writer on main already handles both forms.

Commit 692d7141: the generator parts of d2109e63 and 0f6b4fc7 (`xilinx_gen.py`, `xilinx_timing.py`) and the chipdb capability test.

## Inert / default-on
This is not inert, and is meant not to be: the chipdb changes, and the routing of nearly every design changes with it. `-o ff-routethru=off` restores main's slice legality, but the route-through's path is different pips, so the FASM is not identical to a main-chipdb run. This is the review's "LUT_ROUTETHRU -> O6 even with ff-routethru=off". It is kept as its own PR so that this one change is the only thing that moves every design.

## Test evidence
- Review, section B: the ff-routethru and ff-o5-pass pairs (`BFFMUX.O6/O5`, `B5FFMUX.IN_B`, `BOUTMUX.B5Q`) match Vivado 2026.1 on 12/12 non-INIT bits. Main refuses those configurations.
- Builds; unit tests 58/58 on its own chipdb, including `chipdb_has_ff_mux_route_throughs`.
- A/B against main: see "A/B" below. FASM differences are expected.

## A/B

Local runs on the same chipdb base, vc707 designs with `-o hold-fix --placer-heap-timingweight 60`; "placement" runs stop after placement. Main's runs and 01's are identical, so "main" below is either.

Defaults:

| Design | FASM vs main | Placement vs main | Fmax main → branch |
|---|---|---|---|
| arty blinky | differs | same | 372.72 → 372.72 MHz |
| vc707-carry | differs | differs | 275.41 → 278.40 MHz |
| vc707-dsp | differs | differs | 809.06 → 746.83 MHz |
| vc707-bram | differs | differs | 261.99 → 263.57 MHz |
| vc707-johnson | differs | differs | 531.35 → 543.18 MHz |
| vc707-litex-linux (placement) | – | differs | 155.76 → 151.68 MHz |
| Sonata hnv (placement) | – | differs | 42.87 → 46.62 MHz |

With `-o carry-di-bypass=off -o ff-routethru=off`:

| Design | FASM vs main | Placement vs main | Fmax main → branch |
|---|---|---|---|
| arty blinky | differs | same | 372.72 → 372.72 MHz |
| vc707-carry | differs | same | 275.41 → 277.85 MHz |
| vc707-dsp | differs | same | 809.06 → 809.06 MHz |
| vc707-bram | differs | same | 261.99 → 261.99 MHz |
| vc707-johnson | differs | same | 531.35 → 540.83 MHz |
| vc707-litex-linux (placement) | – | differs | 155.76 → 151.95 MHz |

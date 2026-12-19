# ci: fasm2netlist at f74474c

Branch: `pr252-12-fasm2netlist` (1 commit on `main`). Prerequisites: none. Part 12 of the split of #252.

## Summary
This moves the `3rdparty/fasm2netlist` submodule to f74474c. That version of the CI's LVS reader knows the flip-flop copies (`<cell>$dup<n>`) that `-o replicate=on` (branch `pr252-10b-replicate`) makes. The submodule is used only by CI. nextpnr itself does not change.

Commit: ef7bc1bd, which is 6622e473 of #252.

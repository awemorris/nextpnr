#!/bin/bash
# Pushes the split of openXC7/nextpnr#252 to the openxc7 remote. NOT run by Claude: review first.
# Run from /home/jonathan/riscv/build/nextpnr-split (or any worktree of the same repository).
# Base: openxc7/main 8ec8c95d. Stacked branches: 06 and 11 on 05; 09b and 08 on 09.
# Opening the PRs: for a stacked branch, open it against main, say "based on #<prereq>" in the
# body (the description files say so), or open it after its prerequisite is merged.
set -e
git push openxc7 pr252-01-icap
git push openxc7 pr252-02a-xilinx-diagnostics
git push openxc7 pr252-02b-placer-heap
git push openxc7 pr252-03-pr-windows
git push openxc7 pr252-04-timing-cal
git push openxc7 pr252-05-router2-speedup
git push openxc7 pr252-06-router2-join        # on pr252-05
git push openxc7 pr252-07-carry-link
git push openxc7 pr252-09-carry-packing
git push openxc7 pr252-09b-lut-routethru-o6   # on pr252-09
git push openxc7 pr252-08-placement-import    # on pr252-09
git push openxc7 pr252-10a-sparse-refine
git push openxc7 pr252-10b-replicate
git push openxc7 pr252-10c-sweep
git push openxc7 pr252-11-physopt             # on pr252-05
git push openxc7 pr252-12-fasm2netlist
git push openxc7 pr252-13-porting-docs

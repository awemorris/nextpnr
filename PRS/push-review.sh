#!/bin/bash
# Pushes the Sourcery-review fixes. Run by the user, not Claude.
# Rebased branches (06, 11 onto the fixed 05; 09b, 08 onto the fixed 09; route-import onto
# the fixed static-legalise) use --force-with-lease pinned to the sha currently on GitHub,
# so the push is refused if anything else changed the remote branch meanwhile.
set -e
cd /home/jonathan/riscv/build/nextpnr-split
git push openxc7 pr252-02a-xilinx-diagnostics pr252-02b-placer-heap pr252-03-pr-windows \
  pr252-04-timing-cal pr252-05-router2-speedup pr252-09-carry-packing \
  pr252-10a-sparse-refine pr252-10b-replicate pr252-10c-sweep pr252-13-porting-docs
git push --force-with-lease=pr252-06-router2-join:411ac536 openxc7 pr252-06-router2-join
git push --force-with-lease=pr252-11-physopt:03b40e69 openxc7 pr252-11-physopt
git push --force-with-lease=pr252-09b-lut-routethru-o6:692d7141 openxc7 pr252-09b-lut-routethru-o6
git push --force-with-lease=pr252-08-placement-import:1fa51abe openxc7 pr252-08-placement-import
cd /home/jonathan/riscv/build/nextpnr-static
git push openxc7 static-legalise-review:static-legalise
git push --force-with-lease=route-import:15ba5e0a openxc7 route-import-review:route-import

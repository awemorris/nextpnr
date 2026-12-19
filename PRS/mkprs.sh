#!/bin/bash
# Opens one PR per pushed pr252-* branch against openXC7/nextpnr main.
# Title = line 1 of PRS/<name>.md (without "# "), body = the rest of that file.
# Usage: PRS/mkprs.sh [name ...]   e.g. PRS/mkprs.sh 01-icap 02a-xilinx-diagnostics
#        (no arguments = all of them, in push.sh order). Add DRY=1 to print only.
set -e
cd "$(dirname "$0")"
ALL="02b-placer-heap 03-pr-windows 04-timing-cal 05-router2-speedup
06-router2-join 07-carry-link 09-carry-packing 09b-lut-routethru-o6 08-placement-import
10a-sparse-refine 10b-replicate 10c-sweep 11-physopt 12-fasm2netlist 13-porting-docs"
for n in ${@:-$ALL}; do
  title=$(head -1 $n.md | sed 's/^# //')
  tail -n +2 $n.md > /tmp/pr252-$n.body
  echo "== pr252-$n: $title"
  [ -n "$DRY" ] && continue
  gh pr create -R openXC7/nextpnr --base main --head pr252-$n --title "$title" --body-file /tmp/pr252-$n.body
done

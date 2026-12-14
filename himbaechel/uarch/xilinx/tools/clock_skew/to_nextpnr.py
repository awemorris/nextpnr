#!/usr/bin/env python3
"""to_nextpnr.py OUTDIR [--yosys YOSYS]

gen.py's netlist for nextpnr, with every slice cell and block RAM at the bel
Vivado was given: OUTDIR/top.json (Yosys reads top.v; the unisim models are
only black boxes) and OUTDIR/top_placed.json with a BEL attribute on each cell.

nextpnr's bel names are <tile>/<site>.<bel>, the tile named X<COLUMN>Y<ROW>
(prjxray's grid, which is Vivado's tile ROW/COLUMN), the site numbered within
the tile: a CLB's slice with the even Vivado X is SLICE_X0Y0, the odd one
SLICE_X1Y0.  The BUFGs are left to nextpnr: on the xc7a50t every BUFGCTRL site
gave the same clock tree to within 3 ps.

  nextpnr-himbaechel --device PART --json OUTDIR/top_placed.json -o xdc=OUTDIR/top.xdc \\
      --router router2 -o hold-fix -o hold-dump=OUTDIR/nextpnr_hold.tsv
"""
import argparse
import json
import os
import shutil
import subprocess

ap = argparse.ArgumentParser()
ap.add_argument("out")
ap.add_argument("--yosys", default=shutil.which("yosys") or "yosys")
a = ap.parse_args()
top_json = os.path.join(a.out, "top.json")
share = subprocess.run([a.yosys + "-config", "--datdir"], capture_output=True, text=True).stdout.strip() \
    if shutil.which(a.yosys + "-config") else os.path.join(os.path.dirname(a.yosys), "share")
lib = " ".join("read_verilog -lib %s;" % os.path.join(share, "xilinx", f) for f in ("cells_sim.v", "cells_xtra.v"))
subprocess.run([a.yosys, "-q", "-p", "%s read_verilog %s; hierarchy -top top; write_json -selected %s"
                % (lib, os.path.join(a.out, "top.v"), top_json)], check=True)
d = json.load(open(top_json))
cells = d["modules"]["top"]["cells"]
n = 0
for line in open(os.path.join(a.out, "cells.tsv")):
    name, kind, clk, site, bel, row, col = line.rstrip("\n").split("\t")
    if kind == "BRAM":
        nb = "X%sY%s/RAMB36_X0Y0.RAMB36E1~RAMB36E1" % (col, row)
    else:
        x = int(site[len("SLICE_X"):site.index("Y")])
        nb = "X%sY%s/SLICE_X%dY0.%s" % (col, row, x % 2, bel)
    cells[name]["attributes"]["BEL"] = nb
    n += 1
json.dump(d, open(os.path.join(a.out, "top_placed.json"), "w"))
print("to_nextpnr.py: BEL on %d cells -> %s" % (n, os.path.join(a.out, "top_placed.json")))

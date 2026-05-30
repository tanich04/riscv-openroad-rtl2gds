# Master OpenROAD script for the physical-design stages.
# Run synthesis first with Yosys, then execute:
#   openroad -exit scripts/run_all.tcl

# Mark that the staged scripts are being sourced into one OpenROAD session.
set ::RUN_ALL 1

# Floorplan: read netlist, initialize die/core, pins, tapcells, and PDN.
source scripts/floorplan.tcl

# Placement: place cells, legalize them, and perform pre-CTS optimization.
source scripts/placement.tcl

# CTS: synthesize and repair the clock tree.
source scripts/cts.tcl

# Route: global route, detailed route, extract, report, and write GDSII.
source scripts/route.tcl

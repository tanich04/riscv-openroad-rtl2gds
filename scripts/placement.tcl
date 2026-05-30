# OpenROAD placement and optimization script.
# This stage performs global placement, legalizes cells, repairs design-rule
# issues, and improves setup timing before CTS.

if {![info exists ::env(PDK_ROOT)]} {
    error "PDK_ROOT is not set. Example: export PDK_ROOT=/path/to/pdk"
}

set pdk_root $::env(PDK_ROOT)
set lib_file "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"

# Allow this file to be run standalone or sourced from run_all.tcl.
# In run_all mode, floorplan.tcl has already loaded the active design.
if {![info exists ::RUN_ALL] || !$::RUN_ALL} {
    if {![file exists build/02_floorplan.odb]} {
        source scripts/floorplan.tcl
    } else {
        read_db build/02_floorplan.odb
        read_liberty $lib_file
        read_sdc constraints/picorv32.sdc
    }
}

# Estimate parasitics during placement with a routing-layer-aware model.
set_wire_rc -signal -layer met2
set_wire_rc -clock  -layer met3

# Global placement spreads cells while considering routability and timing.
global_placement -timing_driven -routability_driven

# Resize/buffer paths and repair high fanout or transition violations.
repair_design
repair_timing -setup

# Legalize standard cells onto placement rows.
detailed_placement

# Re-run small timing/design repairs after legalization.
repair_design
repair_timing -setup

# Save the placed database and reports.
write_db build/03_placement.odb
write_def build/03_placement.def
report_design_area > reports/placement_area.rpt
report_checks -path_delay max -fields {slew cap input nets fanout} -digits 4 > reports/placement_timing.rpt

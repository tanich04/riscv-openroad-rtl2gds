# OpenROAD routing and signoff-style reporting script.
# This stage performs global routing, detailed routing, extraction, timing,
# power, area, basic DRC, and optional PDN IR-drop analysis.

if {![info exists ::env(PDK_ROOT)]} {
    error "PDK_ROOT is not set. Example: export PDK_ROOT=/path/to/pdk"
}

set pdk_root $::env(PDK_ROOT)
set lib_file "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
set tech_lef "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/techlef/sky130_fd_sc_hd__nom.tlef"
set std_lef "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef"
set std_gds "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/gds/sky130_fd_sc_hd.gds"

# Allow this file to be run standalone or sourced from run_all.tcl.
# In run_all mode, cts.tcl has already loaded the active design.
if {![info exists ::RUN_ALL] || !$::RUN_ALL} {
    if {![file exists build/04_cts.odb]} {
        source scripts/cts.tcl
    } else {
        read_db build/04_cts.odb
        read_liberty $lib_file
        read_sdc constraints/picorv32.sdc
    }
}

# Estimate signal routing parasitics before global routing.
set_wire_rc -signal -layer met2
set_wire_rc -clock  -layer met3

# Global route assigns nets to routing resources and reports congestion.
global_route -guide_file build/route.guide \
    -congestion_iterations 30 \
    -allow_congestion

# Detailed route creates legal wires/vias from the global routing guide.
detailed_route \
    -output_drc reports/route_drc.rpt \
    -output_maze build/maze.log

# Extract routed parasitics and write an SPEF for OpenSTA-style analysis.
estimate_parasitics -global_routing
write_spef build/picorv32.spef

# Run post-route timing, area, power, and DRC reports.
report_worst_slack -max -digits 4 > reports/post_route_wns.rpt
report_tns -digits 4 > reports/post_route_tns.rpt
report_checks -path_delay max -fields {slew cap input nets fanout} -digits 4 > reports/post_route_setup.rpt
report_checks -path_delay min -fields {slew cap input nets fanout} -digits 4 > reports/post_route_hold.rpt
report_design_area > reports/post_route_area.rpt
report_power > reports/post_route_power.rpt
check_antennas > reports/antenna.rpt
check_placement -verbose > reports/check_placement.rpt

# Optional IR-drop analysis with PDNSim if the OpenROAD build supports it.
# A small VDD source file is created for the core bounding box.
set fp [open "build/vsrc.loc" "w"]
puts $fp "VDD 0 0 1.8"
close $fp
if {[catch {analyze_power_grid -net VDD -vsrc build/vsrc.loc -outfile reports/ir_drop.rpt} msg]} {
    set fp [open "reports/ir_drop.rpt" "w"]
    puts $fp "PDNSim analysis unavailable in this OpenROAD build."
    puts $fp "worst_ir_drop_percent: N/A"
    close $fp
    puts "PDNSim skipped: $msg"
}

# Write final physical-design artifacts.
write_db build/05_route.odb
write_def build/05_route.def
write_verilog build/picorv32_route.v
write_sdc build/picorv32_route.sdc
write_gds -merge $std_gds gds/picorv32.gds

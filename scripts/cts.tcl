# OpenROAD clock tree synthesis script.
# CTS buffers the clk net so sequential elements receive a balanced clock.

if {![info exists ::env(PDK_ROOT)]} {
    error "PDK_ROOT is not set. Example: export PDK_ROOT=/path/to/pdk"
}

set pdk_root $::env(PDK_ROOT)
set lib_file "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"

# Allow this file to be run standalone or sourced from run_all.tcl.
# In run_all mode, placement.tcl has already loaded the active design.
if {![info exists ::RUN_ALL] || !$::RUN_ALL} {
    if {![file exists build/03_placement.odb]} {
        source scripts/placement.tcl
    } else {
        read_db build/03_placement.odb
        read_liberty $lib_file
        read_sdc constraints/picorv32.sdc
    }
}

# Use representative routing layers for clock parasitic estimation.
set_wire_rc -clock -layer met3

# Tighten uncertainty before CTS so the clock tree has practical margin.
set_clock_uncertainty 0.150 [get_clocks core_clk]

# Build the clock tree with Sky130 HD clock buffers.
clock_tree_synthesis -root_buf sky130_fd_sc_hd__clkbuf_4 \
    -buf_list {sky130_fd_sc_hd__clkbuf_1 sky130_fd_sc_hd__clkbuf_2 sky130_fd_sc_hd__clkbuf_4} \
    -sink_clustering_enable \
    -sink_clustering_size 20 \
    -sink_clustering_max_diameter 60

# Legalize inserted clock buffers.
detailed_placement

# Propagate clocks for more realistic post-CTS timing analysis.
set_propagated_clock [get_clocks core_clk]

# Repair setup and hold after CTS. Hold fixing is required before routing.
repair_clock_inverters
repair_timing -setup
repair_timing -hold

# Save the CTS database and reports.
write_db build/04_cts.odb
write_def build/04_cts.def
report_clock_skew -setup > reports/cts_clock_skew.rpt
report_checks -path_delay min -fields {slew cap input nets fanout} -digits 4 > reports/cts_hold.rpt
report_checks -path_delay max -fields {slew cap input nets fanout} -digits 4 > reports/cts_setup.rpt

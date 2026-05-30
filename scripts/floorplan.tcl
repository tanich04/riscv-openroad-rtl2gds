# OpenROAD floorplan script.
# This script reads the synthesized netlist, loads Sky130 technology data,
# creates rows/tracks, initializes power connectivity, and builds a PDN.

if {![info exists ::env(PDK_ROOT)]} {
    error "PDK_ROOT is not set. Example: export PDK_ROOT=/path/to/pdk"
}

set pdk_root $::env(PDK_ROOT)
set design picorv32
set lib_file "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
set tech_lef "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/techlef/sky130_fd_sc_hd__nom.tlef"
set std_lef "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef"
set netlist "build/picorv32_synth.v"

file mkdir build
file mkdir reports

# Load the timing library and LEF views needed by OpenROAD.
read_liberty $lib_file
read_lef $tech_lef
read_lef $std_lef

# Read the synthesized gate-level Verilog and link the top module.
read_verilog $netlist
link_design $design

# Read timing constraints after the design is linked.
read_sdc constraints/picorv32.sdc

# Declare power and ground nets used by Sky130 standard cells.
set_voltage_domain -power VDD -ground VSS
add_global_connection -net VDD -pin_pattern "^VPWR$" -power
add_global_connection -net VDD -pin_pattern "^VPB$"  -power
add_global_connection -net VSS -pin_pattern "^VGND$" -ground
add_global_connection -net VSS -pin_pattern "^VNB$"  -ground
global_connect

# Create a square-ish floorplan at 70% target utilization with routing margins.
initialize_floorplan -site unithd -utilization 70 -aspect_ratio 1.0 -core_space 8

# Place I/O pins around the core boundary on metal2.
place_pins -hor_layers met3 -ver_layers met2

# Insert well taps and endcaps required by the Sky130 HD cell rows.
tapcell -distance 14 -tapcell_master sky130_fd_sc_hd__tapvpwrvgnd_1 \
    -endcap_master sky130_fd_sc_hd__decap_3

# Define a simple standard-cell power grid using lower metal rails and straps.
define_pdn_grid -name core_grid -voltage_domains {CORE}
add_pdn_stripe -grid core_grid -layer met1 -width 0.48 -followpins
add_pdn_stripe -grid core_grid -layer met4 -width 1.60 -pitch 40.0 -offset 13.0
add_pdn_stripe -grid core_grid -layer met5 -width 1.60 -pitch 40.0 -offset 13.0
add_pdn_connect -grid core_grid -layers {met1 met4}
add_pdn_connect -grid core_grid -layers {met4 met5}
pdngen

# Save the floorplanned database for later flow stages.
write_db build/02_floorplan.odb
write_def build/02_floorplan.def
report_design_area > reports/floorplan_area.rpt

# Yosys synthesis script for the compact picorv32 core.
# Run from the project root with: yosys -c scripts/synth.tcl

if {![info exists ::env(PDK_ROOT)]} {
    error "PDK_ROOT is not set. Example: export PDK_ROOT=/path/to/pdk"
}

set pdk_root $::env(PDK_ROOT)
set lib_file "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
set rtl_file "rtl/picorv32.v"
set out_dir  "build"
set netlist  "$out_dir/picorv32_synth.v"
set report   "reports/synth_yosys.rpt"

file mkdir $out_dir
file mkdir reports

# Read the RTL and elaborate the top-level design.
read_verilog $rtl_file
hierarchy -check -top picorv32

# Convert behavioral logic and processes into generic gates and flops.
proc
opt
fsm
opt
memory -nomap
opt

# Perform technology-independent synthesis for a compact ASIC netlist.
synth -top picorv32 -flatten

# Map sequential cells and combinational gates to Sky130 HD cells.
dfflibmap -liberty $lib_file
abc -liberty $lib_file

# Clean unused cells and write a Verilog netlist for OpenROAD.
opt_clean
stat -liberty $lib_file
tee -o $report stat -liberty $lib_file
write_verilog -noattr -noexpr -nohex -nodec $netlist

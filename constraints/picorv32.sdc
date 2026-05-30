# 50 MHz target clock: 20 ns period.
create_clock -name core_clk -period 20.000 [get_ports clk]

# Reserve part of the cycle for clock distribution and on-chip variation.
set_clock_uncertainty 0.200 [get_clocks core_clk]
set_clock_transition 0.150 [get_clocks core_clk]

# Model external source/sink timing around the memory-style ports.
set_input_delay  2.000 -clock core_clk [remove_from_collection [all_inputs] [get_ports clk]]
set_output_delay 2.000 -clock core_clk [all_outputs]

# Use a common Sky130 HD buffer as the external driving strength model.
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_4 [remove_from_collection [all_inputs] [get_ports clk]]

# Model moderate board/package/load capacitance on outputs.
set_load 0.050 [all_outputs]

# Reset is asynchronous from a functional point of view and is excluded
# from synchronous timing closure.
set_false_path -from [get_ports resetn]

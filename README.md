# Compact RISC-V RTL-to-GDSII Flow with OpenROAD

![Flow](https://img.shields.io/badge/flow-RTL%20to%20GDSII-blue)
![Tools](https://img.shields.io/badge/tools-Yosys%20%7C%20OpenROAD%20%7C%20OpenSTA-green)
![PDK](https://img.shields.io/badge/PDK-Sky130%20HD-orange)
![Clock](https://img.shields.io/badge/target-50%20MHz-lightgrey)

This repository contains a complete, interview-friendly RTL-to-GDSII project for a compact 32-bit RISC-V style core. The design is named `picorv32` so it matches the common PicoRV32 physical-design use case, but the RTL is intentionally smaller than the full upstream PicoRV32 to keep the flow fast on a laptop.

The project demonstrates the major VLSI physical-design stages using only open-source tools:

- RTL simulation
- Logic synthesis with Yosys
- Static timing constraints with SDC
- Floorplanning and power-grid generation
- Placement and timing repair
- Clock tree synthesis
- Global and detailed routing
- Post-route timing, power, area, and IR-drop reporting
- Final GDSII generation

## Repository Structure

```text
.
├── constraints/
│   └── picorv32.sdc
├── docs/
│   └── project_report.md
├── rtl/
│   └── picorv32.v
├── scripts/
│   ├── analyze.py
│   ├── cts.tcl
│   ├── floorplan.tcl
│   ├── placement.tcl
│   ├── route.tcl
│   ├── run_all.tcl
│   └── synth.tcl
├── tb/
│   └── tb_picorv32.v
└── Makefile
```

Generated implementation files are written to `build/`, `reports/`, and `gds/`.

## Design Summary

The RTL implements a compact RV32I-style core with:

- 32-bit program counter
- Instruction fetch interface
- Decode and basic control
- 32-entry integer register file
- Integer ALU operations
- Branch and jump support
- Load/store data-memory interface
- Trap output for unsupported instructions

This is not a Linux-class CPU. It is a small ASIC implementation vehicle designed to make the physical-design flow understandable, runnable, and fast.

## Tool Requirements

Install an OpenROAD stack with Sky130 support. The recommended path is OpenROAD-flow-scripts:

```bash
git clone --recursive https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts.git
cd OpenROAD-flow-scripts
./setup.sh
./build_openroad.sh --local
```

Install or build an OpenLane/OpenROAD-compatible Sky130 PDK, then set:

```bash
export PDK_ROOT=/path/to/pdk
export PATH=/path/to/OpenROAD-flow-scripts/tools/install/OpenROAD/bin:$PATH
export PATH=/path/to/OpenROAD-flow-scripts/tools/install/yosys/bin:$PATH
```

The scripts assume these Sky130 HD files exist:

```text
$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/techlef/sky130_fd_sc_hd__nom.tlef
$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef
$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/gds/sky130_fd_sc_hd.gds
```

Optional simulation tools:

```bash
sudo apt-get install iverilog
```

## Quick Start

From the repository root:

```bash
make sim
make all
make report
```

The expected simulation output is:

```text
PASS: compact picorv32 executed ALU/store/load sequence
```

The final GDSII layout is generated at:

```text
gds/picorv32.gds
```

## Running Individual Stages

```bash
make synth      # Yosys synthesis to Sky130 HD cells
make floorplan  # floorplan, pin placement, tapcells, PDN
make placement  # global placement, legalization, setup repair
make cts        # clock tree synthesis and hold repair
make route      # global route, detailed route, extraction, GDS
make report     # parse timing, power, area, and IR-drop reports
```

The master OpenROAD script is:

```bash
openroad -exit scripts/run_all.tcl
```

Run synthesis first because OpenROAD consumes the synthesized netlist:

```bash
yosys -c scripts/synth.tcl
openroad -exit scripts/run_all.tcl
```

## Timing Constraints

The SDC file targets a 50 MHz clock:

```tcl
create_clock -name core_clk -period 20.000 [get_ports clk]
```

It also includes:

- 2 ns input delay
- 2 ns output delay
- clock uncertainty
- clock transition modeling
- output load modeling
- reset false path
- Sky130 HD input driving cell model

## Reports

After routing, `make report` prints a compact QoR table:

```text
| Metric | Value | Unit |
|---|---:|---|
| Worst Slack (WNS) | ... | ns |
| Total Negative Slack (TNS) | ... | ns |
| Total Cell Area | ... | um^2 |
| Leakage Power | ... | W |
| Dynamic Power | ... | W |
| Worst IR Drop | ... | % |
```

Primary generated reports:

```text
reports/post_route_wns.rpt
reports/post_route_tns.rpt
reports/post_route_setup.rpt
reports/post_route_hold.rpt
reports/post_route_area.rpt
reports/post_route_power.rpt
reports/ir_drop.rpt
reports/route_drc.rpt
```

## Success Criteria

The target closure goals are:

- Final GDSII generated successfully
- No post-route hold violations
- Setup WNS better than `-0.5 ns`
- Routed DRC report reviewed
- Power, area, and IR-drop reports generated

Exact QoR numbers vary with OpenROAD, Yosys, and Sky130 PDK revisions.

## Common Timing Fix

The likely setup-critical path is through register-file read, ALU operation, branch/compare logic, and writeback. Practical fixes include:

- Lower floorplan utilization from 70% to 60%
- Increase core margin
- Allow stronger buffers during `repair_timing`
- Pipeline decode/execute in the RTL for a larger architectural change

For this demo, the physical fixes are usually enough and keep the design small.

## Clean Generated Files

```bash
make clean
```

This removes generated implementation outputs and recreates empty output folders.

## Notes for Reviewers

Every Tcl file is commented for learning and interview preparation. The project intentionally favors readability over maximum QoR, so each flow stage can be inspected independently.

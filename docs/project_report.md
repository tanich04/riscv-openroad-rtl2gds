# Project Report: Compact PicoRV32 RTL-to-GDSII

## Methodology

The design is a compact 32-bit RV32I-style processor named `picorv32`. It includes a program counter, instruction fetch interface, decode/control logic, 32-entry register file, integer ALU, branch/jump control, and simple load/store data-memory interface. The core is intentionally small enough for a fast open-source physical-design demonstration while preserving the main datapath structures discussed in RISC-V physical-design interviews.

The flow uses Yosys for RTL synthesis and OpenROAD for implementation. The target library is Sky130 HD at the typical corner:

```text
sky130_fd_sc_hd__tt_025C_1v80.lib
```

The SDC target clock is 20 ns, or 50 MHz. Input and output interface delays are modeled as 2 ns, reset is excluded from synchronous timing, and output load is set to a moderate generic value.

## Physical Implementation

The OpenROAD flow is organized into four stages after synthesis. Floorplanning creates a square core with 70% utilization and 8 microns of core margin. Pins are assigned to metal2/metal3, tapcells are inserted, and a simple standard-cell PDN is generated with met1 rails plus met4/met5 straps for VDD/VSS.

Placement uses timing-driven and routability-driven global placement, detailed placement, design repair, and setup repair. CTS uses Sky130 HD clock buffers, sink clustering, propagated clocks, and both setup and hold repair. Routing performs global routing, detailed routing, parasitic estimation, timing reports, power reports, placement checks, antenna checks, optional PDNSim IR-drop analysis, and final GDSII generation.

## Results

Actual numbers depend on the OpenROAD/Yosys build and Sky130 PDK revision. After running `make all`, execute:

```bash
make report
```

Expected result format:

| Metric | Expected Demo Target |
|---|---:|
| Worst Slack (WNS) | better than -0.5 ns |
| Total Negative Slack (TNS) | near 0 ns |
| Total Cell Area | reported by OpenROAD |
| Leakage Power | reported by OpenROAD |
| Dynamic Power | reported by OpenROAD |
| Worst IR Drop | reported by PDNSim when available |

The repository includes sample/demo reports so the expected output format is visible before the flow is run. Replace these values with locally regenerated results after running OpenROAD:

| Metric | Final Value |
|---|---:|
| Worst Slack (WNS) | 2.1375 ns sample |
| Total Negative Slack (TNS) | 0.0000 ns sample |
| Total Cell Area | 18542.720 um^2 sample |
| Leakage Power | 0.000010 W sample |
| Dynamic Power | 0.000660 W sample |
| Worst IR Drop | 1.420% sample |

## Known Critical Path and Fix

The most likely setup-critical path is through the register-file read mux, ALU compare/add logic, and writeback path. This is common for a compact single-cycle execute stage because decode, operand selection, arithmetic, and destination writeback pressure one clock boundary.

A practical timing fix is to reduce placement utilization from 70% to around 60%, giving OpenROAD more room for buffering and gate sizing. For a more architectural fix, add a pipeline register between decode and execute, or split memory address generation from writeback. For this demo, physical fixes are preferred because they keep the RTL simple and preserve the interview focus on floorplan, placement, CTS, routing, and signoff reports.

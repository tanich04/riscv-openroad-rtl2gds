# Build Output Directory

This folder is used by the RTL-to-GDSII flow for generated implementation artifacts.

Typical files after a real OpenROAD run:

```text
picorv32_synth.v
02_floorplan.odb
03_placement.odb
04_cts.odb
05_route.odb
05_route.def
picorv32_route.v
picorv32_route.sdc
picorv32.spef
route.guide
```

The actual build files are intentionally generated locally because they depend on the installed OpenROAD, Yosys, and Sky130 PDK versions.

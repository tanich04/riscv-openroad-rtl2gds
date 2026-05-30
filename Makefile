SHELL := /bin/bash

TOP      := picorv32
YOSYS    ?= yosys
OPENROAD ?= openroad
PYTHON   ?= python3
IVERILOG ?= iverilog
VVP      ?= vvp

.PHONY: all synth floorplan placement cts route report sim clean

all: synth route report

synth:
	$(YOSYS) -c scripts/synth.tcl

floorplan: synth
	$(OPENROAD) -exit scripts/floorplan.tcl

placement: synth
	$(OPENROAD) -exit scripts/placement.tcl

cts: synth
	$(OPENROAD) -exit scripts/cts.tcl

route: synth
	$(OPENROAD) -exit scripts/run_all.tcl

report:
	$(PYTHON) scripts/analyze.py

sim:
	$(IVERILOG) -g2012 -o build/tb_picorv32.vvp rtl/picorv32.v tb/tb_picorv32.v
	$(VVP) build/tb_picorv32.vvp

clean:
	rm -rf build reports gds
	mkdir -p build reports gds

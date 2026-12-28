VERILATOR = python3 scripts/simulator.py
SOURCES := $(wildcard rtl/*.sv tb/*.sv)
.PHONY: verify capture
verify: build/obj/Vbench
	$(VERILATOR) --version
	python3 scripts/verify.py

build/obj/Vbench: $(SOURCES) Makefile requirements.txt scripts/simulator.py
	mkdir -p build
	$(VERILATOR) --binary --coverage-user -j 2 --timing --trace --assert --top-module bench --Mdir build/obj $(SOURCES)

capture: verify
	python3 scripts/capture.py

.PHONY: synth
synth:
	mkdir -p build
	yosys -Q -l build/synthesis.log -p 'read_verilog -sv rtl/fifo.sv; synth -top fifo; check -assert; stat; write_verilog -noattr build/netlist.v'

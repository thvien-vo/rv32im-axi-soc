TB    ?= tb_sync_fifo
TOP   ?= sync_fifo_ptr
SIM   ?= verilator
WAVE  ?= modelsim
FLIST := rtl/rtl.f
BUILD := build
SCHEM_SRC ?= $(shell cat $(FLIST))
TB_FILE := tb/unit/$(TB).sv

drc:
	verilator --lint-only -Wall -Wno-MULTITOP -f $(FLIST)

ifeq ($(SIM),verilator)
build: drc
	mkdir -p $(BUILD)
	@echo "Building $(TB) with Verilator (log: $(BUILD)/build.log) ..."
	@verilator --binary --trace --timescale 1ps/1ps -Wno-fatal \
	    --top-module $(TB) -Mdir $(BUILD)/obj_dir -o sim \
	    -f $(FLIST) $(TB_FILE) > $(BUILD)/build.log 2>&1 \
	    || (cat $(BUILD)/build.log; exit 1)
	@grep "%Warning" $(BUILD)/build.log || true
	@echo "Build OK"

run: build
	cd $(BUILD) && ./obj_dir/sim | tee sim.log
else
build: drc
	mkdir -p $(BUILD)
	iverilog -g2012 -s $(TB) -o $(BUILD)/sim.out -f $(FLIST) $(TB_FILE)

run: build
	cd $(BUILD) && vvp sim.out | tee sim.log
endif

wave:
ifeq ($(WAVE),gtkwave)
	gtkwave $(BUILD)/dump.vcd &
else
	vcd2wlf $(BUILD)/dump.vcd $(BUILD)/dump.wlf
	vsim -gui -view $(BUILD)/dump.wlf -do "add wave -r /*" &
endif

schem:
	mkdir -p $(BUILD)
	yosys -q -p "read_verilog -sv $(SCHEM_SRC); prep -top $(TOP); write_json $(BUILD)/$(TOP).json"
	netlistsvg $(BUILD)/$(TOP).json -o $(BUILD)/$(TOP).svg
	xdg-open $(BUILD)/$(TOP).svg

clean:
	rm -rf $(BUILD)

.PHONY: drc build run wave schem clean

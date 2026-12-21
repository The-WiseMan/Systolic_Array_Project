VERILATOR    ?= verilator
GTKWAVE      ?= gtkwave
YOSYS        ?= yosys
STA        	 ?= sta

RTL_FLIST    := flists/rtl.f
TB_DIR       := tb
BUILD_DIR    := build
SCRIPTS_DIR	 := scripts
WAVE_DIR     := $(TB_DIR)/waves
WAVE_OUT_DIR := $(BUILD_DIR)/waves

TARGETS := all lint compile sim wave synth sta gls clean
ARG     := $(word 2,$(MAKECMDGOALS))

ifneq ($(ARG),)
  ifeq ($(filter $(ARG),$(TARGETS)),)
    $(eval $(ARG):;@:)
  endif
endif

TB ?= tb_top
SYNTH_FILE :=

ifneq ($(ARG),)
  ifeq ($(filter $(ARG),$(TARGETS)),)
    TB         := $(notdir $(basename $(ARG)))
    SYNTH_FILE := $(SCRIPTS_DIR)/$(notdir $(basename $(ARG))).ys
	STA_FILE   := $(SCRIPTS_DIR)/$(notdir $(basename $(ARG))).tcl
  endif
endif

TB_SRC       := $(TB_DIR)/$(TB).sv
SDC_FILE   ?= $(SCRIPT_DIR)/design.sdc

PDK_VERILOG_DIR ?= $(HOME)/.ciel/sky130A/libs.ref/sky130_fd_sc_hd/verilog
SKY130_LIBS     := $(PDK_VERILOG_DIR)/primitives.v $(PDK_VERILOG_DIR)/sky130_fd_sc_hd.v

DUT             := $(patsubst tb_%,%,$(patsubst tb_gls_%,%,$(TB)))
NETLIST         ?= synth_$(DUT)_sky130.v

GLS_OBJ_DIR     := $(BUILD_DIR)/gls/$(TB)/obj_dir
GLS_BIN         := $(GLS_OBJ_DIR)/V$(TB)
GLS_FLAGS := --binary -j 0 -DFUNCTIONAL -DUNIT_DELAY='\#0' -Wno-fatal --top-module $(TB) -Mdir $(GLS_OBJ_DIR)

OBJ_DIR      := $(BUILD_DIR)/$(TB)/obj_dir
SIM_BIN      := $(OBJ_DIR)/V$(TB)
WAVE_OUT     := $(WAVE_OUT_DIR)/$(TB).vcd
GTKW_CFG     := $(WAVE_DIR)/$(TB).gtkw

VFLAGS       := --binary --trace -j 0 -Wall --top-module $(TB) -Mdir $(OBJ_DIR)
SIM_ARGS     ?=

.PHONY: all lint compile sim wave synth sta gls clean

all: sim

lint:
	$(VERILATOR) --lint-only -Wall -f $(RTL_FLIST)

compile:
	@if [ -z "$(TB_SRC)" ]; then \
		echo "Error: $(TB).sv not found in $(TB_DIR)"; \
		exit 1; \
	fi
	mkdir -p $(OBJ_DIR)
	$(VERILATOR) $(VFLAGS) -f $(RTL_FLIST) $(TB_SRC)

sim: compile
	mkdir -p $(WAVE_OUT_DIR)
	cd $(WAVE_OUT_DIR) && $(CURDIR)/$(SIM_BIN) $(SIM_ARGS) +WAVE=$(CURDIR)/$(WAVE_OUT)
	@$(MAKE) --no-print-directory wave TB=$(TB)

wave:
	@if [ ! -f "$(WAVE_OUT)" ]; then \
		echo "Error: $(WAVE_OUT) not found. Run 'make sim $(TB)' first or check your testbench \$$dumpfile."; \
		exit 1; \
	fi
	@if [ -f "$(GTKW_CFG)" ]; then \
		$(GTKWAVE) "$(WAVE_OUT)" "$(GTKW_CFG)" >/dev/null 2>&1 & \
	else \
		$(GTKWAVE) "$(WAVE_OUT)" >/dev/null 2>&1 & \
	fi

synth:
	@if [ -z "$(SYNTH_FILE)" ]; then \
		echo "Usage: make synth <file.ys>"; \
		exit 1; \
	fi
	@if [ ! -f "$(SYNTH_FILE)" ]; then \
		echo "Error: $(SYNTH_FILE) not found."; \
		exit 1; \
	fi
	$(YOSYS) "$(SYNTH_FILE)"

sta:
	@if [ -z "$(STA_FILE)" ]; then \
		echo "Usage: make sta <script.tcl> [SDC_FILE=path/to/design.sdc]"; \
		exit 1; \
	fi
	@if [ ! -f "$(STA_FILE)" ]; then \
		echo "Error: $(STA_FILE) not found."; \
		exit 1; \
	fi
	SDC_FILE="$(SDC_FILE)" $(STA) "$(STA_FILE)"

gls:
	@if [ ! -f "$(NETLIST)" ]; then \
		echo "Error: $(NETLIST) not found."; \
		exit 1; \
	fi
	@if [ ! -f "$(TB_SRC)" ]; then \
		echo "Error: $(TB_SRC) not found."; \
		exit 1; \
	fi
	mkdir -p $(GLS_OBJ_DIR)
	$(VERILATOR) $(GLS_FLAGS) $(SKY130_LIBS) $(NETLIST) $(TB_SRC)
	$(CURDIR)/$(GLS_BIN) $(SIM_ARGS)

clean:
	rm -rf $(BUILD_DIR)
VERILATOR    ?= verilator
GTKWAVE      ?= gtkwave
YOSYS        ?= yosys

RTL_FLIST    := flists/rtl.f
TB_DIR       := tb
BUILD_DIR    := build
WAVE_DIR     := $(TB_DIR)/waves
WAVE_OUT_DIR := $(BUILD_DIR)/waves

TB           ?= tb_top
ifneq ($(filter all compile sim wave,$(firstword $(MAKECMDGOALS))),)
  TB_ARG := $(word 2,$(MAKECMDGOALS))
  ifneq ($(TB_ARG),)
    TB := $(notdir $(basename $(TB_ARG)))
    $(eval $(TB_ARG):;@:)
  endif
endif

SYNTH_FILE   :=
ifeq ($(firstword $(MAKECMDGOALS)),synth)
  SYNTH_FILE := $(word 2,$(MAKECMDGOALS))
  ifneq ($(SYNTH_FILE),)
    $(eval $(SYNTH_FILE):;@:)
  endif
endif

TB_SRC       := $(TB_DIR)/$(TB).sv

OBJ_DIR      := $(BUILD_DIR)/$(TB)/obj_dir
SIM_BIN      := $(OBJ_DIR)/V$(TB)
WAVE_OUT     := $(WAVE_OUT_DIR)/$(TB).vcd
GTKW_CFG     := $(WAVE_DIR)/$(TB).gtkw

VFLAGS       := --binary --trace -j 0 -Wall --top-module $(TB) -Mdir $(OBJ_DIR)
SIM_ARGS     ?=

.PHONY: all lint compile sim wave synth clean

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

clean:
	rm -rf $(BUILD_DIR)
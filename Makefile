VERILATOR    ?= verilator
GTKWAVE      ?= gtkwave

RTL_FLIST    := flists/rtl.f
TB_DIR       := tb
BUILD_DIR    := build
WAVE_DIR     := $(TB_DIR)/waves
WAVE_OUT_DIR := $(BUILD_DIR)/waves

TB           ?= tb_top
TB_SRC       := $(TB_DIR)/$(TB).sv

OBJ_DIR      := $(BUILD_DIR)/$(TB)/obj_dir
SIM_BIN      := $(OBJ_DIR)/V$(TB)
WAVE_OUT     := $(WAVE_OUT_DIR)/$(TB).vcd
GTKW_CFG     := $(WAVE_DIR)/$(TB).gtkw

VFLAGS       := --binary --trace -j 0 -Wall --top-module $(TB) -Mdir $(OBJ_DIR)
SIM_ARGS     ?=

.PHONY: all lint compile sim wave clean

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
	./$(SIM_BIN) $(SIM_ARGS)

wave:
	$(MAKE) sim TB=$(TB) SIM_ARGS="$(SIM_ARGS) +WAVE=$(WAVE_OUT)"
	@if [ -f "$(GTKW_CFG)" ]; then \
		$(GTKWAVE) "$(WAVE_OUT)" "$(GTKW_CFG)" >/dev/null 2>&1 & \
	else \
		$(GTKWAVE) "$(WAVE_OUT)" >/dev/null 2>&1 & \
	fi

clean:
	rm -rf $(BUILD_DIR)
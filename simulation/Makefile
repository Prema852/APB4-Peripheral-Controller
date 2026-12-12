# APB4 IP framework - Questa/ModelSim simulation entry point
#
# Examples (run from the repository root):
#   make -C sim rtl-compile BUILD=subsystem
#   make -C sim compile     BUILD=adapter
#   make -C sim run         BUILD=gpio TEST=gpio_smoke_test SEED=1
#   make -C sim regress     BUILD=subsystem TESTLIST=../uvm/testlists/smoke.list

SHELL := /bin/bash
.DEFAULT_GOAL := help

ROOT_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/..)
SIM_DIR  := $(ROOT_DIR)/sim
UVM_DIR  := $(ROOT_DIR)/uvm

# Legal build families: adapter, interconnect, gpio, timer, subsystem.
BUILD ?= subsystem

RTL_FILELIST_adapter      := $(SIM_DIR)/rtl_adapter.f
RTL_FILELIST_interconnect := $(SIM_DIR)/rtl_interconnect.f
RTL_FILELIST_gpio         := $(SIM_DIR)/rtl_gpio.f
RTL_FILELIST_timer        := $(SIM_DIR)/rtl_timer.f
RTL_FILELIST_subsystem    := $(SIM_DIR)/rtl_subsystem.f
RTL_FILELIST              := $(RTL_FILELIST_$(BUILD))

TB_TOP_adapter      := adapter_tb_top
TB_TOP_interconnect := interconnect_tb_top
TB_TOP_gpio         := gpio_tb_top
TB_TOP_timer        := timer_tb_top
TB_TOP_subsystem    := subsystem_tb_top
TOP ?= $(TB_TOP_$(BUILD))

UVM_FILELIST ?= $(UVM_DIR)/filelists/$(BUILD)_tb.f
TEST         ?= $(BUILD)_smoke_test
TESTLIST     ?= $(UVM_DIR)/testlists/smoke.list
SEED         ?= 1
UVM_VERBOSITY ?= UVM_MEDIUM

# Questa work libraries use mmap/file locking. Keep them on a native Linux
# filesystem because this repository may reside on an NTFS/FUSE mount.
RUNTIME_DIR ?= /tmp/apb4-ip-framework-questa-$(shell id -u)
BUILD_DIR   ?= $(RUNTIME_DIR)/$(BUILD)
WORK_LIB     = $(BUILD_DIR)/work
MODELSIM_INI = $(BUILD_DIR)/modelsim.ini
TMP_DIR      = $(BUILD_DIR)/tmp
LOG_DIR      = $(BUILD_DIR)/logs
WAVE_DIR     = $(BUILD_DIR)/waves
COV_DIR      = $(BUILD_DIR)/coverage
REPORT_DIR   = $(BUILD_DIR)/reports

LOG_FILE ?= $(LOG_DIR)/$(TEST)_$(SEED).log
WLF_FILE ?= $(WAVE_DIR)/$(TEST)_$(SEED).wlf
UCDB_FILE ?= $(COV_DIR)/$(TEST)_$(SEED).ucdb

VSIM_IN_PATH := $(shell command -v vsim 2>/dev/null)
QUESTA_HOME  ?=
QUESTA_BIN   ?= $(if $(strip $(QUESTA_HOME)),$(QUESTA_HOME)/bin,$(patsubst %/,%,$(dir $(VSIM_IN_PATH))))
ifeq ($(strip $(QUESTA_HOME)),)
QUESTA_HOME := $(if $(strip $(QUESTA_BIN)),$(abspath $(QUESTA_BIN)/..),)
endif

VLIB := $(if $(strip $(QUESTA_BIN)),$(QUESTA_BIN)/vlib,vlib)
VMAP := $(if $(strip $(QUESTA_BIN)),$(QUESTA_BIN)/vmap,vmap)
VLOG := $(if $(strip $(QUESTA_BIN)),$(QUESTA_BIN)/vlog,vlog)
VSIM := $(if $(strip $(QUESTA_BIN)),$(QUESTA_BIN)/vsim,vsim)

# Override UVM_LIB if the installation exposes another precompiled library.
UVM_LIB ?= mtiUvm
VLOG_FLAGS   ?= -sv -mfcu
VLOG_DEFINES ?=
VSIM_FLAGS   ?= -voptargs=+acc
VSIM_PARAMS  ?=
PLUSARGS     ?=
ENABLE_COVERAGE ?= 0

QUESTA_LICENSE ?=
LICENSE_ENV = $(if $(strip $(QUESTA_LICENSE)),SALT_LICENSE_SERVER="$(QUESTA_LICENSE)" MGLS_LICENSE_FILE="$(QUESTA_LICENSE)" LM_LICENSE_FILE="$(QUESTA_LICENSE)",)
QUESTA_ENV = env TMPDIR="$(TMP_DIR)" TEMP="$(TMP_DIR)" TMP="$(TMP_DIR)" $(LICENSE_ENV)

COVERAGE_VLOG_FLAG = $(if $(filter 1,$(ENABLE_COVERAGE)),+cover=bcesft,)
COVERAGE_VSIM_ARGS = $(if $(filter 1,$(ENABLE_COVERAGE)),-coverage,)
COVERAGE_SAVE_CMD  = $(if $(filter 1,$(ENABLE_COVERAGE)),coverage save -onexit "$(UCDB_FILE)";,)

COMMON_VSIM_ARGS = -ini "$(MODELSIM_INI)" -L "$(UVM_LIB)" \
                   $(VSIM_FLAGS) $(COVERAGE_VSIM_ARGS) $(VSIM_PARAMS) \
                   work.$(TOP) -sv_seed $(SEED) \
                   +UVM_TESTNAME=$(TEST) +UVM_VERBOSITY=$(UVM_VERBOSITY) \
                   $(PLUSARGS)

.PHONY: help info check-build check-tools check-rtl check-uvm dirs lib \
        rtl-compile compile syntax run run_cli gui wave view view_wave regress clean

help:
	@echo "APB4 framework simulation flow"
	@echo
	@echo "Targets:"
	@echo "  rtl-compile  Compile the selected RTL family (works before UVM is complete)"
	@echo "  compile      Compile RTL plus the selected UVM harness"
	@echo "  syntax       Compile RTL/UVM with Questa lint enabled"
	@echo "  run          Run one UVM test in command-line mode"
	@echo "  gui          Run one UVM test in the Questa GUI"
	@echo "  view         Open an existing WLF waveform"
	@echo "  regress      Run tests from TESTLIST (one test name per line)"
	@echo "  info         Print the resolved build configuration"
	@echo "  clean        Remove output for the selected BUILD only"
	@echo
	@echo "Legal BUILD values: adapter interconnect gpio timer subsystem"
	@echo "Example: make -C sim run BUILD=timer TEST=timer_smoke_test SEED=42"

info: check-build
	@echo "ROOT_DIR       = $(ROOT_DIR)"
	@echo "BUILD          = $(BUILD)"
	@echo "RTL_FILELIST   = $(RTL_FILELIST)"
	@echo "UVM_FILELIST   = $(UVM_FILELIST)"
	@echo "TOP            = $(TOP)"
	@echo "TEST           = $(TEST)"
	@echo "TESTLIST       = $(TESTLIST)"
	@echo "SEED           = $(SEED)"
	@echo "QUESTA_BIN     = $(QUESTA_BIN)"
	@echo "UVM_LIB        = $(UVM_LIB)"
	@echo "BUILD_DIR      = $(BUILD_DIR)"
	@echo "ENABLE_COVERAGE= $(ENABLE_COVERAGE)"

check-build:
	@if [[ -z "$(RTL_FILELIST)" || -z "$(TOP)" ]]; then \
		echo "ERROR: unsupported BUILD='$(BUILD)'" >&2; \
		echo "Legal values: adapter interconnect gpio timer subsystem" >&2; \
		exit 2; \
	fi

check-tools: check-build
	@missing=0; \
	for tool in "$(VLIB)" "$(VMAP)" "$(VLOG)" "$(VSIM)"; do \
		if [[ ! -x "$$tool" ]] && ! command -v "$$tool" >/dev/null 2>&1; then \
			echo "ERROR: command not found: $$tool" >&2; \
			missing=1; \
		fi; \
	done; \
	if [[ $$missing -ne 0 ]]; then \
		echo "Add Questa to PATH or set QUESTA_HOME/QUESTA_BIN." >&2; \
		exit 2; \
	fi

check-rtl: check-build
	@if [[ ! -s "$(RTL_FILELIST)" ]]; then \
		echo "ERROR: missing or empty RTL filelist: $(RTL_FILELIST)" >&2; \
		exit 2; \
	fi

check-uvm: check-rtl
	@if [[ ! -s "$(UVM_FILELIST)" ]]; then \
		echo "ERROR: UVM filelist is missing or empty: $(UVM_FILELIST)" >&2; \
		echo "The $(BUILD) UVM harness is still a scaffold; implement its filelist before running this target." >&2; \
		exit 2; \
	fi
	@if [[ ! -s "$(UVM_DIR)/harness/$(BUILD)/$(TOP).sv" ]]; then \
		echo "ERROR: UVM harness is missing or empty: $(UVM_DIR)/harness/$(BUILD)/$(TOP).sv" >&2; \
		exit 2; \
	fi

dirs:
	@mkdir -p "$(BUILD_DIR)" "$(TMP_DIR)" "$(LOG_DIR)" "$(WAVE_DIR)" "$(COV_DIR)" "$(REPORT_DIR)"
	@cp "$(SIM_DIR)/wave.do" "$(BUILD_DIR)/wave.do"

lib: check-tools dirs
	@if [[ ! -f "$(MODELSIM_INI)" ]]; then \
		cd "$(BUILD_DIR)" && "$(VMAP)" -c >/dev/null; \
	fi
	@if [[ ! -d "$(WORK_LIB)" ]]; then \
		"$(VLIB)" "$(WORK_LIB)" >/dev/null; \
	fi
	@"$(VMAP)" -ini "$(MODELSIM_INI)" work "$(WORK_LIB)" >/dev/null

rtl-compile: check-rtl lib
	@echo "[VLOG][RTL] BUILD=$(BUILD) FILELIST=$(RTL_FILELIST)"
	@cd "$(ROOT_DIR)" && $(QUESTA_ENV) "$(VLOG)" \
		-ini "$(MODELSIM_INI)" -work work $(VLOG_FLAGS) $(VLOG_DEFINES) \
		-f "$(RTL_FILELIST)"

compile: check-uvm lib
	@echo "[VLOG][UVM] BUILD=$(BUILD) FILELIST=$(UVM_FILELIST)"
	@cd "$(ROOT_DIR)" && $(QUESTA_ENV) "$(VLOG)" \
		-ini "$(MODELSIM_INI)" -L "$(UVM_LIB)" -work work \
		$(VLOG_FLAGS) $(COVERAGE_VLOG_FLAG) $(VLOG_DEFINES) -f "$(UVM_FILELIST)"

syntax: check-uvm lib
	@echo "[VLOG][LINT] BUILD=$(BUILD)"
	@cd "$(ROOT_DIR)" && $(QUESTA_ENV) "$(VLOG)" \
		-ini "$(MODELSIM_INI)" -L "$(UVM_LIB)" -work work \
		$(VLOG_FLAGS) -lint $(VLOG_DEFINES) -f "$(UVM_FILELIST)"

run: compile
	@echo "[VSIM] BUILD=$(BUILD) TEST=$(TEST) SEED=$(SEED)"
	@cd "$(BUILD_DIR)" && $(QUESTA_ENV) "$(VSIM)" -c $(COMMON_VSIM_ARGS) \
		-wlf "$(WLF_FILE)" -l "$(LOG_FILE)" \
		-do 'onbreak {quit -code 2}; onerror {quit -code 2}; $(COVERAGE_SAVE_CMD) log -r /*; run -all; quit -f'
	@if grep -Eq '^# UVM_(ERROR|FATAL)[[:space:]]*:[[:space:]]*[1-9][0-9]*' "$(LOG_FILE)"; then \
		echo "ERROR: UVM reported errors; see $(LOG_FILE)" >&2; \
		exit 1; \
	fi
	@echo "PASS: $(TEST) seed=$(SEED)"
	@echo "Log:  $(LOG_FILE)"
	@echo "Wave: $(WLF_FILE)"

gui: compile
	@cd "$(BUILD_DIR)" && $(QUESTA_ENV) "$(VSIM)" -gui $(COMMON_VSIM_ARGS) \
		-wlf "$(WLF_FILE)" -l "$(LOG_FILE)" \
		-do "do wave.do $(TOP) live"

# Compatibility aliases for contributors familiar with the previous flow.
run_cli: run
wave: gui

view: check-tools dirs
	@if [[ ! -f "$(WLF_FILE)" ]]; then \
		echo "ERROR: waveform not found: $(WLF_FILE)" >&2; \
		exit 2; \
	fi
	@cd "$(BUILD_DIR)" && $(QUESTA_ENV) "$(VSIM)" -gui -ini "$(MODELSIM_INI)" \
		-view "$(WLF_FILE)" -do "do wave.do $(TOP) view"

view_wave: view

regress: check-uvm
	@if [[ ! -s "$(TESTLIST)" ]]; then \
		echo "ERROR: missing or empty testlist: $(TESTLIST)" >&2; \
		exit 2; \
	fi
	@set -e; \
	while IFS= read -r line || [[ -n "$$line" ]]; do \
		test_name="$${line%%#*}"; \
		test_name="$${test_name//[[:space:]]/}"; \
		[[ -z "$$test_name" ]] && continue; \
		echo "========== BUILD=$(BUILD) TEST=$$test_name SEED=$(SEED) =========="; \
		$(MAKE) --no-print-directory run BUILD="$(BUILD)" TEST="$$test_name" SEED="$(SEED)" \
			ENABLE_COVERAGE="$(ENABLE_COVERAGE)"; \
	done < "$(TESTLIST)"

clean: check-build
	@echo "Removing generated output: $(BUILD_DIR)"
	@rm -rf -- "$(BUILD_DIR)"

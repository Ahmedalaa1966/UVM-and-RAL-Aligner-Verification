#=============================================================================
# Makefile - Aligner UVM verification (QuestaSim, Windows terminal)
#
#   make compile                 compile only
#   make test TEST=cfs_algn_test_random SEED=2
#                                one test, batch mode
#   make gui  TEST=cfs_algn_test_random
#                                one test in the GUI, with waveforms and
#                                the APB/REG/MD UVM transaction streams
#   make regress [SEED=n]        all tests, batch mode + merged coverage
#   make cov                     open the merged coverage (after a regress)
#   make clean                   delete work/, logs/ and all generated files
#   make fresh                   clean, then regress
#
# Needs: GNU make, and QuestaSim's tools on the PATH.
# Self-contained: no .do files are used.
#=============================================================================

TEST  ?= cfs_algn_test_reg_access
SEED  ?= 1

# All the tests executed by "make regress" - add new tests here
TESTS := cfs_algn_test_reg_access cfs_algn_test_random cfs_algn_test_random_rx_err

VLIB   ?= vlib
VLOG   ?= vlog
VSIM   ?= vsim
VCOVER ?= vcover

VLOG_OPTS := -sv -timescale 1ns/1ps
VSIM_OPTS  = -coverage -voptargs=+acc -sv_seed $(SEED)
INCDIRS   := +incdir+. +incdir+EXT +incdir+APB +incdir+MD +incdir+RAL

WAVES := add wave /testbench/apb_if/*; add wave /testbench/md_rx_if/*; add wave /testbench/md_tx_if/*; add wave /testbench/algn_if/*

# UVM transaction streams - they exist only once the first item is recorded, so they are added after the run
TR_SCOPE := /uvm_root/uvm_test_top/env
TR_WAVES := catch {add wave -divider TRANSACTIONS}; \
            catch {add wave -label APB_ITEM $(TR_SCOPE)/apb_agent/monitor/APB_ITEM}; \
            catch {add wave -label REG_ITEM $(TR_SCOPE)/predictor/REG_ITEM}; \
            catch {add wave -label MD_RX_ITEM $(TR_SCOPE)/md_rx_agent/monitor/MD_ITEM}; \
            catch {add wave -label MD_TX_ITEM $(TR_SCOPE)/md_tx_agent/monitor/MD_ITEM}; \
            wave zoom full

# $(call run_batch,<test>) - run one test without the GUI and save its coverage
run_batch = $(VSIM) -c $(VSIM_OPTS) -l logs/$(1).log work.testbench +UVM_TESTNAME=$(1) -do "coverage save -onexit logs/$(1).ucdb; run -all; quit -f"

.PHONY: help compile test gui regress cov clean fresh $(TESTS)
.NOTPARALLEL:

help:
	@echo "make compile                      compile only"
	@echo "make test TEST=<name> [SEED=n]    one test, batch mode"
	@echo "make gui  TEST=<name> [SEED=n]    one test, GUI + waves"
	@echo "make regress [SEED=n]             all tests, batch mode"
	@echo "make cov                          open merged coverage"
	@echo "make clean / make fresh"

logs:
	mkdir logs

work/_info:
	$(VLIB) work

# Only these two files are compiled: they include all the other files
compile: work/_info | logs
	$(VLOG) $(VLOG_OPTS) +cover=bcesft +incdir+DUT DUT/design.sv -l logs/compile_dut.log
	$(VLOG) $(VLOG_OPTS) $(INCDIRS) testbench.sv -l logs/compile_tb.log

test: compile
	$(call run_batch,$(TEST))

$(TESTS): compile
	$(call run_batch,$@)

regress: $(TESTS)
	$(VCOVER) merge logs/merged.ucdb $(TESTS:%=logs/%.ucdb)

gui: compile
	$(VSIM) -gui -onfinish stop -uvmcontrol=all $(VSIM_OPTS) -l logs/$(TEST)_gui.log work.testbench +UVM_TESTNAME=$(TEST) -do "$(WAVES); run -all; $(TR_WAVES)"

cov:
	$(VSIM) -viewcov logs/merged.ucdb

clean:
	$(VSIM) -c -do "file delete -force work logs transcript vsim.wlf dump.vcd; quit -f"

fresh:
	$(MAKE) clean
	$(MAKE) regress
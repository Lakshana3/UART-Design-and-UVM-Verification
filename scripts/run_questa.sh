#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${UVM_HOME:?Set UVM_HOME to an installed UVM source tree containing src/uvm_pkg.sv}"
mkdir -p results
vlib work
vlog -sv +define+UVM_NO_DPI +incdir+"$UVM_HOME/src" "$UVM_HOME/src/uvm_pkg.sv" -f tb/files.f
vsim -c -sv_seed "${SEED:-42}" work.top -do 'run -all; quit -f' | tee results/uvm.log
grep -Eq 'UVM_ERROR[[:space:]]*:[[:space:]]*0[[:space:]]*$' results/uvm.log
grep -Eq 'UVM_FATAL[[:space:]]*:[[:space:]]*0[[:space:]]*$' results/uvm.log
grep -q 'SUMMARY' results/uvm.log

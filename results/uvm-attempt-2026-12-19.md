# UVM regression attempt — 19 Dec 2026

- Source commit: 886ad7b1f1c92e5a171af2bcc54dcae51af080a8
- [GitHub Actions log](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/50421442511)
- Simulator: Verilator 5.032 with current public Accellera UVM source.
- Outcome: compile failed; class-based simulation did not run.
- Observed errors include a library package/class `type_id` resolution error and unsupported covergroup, coverpoint, bin and cross constructs.

The independently run RTL smoke test passed. This experimental toolchain does not establish UVM correctness or functional coverage. Retain the original covergroups; next step is a compatible UVM simulator (e.g. Questa, VCS or Xcelium), using the existing run scripts and reviewing zero error/fatal counts and measured coverage.

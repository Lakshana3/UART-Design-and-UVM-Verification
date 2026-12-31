# Expanded functional coverage regression — 31 December 2026

- Tested source commit: `db238d0e85c72c527930677d9d348a2b12808cc1`
- Branch: `verification/functional-coverage-closure`
- Simulator: Verilator 5.055 devel rev v5.054-720-gcc0cb5ce7 (mod)
- Accellera UVM 2020.3.1, commit `78c06547a2a0a29b3dc9dcafae62b75b2ff61544`
- Seeds: 42 and 20261231 (same executable)
- [GitHub Actions run 52920495006](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/52920495006) — PASS
- Archived workflow artifact: [uvm-regression-log](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/52920495006/artifacts/18311896274) (14-day retention; expires 14 January 2027).
- Artifact SHA256: `b8eeaee581a1ff380b0d9218aa042063919438035aab3d4a6fae61dea7b37eed`

Both seeds hit all 256 TX bytes, 256 valid RX bytes, 256 bad-stop bytes and 256 recovery bins; false-start rejection was observed once in each seed. Seed 42: 310 TX, 560 valid RX, 256 bad-stop frames. Seed 20261231: 314 TX, 556 valid RX, 256 bad-stop frames.

Both seeds reported 100.00% for the native functional covergroups and closed all explicit required bins, with zero UVM errors/fatals.

## Simulator transcript excerpts

### Seed 42

```text
UVM_INFO tb/uart_pkg.sv(133) @ 1043990000: uvm_test_top.env.sb [SUMMARY] TX=310 RX=560 framing=256 errors=0 coverage=100.00%
UVM_INFO tb/uart_pkg.sv(134) @ 1043990000: uvm_test_top.env.sb [COVERAGE_CLOSURE] tx_bytes=256/256 rx_valid_bytes=256/256 rx_bad_bytes=256/256 recovery_bytes=256/256 false_starts=1
UVM_WARNING :    2
UVM_ERROR :    0
UVM_FATAL :    0
```

### Seed 20261231

```text
UVM_INFO tb/uart_pkg.sv(133) @ 1043510000: uvm_test_top.env.sb [SUMMARY] TX=314 RX=556 framing=256 errors=0 coverage=100.00%
UVM_INFO tb/uart_pkg.sv(134) @ 1043510000: uvm_test_top.env.sb [COVERAGE_CLOSURE] tx_bytes=256/256 rx_valid_bytes=256/256 rx_bad_bytes=256/256 recovery_bytes=256/256 false_starts=1
UVM_WARNING :    2
UVM_ERROR :    0
UVM_FATAL :    0
```

Each seed reported two UVM-library warnings: NO_DPI_USED and NO_VISIT_CHECK (DPI/name checking disabled). They are not design verification errors.

The coverage percentages refer to the defined functional model; they do not establish exhaustive behavior, RTL code coverage, formal proof, or verification of configurations outside this UVM testbench. The original 19 December results are preserved.

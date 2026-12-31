# UART RTL code coverage — 31 December 2026

**PASS after targeted testing; three retained coverage points remain unhit.** No RTL design changes, waivers or artificial state forcing.

## Reproducibility and artifacts

- Simulator: Verilator 5.055 devel (v5.054-720-gcc0cb5ce7, mod); Accellera UVM 2020.3.1.
- Seeds: 42, 20261231. Same synchronous 8-N-1 configuration, CLKS_PER_BIT=8, independent TX and RX stimulus.
- Baseline: [successful CI run 52921906734](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/52921906734), tested commit `b26e29a247aba0d80874e93638d47041d6345756`, [artifact 18311603809](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/52921906734#artifacts), digest `sha256:82aa449fd64c382c06135f07f1dadf3f3a387c7c362cf7d4fd2b5235e79892f4`.
- Targeted: [successful CI run 52922464689](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/52922464689), tested commit `1c3c3e3ddea7b234560538b1474712631e3d7323`, [artifact 18311894108](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/52922464689#artifacts), digest `sha256:fc2a5aea1e3b1f8c9fac5da8bc1b880679b104497edba04c47aab112b5c2ddc5`.
- Each CI artifact contains separate per-seed and merged native coverage databases, instrumented RTL CSV, annotated RTL, RTL coverage summary and UVM logs. Raw artifacts expire 14 January 2027; this measured summary is retained in Git.
- Functional coverage gates remain unchanged; code coverage is reported, not forced to an arbitrary percentage. Library coverage is disabled; the report selects only exact RTL source paths.

## Before and after (merged two seeds)

| Metric | Baseline | Targeted |
|---|---:|---:|
| Line/basic-block | 31/32 (96.88%) | 31/32 (96.88%) |
| Branch | 33/34 (97.06%) | 33/34 (97.06%) |
| Directional toggle | 91/94 (96.81%) | 93/94 (98.94%) |

The baseline missed both active-low reset falling transitions, an RX defensive default branch and basic block, and the TX stored stop-bit falling transition. New test starts real TX and RX frames, asserts reset while both are in flight, checks reset-state outputs through the monitor, then checks recovery through valid independently driven TX and RX frames. Both formerly unhit reset transitions now occur.

## Final measured RTL summary (verbatim report)

### RTL code coverage

Verilator instrumented line/basic-block, branch outcome and directional toggle points.
Hit threshold: at least one event. All recorded RTL points remain in denominators.

| Database | Line/basic block | Branch | Toggle |
|---|---:|---:|---:|
| coverage-42.dat | 31/32 (96.88%) | 33/34 (97.06%) | 93/94 (98.94%) |
| coverage-20261231.dat | 31/32 (96.88%) | 33/34 (97.06%) | 93/94 (98.94%) |
| Merged | 31/32 (96.88%) | 33/34 (97.06%) | 93/94 (98.94%) |

| RTL source (merged) | Line/basic block | Branch | Toggle |
|---|---:|---:|---:|
| rtl/uart_rx.sv | 22/23 (95.65%) | 23/24 (95.83%) | 48/48 (100.00%) |
| rtl/uart_tx.sv | 9/9 (100.00%) | 10/10 (100.00%) | 45/46 (97.83%) |

### Unhit points (merged)

| File | Line | Column | Type | Comment | Hierarchy |
|---|---:|---:|---|---|---|
| rtl/uart_rx.sv | 16 | 8 | branch | case | top.rx_dut |
| rtl/uart_rx.sv | 16 | 8 | line | case | top.rx_dut |
| rtl/uart_tx.sv | 3 | 14 | toggle | frame[9]:1->0 | top.tx_dut |

No inferred statement/condition/MC/DC or code-coverage waiver is claimed.
Counts include reset/startup activity; parameters are those instantiated by the testbench.

## Remaining holes and disposition

- RX `rtl/uart_rx.sv:16`: defensive default case, one line/basic-block point and one branch point. Reset and legal transitions assign enumerated FSM states; ordinary traffic does not exercise the default. This is source inspection, not formal unreachability proof. No invalid-state force has been used.
- TX `rtl/uart_tx.sv:3`: `frame[9]:1->0`; the high stop bit is initialized high (reset sets the frame to all ones), and normal transmission stores a high stop bit. Falling transition is not expected under legal 8-N-1 operation. The point remains included.

## Independent functional regression result

| Seed | TX frames | Valid RX frames | Bad-stop frames | Byte/recovery bins | Defined native functional coverage | UVM errors / fatals |
|---|---:|---:|---:|---:|---:|---:|
| 42 | 311 | 562 | 256 | 1024/1024 | 100.00% | 0 / 0 |
| 20261231 | 315 | 558 | 256 | 1024/1024 | 100.00% | 0 / 0 |

Both seeds observed one rejected false start, two reset events including one active reset, and post-reset successful TX/RX. Two UVM library configuration warnings (NO_DPI_USED, NO_VISIT_CHECK) per seed; no UVM errors or fatals. Coverage is fixed-instance instrumentation, not statement, condition, MC/DC, parameter-space, or asynchronous CDC verification. The pre-existing baseline evidence remains unchanged.

# Verification plan

| ID | Test | Expected check |
|---|---|---|
| U01 | Reset | TX idle high, busy low; RX status clear |
| U02 | TX 00, FF, 55, AA and all byte values | Start/stop and 8 LSB-first bits each held CPB clocks |
| U03 | Independently drive RX all 256 values | Valid pulse and correct byte at stop sample |
| U04 | Low stop bit | Frame error pulse, no valid pulse |
| U05 | Recovery after bad frame | Receiver re-arms on idle high and accepts next valid frame |
| U06 | Random requests | Both TX and RX checked by monitor and scoreboard |
| U07 | Idle and completed frames | TX returns high; RX valid and frame error mutually exclusive |

Coverage goal: full directed byte × direction, observe valid and framing-error cases; actual baseline UVM results recorded in results/uvm-pass-2026-12-19.md. Remaining UVM follow-up tests: asynchronous phase offsets, back-to-back frames with no additional idle, transmit start while busy, parameter sweep and CDC behavior. Software reference test additionally tests false start and non-center perturbation, not RTL noise tolerance.

## Expanded functional coverage closure (31 December 2026)

The original 19 December run remains archived and unchanged. This extension targets
the fixed CPB=8, synchronous 8-N-1 interface using monitor observations checked by
the independent scoreboard:

| Requirement | Required unique bins | Directed stimulus |
|---|---:|---|
| TX complete frame, all serial bits correct | 256 | All byte values |
| RX valid frame, correct byte | 256 | All byte values |
| RX bad-stop rejection, no valid pulse | 256 | All byte values with stop low |
| Recovery after each distinct malformed byte | 256 | A valid frame follows every bad frame |
| False start rejection | At least 1 | Low pulse shorter than half a bit, followed by valid frame |

Native SystemVerilog covergroup: frame kind (TX valid / RX valid / RX bad stop)
crossed with each byte. Checked-observation bitmaps independently enumerate the
required unique bins and identify holes in the UVM transcript. Failure to close
any required bin or any scoreboard mismatch fails the regression. The CI workflow
builds once, runs seeds 42 and 20261231, checks native and explicit coverage,
and retains separate logs/coverage databases if generated.

The functional-coverage-only baseline did not cover asynchronous CDC, baud tolerance, parity, reset mid-frame or
ignored TX start while busy; existing separate RTL corner tests remain unchanged.
Results for the expanded regression must come from its actual CI runs.

**Measured result:** both seeds achieved closure. See the [31 December regression evidence](../results/functional-coverage-2026-12-31.md).

## RTL code coverage closure and active reset (31 December 2026)

| Requirement | Test and observed check |
|---|---|
| U08 | Assert reset during simultaneous in-progress TX and RX frames. The cycle monitor checks TX idle/high and busy low; RX data and status cleared. |
| U09 | Release reset, then complete independently checked TX and RX frames to demonstrate recovery. |

Collect line/basic-block, branch outcome and directional toggle points with Verilator for each of seeds 42 and 20261231, then merge native databases. Keep all instrumented RTL points in the denominator, use a one-event hit threshold, and enumerate remaining points by source location. Scope: CPB=8 synchronous 8-N-1; UVM/testbench instrumentation excluded from RTL metrics. Functional coverage remains gated independently. The [measured closure report](../results/rtl-code-coverage-2026-12-31.md) documents actual results and residual holes; no force, exclusions or formal unreachability claims. Remaining follow-up: async phase/CDC and baud tolerance, no-idle back-to-back UVM frames, TX start while busy, and broader parameter sweeps.

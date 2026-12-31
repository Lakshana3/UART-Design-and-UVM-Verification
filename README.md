# UART transmitter and receiver design and UVM verification

M.E. VLSI Design second-semester UVM coursework (2024): designed and verified an 8-N-1 UART transmitter and receiver using independent UVM stimulus and pin-level monitoring, covering bit timing, byte decoding, framing errors and recovery. It is distinct from the UART Rockers group project at https://github.com/UART-Rockers/UART-Design-and-Verification.

## Design assumptions
8-N-1: idle high, one start bit (low), eight data bits LSB first, no parity, one high stop bit. Default 8 clocks per bit (baud = clock frequency / CLKS_PER_BIT). TX latches a byte when start is asserted while idle; busy indicates frame transmission. RX validates the start midpoint, samples each bit center and pulses valid or framing error at stop. Low stop requires recovery to high before a new frame. RX input is assumed synchronous in this educational model; add CDC synchronizer, oversampling/noise rejection, clock-tolerance analysis and real pad interface for asynchronous hardware.

## UVM architecture
Sequence -> sequencer -> driver -> independent TX and RX DUTs -> cycle monitor -> scoreboard and functional coverage.
The driver requests TX bytes and separately drives externally encoded RX frames (not just loopback). Monitor observes real serial pins and sampled outputs. Scoreboard checks TX bit timing and RX midpoint decoding/data/framing status. Directed tests send all 256 byte values in both directions, exercise all 256 malformed stop bytes with valid recovery frames, reject a false start, and send 100 randomized frames. Coverage crosses all byte values with TX / valid RX / bad-stop RX, and explicitly tracks successful recovery and false-start rejection. Interface assertions check mutually exclusive RX status and idle-high TX.

## Run
```bash
python3 scripts/reference_test.py
export UVM_HOME=/path/to/uvm
bash scripts/run_questa.sh
```
Requires a UVM-capable Questa installation and license plus UVM source tree; not bundled. Set SEED to vary randomized traffic. For Windows use equivalent simulator commands in supported shell.

## Status
Python reference model checks passed; see results/reference_test.txt.

**Verification rerun (19 December 2026):** RTL smoke regression passed; class-based UVM regression passed with Verilator 5.055 and Accellera UVM 2020.3.1 (seed 42): 310 TX frames, 304 valid RX frames and one framing-error test; 100.00% defined functional coverage, zero UVM errors and zero UVM fatals. See [verified UVM results and CI log](results/uvm-pass-2026-12-19.md) and [RTL smoke evidence](results/rtl-smoke-2026-12-19.md). Functional coverage is limited to the defined covergroups, not exhaustive proof or code coverage.


## Additional RTL corner regression (19 December 2026)
Additional RX RTL regression passes 768 total contiguous byte frames across CLKS_PER_BIT 4, 8 and 16, with false-start rejection, bad stop recovery and reset during an incomplete frame. Input remains synchronously sampled; this does not validate CDC or real baud mismatch tolerance.
[Actual passing GitHub Actions run](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/50462864201). Tested commit `dd437f83f64d87b02c2ab5ccc2a54b646c0b637b`. The prior class-based UVM design/testbench source is unchanged.

## Expanded UVM functional coverage (31 December 2026)
Both seeds hit all 256 TX bytes, 256 valid RX bytes, 256 bad-stop bytes and 256 recovery bins; false-start rejection was observed once in each seed. Seed 42: 310 TX, 560 valid RX, 256 bad-stop frames. Seed 20261231: 314 TX, 556 valid RX, 256 bad-stop frames. Both seeds (42 and 20261231) passed with 100.00% defined functional coverage, all required explicit bins hit, zero UVM errors and zero UVM fatals. See the [verified coverage report](results/functional-coverage-2026-12-31.md), [coverage plan](docs/verification-plan.md) and [actual CI run](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/52920495006). Coverage is scoped to the defined functional model; it is not RTL code coverage or exhaustive proof.

## RTL code coverage and targeted active-reset regression (31 December 2026)
Verilator RTL-only instrumented coverage, with both seeds merged: **96.88% line/basic-block (31/32), 97.06% branch (33/34), 98.94% directional toggle (93/94)**. Baseline toggle coverage was 96.81% (91/94). A targeted active-frame reset test covered the two missing reset transitions and verified TX/RX reset and subsequent recovery. Both seeds retained 100.00% defined functional coverage, all 1,024 required byte/recovery bins hit, zero UVM errors and zero UVM fatals. Remaining points are retained in the denominator: the defensive RX illegal-state default (line and branch), and the TX stop-bit storage transition from one to zero, which is not expected in legal 8-N-1 traffic. No forcing or waivers. See [measured before/after report](results/rtl-code-coverage-2026-12-31.md), [passing CI](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/52922464689) and [verification plan](docs/verification-plan.md). These results apply to the synchronous fixed CPB=8 UVM instance; they do not prove CDC, all parameter values, or condition/MC/DC coverage.

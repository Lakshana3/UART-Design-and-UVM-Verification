# UART transmitter and receiver design and UVM verification

Based on a previously completed M.E. coursework project. The current educational implementation was developed after the coursework; original submission files are not available. It is distinct from the UART Rockers group project at https://github.com/UART-Rockers/UART-Design-and-Verification.

## Design assumptions
8-N-1: idle high, one start bit (low), eight data bits LSB first, no parity, one high stop bit. Default 8 clocks per bit (baud = clock frequency / CLKS_PER_BIT). TX latches a byte when start is asserted while idle; busy indicates frame transmission. RX validates the start midpoint, samples each bit center and pulses valid or framing error at stop. Low stop requires recovery to high before a new frame. RX input is assumed synchronous in this educational model; add CDC synchronizer, oversampling/noise rejection, clock-tolerance analysis and real pad interface for asynchronous hardware.

## UVM architecture
Sequence -> sequencer -> driver -> independent TX and RX DUTs -> cycle monitor -> scoreboard and functional coverage.
The driver requests TX bytes and separately drives externally encoded RX frames (not just loopback). Monitor observes real serial pins and sampled outputs. Scoreboard checks TX bit timing and RX midpoint decoding/data/framing status. Directed test sends all 256 byte values in both directions, a malformed stop, a valid recovery byte, plus 100 randomized frames. Coverage bins all byte values × direction; framing-error bin. Interface assertions check mutually exclusive RX status and idle-high TX.

## Run
```bash
python3 scripts/reference_test.py
export UVM_HOME=/path/to/uvm
bash scripts/run_questa.sh
```
Requires a UVM-capable Questa installation and license plus UVM source tree; not bundled. Set SEED to vary randomized traffic. For Windows use equivalent simulator commands in supported shell.

## Status
Python reference model checks passed; see results/reference_test.txt.

**Verified on 19 December 2026:** RTL smoke regression passed; class-based UVM regression passed with Verilator 5.055 and Accellera UVM 2020.3.1 (seed 42): 310 TX frames, 304 valid RX frames and one framing-error test; 100.00% defined functional coverage, zero UVM errors and zero UVM fatals. See [verified UVM results and CI log](results/uvm-pass-2026-12-19.md) and [RTL smoke evidence](results/rtl-smoke-2026-12-19.md). Functional coverage is limited to the defined covergroups, not exhaustive proof or code coverage. The results apply to the current implementation, not the original coursework submission.


## Additional RTL corner regression (19 December 2026)
Additional RX RTL regression passes 768 total contiguous byte frames across CLKS_PER_BIT 4, 8 and 16, with false-start rejection, bad stop recovery and reset during an incomplete frame. Input remains synchronously sampled; this does not validate CDC or real baud mismatch tolerance.
[Actual passing GitHub Actions run](https://github.com/Lakshana3/UART-Design-and-UVM-Verification/actions/runs/50462864201). Tested commit `dd437f83f64d87b02c2ab5ccc2a54b646c0b637b`. The prior class-based UVM design/testbench source is unchanged.

# UART transmitter and receiver design and UVM verification

Reconstruction of a previously completed M.E. project whose original files were lost. This is newly written source, not the earlier UART Rockers group project; that separate collaboration remains at https://github.com/UART-Rockers/UART-Design-and-Verification.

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
Python reference framing checks passed; see results/reference_test.txt. SystemVerilog compile, RTL simulation, UVM regression, waveforms, assertion results and measured coverage **pending**. This is a learning reconstruction, not an original or verified project submission.

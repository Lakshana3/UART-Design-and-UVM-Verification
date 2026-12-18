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

Coverage goal: full directed byte × direction, observe valid and framing-error cases; actual UVM results pending. Follow-up tests: false start, asynchronous phase offsets, back-to-back frames with no additional idle, reset mid-frame, transmit start while busy, parameter sweep and CDC behavior. Software reference test additionally tests false start and non-center perturbation, not RTL noise tolerance.

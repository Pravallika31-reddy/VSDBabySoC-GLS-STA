
# VSDBabySoC — GLS and Multi-Corner STA
## Task Description

Synthesize VSDBabySoC using Yosys and compare the RTL and gate-level waveforms. Use OpenSTA to compare reference and custom timing results across 13 PVT corners.

This project compares the RTL and post-synthesis behavior of VSDBabySoC at
35.40 µs and evaluates the synthesized netlist across 13 timing corners.

| Parameter | Assigned value |
| --- | --- |
| Synthesis library corner | `tt_025C_1v80` |
| GLS checkpoint | 35.40 µs |
| Reference clock period | 10.00 ns |
| Custom clock period | 12.25 ns |
| Setup uncertainty | 0.25 ns |
| Hold uncertainty | 0.08 ns |
| Focus corner | `ss_n40C_1v35` |

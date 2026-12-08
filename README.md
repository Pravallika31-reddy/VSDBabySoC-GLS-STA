# VSDBabySoC — Gate-Level Simulation and Multi-Corner STA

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

## Step 1 — Pre-Synthesis RTL Simulation

The VSDBabySoC RTL waveform was opened in GTKWave. The marker was placed at **35,400 ns (35.40 µs)** to record the baseline values for comparison with the gate-level simulation.

```bash
gtkwave output/pre_synth_sim/pre_synth_sim.vcd
```

<img width="1522" height="765" alt="VSDBabySoC RTL waveform at 35.40 µs" src="https://github.com/user-attachments/assets/18d427d1-5df7-4447-bf14-b5cf22a63f88" />

**Observation**

At **35.40 µs**, `RV_TO_DAC[9:0]` was `0x1B3` and `uut.OUT` was `0`. Both `reset` and `CLK` were low at the marker. These RTL readings will be compared with the gate-level waveform at the same timestamp.

### Yosys Synthesis

VSDBabySoC was synthesized using the `tt_025C_1v80` Sky130 standard-cell
library. Yosys mapped the flip-flops with `dfflibmap` and the logic with
ABC. The generated netlist is `output/synth/vsdbabysoc.synth.v`.

```bash
mkdir -p output/synth
(cd src && yosys -l ../output/synth/yosys.log -s script/yosys.ys)
```

**Observation**

Yosys generated the 741 KB gate-level netlist at `output/synth/vsdbabysoc.synth.v`. This netlist is used for gate-level simulation and both STA runs.

[Synthesis script](src/script/yosys.ys)

 
### Post-Synthesis Gate-Level Simulation

The original testbench was compiled with `POST_SYNTH_SIM` to select the synthesized netlist and the Sky130 Verilog cell models. The resulting VCD was opened in GTKWave.

```bash
mkdir -p output/post_synth_sim

iverilog -g2012 -DFUNCTIONAL -DPOST_SYNTH_SIM \
  -s vsdbabysoc_tb \
  -I src/module -I output/synth -I src/gls_model \
  -o output/post_synth_sim/post_synth_sim.out \
  src/module/testbench.v &&
(
  cd output/post_synth_sim &&
  vvp post_synth_sim.out
)

gtkwave output/post_synth_sim/post_synth_sim.vcd
```

<img width="1513" height="762" alt="netlist" src="https://github.com/user-attachments/assets/007d83b1-b0da-4dea-a6e0-5dcd7249ee73" />


**Observation**

| Signal at 35.40 µs | RTL | Gate-level | Result |
| --- | --- | --- | --- |
| `RV_TO_DAC[9:0]` | `0x1B3` | `0x1B3` | Match |
| `OUT` as displayed | `0` | `0` | Match |

Both observed signals matched at the assigned checkpoint.

### Startup and Reset Comparison

#### RTL Startup Waveform — Before Synthesis

<img width="1517" height="776" alt="rtl" src="https://github.com/user-attachments/assets/bfbdc834-c5f1-4a7e-8f93-6b499bc114f1" />


**Observation:** After reset goes low at 120 ns, `RV_TO_DAC[9:0]` remains unknown (`X`) briefly and then changes to `0x011` at approximately 162.5 ns.

#### Gate-Level Startup Waveform — After Synthesis

<img width="1512" height="757" alt="netlistttt" src="https://github.com/user-attachments/assets/30a1ffa4-0d17-4587-b560-760e48696ef1" />

**Observation:** The synthesized design shows the same sequence. `RV_TO_DAC[9:0]` stays unknown briefly after reset goes low and changes to `0x011` at approximately 162.5 ns.

**Comparison:** The testbench asserts reset at 20 ns and releases it at 120 ns. In both waveforms, the DAC input becomes known on a later clock edge after reset release.

## Step 2 — Reference Static Timing Analysis

The reference SDC defines a 10 ns clock at `pll/CLK` with no clock
uncertainty or I/O delays. The TT-synthesized netlist is used for the
13-corner timing sweep.

### Reference STA Setup

The reference SDC defines a 10.00 ns clock on `pll/CLK` with no clock uncertainty or I/O delays. The initial OpenSTA test uses the `tt_025C_1v80` library and the synthesized VSDBabySoC netlist.

**Initial TT Reference Result**

At a 10 ns clock period, the `tt_025C_1v80` reference run reported
a worst setup slack of −0.0419 ns and a worst hold slack of +0.3096 ns.
OpenSTA reported a WNS of −0.04 ns and a TNS of −4.34 ns.

**Focus-Corner Reference Result**

At `ss_n40C_1v35`, the 10 ns reference run reported a worst setup slack
of −50.3618 ns and a worst hold slack of +1.3567 ns. WNS was −50.36 ns
and TNS was −28,150.76 ns. The OpenSTA log also records a warning
about the library's default operating condition.

## Step 3 — Handwritten Prediction

The prediction was made using the 10 ns reference results for
`ss_n40C_1v35`, before running the custom STA.

**Setup and Hold Calculations**

<img width="1178" height="1600" alt="WhatsApp Image 2026-12-08 at 3 31 37 PM" src="https://github.com/user-attachments/assets/c629cddc-dc7d-4a14-abcf-911f53d51ae2" />

**Expected Setup Slack Across Corners**

<img width="1600" height="1472" alt="WhatsApp Image 2026-12-08 at 3 25 57 PM" src="https://github.com/user-attachments/assets/e059fc22-17d6-4820-9ffc-5c983d5e2635" />

## Step 4 — Custom STA and Prediction Check

The same netlist was analyzed across all 13 corners using a **12.25 ns**
clock period, **0.25 ns setup uncertainty**, and **0.08 ns hold uncertainty**.

**OpenSTA Report — Focus Corner `ss_n40C_1v35`**


<img width="967" height="796" alt="image" src="https://github.com/user-attachments/assets/667ca17f-938e-44dd-8ae4-471fd8738f6b" />


**Prediction vs. OpenSTA Result**

| Check | 10 ns reference | Handwritten prediction | OpenSTA result | Difference |
| --- | ---: | ---: | ---: | ---: |
| Worst setup slack (`max`) | −50.3618 ns | −48.3618 ns | −48.3618 ns | 0.0000 ns |
| Worst hold slack (`min`) | +1.3567 ns | +1.2767 ns | +1.2767 ns | 0.0000 ns |

**Observation**

Both predictions matched OpenSTA to four decimal places. Setup slack
improved by 2.00 ns but remained negative at the focus corner. Hold slack
decreased by 0.08 ns and remained positive.









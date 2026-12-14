# VSDBabySoC — Gate-Level Simulation and Multi-Corner STA

## Task Description

Synthesize VSDBabySoC using Yosys and compare the RTL and gate-level waveforms. Use OpenSTA to compare reference and custom timing results across 13 PVT corners.

This project compares the RTL and post-synthesis behavior of VSDBabySoC at
35.40 µs and evaluates the synthesized netlist across 13 timing corners.

| Parameter | Assigned Value | Short Description |
| --- | --- | --- |
| Synthesis library corner | `tt_025C_1v80` | Sky130 standard-cell library used for Yosys synthesis. |
| GLS checkpoint | 35.40 µs | Time at which `RV_TO_DAC` and `OUT` are compared in the RTL and gate-level waveforms. |
| Reference clock period | 10.00 ns | Baseline clock period on `pll/CLK` for the reference STA run. |
| Custom clock period | 12.25 ns | Clock period on `pll/CLK` for the custom STA run. |
| Setup uncertainty | 0.25 ns | Timing margin that reduces the time available for data to arrive before the capture edge. |
| Hold uncertainty | 0.08 ns | Timing margin that increases how long data must remain stable for the hold check. |
| Focus corner | `ss_n40C_1v35` | Slow-process corner at −40 °C and 1.35 V used for detailed setup and hold analysis. |

## Hand-Drawn GLS and STA Flow

<img width="1225" height="1280" alt="WhatsApp Image 2026-12-08 at 5 07 12 PM" src="https://github.com/user-attachments/assets/7720ee60-2d03-4502-bfe4-c273ea04eee9" />

### Explanation of the GLS and STA Flow

- **VSDBabySoC RTL** — The original design used for RTL simulation and synthesis.
- **RTL Simulation** — Runs the RTL with the testbench to generate the pre-synthesis waveform.
- **Yosys Synthesis** — Maps the RTL to Sky130 standard cells using the `tt_025C_1v80` library.
- **Gate-Level Netlist** — Contains the mapped cells and their connections. It is used for gate-level simulation and STA.
- **Gate-Level Simulation** — Runs the synthesized netlist with the testbench to generate the post-synthesis waveform.
- **GTKWave Comparison at 35.40 µs** — Compares `RV_TO_DAC[9:0]` and `OUT` in the RTL and gate-level waveforms at the assigned checkpoint.
- **OpenSTA Across 13 PVT Corners** — Checks setup and hold timing across 13 process, voltage, and temperature combinations.
- **Reference STA (10 ns)** — Uses a 10 ns clock on `pll/CLK` with no clock uncertainty.
- **Custom STA (12.25 ns)** — Uses a 12.25 ns clock on `pll/CLK` with 0.25 ns setup uncertainty and 0.08 ns hold uncertainty.
- **Timing Results Comparison** — Compares worst setup slack, worst hold slack, worst negative slack (WNS), and total negative slack (TNS) between the reference and custom runs across all 13 corners.
  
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

[Synthesis script](./yosys.ys)

 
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

### 10 ns Reference STA Results Across All 13 Corners

| PVT corner | Worst setup slack (ns) | Worst hold slack (ns) | WNS (ns) | TNS (ns) |
|---|---:|---:|---:|---:|
| `tt_025C_1v80` | −0.0419 | +0.3096 | −0.04 | −4.34 |
| `ff_100C_1v65` | +0.8536 | +0.2545 | 0.00 | 0.00 |
| `ff_100C_1v95` | +2.3544 | +0.2007 | 0.00 | 0.00 |
| `ff_n40C_1v56` | −0.6071 | +0.2978 | −0.61 | −152.92 |
| `ff_n40C_1v65` | +0.4706 | +0.2609 | 0.00 | 0.00 |
| `ff_n40C_1v76` | +1.4009 | +0.2296 | 0.00 | 0.00 |
| `ss_100C_1v40` | −15.8080 | +0.9140 | −15.81 | −10371.43 |
| `ss_100C_1v60` | −8.5235 | +0.6491 | −8.52 | −4605.19 |
| `ss_n40C_1v28` | −83.9996 | +1.8393 | −84.00 | −43645.53 |
| **`ss_n40C_1v35`** | **−50.3618** | **+1.3567** | **−50.36** | **−28150.76** |
| `ss_n40C_1v40` | −37.1827 | +1.1337 | −37.18 | −21274.06 |
| `ss_n40C_1v44` | −30.8468 | +0.9987 | −30.85 | −17277.74 |
| `ss_n40C_1v76` | −6.7292 | +0.5104 | −6.73 | −3480.99 |

**Observation**

At 10 ns, setup timing failed in 9 of the 13 corners, while hold timing passed in all 13. The worst setup slack was −83.9996 ns at `ss_n40C_1v28`. The bold row marks the assigned focus corner used for the Step 3 predictions.

## Step 3 — Handwritten Prediction

The prediction was made using the 10 ns reference results for
`ss_n40C_1v35`, before running the custom STA.

**Setup and Hold Calculations**

<img width="1178" height="1600" alt="WhatsApp Image 2026-12-08 at 3 31 37 PM" src="https://github.com/user-attachments/assets/c629cddc-dc7d-4a14-abcf-911f53d51ae2" />

**Expected Setup Slack Across Corners**

<img width="1600" height="1472" alt="WhatsApp Image 2026-12-08 at 3 25 57 PM" src="https://github.com/user-attachments/assets/e059fc22-17d6-4820-9ffc-5c983d5e2635" />

## Focus Corner STA Summary

<img width="1132" height="800" alt="image" src="https://github.com/user-attachments/assets/7255041f-4f89-41b9-bde3-64f201e3cc28" />



## Step 4 — Custom STA and Prediction Check

The same netlist was analyzed across all 13 corners using a **12.25 ns**
clock period, **0.25 ns setup uncertainty**, and **0.08 ns hold uncertainty**.

**OpenSTA Report — Focus Corner `ss_n40C_1v35`**


<img width="967" height="796" alt="image" src="https://github.com/user-attachments/assets/667ca17f-938e-44dd-8ae4-471fd8738f6b" />



**Observation**

At `ss_n40C_1v35`, the worst setup slack improved by 2.00 ns to −48.3618 ns and still violated timing. The worst hold slack decreased by 0.08 ns to +1.2767 ns and met timing. Both results matched the handwritten predictions to four decimal places.


**Prediction vs. OpenSTA Result**

| Check | 10 ns reference | Handwritten prediction | OpenSTA result | Difference |
| --- | ---: | ---: | ---: | ---: |
| Worst setup slack (`max`) | −50.3618 ns | −48.3618 ns | −48.3618 ns | 0.0000 ns |
| Worst hold slack (`min`) | +1.3567 ns | +1.2767 ns | +1.2767 ns | 0.0000 ns |

**Observation**

Both predictions matched OpenSTA to four decimal places. Setup slack
improved by 2.00 ns but remained negative at the focus corner. Hold slack
decreased by 0.08 ns and remained positive.

### Reference vs. Custom STA Across 13 Corners

#### Worst Setup Slack

<img width="2160" height="900" alt="worst_setup_slack" src="https://github.com/user-attachments/assets/e4d314ed-9c1c-47b0-828d-cd6b1618aea3" />

Compares the worst setup slack for the reference and custom runs across all 13 PVT corners. Negative slack indicates a setup violation.


#### Worst Hold Slack

<img width="2160" height="900" alt="worst_hold_slack" src="https://github.com/user-attachments/assets/c1d4f4fa-99ef-46a5-b1ef-6e071f09c003" />

Compares the worst hold slack for both runs across all 13 corners. Positive slack means the worst hold check at that corner met timing.

#### Worst Negative Slack (WNS)

<img width="2160" height="900" alt="wns" src="https://github.com/user-attachments/assets/0dbd53c0-9c77-4e22-b1ac-a343bf919bbb" />
Shows the most negative setup slack at each corner. A value of 0 ns means there are no setup violations.


#### Total Negative Slack (TNS)

<img width="2160" height="900" alt="tns" src="https://github.com/user-attachments/assets/b9edce21-537a-48c5-8025-e82ba3a58fa3" />

Shows the sum of negative setup slacks for each corner. Values closer to 0 ns indicate less total setup violation.


## Step 5 — Focus Corner Timing Paths

**OpenSTA Report — Focus Corner `ss_n40C_1v35`**

This screenshot shows the worst setup and hold timing paths reported by OpenSTA using the custom 12.25 ns clock. The worst setup slack was −48.3618 ns and the worst hold slack was +1.2767 ns. The hand-drawn diagrams below trace both paths from the launch flip-flop to the capture flip-flop.

<img width="955" height="767" alt="image" src="https://github.com/user-attachments/assets/9e4eb9d4-7468-41d7-9c45-b02a14475b75" />

### Hand-Drawn Worst Setup Path

<img width="1248" height="1600" alt="WhatsApp Image 2026-12-08 at 5 16 19 PM" src="https://github.com/user-attachments/assets/77a50081-9e5e-4e71-9a01-d582cd8fbc74" />


The setup path starts at flip-flop `_10277_`, passes through four combinational cells, and ends at flip-flop `_10321_`. The data arrived at **58.1580 ns**, after the required time of **9.7963 ns**, giving a setup slack of **−48.3618 ns**. The largest incremental delay was **23.8429 ns** at `_6259_/Y`.

### Hand-Drawn Worst Hold Path

<img width="1472" height="981" alt="WhatsApp Image 2026-12-08 at 5 22 32 PM" src="https://github.com/user-attachments/assets/c89c355c-b58e-4b16-8344-076af5d7492c" />

The hold path runs directly from `_9423_/Q` to `_10265_/D`. The data arrived at **1.0876 ns**, after the hold requirement of **−0.1891 ns**. The positive hold slack of **+1.2767 ns** means the path met the hold check.

### Critical Cell and Fanout Analysis

At the focus corner `ss_n40C_1v35`, the worst setup path
was re-analyzed using OpenSTA with fanout, capacitance,
slew and net information enabled.

| Cell Instance | Cell Type | Fanout | Delay (ns) |
|---|---|---:|---:|
| _4607_ | nor4_1 | 39 | 15.7429 |
| _4821_ | a31oi_1 | 3 | 7.3409 |
| _6259_ | nor4_1 | 63 | 23.8429 |
| _6286_ | o21ai_0 | 1 | 10.1119 |

The cell `_6259_` contributes the highest incremental
delay of 23.8429 ns, accounting for approximately 41%
of the total data arrival time.

Its output net `_2498_` drives 63 loads with a
capacitance of 0.1269 pF. The high fanout increases
the capacitive load, contributing to the large
transition time and propagation delay.

Possible optimization techniques include buffer
insertion, gate sizing and logic replication.

The re-run reproduced the original setup slack
of −48.3618 ns.

### Live Re-run Verification

The focus corner `ss_n40C_1v35` was re-executed using
OpenSTA to verify the previously obtained results.

| Parameter | Reference (10 ns) | Custom (12.25 ns) |
|---|---:|---:|
| Setup Slack | −50.3618 ns | −48.3618 ns |
| Hold Slack | +1.3567 ns | +1.2767 ns |
| WNS | −50.36 ns | −48.36 ns |
| TNS | −28150.76 ns | −26204.93 ns |

The reference re-run reproduced the original timing
results. The custom fanout verification reproduced
the original setup slack, WNS and TNS.


<img width="1753" height="1017" alt="image" src="https://github.com/user-attachments/assets/f1538b00-16b5-45fd-9dc8-0f2fa60733dc" />

[Custom Fanout Verification Log](STA_Results/verification/verify_fanout.log)




## Step 6 — Think and Answer

<img width="1467" height="1446" alt="WhatsApp Image 2026-12-08 at 5 30 49 PM" src="https://github.com/user-attachments/assets/f73ea793-36fc-46bc-a0d1-2f5a4bf38291" />

## Code and Scripts

| File / Folder | Description |
|---|---|
| [All Project Files](codes/) | Complete GLS and STA files |
| [Yosys Script](codes/yosys.ys) | RTL synthesis script |
| [Synthesized Netlist](codes/vsdbabysoc.synth.v) | Gate-level netlist |
| [STA Netlist](codes/vsdbabysoc.sta.v) | Netlist used for timing analysis |
| [Reference SDC](codes/reference.sdc) | 10 ns clock constraint |
| [Custom SDC](codes/custom.sdc) | 12.25 ns clock with uncertainties |
| [Reference Summary](codes/reference_summary.csv) | Reference results across 13 corners |
| [Custom Summary](codes/summary.csv) | Custom results across 13 corners |
| [Reference TCL](codes/reference_ss_n40C_1v35.tcl) | Reference focus corner script |
| [Custom TCL](codes/ss_n40C_1v35.tcl) | Custom focus corner script |
| [Reference Log](codes/reference_ss_n40C_1v35.log) | Reference timing report |
| [Custom Log](codes/ss_n40C_1v35.log) | Custom timing report |
| [Fanout Script](codes/verify_fanout.tcl) | Critical cell analysis |
| [Fanout Report](codes/verify_fanout.log) | Fanout and delay verification |
| [Reference Re-run](codes/reference_verify.log) | Live verification results |
| [Plot Script](codes/plot_sta.py) | Generates STA graphs |

## How to Reproduce the STA Results

### Requirements

- OpenSTA 2.0.17
- SKY130 standard-cell timing libraries
- Synthesized STA netlist
- Reference and custom SDC files

### Step 1 — Navigate to the Codes Folder

```bash
cd codes
```

### Step 2 — Configure File Paths

Update the SKY130 Liberty library path according to
the local installation.

Use the following relative paths in the TCL scripts:

```tcl
read_liberty avsdpll.sta.lib
read_liberty avsddac.lib
read_verilog vsdbabysoc.sta.v
link_design vsdbabysoc
```

For reference STA:

```tcl
read_sdc reference.sdc
```

For custom STA and fanout verification:

```tcl
read_sdc custom.sdc
```

### Step 3 — Run Reference STA

```bash
sta reference_ss_n40C_1v35.tcl
```

### Step 4 — Run Custom STA

```bash
sta ss_n40C_1v35.tcl
```

### Step 5 — Verify Critical Cell Fanout

```bash
sta verify_fanout.tcl
```

### Expected Results

| Parameter | Reference | Custom |
|---|---:|---:|
| Setup Slack | -50.3618 ns | -48.3618 ns |
| Hold Slack | +1.3567 ns | +1.2767 ns |
| WNS | -50.36 ns | -48.36 ns |
| TNS | -28150.76 ns | -26204.93 ns |
| Critical Cell | `_6259_` | `_6259_` |
| Critical Cell Delay | 23.8429 ns | 23.8429 ns |
| Fanout | 63 | 63 |

## Conclusion

The RTL and gate-level simulations matched at 35.40 µs, with `RV_TO_DAC = 0x1B3` and `OUT` displayed as `0`.
OpenSTA compared the same netlist across 13 corners using the 10 ns reference and 12.25 ns custom constraints.
At `ss_n40C_1v35`, the longer period and setup uncertainty gave a net setup improvement of 2.00 ns, but setup still violated timing at −48.3618 ns.
Hold uncertainty reduced hold slack by 0.08 ns to +1.2767 ns, so hold timing passed. Both results matched the handwritten predictions.









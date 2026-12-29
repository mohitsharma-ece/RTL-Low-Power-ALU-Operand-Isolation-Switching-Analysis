# Low-Power ALU: Operand Isolation and Switching Activity Analysis

A parameterized 8/16/32-bit ALU in Verilog that compares four designs using Icarus Verilog and GTKWave.

![Block diagram](docs/screenshots/block_diagram.png)

| MODE | Design |
|---|---|
| 0 | Baseline, no isolation |
| 1 | Global AND isolation |
| 2 | Per-unit AND isolation |
| 3 | Per-unit latch isolation |

## Repository structure

    rtl/               ALU design
    tb/                testbenches
    results/           measured CSV files
    docs/screenshots/  simulation outputs
    docs/reports/      project reports
    run.bat            8, 16 and 32-bit experiments
    run_wave.bat       waveform demo

## Run (Windows)

    .\run.bat
    .\run_wave.bat

## Method
- Self-checking against a reference model (directed and random tests).
- 5,000 random vectors at each of five enable duty cycles.
- Toggles counted at functional-unit inputs and outputs.

## Results
All tests passed at 8, 16 and 32 bits.
Reduction in total counted toggles against the baseline (8 / 16 / 32 bits):

| Enable | Global | Per-unit AND | Per-unit latch |
|---|---|---|---|
| 10% | 77.1 / 77.8 / 78.0 | 87.4 / 88.1 / 88.4 | 74.5 / 74.5 / 74.5 |
| 25% | 52.3 / 53.0 / 53.1 | 77.6 / 78.4 / 78.8 | 68.4 / 68.3 / 68.3 |
| 50% | 24.5 / 24.6 / 24.6 | 65.0 / 65.5 / 65.7 | 61.1 / 61.2 / 61.1 |
| 75% | 6.7 / 6.5 / 6.4 | 52.7 / 53.1 / 53.1 | 55.2 / 55.1 / 55.0 |
| 90% | 1.0 / 1.0 / 1.0 | 46.0 / 46.4 / 46.5 | 52.9 / 52.8 / 52.7 |

## Conclusions
- Global isolation loses nearly all its benefit at high enable activity.
- Per-unit AND isolation is best from 10% to 50% enable.
- Per-unit latch isolation is best at 75% and 90% enable.
- The percentage savings are nearly independent of width.
- Likely reason latch trails at low enable (not separately tested):
  `opcode` is not latched, so unit outputs can still toggle.

## Outputs

### Waveforms
![Isolation](docs/screenshots/isolation_waveform.png)
![Directed tests](docs/screenshots/directed_tests_waveform.png)

### Terminal output
![8-bit](docs/screenshots/output_8bit.png)
![16-bit](docs/screenshots/output_16bit.png)
![32-bit](docs/screenshots/output_32bit.png)

## Limitations
RTL toggle counts are a proxy for activity, not measured power. Area, timing, leakage, glitches and gate-level nodes are not analysed.


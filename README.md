# CORDIC Cartesian-to-Polar Accelerator

High-level synthesis (HLS) design-space exploration of a CORDIC accelerator that converts Cartesian
coordinates `(x, y)` to polar form `(r, θ)`, targeting the AMD Zynq UltraScale+ ZCU104 board.

The project asks a practical hardware question: **how should you choose an accelerator's architecture
and number format from measured accuracy, performance and resource trade-offs?** Each design
variant is simulated, synthesized and recorded, so every claim below traces back to a log or report
in [`results/`](results/).

Undergraduate research project, University of Arkansas (Computer Science and Computer Engineering).

---

## What it computes

| Output | Definition | Range |
|---|---|---|
| `r` | √(x² + y²) | ≥ 0 |
| `θ` | `atan2(y, x)`, in radians | −π to +π |

Instead of square roots and arctangents, CORDIC rotates the input vector toward the x-axis in a fixed
number of steps. Each step needs only shifts, adds and one small table entry (atan 2⁻ⁱ):

1. **Quadrant preparation.** Inputs with x < 0 are turned 180° into the right half-plane, and the offset (±π) is saved.
2. **Iterations.** N rotations by ±atan(2⁻ⁱ) drive y toward 0 while accumulating the angle.
3. **Output correction.** r is scaled by the reciprocal CORDIC gain (≈ 0.60725), and θ gets the saved offset back.

## Key results

Final candidate: **fixed-point `ap_fixed<18,3>`, 12 iterations, shift-add**, compared with the
32-bit floating-point baseline from the starter code (16 iterations).

| | Float baseline (N = 16) | Fixed-point FX-18 (N = 12) | Change |
|---|---|---|---|
| RMSE(θ), supplied tests | 1.67e-5 | 2.79e-4 | both pass the 0.001 limit |
| RMSE(r), supplied tests | 1.98e-7 | 2.82e-5 | both pass the 0.001 limit |
| Axis and zero edge cases | not tested | 5 / 5 pass | |
| Loop initiation interval | 8 cycles | 1 cycle | float add/multiply chain removed |
| Interval per conversion | 139 cycles (est.) | 17 (est.), **15 (co-sim)** | ~8× fewer cycles |
| Estimated clock | 7.114 ns | 2.880 ns | |
| DSP / FF / LUT | 10 / 1254 / 1493 | **1 / 178 / 615** | −90% / −86% / −59% |
| C/RTL co-simulation | not run | **Pass** | |

*Cycle counts marked "est." and all clock and resource figures are Vitis HLS synthesis estimates for
xczu7ev-ffvc1156-2-e at a 10 ns target. "Co-sim" counts come from RTL simulation. None of these are board
measurements yet. Accuracy is measured on the supplied 4-input testbench plus 5 axis/zero cases, which does
not establish correctness for every input.*

Two findings shaped the design:

- **Iteration count and bit width are independent limits.** Too few iterations (float N = 10) and too few
  bits (fixed-point W = 14) both fail the accuracy target by a similar margin, for different reasons.
- **The angle error has a floor set by the iteration count.** Widening from 18 to 20 bits made `r` about
  3× more accurate but left `θ` unchanged. 18 bits was chosen for its accuracy margin over 16 bits, which
  saved only 59 LUTs (about 0.03% of the device).

Full tables, per-run notes and the reasoning behind each decision are in **[RESULTS.md](RESULTS.md)**.

## Repository layout

```
.
├── README.md             this file
├── RESULTS.md            every experiment: numbers, evidence and decisions
├── src/                  floating-point source (reference design)
├── src_fixed/            fixed-point source and extended testbench (current design)
├── cordic_baseline/      Vitis HLS component for src/      (build output not tracked)
├── cordic_fixed/         Vitis HLS component for src_fixed/ (build output not tracked)
├── results/              one folder per run: source, C sim log, synthesis report, co-sim report
└── scripts/save_run.ps1  archives a run into results/ and commits it
```

## Tools and target

| | |
|---|---|
| Board | AMD ZCU104 (Zynq UltraScale+ MPSoC) |
| FPGA part | xczu7ev-ffvc1156-2-e |
| Tools | Vitis Unified IDE / Vitis HLS 2026.1, Vivado 2026.1 (Windows) |
| Clock target | 10 ns (100 MHz) |
| Number formats | `float`, `ap_fixed<W,3>` for W = 14, 16, 18, 20 |

## Reproducing a run

1. Open the `cordic_fixed` component in the Vitis Unified IDE (sources come from `src_fixed/`).
2. Set the width with `#define FX_W` in `src_fixed/cordiccart2pol.h` (18 for the current design).
3. Run **C Simulation**, then **C Synthesis**, and optionally **C/RTL Co-simulation**.
4. Archive the run from PowerShell in the repository root:

   ```powershell
   .\scripts\save_run.ps1 -Run <name> -Src src_fixed -Component cordic_fixed -Msg "<key numbers>" [-Cosim]
   ```

The testbench in `src_fixed/` keeps the original 4-input RMSE check unchanged, so results stay comparable
across runs, and adds a separate pass/fail check for the inputs (±1, 0), (0, ±1) and (0, 0).

## Status

| Done | Next |
|---|---|
| Float baseline and iteration-count sweep (N = 8 to 16) | Compare against the provided lookup-table implementation |
| Fixed-point width sweep (W = 14 to 20) and design choice | Integrate on the ZCU104 and measure on hardware |
| Axis and zero-input fixes | |
| C/RTL co-simulation of the final design | |

## Acknowledgments

Starter code, the original testbench and the project definition come from the project files for
*Parallel Programming for FPGAs* by Ryan Kastner, Janarbek Matai and Stephen Neuendorffer
([book and project instructions](https://pp4fpgas.readthedocs.io/),
[project files](https://github.com/KastnerRG/Read_the_docs)).

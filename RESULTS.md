# CORDIC Cartesian-to-polar: experiment results

Target: AMD ZCU104 (xczu7ev-ffvc1156-2-e), Vitis HLS 2026.1, 10 ns target clock.
Function: `cordiccart2pol(x, y, *r, *theta)`; theta in radians.
Accuracy check: supplied testbench, 4 inputs (one per quadrant); pass if RMSE(r) and RMSE(theta) < 0.001.

All performance and resource numbers are **HLS synthesis estimates**, not board measurements.
Estimated throughput = 1000 / (estimated clock in ns x top-level interval), in M conversions/s.
Passing the 4 supplied tests does not establish correctness for all inputs (axis inputs and zero are untested).

## Folder layout

```
Cordic/
  RESULTS.md            this file
  scripts/save_run.ps1  archives one run into results/ and commits it
  src/                  float source (N=12), built by the cordic_baseline component
  src_fixed/            fixed-point source (ap_fixed<FX_W,3>, shift-add), for the cordic_fixed component
  cordic_baseline/      Vitis workspace + HLS component (build output is git-ignored)
  results/
    float_source/       float sweep source (only ITERATIONS and 1/G changed per run)
    float_n08/ ... float_n16_baseline/   one folder per run: logs and reports
    iteration 1/        original copy of the baseline csynth.rpt (duplicated in float_n16_baseline/)
```

## Float sweep (data_t = float, 1/G rounded to 6 digits)

| N | 1/G | RMSE(r) | RMSE(theta) | Pass | Latency / interval (cycles) | Loop II | Est. clock (ns) | Est. throughput (M/s) | BRAM / DSP / FF / LUT |
|---|---|---|---|---|---|---|---|---|---|
| 8  | 0.607259 | 1.67e-5 | 5.39e-3 | No  | 74 / 75   | 8 | 7.114 | 1.87 | 0 / 10 / 1253 / 1489 |
| 10 | 0.607253 | 1.15e-6 | 1.37e-3 | No  | 90 / 91   | 8 | 7.114 | 1.55 | 0 / 10 / 1254 / 1493 |
| 11 | 0.607253 | 1.29e-7 | 5.99e-4 | Yes | 98 / 99   | 8 | 7.114 | 1.42 | 0 / 10 / 1254 / 1493 |
| 12 | 0.607253 | 1.55e-7 | 2.75e-4 | Yes | 106 / 107 | 8 | 7.114 | 1.31 | 0 / 10 / 1254 / 1493 |
| 16 (baseline) | 0.607253 | 1.98e-7 | 1.67e-5 | Yes | 138 / 139 | 8 | 7.114 | 1.01 | 0 / 10 / 1254 / 1493 |

### Where each number comes from

| Run | C sim log | Synthesis report |
|---|---|---|
| N=16 | `float_n16_baseline/csim.log` | `float_n16_baseline/csynth.rpt` |
| N=8  | `float_n08/csim.log` | Not saved; numbers were read from csynth.rpt in chat on 2026-12-22 before it was overwritten. `hls_compile.log` confirms II = 8. |
| N=10 | `float_n10/csim.log` | Same as N=8 |
| N=11 | `float_n11/csim.log` | Same as N=8 |
| N=12 | `float_n12/csim.log` | `float_n12/csynth.rpt` |

The C sim logs were recovered from Vitis's automatic `*.backup.log` copies on 2026-12-27.
`results/float_source/` was reconstructed from code pasted in chat; compiled with the supplied
testbench at N=12 it reproduces the logged RMSE values exactly.

Notes:
- An earlier N=11 run kept the 8-iteration constant (0.607259) by mistake: RMSE(r) = 8.54e-6, same RMSE(theta),
  same hardware. Its logs are kept as `float_n11/*_superseded_wrong_gain.log`.
- Loop II = 8 in every float run: the loop-carried dependency goes through a float multiply and a float add/sub.
- Iteration count changes latency (about 8 cycles per iteration + about 10 fixed), not area: the loop reuses one
  shared fmul and one shared fadd/fsub.
- N = 12 is the reference for the fixed-point experiments (theta uses about 28% of the error budget).

## Fixed-point sweep (data_t = ap_fixed<W,3>, N = 12, shift-add iterations)

| W | F (frac bits) | RMSE(r) | RMSE(theta) | Pass | Latency / interval | Loop II | Est. clock | Est. throughput | BRAM / DSP / FF / LUT |
|---|---|---|---|---|---|---|---|---|---|
| 18 | 15 | 2.82e-5 | 2.79e-4 | Yes | 16 / 17 | 1 | 2.880 | 20.4 | 0 / 1 / 160 / 580 |
| 16 | 13 | 1.09e-4 | 5.95e-4 | Yes | 16 / 17 | 1 | 2.541 | 23.1 | 0 / 1 / 144 / 521 |
| 14 | 11 | 4.08e-4 | 1.32e-3 | No  | 16 / 17 | 1 | 2.593 | 22.7 | 0 / 1 / 128 / 474 |
| 20 | 17 | 8.56e-6 | 2.79e-4 | Yes | 16 / 17 | 1 | 2.881 | 20.4 | 0 / 1 / 176 / 629 |

Fixed-point notes:
- FX-18 (2026-12-27): loop II = 1 (iteration latency 2), no DSPs in the loop; the one DSP is the final `x * INV_G`.
  Ports are 18 bits wide. Evidence: `results/fx_w18_n12/`.
- The estimated clock (2.880 ns) is an HLS estimate against a 10 ns target, not post-route timing. At the 10 ns
  target clock the same 17-cycle interval gives about 5.9 M conversions/s.
- FX-20 (2026-12-27): RMSE(theta) unchanged from FX-18 (floor set by N=12 iterations); RMSE(r) about 3.3x
  better (r error is fixed-point dominated). Costs about 8% more LUTs than FX-18. Evidence: `results/fx_w20_n12/`.
- FX-14 (2026-12-27): fails on theta (1.32x the threshold) at the same N=12 that passes with wider types.
  Same symptom as float N=10, different cause: too few bits instead of too few iterations.
  Evidence: `results/fx_w14_n12/`.
- FX-16 (2026-12-27): RMSE(theta) roughly doubled vs FX-18 (uses ~60% of the budget) for ~10% fewer LUTs.
  The inputs themselves are quantized too (e.g. 0.6323 is stored as 0.6322 at 13 fractional bits), and that
  error is part of the measured RMSE. Evidence: `results/fx_w16_n12/`.
- FX-18: RMSE(theta) is within 1.4% of float N=12; RMSE(r) is about 180x larger than float but still about 35x under the threshold.

## Selected design (2026-12-27)

**ap_fixed<18,3>, N = 12, shift-add** (FX-18) is carried forward to RTL co-simulation and board integration.

Reasoning: it uses about 28% of the theta error budget (3.6x margin) and about 3% of the r budget (35x margin),
against 60% and 9x for FX-16. The accuracy evidence rests on only 4 test inputs with no axis cases, so margin
was weighted over FX-16's savings: 59 LUTs (about 0.03% of the ZU7EV) and a shorter estimated clock that only
matters if the design is clocked above the 10 ns target.

## RTL co-simulation

| Design | Simulator | Status | RMSE(r) | RMSE(theta) | Latency (cycles) | Interval (cycles) | Total for 4 calls |
|---|---|---|---|---|---|---|---|
| FX-18, N = 12 | xsim (Verilog) | **Pass** | 2.82e-5 | 2.79e-4 | 14 | 15 | 59 (4 calls) |
| FX-18 + edge fix | xsim (Verilog) | **Pass**, 5/5 edge cases | 2.82e-5 | 2.79e-4 | 14 | 15 | 134 (9 calls) |

- The generated Verilog produced RMSE values identical to C simulation, digit for digit.
- Co-sim measured 14 / 15 cycles; the synthesis report estimated 16 / 17. These are simulated cycle counts,
  not board measurements. At the 10 ns target, a 15-cycle interval is about 6.7 M conversions/s.
- Evidence: `results/fx_w18_n12_cosim/` (2026-12-27) and `results/fx_w18_n12_edgefix_cosim/` (2026-12-30).
- The edge-fixed design is the current final candidate for board integration.

## Edge cases: axis and zero inputs (2026-12-30)

Before the fix, FX-18 failed two of five edge inputs (checked against `atan2` and `sqrt` by compiling the
FX-18 source with AMD's open-source `ap_fixed` headers outside Vitis; not a Vitis run):
(-1, 0) gave theta = -pi instead of +pi (offset chosen with `y > 0`), and (0, 0) gave theta = 1.7425
(the sum of the 12 angles) instead of 0.

Fix in `src_fixed/cordiccart2pol.cpp`: Stage 1 uses `y >= 0` for the +pi offset, and a flag `isZero`, set from
the original inputs, selects theta = 0 at the output. Latency stays fixed (no early exit).

The testbench in `src_fixed/` now checks the 5 edge cases separately: each must be within 0.001 in r and theta,
and `main()` passes only if both the original 4-input RMSE and every edge case pass. The edge cases are not
added to the RMSE, so RMSE values stay comparable with every earlier run.

| Design | RMSE(r) | RMSE(theta) | Edge cases | Latency / interval | Est. clock | BRAM / DSP / FF / LUT |
|---|---|---|---|---|---|---|
| FX-18 | 2.82e-5 | 2.79e-4 | 3 / 5 pass | 16 / 17 | 2.880 | 0 / 1 / 160 / 580 |
| FX-18 + edge fix | 2.82e-5 | 2.79e-4 | **5 / 5 pass** | 16 / 17 | 2.880 | 0 / 1 / 178 / 615 |

- The fix cost 35 LUTs and 18 FFs (a zero detector and an output mux) and no cycles. Evidence: `results/fx_w18_n12_edgefix/`.
- The float source in `src/` still has both edge-case bugs; it is kept unchanged as the historical reference.
- The fixed design passed C/RTL co-simulation, including all 5 edge cases (see above).

## Not yet done
- Provided LUT implementation (`cordic_LUT`).
- ZCU104 board integration.

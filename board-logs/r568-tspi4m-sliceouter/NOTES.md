# r568: RK3588 int4 slice sums slice-outer (charsiu 111a987), TaishanPi 4M

Qwen3-4B, 512-token prompt, CHARSIU_NPU3588_W4=1 CHARSIU_NPU_ASPLIT=0,
governor performance, one boot, arms alternating, 3 reps each.
NPU at 200 MHz: the devfreq overlay was absent on this boot, so these numbers
are not comparable with r547 (1 GHz).

| arm | prompt ms | mean | sums+dequant ms | exposed wait ms |
|---|---|---:|---|---|
| SLICE_OUTER=0, PROF | 7576, 7268, 7124 | 7323 | 1709, 1554, 1497 | 3803, 3788, 3747 |
| SLICE_OUTER=1, PROF | 6941, 7084, 7047 | 7024 | 1335, 1365, 1376 | 3711, 3780, 3733 |
| SLICE_OUTER=0 | 7184, 7571, 7507 | 7421 | | |
| SLICE_OUTER=1 | 7020, 7016, 7051 | 7029 | | |

sums+dequant -14%, prompt -4.1% (PROF) and -5.3% (plain). Every slice-outer
rep is faster than every control rep in both pairs; the control's own spread
(387 ms) is about the size of the gain, best against best 2.3%. All 12 runs
hash d272af1ac4a34c33. Binary: make build/charsiu_run at 111a987.

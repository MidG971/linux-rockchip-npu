# r575: RK3588 Qwen3-4B against open_rknpu2_lm_infer's protocol (TaishanPi 4M)

charsiu wf/hold88 (idle hold), NPU interrupts on cpu7 (the 63 rule), NPU
1 GHz, governor performance, r547's environment (W4A8 with the step table,
INT8_LAYERS=1:ffn_down, ASPLIT=0), --spec 0, 2 reps, same text each.

| | decode after 512 | decode after 3800 | 512-token prompt |
|---|---:|---:|---:|
| open_rknpu2_lm_infer (its README, cited) | 10.73 | 8.54 | 191 tok/s (222 two ubatches) |
| charsiu, this run | 9.71-9.72 | 7.28-7.29 | 118.3-119.4 tok/s |
| charsiu, README (r519, r547, other boots) | 10.05-10.18 | 7.63-7.76 | 109-123 |

Still behind: decode 10% and 15%, the prompt 38%. This boot reads 4-5% under
r547's as the 0.6B did under r486's (r572).

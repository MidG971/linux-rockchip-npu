# r519 (TSPI 4M, RK3588): Qwen3-4B W4A8 decode, wf/decode4b dd0d32c kit, CHARSIU_NPU_ASPLIT=0 on every arm

base = quad decode attention + CPU_FRAC 0.15 under W4 + pooled decode sums
(all exact). 2 reps interleaved. Text hashes: base, spool0, diag identical
(p512 60a594573f30ca9c = r503/r508's base: the defaults are bit-exact).

| arm | decode at 512 | decode at 3800 | prompt 512 |
|---|---|---|---|
| base | 10.18 / 10.05 | 7.07 / 7.11 | 4305 / 4204 ms |
| spool0 (sums not pooled) | 9.02 / 9.06 | - | 4358 / 4320 |
| fma (DATTN_FMA, not exact) | 10.23 / 10.21 | 6.93 / 7.42 | 4285 / 4500 |
| diag (W4 K-diagonal, exact) | 9.66 / 9.79 | 6.93 / 6.96 | 4198 / 4162 |
| kv3 / kv4 / kv5 (NPU/CPU split attention) | - | 6.29-6.53 | - |
| kv8 (all heads on the NPU) | - | 6.89 / 6.89 | - |
| open_rknpu2_lm_infer (their table) | 10.73 | 8.54 | ~2.68 s |
| r503 (dev defaults then) | 8.39-8.88 | 5.07-5.46 | 4184-4384 |

- Decode at 512: 95% of theirs (from 80%); at 3800: 83% (from 62%).
- Pooled sums: +12% decode (decode-only stage table 99.9 -> 89.8 ms/token).
- The W4 K-diagonal loses 4% at 512 (as the int8 one did in r447): drop.
- All-NPU decode attention (kv8): 6714 ms over 4608 layer calls = 1.46 ms a
  layer vs the CPU quad's ~1.31: close, still a loss; the splits lose more.

# r508 (TSPI 4M, RK3588): Qwen3-4B W4A8 decode probe (wf/decode4b 8e5682f kit)

Arms interleaved, 2 reps, --spec 0, fan on. DDR: no dmc devfreq (loader
rate); CPU read 17.2 GB/s (1 A76), 26.2 (4 A76), 24.1 (8 CPUs).

| arm | decode at 512 | decode at 3800 | text |
|---|---|---|---|
| base (r503 config, CPU_FRAC 0.25) | 8.82 / 9.04 | 5.80 / 5.81 | 60a59457 / fb9cc82d |
| quad (exact 4-query decode attention) | 9.17 / 9.47 | 6.67 / 6.73 (+15%) | same as base |
| quad + DATTN_FMA (not exact) | 9.57 / 9.42 | 6.84 / 6.76 | 92634937 / aaf0f79c |
| f0 (no CPU share) | 9.16 / 9.33 | - | same |
| f15 (CPU_FRAC 0.15) | 9.49 / 9.45 | - | same |
| f35 | 8.85 / 8.99 | - | same |
| npua (decode attention on the NPU, LATTN path, from 1024) | - | 3.39 / 3.74 (-38%) | 3d388dcc |
| open_rknpu2_lm_infer (their table) | 10.73 | 8.54 | |

- The exact quad kernel: +4% at 512, +15% at 3800, same text.
- The CPU share at 0.25 costs the 4B: no share is +3%, 0.15 is +5%.
- Decode attention on the NPU through the long-prompt path is a loss as it
  stands: 5436 layer calls cost 45-49 s, about 9 ms a layer call (theirs
  ~1 ms a layer at 4K).
- Stage table, base at 512, 106.7 ms a token: q k v 15.4, attention 11.8,
  o 9.6, gate+up 36.7, down 23.3, head 7.4. Weight rates from those: gate+up
  ~24.6 GB/s, down ~19, q k v ~18, o ~19.6. NPU per call: wait 87.8 us,
  sums+fini 78.8 us, submit 10.7; 52 tensor-calls / 31 rounds a token.

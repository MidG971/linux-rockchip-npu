# r515 (TSPI 4M, RK3588): Qwen3-4B decode, pooled sums and NPU/CPU split decode attention (wf/decode4b 0870458)

CONFOUNDED: the kit's base (f3bbc2b) carries the first outlier split
(cbe16e6, T=16, on for Qwen3-4B), which r505 priced at -17% decode / +60%
prompt. Base here: p512 decode 8.42, 7.27 tok/s and prompt 6.85-7.15 s,
against r508's 9.17/9.47 and 4.2 s. Re-run with CHARSIU_NPU_ASPLIT=0 as r519.

Relative results inside the run: DATTN split arms at 3800 (kv3/kv4/kv5/
kv4fma) 5.50-5.75 tok/s vs base 6.15/6.28 and fma 6.28/6.46: the NPU/CPU
split decode attention loses. Pooled vs unpooled sums at 512: 8.42, 7.27 vs
7.83, 7.78 (noise).

# r530 (TSPI 4M, RK3588): Qwen3-4B decode attention on the NPU at 3800 tokens (wf/prompt4b 7fc134b)

3800-token history, 128 generated tokens, outlier split off, 2 reps.

| arm | decode tok/s | NPU attention per layer call |
|---|---|---|
| base (CPU quad kernel) | 7.17, 7.17 | - |
| kv8 (all heads on the NPU, 512-position key blocks; = r519) | 7.05, 7.06 | 1.39-1.40 ms |
| kv8kb (1024-position key blocks: half the tasks) | 7.46, 7.52 | 1.18-1.22 ms |
| kv8kbdcc (+ mirror append by DC CVAC on the written lines) | 7.53, 7.70 | 1.08-1.10 ms |
| kv4kbdcc (half the heads on the NPU) | 6.55, 6.54 | - |
| kb (only the prompt's NPU attention on 1024 blocks) | 7.06, 7.29 | - |
| open_rknpu2_lm_infer (their published table) | 8.54 | |

- All-NPU decode attention now beats the CPU (1.08-1.10 vs ~1.31 ms a
  layer): +5..7% decode at 3800 tokens (90% of their table).
- Not exact against the CPU path (fp16 on the NPU; its own text hash): needs
  the ppl and chat gates before it can be a default.
- EL0 DC CVAC works on this kernel (no SIGILL); the mirror sync drops from
  0.53-0.69 s to 0.13 s over the run.

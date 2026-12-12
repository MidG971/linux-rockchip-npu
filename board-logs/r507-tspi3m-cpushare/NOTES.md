# r507 (TSPI 3M, RK3576): a CPU share of decode (wf/port3576 b17250c)

Qwen3-0.6B Q8_0 and 1.7B Q8_0 + tables, 128 tokens, 2 reps a arm, arms f0
(no share), p03/p06/p10 (CPU_FRAC 0.03/0.06/0.10 on the pool), s06 (0.06 one
thread), h06 (0.06 head too).

| | f0 | p03 | p06 | p10 | s06 | h06 |
|---|---|---|---|---|---|---|
| 0.6B tok/s | 27.71, 28.07 | 27.50, 27.35 | 27.24, 27.24 | 27.46, 27.55 | 26.12, 26.20 | 27.60, 27.58 |
| 1.7B tok/s | 14.65, 14.68 | 14.21, 14.22 | 14.41, 14.36 | 12.61, 12.69 | 8.84, 8.83 | 14.34, 14.28 |

No arm beats f0: the RK3576 CPU share is dead. The NPU's own price line says
why: the weights stream at 17.2 GB/s (0.6B) and 18.1 GB/s (1.7B) across the
two cores, the DDR wall, so CPU rows only take bandwidth from it. What is
left on the RK3576 decode is the per-call cost: 0.6B 489 ms of 2460 ms in
the hardware path is per call (49 us + 9.1 us a task), 1.7B 1064 of 7618 ms.
Staging split: 0.6B 4558 ms (quantise 1646, pack and upload 2873), 1.7B
10670 ms (quantise 5510, pack and upload 5108).

# r516 (TSPI 4M, RK3588): adaptive scheduling (wf/sched cf83de1)

Same arms as the 3M r516 plus split (the runtime CPU-share controller),
3 reps; one text hash per model and workload across all arms.

| ms | fixed | sched | chunk | split | fixed8 | sched8 |
|---|---|---|---|---|---|---|
| 0.6B decode 128 tok | 3080, 3034, 3021 | 3036, 3060, 3039 | 3034, 3020, 3020 | 3064, 3045, 3021 | 8495, 8552, 8522 | 4026, 4054, 4044 |
| 0.6B p512 prompt | 1459, 1368, 1352 | 1344, 1350, 1353 | 1355, 1349, 1370 | 1366, 1355, 1356 | 1971-2782 | 1754-2185 |
| 0.6B p3400 prompt | 14351, 14326, 14286 | 14055, 14112, 14097 | 13984, 14112, 14179 | 14163-14184 | 29173-29851 | 28530-30867 |
| 1.7B decode 128 tok | 6570, 6602, 6598 | 6878, 6862, 6857 | 6605, 6584, 6597 | 6897, 6851, 6924 | 13112-13149 | 9234-9249 |
| 1.7B p512 prompt | 3029, 3012, 3045 | 3014, 2955, 2958 | 2989, 2967, 2977 | 3020-3026 | 3653-6404 | 5673-6838 |
| 1.7B p3400 prompt | 25194, 25177, 25149 | 24700, 24648, 24794 | 24776, 24726, 24831 | 25245-25270 | 56086-58406 | 55085-56268 |

- chunk (speed-scaled guided chunks alone): prompts -1..-2%, decode equal:
  the only clean, small win.
- the runtime CPU-share controller (sched/split) LOSES 4.5% on 1.7B decode
  (its summary says ffn_gate+ffn_up "a share lost"; 1.7B froze at shares
  that do not beat none) and is neutral on 0.6B.
- -t 8 on the RK3588: decode 0.36x (0.6B) / 0.50x (1.7B), long prompts
  0.45x; sched8 recovers decode partly (0.75x / 0.71x), not prompts.

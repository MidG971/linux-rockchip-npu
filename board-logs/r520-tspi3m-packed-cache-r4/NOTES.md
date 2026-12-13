# r520 (TSPI 3M, RK3576): packed cache round 4 (wf/port3576 02ad30c)

No trailing zeros stored, pread straight into the BOs, read-ahead during
allocation. Text and ppl hashes identical in every arm (0.6B 1d04216abb1c1b2d,
1.7B 556f97f6f1d1693a).

| staging | off | cold (writing) | warm | warm2 | warm after drop_caches |
|---|---|---|---|---|---|
| 0.6B | 6.6 s | 5.1, 5.2 s | 0.83, 1.70 s | 0.82, 1.00 s | 1.84 s (r517: 2.66) |
| 1.7B | 14.1, 14.6 s | 12.5, 18.4 s | 4.2, 4.1 s | 2.4, 3.0 s | 4.19 s (r517: 5.89) |

.wq.pk sizes: 0.6B 436 -> 359 MB, 1.7B 1016 -> 877 MB.

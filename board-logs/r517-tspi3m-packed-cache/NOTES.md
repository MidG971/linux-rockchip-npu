# r517 (TSPI 3M, RK3576): packed weight cache (wf/port3576 a0b590d)

Text hash identical in every arm; charsiu_ppl logits hash identical with no
cache, writing and reading (0.6B 1d04216abb1c1b2d, 1.7B 556f97f6f1d1693a).

| staging | off | cold (writing) | warm | warm2 | codes only | warm after drop_caches |
|---|---|---|---|---|---|---|
| 0.6B | 4.6, 6.2 s | 5.2, 5.6 s | 1.03, 1.82 s | 1.03, 1.05 s | 2.9, 3.4 s | 2.66 s |
| 1.7B | 11.3, 14.6 s | 16.1, 15.1 s | 5.9, 5.8 s | 2.4, 3.3 s | 8.3, 8.3 s | 5.9 s |

0.6B warm start ~1 s (from 4.6-6.2). The 1.7B warm start is bound by reading
the cache file from storage (5.9 s with a cold page cache, 2.4-3.3 s warm).

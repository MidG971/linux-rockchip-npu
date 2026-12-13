# r526 (TSPI 4M, RK3588): Qwen3-4B prompt probe (wf/prompt4b b782ea2)

- B, int4 jobs past 128 rows: inconclusive. Every probe case was refused by
  the int16-overflow guard (2-3 kernels of the random test weights could
  overflow at kslice 1024), so no M=128/256 job ran.
- C, 512-token prompt, 2 reps (outlier split off unless named):

| arm | prompt ms | decode after it |
|---|---|---|
| base | 4085, 4450 | 9.74, 9.73 |
| long-prompt NPU attention from 512 | 4304, 4212 | 9.54, 9.97 |
| from 256 | 4121, 4133 | 9.54, 9.83 |
| outlier split on (dev default for this file) | 4617, 6208 | 9.50, 9.82 |

  Moving the NPU attention threshold down does not help at 512 tokens. The
  outlier split, on by default for models not in the validated table,
  costs Qwen3-4B 13-40% of its prompt.
- E, WikiText-2 32 x 512: base 12.6236, from 256 12.6130, from 512 12.6622.

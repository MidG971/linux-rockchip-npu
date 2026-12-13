# r523 (TSPI 3M): prompt A/B, wf/general f3bbc2b (old) vs wf/rel1 78ca7d4 (new, cache on / off)

Same boot, interleaved, 3 reps, 520-529 token prompt. Text hashes differ run
to run because this script samples (default temperature); exactness was
checked greedily elsewhere (r513, r517, r520, r519).

| prompt ms | old | new | new, no cache |
|---|---|---|---|
| Qwen3-0.6B | 2772, 2790, 2828 | 2793, 2827, 2860 | 2707, 2936, 2939 |
| SmolLM2-1.7B | 6061, 6198, 6431 | 6342, 6288, 6347 | 6458, 6319, 6316 |
| Qwen3-1.7B | 5200, 5079, 5054 | 5260, 4984, 4961 | 5256, 5119, 5198 |

No regression: the r522-vs-r511 difference is run-to-run noise.

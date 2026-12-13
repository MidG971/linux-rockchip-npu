# r528 (TSPI 3M, RK3576): prompt half-chunk pipeline, and a correctness bug in the default

charsiu wf/pipe3576 8024d69. Arms: def (today's default), pipe
(CHARSIU_PREFILL_PIPE76=1), group0 (CHARSIU_NPU_BATCH_GROUP=0), rsplit
(CHARSIU_NPU_ROWSPLIT=32), pchunk (pipe + chunk 240), pread
(CHARSIU_NPU_POOL_READ=1). ~520 and ~1500-token prompts, greedy, 2 reps;
charsiu_ppl --batch over 320 tokens with 160-token chunks.

## BUG: Qwen3-0.6B (the int8-mix default) is wrong in the default path

| arm | 0.6B ppl | fnv64 | 0.6B p520 text |
|---|---|---|---|
| def | 1766.78 | d8ec692263cc8f6d | 914135f9 |
| pread | 1766.78 | d8ec692263cc8f6d | 914135f9 |
| group0 / pipe / rsplit / pchunk | 36.44 | 213fcf0dc5e4418c | 79b6b74d |

Qwen3-1.7B (no int8 mix) and SmolLM2 give the same ppl hash and text in
every arm (21.18, 22.41). So the default batched group call is wrong when
the 0.6B's int8 mix layers (0-6 ffn_down, 14-27 attn on the int8 device) are
in the batch, once a prompt spans more than one chunk. Short chat prompts
and r514's 255-token ppl (one chunk) did not reach it.

## Pipeline: correct but slower

| prompt ms | def | group0 | pipe | rsplit |
|---|---|---|---|---|
| 0.6B p520 | 2290-2394 (wrong) | 2615-2625 | 3070-3105 | 2894-2902 |
| 1.7B p520 | 3723-3758 | 3784-3793 | 4340-4385 | 4450-4468 |
| SmolLM2 p520 | 4863-5902 | 4989-5228 | 5356-5672 | 5446-5773 |

The half-chunk pipeline is bit-exact against group0 but 15-20% slower; it
stays off.

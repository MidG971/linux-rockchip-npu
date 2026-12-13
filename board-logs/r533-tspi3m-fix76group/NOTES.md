# r533 (TSPI 3M, RK3576): the guard for the 0.6B multi-chunk bug (charsiu wf/fix76group 033f8f7)

Qwen3-0.6B Q8_0 with its int8 mix. def = the guard (no batched group call
when the model has an int8 device); group0 = CHARSIU_NPU_BATCH_GROUP=0;
mixalt = refuse only groups on the int8 device; mixon = the old behaviour.

| arm | ppl 320 | ppl 1000 | p520 text | p1500 text | p520 prompt | p1500 prompt |
|---|---|---|---|---|---|---|
| def | 36.4403 | 38.9231 | 6499fa70 | 112f9ec3 | 2658-2675 ms | 8816-8923 ms |
| group0 | 36.4403 | 38.9231 | 6499fa70 | 112f9ec3 | 2623-2735 | 8741-8826 |
| mixalt | 36.4403 | 38.9231 | 6499fa70 | 112f9ec3 | 2431-2489 | 8178-8181 |
| mixon (old) | 1766.78 | 1312.80 | 9a82a07c | 87eda9ca | 2308-2350 | 7929-7961 |

- The fault is in the int8 device's own batched group call: refusing only
  that (mixalt) is correct everywhere and 7% faster than the guard.
- def chat_quality 29/30 (1 MISS, a sampled reply still thinking).
- Qwen3-1.7B (no int8 device) keeps the group call: ppl 21.1789 == group0.

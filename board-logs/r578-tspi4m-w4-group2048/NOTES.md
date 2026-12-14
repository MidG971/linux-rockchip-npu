# r578: W4 scale group 2048 on Qwen3-4B (TaishanPi 4M), not usable as is

Same boot as r576/r577. Group, KMAX and CHARSIU_NPU3588_KSLICE all 2048
(KMAX alone leaves every int4 tensor on the CPU: "an int4 scale group that
is not the K slice"). No step table exists for 2048, so both speed arms ran
without aclip.

| | prompt 512 | decode 64 | device time |
|---|---:|---:|---:|
| group 2048 | 4332 ms | 10.21 tok/s | 7559 ms |
| group 1024 | 4330 ms | 9.67 tok/s | 9053 ms |

1247 channels fail int16 certification at 2048 and are recomputed on the
CPU every row.

WikiText-2, 32 x 512, --batch:

| arm | ppl | fnv64 |
|---|---:|---|
| 1024 with aclip (the shipped table) | 12.6236 | 41c07269a2989b5e |
| 1024 plain steps | 15.9556 | d5c418eef7a610e2 |
| 2048 plain steps | 16492.18 | 8119d3332059abb1 |

The 2048 batched path is broken (a ppl of 16492 is not a quantisation
loss), and its decode text degrades into a loop where 1024's stays on
topic. Decode is 5.6% faster but nothing about its output can be trusted
until the batched path is found; the prompt does not move. The aclip
table is worth 26% of ppl at 1024 on this model.

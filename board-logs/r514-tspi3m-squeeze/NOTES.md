# r514 (TSPI 3M, RK3576): weight cache and cheaper int8 mixes (wf/port3576 dd26f3a)

## A. Weight cache (CHARSIU_WCACHE=1), exact

Text hash identical across off / cold / warm on both models.

| | off (rep2) | cold (writing) | warm (reading) |
|---|---|---|---|
| 0.6B staging | 4.8-6.4 s | 4.8 s | 3.1-3.4 s (quantise 1864 -> 186 ms) |
| 1.7B staging | 12.1-14.4 s | 12.9-15.1 s | 7.0-7.7 s (quantise 6923 -> 1837 ms) |

Cache files: 0.6B 357 MB, 1.7B 870 MB. What is left after the cache is
"pack and upload": 0.6B 2.9 s (624 buffer objects 0.25 s, packing 0.8 s,
weight copy 0.3 s), 1.7B 5.1 s (1626 BOs 0.87 s, packing 2.9 s, copy 1.1 s):
the packed form is not what the cache stores.

## B. Qwen3-0.6B int8 mixes (text-changing), 128-token decode x2, ppl over 255, chat_quality 30

| mix | decode tok/s | ppl | chat |
|---|---|---|---|
| def 0-6:ffn_down,14-27:attn | 27.53, 28.15 | 34.61 | 29/30 |
| none (all int4) | 31.04, 31.54 | 38.74 | 26/30 FAIL (4 MISS) |
| kv 0-6:ffn_down,14-27:attn_k+v | 26.08, 26.17 | 36.31 | 27/30 FAIL |
| down 0-6:ffn_down | 30.45, 30.66 | 37.00 | 28/30 |
| half 0-6:ffn_down,21-27:attn | 29.09, 29.35 | 37.19 | 29/30 |

No cheaper mix keeps the default's ppl: "half" chats the same at +5% decode
but ppl +7.4%; "down" +9% decode, ppl +6.9%, chat 28/30. The default stays.

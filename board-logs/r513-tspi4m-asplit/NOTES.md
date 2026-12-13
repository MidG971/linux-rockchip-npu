# r513 (TSPI 4M, RK3588): the reworked outlier split (wf/smollm2 953c48a: T 32, vector float half, off for the validated Qwen3)

tests/board_asplit.sh, ~520-token prompt, -n 64, ASPLIT=0 / default / =1
interleaved x2, then chat_quality 30 at the default.

| model | prompt ms (0 / default / 1) | decode tok/s (0 / default / 1) | chat (default) |
|---|---|---|---|
| SmolLM2-1.7B Q4_0 | 3375, 3068 / 3664, 3271 / 3317, 2968 | 8.59, 8.70 / 8.61, 8.71 / 8.63, 8.60 | 30/30 PASS |
| Qwen3-0.6B Q8_0 | 1810, 1731 / 1790, 1906 / 1994, 1621 | 14.06, 14.11 / 14.02, 14.10 / 13.99, 13.96 | 29/30 PASS |
| Qwen3-1.7B Q8_0 | 3279, 3964 / 4963, 3914 / 5142, 4529 | 10.11, 10.14 / 10.08, 10.08 / 10.03, 10.07 | 30/30 PASS |
| Phi-3.5-mini Q4_0 | 108089, 91364 / 89786, 91196 / 91431, 90834 | 4.15, 4.17 / 4.15, 4.14 / 4.13, 4.13 | 30/30 PASS |

- The split's decode cost is gone (all arms within 1%); prompts are within
  this run's noise. SmolLM2 chats 30/30 with it; the Qwen pair print
  "outlier split off ... (validated without it)" at the default.
- Phi-3.5 chats 30/30: the <|end|> end-of-turn fix (8feb9a2).
- Absolute rates in this script are not comparable with other runs (its
  own env/config); compare arms only. Phi-3.5's 558-token prompt takes 90 s
  under the memory plan: an open item.

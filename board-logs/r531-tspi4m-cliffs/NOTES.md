# r531 (TSPI 4M, RK3588): user-model cliffs fixed (charsiu wf/cliffs 5bf449c vs dev 0777043)

A = dev, B = wf/cliffs: 4-bit gguf files with no published step table run
int4 (W4A8) with steps from the model's own calibration and eight bits on
layers 0-1 (int8 before); with no -c, the context drops to what keeps every
weight on the NPU. ~530-token prompt, greedy, 2 reps, then CPU-only, then
chat_quality 5 greedy for both arms.

| model | prompt ms A -> B | decode tok/s A -> B | CPU decode | chat A / B |
|---|---|---|---|---|
| gemma-3-1b Q4_0 | 1245 -> 1260 | 21.12 -> 28.35 (1.34x) | - | 5/5 / 5/5 |
| SmolLM2-1.7B Q4_0 | 2240 -> 2398 | 14.14 -> 20.58 (1.46x) | 13.14 | 5/5 / 5/5 |
| Phi-3.5-mini Q4_0 | 65969 -> 4567 (14.4x) | 6.52 -> 9.83 (1.51x) | 6.57 | 5/5 / 5/5 |
| Qwen3-0.6B Q8_0 (control) | 1078 -> 1078 | 39.55 -> 39.63 | 28.64 | 5/5 / 5/5, same text |
| Llama-3.2-1B Q8_0 (control) | 1226 -> 1232 | 20.74 -> 20.82 | 15.97 | 5/5 / 5/5, same text |

- Phi's A arm ran on the CPU (no -c: context 4096 did not fit the NPU);
  B8 (context fix only, int8) prompt 5530 ms, decode 6.44.
- One-time calibration on first load: SmolLM2 259 s, Phi 579 s, then cached.
- No timeout; controls bit-identical.

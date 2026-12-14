# r572: RK3588 Qwen3-0.6B, charsiu on the NPU against llama.cpp on the CPU (TaishanPi 4M)

One boot, governor performance, NPU 1 GHz (~/r438/rocket.ko, devfreq pinned),
no fan. charsiu dev (v0.2.0-335), r491 protocol: -t 4, --spec 0, the first 540
bytes of long.txt (127 tokens), -n 128, CHARSIU_NO_WCACHE=1. Model
Qwen3-0.6B Q8_0 (sha 361cc681), W4A8 with its step table (aclip 4b7ef7c9).
llama.cpp: llama-bench (the r445 build) pp128/tg128, -t 4, taskset cpu4-7.

| | prompt (127-128 tok) | decode tok/s |
|---|---:|---:|
| llama.cpp Q4_0, 4 x A76 | 306.5 tok/s (418 ms) | **53.9** |
| llama.cpp Q8_0, 4 x A76 | 252.6 tok/s (507 ms) | 31.4 |
| charsiu W4A8, NPU IRQs anywhere | 221-228 ms | 34.1-34.4 |
| charsiu W4A8, NPU IRQs on cpu7 | **212-218 ms** | 41.0-41.1 |
| charsiu w8a8, NPU IRQs anywhere | 221-228 ms | 27.5-27.8 |
| charsiu w8a8, NPU IRQs on cpu7 | 225-228 ms | 31.2-31.3 |

- **llama.cpp's Q4_0 decodes 1.31x faster than charsiu's best arm (53.9
  against 41.0).** charsiu reads the 127-token prompt about 2x faster
  (~215 ms against 418) and uses the NPU, not the four big cores.
- Pinning the three NPU interrupts to one A76 (cpu7) is worth +20% decode
  (W4A8) and +13% (w8a8). Nothing in charsiu sets it; r486/r491 ran with it
  set earlier in that boot.
- README's 0.6B W4A8 decode 44.8-46.9 (r486, r491) is not reproduced today:
  r486's own binary on the same model and step table reads 33 tok/s with the
  interrupts anywhere and 38 with them on cpu7, and dev is equal or a little
  faster than it (ab.txt), so the gap is this boot, not the code. r491's
  46.9 also used wf/r88-floor (EARLY_DONE etc.), which is not merged.

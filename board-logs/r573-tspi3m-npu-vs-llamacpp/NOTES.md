# r573: RK3576 Qwen3-0.6B, charsiu on the NPU against llama.cpp on the CPU (TaishanPi 3M)

One boot, governor performance, mainline rocket (v19 kernel). charsiu dev deb
0.2.0.318, CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1
CHARSIU_NPU_W4V=1, Qwen3-0.6B Q8_0 with its step table beside it, -t 4,
--spec 0, the first 540 bytes of long.txt (127 tokens), -n 128.
llama.cpp b13171, the project's own ubuntu-arm64 build (its armv8.0 CPU
variant), llama-bench pp128/tg128, -t 4, taskset cpu4-7 (the four A72).
The r445 llama-bench built for the A76 dies with SIGILL here.

| | prompt | decode tok/s |
|---|---:|---:|
| charsiu, NPU interrupts anywhere | 557-560 ms (127 tok) | 26.05-26.46 |
| charsiu, NPU interrupts on cpu7 | 565-573 ms | 25.78-26.53 |
| llama.cpp Q4_0 | 83.9 tok/s (1.53 s for 128) | 19.52 |
| llama.cpp Q8_0 | 65.7 tok/s (1.95 s for 128) | 10.38 |

charsiu decodes 1.36x llama.cpp's Q4_0 and reads the prompt 2.7x faster;
pinning the interrupts does nothing on the RK3576 (it is +20% on the RK3588,
r572). Same text in all six charsiu runs. (Without CHARSIU_NPU=1,
charsiu_run alone stays on the CPU: 10.5 tok/s, 8 s prompt.)

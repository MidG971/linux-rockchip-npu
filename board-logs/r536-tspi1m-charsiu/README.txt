r536: charsiu on the TaishanPi 1M (RK3566, 4x Cortex-A55, 2 GB), 2026-12-13

Kernel: mainline rocket plus the local RK356x fixes (PC_DATA_AMOUNT scale 1,
no 1 GHz kick at probe, chained submit, hard-IRQ completion). NPU OPP overlay
200-700 MHz; devfreq min_freq pinned to 700 MHz for every NPU arm. CPU governor
performance on all four cores. Model: Qwen3-0.6B-Q8_0.gguf (ggml-org, sha256
361cc681...). charsiu branch wf/rk356x (3af3116, 3fa4827, 6e6abfb).

One file per arm:
  cpu.txt            CHARSIU_NPU=0, before and after the A55 SDOT row fix
  npu.txt            CHARSIU_NPU=1 (fp16 prompt matmuls on the NPU, decode on the CPU)
  npu-cache.txt      CHARSIU_NPU=1 CHARSIU_NPU356X_CACHE=1 (fp16 weight packs kept on the device)
  kernels-int8.txt   rk3588_gemm_test --rk356x (int8 in, int8 out): 18/18 exact
  kernels-fp16.txt   rk3588_gemm_test --rk356x --f16, plus npu356x_check on real tensors
  kernels-int32.txt  int8 in, int32 out: refused (only channels 0-7 of each 16 written)

The headline comparison is the same-boot three-arm run (cpu.txt, npu.txt,
npu-cache.txt section "same-boot comparison"): one invocation, the three arms back
to back, 141-token prompt, 64 generated tokens, --repeat 2, 0 timeouts, 38 -> 53 C.

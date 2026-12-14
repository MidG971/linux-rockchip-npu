# r574: RK3588 deep idle and the NPU interrupt rule (TaishanPi 4M)

Same boot as r572 (governor performance, NPU 1 GHz), Qwen3-0.6B W4A8,
r491 protocol. cross.txt: the dev binary with /dev/cpu_dma_latency held at 0
by another process, crossed with the NPU interrupts roaming or on cpu7:

| | idle allowed | idle held |
|---|---:|---:|
| interrupts anywhere | 33.9-34.5 | 36.0 |
| interrupts on cpu7 | 41.0-41.1 | 41.7 |

The RK3588 path never took the PM QoS hold the RK3576 path takes (npudev.c
qos_hold); charsiu wf/hold88 adds it (qos_take in npu3588.c). With that build
and the interrupts on cpu7: 42.0-42.1 tok/s, CHARSIU_NPU_IDLE=1 (the control)
41.6-41.7, same text. etc/udev/63-charsiu-npu-irq.rules puts the interrupts on
cpu7 when rocket binds; checked by reloading rocket: 0-7 before, 7 after.

What is left of the gap to r486's 44.8 (same model file and step table) is
not explained; the board ran 7-8 C warmer than that day and has no fan.

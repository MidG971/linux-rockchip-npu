# r584-r585: the TaishanPi 4M "boot-to-boot" gap is the rocket module

r584 (bootrun.sh, boot2boot.txt): three boots, each measured the same way
(Qwen3-4B W4A8 decode, the same with the NPU alone reading weights, and
llama-bench Qwen3-0.6B Q4_0 tg128 on the A76 as a CPU-only arm), rocket
r438, NPU 1 GHz, governor performance, NPU interrupts on cpu7:

| boot | uptime | 4B decode | 4B, CPU share 0 | llama.cpp tg128 |
|---|---|---:|---:|---:|
| b0 | 1.7 h | 10.04-10.11 | 10.09-10.13 | 53.1-53.5 |
| b1 | fresh | 9.89-10.05 | 9.91-9.95 | 52.2-52.6 |
| b2 | fresh | 9.90-10.04 | 9.88-9.96 | 52.4-52.6 |

The boots differ by 1-2%, NPU and CPU arms together. Nothing like the 7-15%
between r486/r491 and r572.

r585 (modab.sh, one boot, r572's protocol and binary: Qwen3-0.6B Q8_0 W4A8,
540 bytes of long.txt, -n 128, --spec 0), rocket modules interleaved twice:

| rocket | 0.6B decode |
|---|---:|
| r438 (Igor's DVFS only) | 40.45-40.82 tok/s |
| armbian/build#11860 build (adds Midgy BALON's "keep the IOMMU domain attached across jobs") | 46.16-46.52 tok/s |

+14%: r438 reproduces r572's 41.0, the #11860 build r486's 44.8-46.9. The
gap was never the boot: r486 ran on a rocket with the IOMMU kept attached
(r447 measured that patch at +8% on 0.6B), r572 on r438 without it. On
Qwen3-4B (modab4b.sh) the same switch is +2% (9.74-9.97 against
10.05-10.22): a 4B token spends more of its time reading weights.

The 4M now loads the #11860 build's rocket.ko by hand instead of r438.

# r529 (TaishanPi 1M, RK3566): NPU DVFS 200-900 MHz under rocket, MobileNetV1 correct at every rate

Overlay lckfb-tspi-1m-npu-rocket-opp (rk356x-npu-fix 21a258e7f): the vendor
rk3568 NPU OPP table (rockchip-linux develop-5.10 rk3568.dtsi, L0 voltages,
no per-chip binning, 1 GHz left out as the vendor does) + npu-supply = vdd_npu.
Igor's rocket devfreq works on the RK3568 unchanged. One reboot to apply;
rates stepped at runtime through devfreq sysfs, rocket loaded by hand
(blacklist kept). 50 inferences a step, grace_hopper top-1 653 and top-5
equal to the CPU at every rate, outputs within 2 LSB.

| rate | MobileNetV1 | vdd_npu | temps | source |
|---|---|---|---|---|
| 200 MHz | 20.0 ms | 850 mV | 61.7 / 57.8 C | GPLL |
| 400 MHz | 12.3 ms | 850 mV | 63.3 / 58.3 C | GPLL |
| 600 MHz | 9.5 ms | 850 mV | 62.8 / 58.3 C | PVTPLL |
| 700 MHz | 9.3 ms | 875 mV | 62.8 / 58.3 C | PVTPLL |
| 800 MHz | 9.1 ms (500-run soak 9.3) | 925 mV | 66.3 / 60.6 C | PVTPLL |
| 900 MHz | 9.1 ms (500-run soak 9.0) | 975 mV | 64.4 / 60.0 C | PVTPLL |

- Free devfreq governor 200-900: 200 inferences correct over 15 rate
  changes; idles back to 200 MHz / 850 mV; rmmod clean.
- No timeout, oops, SError or IOMMU warning; max 66 C.
- Flat above 600 MHz: the largest pointwise layer alone takes 1.2 ms at every
  rate 400-900 (suspect DDR on its 1 MiB of weights, not measured); TF-A uses
  the same PVTPLL ring setting at 800 and 900 (only the voltage differs).
- MobileNetV1 on the CPU (LiteRT XNNPACK): 110 ms -> NPU 9.0-9.5 ms (12x).

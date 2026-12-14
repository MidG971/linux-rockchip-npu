# r586: the kernel-preview-1 release debs on the TaishanPi 1M, 4M and 3M

The draft release kernel-preview-1 (charsiu) holds linux-image and
linux-dtb 7.3.8 built by the fork CI from Armbian main plus
armbian/build#11860 (release-SHA256SUMS). It was not byte-identical to the
r579/r583 builds, so this round installs exactly those two debs, the way
the README tells a user to, and reruns r579's checks.

TaishanPi 1M (RK3566): dpkg -i both debs over the r579 kernel, `npu`
appended to overlays= (the deb's lckfb-tspi-1m-npu.dtbo), the test
user_overlays line and the rocket blacklist removed, one reboot. The
running vmlinuz is the deb's (sha256 a4cd50e7...); rocket loads by itself,
/dev/accel/accel0, devfreq 200-700 MHz. Tests use the deb's rocket.ko
(3ff647b1...).

| test | result |
|---|---|
| vendor rk3566 1x1 conv | PASS |
| the same, --repeat 200 | 200/200 PASS |
| runtime PM, domain off before each job | 20/20 PASS, off 20/20 |
| MobileNetV1 int8 via Teflon, 50 runs | top-5 = CPU, max diff 2, 6.5 ms avg |
| devfreq pinned 200/297/400/600/700/200 MHz, 30 runs each | top-1 653 at every rate; 17.3/12.0/9.6/6.5/6.2/17.3 ms; vdd_npu 850 mV, 875 at 700 |
| charsiu_classify (vision-1) V1, --npu-anyway --compare | 653 = CPU, 999/1001 equal, largest diff 2 |

No timeout, fault or WARN in dmesg.

TaishanPi 4M (RK3588): the same two debs; fdtfile back to the deb's
rk3588-lckfb-tspi-4m.dtb (its NPU OPP table reaches 1 GHz; the test
-dvfs.dtb is gone), the rocket blacklist removed, one reboot. rocket loads
by itself with devfreq 200 MHz-1 GHz; pinned at 1 GHz for the runs.

| | r579 (PR rocket.ko) | kernel-preview-1 |
|---|---|---|
| Qwen3-4B W4A8 p512 -n 16 text | 284c9bbe09ae | 284c9bbe09ae (2 runs) |
| 4B prompt 512 tok | 4725/4284 ms | 4089/4252 ms |
| Qwen3-0.6B w8a8 -n 64 text | 8ff92ea7d60c | 8ff92ea7d60c (2 runs) |
| 0.6B decode | 24.2 tok/s | 24.24/24.35 tok/s |

No NPU or IOMMU message in dmesg. The first 0.6B pair ran without
CHARSIU_NPU=1 and so on the CPU (another text, 22753ac58b92): r579's
regr4m.sh had the same omission, now fixed there.

TaishanPi 3M (RK3576), later the same day: r579's regr3m.sh on the PR
kernel it ran (one boot, governor performance), then the two debs (no
armbianEnv change, stock rk3576-lckfb-tspi-3m.dtb), one reboot, the same:

| | PR kernel (r579 build) | kernel-preview-1 |
|---|---|---|
| Qwen3-0.6B text | a65a09a61a35 (2 runs) | a65a09a61a35 (2 runs) |
| decode, 128 tokens | 26.97, 27.42 tok/s | 26.94, 27.21 tok/s |
| MobileNet V1 | 653 = CPU, largest diff 9, 4.2 ms | 653 = CPU, largest diff 9, 4.3 ms |
| MobileNet V2 | 653 = CPU, largest diff 3, 5.5 ms | 653 = CPU, largest diff 3, 5.3 ms |

No NPU or IOMMU message in dmesg (3m.txt).

r587, same boot of the 4M: the deb's own rocket.ko against rocket-pr2.ko
(the #11860 build r585 measured), r585's protocol (Qwen3-0.6B Q8_0 W4A8,
540 bytes of long.txt, -n 128), interleaved twice, three runs each
(r587-modab.sh, r587.txt): preview 46.34-46.90 tok/s, pr2 46.43-46.55. A
user installing these debs gets r585's 46 tok/s, not the 40.6 of the r438
module. r587.txt's text hashes include charsiu_run's timing line and so
differ run to run; with that line stripped, the preview module prints
aefbef7a0bd3, the same as pr2's last run.

# r579: regression of the Armbian RK356x NPU PR kernel (TaishanPi 1M and 4M)

gahingwoo/build branch rk356x-npu-pr d451e5dfe (armbian main + Midgy
BALON's RK3568 rocket RFC v4, the PC_DATA_AMOUNT and probe-kick fixes,
the submit error and the rate-between-jobs changes, overlay
lckfb-tspi-1m-npu), built by the fork CI at v7.3.8 (run 49237690982) so
that its rocket.ko loads on the boards' running 7.3.8 kernels.
ci-SHA256SUMS lists the artifacts.

TaishanPi 1M (RK3566): the PR's lckfb-tspi-1m-npu.dtbo and
rk3566-lckfb-tspi.dtb decompile identical to what the board boots, so
only rocket.ko changed (insmod, no reboot).

| test | result |
|---|---|
| vendor rk3566 1x1 conv | PASS |
| the same, --repeat 200 | 200/200 PASS, nothing in dmesg |
| runtime PM, domain off before each job | 20/20 PASS, off 20/20 |
| MobileNetV1 int8 via Teflon, 50 runs, governor | top-5 = CPU, max diff 2, 7.0 ms avg (the harness's CPU arm 109.6 ms is not a fair CPU: see r580) |
| devfreq pinned 200/297/400/600/700/200 MHz, 30 runs each | top-1 653 at every rate; 17.3/12.1/9.6/6.8/6.6/17.3 ms; vdd_npu 850 mV, 875 at 700 |

TaishanPi 4M (RK3588), interleaved r438 / PR / r438, NPU 1 GHz, IRQs on
cpu7 (the 63 rule reapplied on bind): Qwen3-4B W4A8 p512 -n 16 prints
284c9bbe09ae with both modules, the same as r576; Qwen3-0.6B w8a8 -n 64
prints 8ff92ea7d60c with both. 4B prompt: PR 5691/4506 and 4725/4284 ms
(the first run after each insmod is the slow one), r438 4299/4103 and
4187/4344. 0.6B decode: PR 24.2, r438 22.9 tok/s. No failures, no
timeouts.

TaishanPi 3M (RK3576): the PR's linux-image and linux-dtb installed over
the board's 7.3.5 v19 kernel (/boot and its modules backed up), one reboot.
Before and after, same prompt, charsiu dev deb, Qwen3-0.6B on the NPU
(r573's environment), and MobileNet V1/V2 through the vision-1 runtime
(libteflon-rk3576 8796bbdf):

| | 7.3.5 (v19) | PR kernel 7.3.8 |
|---|---|---|
| Qwen3-0.6B text | a65a09a61a35 | a65a09a61a35 (4 runs) |
| decode, 128 tokens | 28.19, 28.22 tok/s | 27.24-27.82 tok/s (governor ondemand after the reboot) |
| MobileNet V1 | 653 = CPU, largest diff 9, 5.0 ms | 653 = CPU, largest diff 9, 4.7-5.5 ms |
| MobileNet V2 | 653 = CPU, largest diff 3, 7.0 ms | 653 = CPU, largest diff 3, 5.5-7.1 ms |

No NPU, IOMMU or timeout message in dmesg. (The vision kit's older
libteflon gives V2 top-1 825 on the old kernel too: a stale debug build,
not the kernel.)

r583, after CodeRabbit's review of armbian/build#11860 (two findings, both
right): rocket-rk356x-11 now aborts a system suspend whose rate change gets
-EBUSY (the holds stay, pm_runtime_force_suspend is not reached) and the
devfreq teardown keeps the cores held in that case; new rocket-rk356x-12
gives the NPU MMU the "rockchip,rk3568-iommu" compatible (v2 ops, 40-bit
DMA) instead of the generic v1 one, which mis-maps pages above 4 GiB on
the 8 GiB ROCK 3B. Fork CI run 49254109043. TaishanPi 1M with its
rocket.ko: conv 200/200, runtime PM 20/20, MobileNetV1 top-5 = CPU (6.7 ms
avg), correct at 200/700/400 MHz, no new dmesg message. TaishanPi 4M:
Qwen3-4B 284c9bbe09ae and Qwen3-0.6B 8ff92ea7d60c, as before. The suspend
abort path itself was not triggered on a board.

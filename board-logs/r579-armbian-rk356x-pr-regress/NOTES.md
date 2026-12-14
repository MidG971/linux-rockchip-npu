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
| MobileNetV1 int8 via Teflon, 50 runs, governor | top-5 = CPU, max diff 2, 7.0 ms avg vs CPU 109.6 |
| devfreq pinned 200/297/400/600/700/200 MHz, 30 runs each | top-1 653 at every rate; 17.3/12.1/9.6/6.8/6.6/17.3 ms; vdd_npu 850 mV, 875 at 700 |

TaishanPi 4M (RK3588), interleaved r438 / PR / r438, NPU 1 GHz, IRQs on
cpu7 (the 63 rule reapplied on bind): Qwen3-4B W4A8 p512 -n 16 prints
284c9bbe09ae with both modules, the same as r576; Qwen3-0.6B w8a8 -n 64
prints 8ff92ea7d60c with both. 4B prompt: PR 5691/4506 and 4725/4284 ms
(the first run after each insmod is the slow one), r438 4299/4103 and
4187/4344. 0.6B decode: PR 24.2, r438 22.9 tok/s. No failures, no
timeouts.

Not tested: RK3576. The TaishanPi 3M runs 7.3.5, so this rocket.ko does
not load there; a test needs the PR kernel installed and a reboot.

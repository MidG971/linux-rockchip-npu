# r570-r571: the RK3576 element-wise add, captured and then right (TaishanPi 3M)

r570, capture: the 3M booted once with a DT overlay that disables rocket's two
cores and adds the vendor rknpu node (vendor-capture/ew/capture-3m), rocket
blacklisted, Kiln's rknpu 0.9.8 built in CI against this kernel and loaded by
hand, librknnrt 2.3.2 running the toolkit-compiled add/noadd graphs under
Kiln's LD_PRELOAD capture shim. Then the overlay and blacklist were removed
and the board rebooted to rocket.

The vendor's element-wise task writes one address the offline stream could not
show: RDMA 0x5024 (with 0x501c = 0x1a) points at a 64-byte record holding
-z_main as int32 at +0 and +16 and 0x4000 as int16 at +32. That is the main
operand's zero point and the 2^14 its conversion assumes. Rounds 554-560 left
0x5024 at zero, so the main operand was multiplied by zero.

r571, Mesa rk3576-dwtail with that record (built in gahingwoo/mesa-rk3576 CI):
ops 5..9 fit 0.9290 a + 0.6382 b - 69.29 (expected 0.9290, 0.6383, -69.30),
69672 of 75264 equal against 69673 with the add on the CPU. Full graphs,
grace_hopper.jpg (full.txt), governor performance:

| | MobileNet V2 top-1 | score | largest diff | ms | ops on NPU |
|---|---|---:|---:|---:|---|
| CPU | 653 | 91.3% | | 14.8 | |
| NPU, adds on CPU | 653 | 90.2% | 5 | 8.7 | 53 of 65 |
| NPU, adds on NPU | **653** | 90.9% | **3** | **6.4** | 63 of 65 |

MobileNet V1 unchanged (653, largest 9). ADD now runs on the NPU by default
on the RK3576; ROCKET_RK3576_ADD=0 is the control.

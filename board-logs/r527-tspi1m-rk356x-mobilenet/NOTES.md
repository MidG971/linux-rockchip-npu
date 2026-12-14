# r527 (TaishanPi 1M, RK3566): MobileNetV1 int8 on the NPU through mainline rocket + Mesa Teflon

Kernel: gahingwoo/build fork branch rk356x-npu-1m, CI run 49065266284
(the 1M's own screen branch + Igor's DVFS + Midgy's 7 + TEST ONLY), with a
rocket.ko built from Midgy's series plus two commits:
the RK3568 PC_DATA_AMOUNT scale 1
(7c5b30699) and no probe-time 1 GHz SCMI kick (36743e049). No module
parameters. Userspace: Mesa branch rk356x-teflon
(github.com/gahingwoo/mesa-rk3576, 12 commits on the CMAC work) + LiteRT 2.4.1 teflon delegate.

- Vendor rk3566 1x1 conv, no knobs: PASS 0.3 ms; 200/200; runtime PM loop
  (NPU domain off before every job) 20/20.
- MobileNetV1 int8 on grace_hopper: NPU top-1 653, top-5 [653, 907, 466,
  458, 668], identical to the CPU; 1001 outputs within 2 LSB (99.7% exact).
  20.0 ms an inference (avg of 20, NPU at 200 MHz) vs 110 ms on the CPU
  (LiteRT XNNPACK defaults). All 28 conv/dw/FC layers pass alone within 1 LSB.
  (2026-12-14, r580: that 110 ms is infer_rk.py's CPU arm. TensorFlow Lite
  through charsiu_classify takes 18.1 ms on the four A55; compare with that.)
- No timeouts, oops or IOMMU warnings.

What was wrong, in order found:
- kernel: PC_DATA_AMOUNT counts single entries on RK356x (RFC v4: 2), so the
  PC fetched half the stream (r525).
- Mesa: CMAC enable (0x81 mask 0x1f, 0x2004/0x200c); FEATURE_GRAINS
  (16/out_w + 1) * stride + kernel_h; BS_CFG, BS_OW_OP sign extension, the
  0x5024 bias fetch length in 8-byte units; feature surfaces 8 channels on
  RK356x (not 16) and padded to 4 pixels with 32-byte stride units; weight
  atoms of 16 kernels (not 32); output channels padded to 16 (32 made the DPU
  wait for kernels never produced: the timeouts); no accumulator truncation
  on RK356x; row-split offsets width*8; depthwise weights in 32-channel
  groups, output channels padded to 16 (no doubling to 64), CMAC 0x200c = 3
  and DPU_RDMA FEATURE_MODE_CFG 0x4006 for depthwise.

Midgy's series and Mesa upstream are other people's trees: nothing was sent.

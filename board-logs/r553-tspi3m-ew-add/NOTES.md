# r553-r560: the RK3576 element-wise add as its own task (TaishanPi 3M)

Mesa rk3576-dwtail now lowers an ADD on the RK3576 to its own DPU and
RDMA-only task, every word as rknn-toolkit2 emits it (vendor-capture/ew), with
shape, addresses and the two conversions filled in. Test: MobileNet V2 ops
5..9 from the CPU's op 4 output; the add's two inputs dumped separately
(op 8's output a, op 5's output b) and the NPU's sum fitted on the desk as
o = alpha a + beta b + gamma. Expected alpha 0.929, beta 0.638.

- r553: the task runs, no hang, and fits exactly as -0.2904 b + 160.55: the
  element-wise scale is a SIGNED 16-bit field (45025 read as -20511), and the
  main operand is absent.
- r554 (main address also written to 0x5020-0x5030, 0x4010, 0x4014,
  0x5048, 0x504c) and r556 (0x5064, 0x506c, 0x5078, 0x507c and the DPU's
  zero words): with the scale kept in 15 bits, every clean arm fits
  0.0001 a + 0.6378 b + 50.09, residual 0.53. The element-wise operand and
  its offset are right to the third decimal; the main operand never arrives.
- r555/r558/r560: mode words one at a time (0x5044 flying bit, bit 3,
  bit 30; 0x400c; BS/BN words; 0x501c; line and surface notch). Clearing the
  RDMA flying bit disturbs channels 16-23 of the element-wise read but brings
  no main operand; nothing else moves it.
- r557: main at unit scale with the other operand brought to it (and the
  vendor's 2^14 form, ROCKET_EW_MAIN_SHIFT=14): same fit, main absent.
- r559: the unit OP_EN value only needs bit 0.
- ROCKET_EW_SWAP=1 (roles exchanged) fits 0.9305 a + 0.0002 b: whichever
  tensor is the element-wise operand is read right, whichever is main is not.

So the element-wise half is solved and the main read is the open question.
The task is now behind ROCKET_RK3576_ADD=1; by default the add stays on the
CPU, which is r552's correct MobileNet V2 (8.8 ms against the CPU's 14.8; with
the add on the NPU the graph would take 6.5 ms).

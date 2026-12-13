# r552: MobileNet V2 runs right on the RK3576 NPU (TaishanPi 3M, v19 kernel)

Runtime: mesa rk3576-dwtail (gahingwoo/mesa-rk3576, built in that repo's CI),
grace_hopper.jpg, against TFLite on the CPU.

| arm | top-1 | largest diff of 1001 | top-1 score |
|---|---|---:|---:|
| CPU | 653 | - | 91.3% |
| default | **653** | **5** | 90.2% |
| ROCKET_ICPAD_SUM_ALWAYS=1 (pad term on NPU-written inputs) | 653 | 50 | 64.4% |
| ROCKET_DW_TAIL_ALIGN=64 (old depthwise tail) | 921 | 125 | |
| ROCKET_NO_LIFT=1 | 641 | 116 | |
| ROCKET_RK3576_ADD=1 (add on the NPU, never programmed) | 907 | 124 | |

Every fix is load-bearing: each control alone breaks the answer. MobileNet V1
is 653 with largest difference 9 in every arm, as before.

Time per picture, governor performance, 20 runs, three alternations:
CPU (4 threads) 14.7-14.9 ms, NPU 8.9 ms (53 of 65 operations on the NPU, the
10 adds and the last two ops on the CPU).

What changed (r548-r551): the depthwise last channel group laid out at 16
channels instead of a full 64; the input CBUF budget at 4.5 banks; the 1x1 pad
term applied only to converter-written inputs; ADD declined on the RK3576
because its element-wise stage is never programmed. Next: program the RK3576
element-wise stage so the adds stay on the NPU.

# r561-r567: the RK3576 add fused into an identity 1x1 conv (TaishanPi 3M)

Same test as r553 (MobileNet V2 ops 5..9, the add's output fitted on the desk
as o = alpha a + beta b + gamma against its two dumped inputs; expected
0.929 a + 0.638 b). Mesa rk3576-dwtail, ROCKET_RK3576_ADD=1.

- r561, standalone task, RDMA COMB_USE (0x5044 bits 8-10) 1-7, the field
  the open RK3588 notes name for eltwise: every value but 2 times out, 2 is
  scrambled. Not the missing main read.
- r562-r563, the add lowered to an identity 1x1 conv (weights the identity
  at scale 1, zero bias) with the element-wise stage in the conv's DPU:
  the identity conv alone (EW bypassed) fits 0.9296 a + 6.45, residual 0.56,
  which is right. With the vendor's element-wise word 0x8002c0c0 the job
  times out, with or without the ERDMA enabled.
- r564-r566, EW_CFG and RDMA mode words crossed: bit 0 or bit 8 set bypasses
  the stage (identity output, no hang); bits 14/15 set time out; bit 28
  (DATA_MODE, as in Mesa's RK3588 fused add, 0x904202c0) completes but every
  output is 255; 0x810240c0 with 0x5044=0x40000014 completes, 4.5% within 1.
- r567, 0x904202c0 with the element-wise scale at 0 (0x4084=0) or 1/2^31:
  still all 255, and with the ERDMA disabled it times out. So in fused mode
  the ERDMA data flows with bit 28 set, but 0x4080/0x4084 do not act as they
  did in the standalone task and something else saturates the output.

The RK3576 EW_CFG fields do not follow the RK3588 map, and the fused stage
is not the vendor's (which runs the add as its own task). Default unchanged:
the add stays on the CPU.

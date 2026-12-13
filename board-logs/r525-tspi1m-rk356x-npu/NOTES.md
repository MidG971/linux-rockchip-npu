# r525 (TaishanPi 1M, RK3566): the RK356x rocket weight-fetch wall is the PC_DATA_AMOUNT scale

Board: TSPI 1M, 2 GiB, Armbian edge, kernel 7.3.8-edge-rockchip64 built in CI
from the gahingwoo/build fork branch rk356x-npu (run 49059056804: Armbian
rockchip64 7.3 + Igor's rocket DVFS + Midgy's 7 RK356x rocket patches + 2 TEST
ONLY commits; that build lacks CONFIG_BACKLIGHT_GP7101, so the DSI panel stays
dark: being rebuilt), overlay lckfb-tspi-1m-npu-rocket, rocket blacklisted and
insmod'ed by hand per ~/Desktop/rk3566-npu/BOARD-PLAN.md. vdd_npu 900 mV,
SoC 48-54 C. No oops, SError or IOMMU warning anywhere.

| arm | module | test | result |
|---|---|---|---|
| P0 | dump=1 | probe only | probes; "Rockchip NPU core 0 version: 0"; npu 198 MHz, aclk 12 MHz, hclk 3, pclk 2 |
| A0 | dump=7 (RFC v4 as posted, amount_scale=2) | vendor rk3566 task, constant data | FAIL: 524 ms timeout, nothing written, wt_rd=0, dt_rd=0x45 |
| A1 | dump=7 amount_scale=1 | same | PASS: 0.6 ms, 2048/2048 == 64; wt_rd=0x80, dt_rd=0x1a9, dt_wr=0x100, irq |
| A2 | +scale 1 | --tail mesa3588 (0x81 = 0x1d, no CMAC bit) | FAIL, written, wrong values (7f/80/fe/ff) |
| A3 | +scale 1 | --tail unit (per-unit op_en) | FAIL, written, wrong |
| A4 | +scale 1 | --tail unit5 (per-unit op_en incl. CMAC) | PASS |
| A5 | +scale 1 | --no-cmac (no 0x2004/0x200c writes) | FAIL, written, wrong (00/80) |
| A6 | +scale 1 | --tail-next 0xfff00000 --tail-amount 0x48 | PASS |
| A7 | +scale 1 | --no-guard | PASS |
| A8 | +scale 1 | vendor body + vendor weights, --bs-bypass --in 1 --shift 5 | 2048/2048 == 0x7f (127): what BOARD-PLAN predicts for this arm ("expect 127, alt 63"); the test's own expect line (1) does not model the vendor body |
| A9 | +scale 1 | --repeat 20 | 20/20 PASS |

- The wall Midgy reported since June (CNA never fetches weights) is the
  PC_DATA_AMOUNT scale: RK356x counts in single units (vendor amounts
  0x48/0x88), RFC v4 uses 2, so the PC fetches half the command stream and
  the units never get their op_en.
- Once the stream is whole, correct values also need CMAC enabled: the 0x81
  broadcast mask with the CMAC bit (0x1f, the vendor's; Mesa's RK3588 0x1d
  is wrong here) or per-unit op_en including CMAC, AND the CMAC body writes.
- Not done yet: the vendor oracle session (session 2), the module-knob arms
  A10-A12, and anything outward (Midgy's series is his).

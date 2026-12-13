# r549: MobileNet V2 depthwise tail group and the input CBUF budget (TaishanPi 3M)

r548's four bad ops, analysed per channel (dumped NPU output against the CPU):
depthwise op 4 (96 ch) is wrong in channels 64-95 only, ops 7 and 11 (144 ch)
in 128-143 only, op 14 (192 ch) nowhere. The depthwise weight buffer is groups
of 64 channels, and the last, partial group was padded to a full 64.

single_env.txt: Mesa's row-window knobs. The depthwise errors do not move with
the window size (ROCKET_ROWWIN=16 gives the same counts), and op 5 (1x1 over
56x56x96, 2352 CBUF entries, one task) is right only with the input budget
lowered (ROCKET_CBUF_ENTRIES=2304 or 2048). MobileNet V1 is unchanged at both.

dwtail.txt: mesa rk3576-dwtail built in CI (gahingwoo/mesa-rk3576), arms
ROCKET_DW_TAIL_ALIGN = 64 (old layout), 32, 16, each with and without
ROCKET_NO_LIFT:

| op | 64 | 32 | 16 |
|---|---|---|---|
| 4 (96 ch, s2) | 76.6%, 255 | 99.1%, 1 | 99.1%, 1 |
| 7 (144 ch) | 85.0%, 255 | 85.2%, 255 | 92.4%, 1 |
| 11 (144 ch, s2) | 90.0%, 255 | 90.0%, 234 | 98.7%, 1 |
| 14 (192 ch) | 97.6%, 1 | same | same |

So the last group is laid out at its channel count rounded to 16. Op 5 with the
4.5-bank budget is 99.99% within 1 with the output lift, 51% with
ROCKET_NO_LIFT. The whole V2 still answers wrong (top-1 907 against 653).

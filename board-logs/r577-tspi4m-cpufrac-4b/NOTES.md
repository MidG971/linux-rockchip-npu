# r577: RK3588 Qwen3-4B decode, where the 103 ms go, and the CPU share again (TaishanPi 4M)

Same boot as r576 (NPU 1 GHz, interrupts on cpu7, governor performance,
r575's environment), charsiu wf/defer 6fdb22f (decode is dev's).

decode-prof.txt (CHARSIU_STAGES=1, PROF=1, 512 tokens of history, 9.75 tok/s):
102.7 ms a token = gate+up 36.9, down 22.5, q k v 16.1, o 10.1, attention
7.8 (CPU, fp16 cache), head 7.3, the rest ~2. Decode already goes one round
a group (q k v, gate+up). The int4 weights stream at ~18-24 GB/s a shape
(gate+up 25 MB a layer in 1.02 ms).

The DDR blob in the installed u-boot is rk3588_ddr_lp4_2112MHz_lp5_2400MHz
v1.20, mainline has no DMC devfreq, so the DDR stays where the blob put it:
the 2112 MHz open_rknpu2_lm_infer's README names, not a gap between us.

CPU share (CHARSIU_NPU3588_CPU_FRAC), -n 64, two rounds, text identical:

| f | R1 | R2 |
|---|---:|---:|
| 0 | 9.70 | 9.66 |
| 0.08 | 9.54 | 9.63 |
| 0.12 | 9.77 | 9.42 |
| 0.15 (default) | 9.47 | 9.73 |
| 0.20 | 9.75 | 9.25 |

Flat: every arm's two readings straddle the others'. With the interrupts on
cpu7 the share no longer moves decode (r508 had 0.15 +3% over 0 on this
model). The default stays; nothing here says to move it.

# r581: RK3588 Qwen3-4B decode alone, and two of its knobs (TaishanPi 4M)

After the 4M's reboot: rocket r438, NPU 1 GHz, governor performance, NPU
interrupts on cpu7. 7-token prompt, -n 128, so the per-call averages are
decode's (r577's mixed in the 512-token prompt's 1152 rounds).

decode-only-prof.txt, 10.0 tok/s, ~100 ms a token: gate+up 38, down 23,
q k v 16, o 10, head 7.7, attention 1.9-2.7. Per call: sums+fini 29.5 us,
prep+streams+fini+submit ~18 us, exposed wait 148 us (it was 196 and 64.7
with the prompt in the mean). Per token that is about 45 ms of CPU share
running beside the NPU, 37 ms of exposed wait (7 of it the head), 7.5 ms
of sums, 4.5 ms of call overhead, 1.9 ms of output cache maintenance (89
MB of whole-BO syncs a token).

Knobs, two interleaved rounds, text identical everywhere:

| arm | R1 | R2 |
|---|---:|---:|
| SUM_POOL 1024 (default) | 10.00 | 9.92 |
| SUM_POOL 512 | 10.03 | 9.88 |
| SUM_POOL 2048 | 9.81 | 9.77 |
| SUM_POOL 0 (sums on one thread) | 9.28 | 9.23 |
| CPU_FRAC_HEAD 0.10 | 9.96 | 9.84 |
| CPU_FRAC_HEAD 0.20 | 9.90 | 9.74 |

The defaults are the best arms; nothing moves. The sums pool is worth 7%
(r508's change holds). What is left of the gap to open_rknpu2_lm_infer at
short context (10.0 against its 10.73) is the ~14 ms of serial CPU work a
token, not a setting.

r582, same boot: the decode pool spin (CHARSIU_POOL_SPIN_DECODE_US),
interleaved, two rounds (spin.txt). 200 (default) 10.01/9.85, 1000
9.79/9.87, 3000 9.98/9.91, 20000 9.85/9.97 tok/s, text identical. At
20000 the workers park 16 times instead of 33959, and decode does not
move: the wake after a park is not where the sums' 29.5 us go.

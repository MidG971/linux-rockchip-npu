# r512 (TSPI 4M, RK3588): GPU softmax for the long-prompt attention (wf/g610 93290be kit)

CHARSIU_GPU_SOFTMAX=1 with CHARSIU_GPU_SOFTMAX_FRAC 0.5/0.65/0.8/1.0 against
the CPU softmax, interleaved, 2 reps (4B W4) / 1 rep (1.7B), G610 pinned at
1000 MHz. 0 fallbacks anywhere.

## The ppl gate FAILS

charsiu_ppl longcat.txt -n 3407 --batch, CHARSIU_PREFILL_CHUNK=256, 1.7B:
cpu 20.8242; g65 7715.26; g100 18760.08. Something in the GPU path is wrong
for the batched ppl configuration (256-row chunks), while charsiu_run's
prompts and chat_quality (cpu and g65 PASS, LATTN_MIN=0) look fine. Not
usable until found.

## Speed is a small win

| prompt | cpu | g50 | g65 | g80 | g100 |
|---|---|---|---|---|---|
| 4B 3407 | 55343, 61338 | 60784, 53465 | 53914, 53408 | 52280, 51830 | 54945, 54496 |
| 4B 3842 | 65903, 66275 | 63144, 61181 | 60711, 61997 | 61682, 62391 | 59746, 59923 |
| 1.7B 3407 | 23548 | 23469 | 23290 | 21805 | 21880 |
| 1.7B 3842 | 27369 | 26794 | 26856 | 25311 | 25110 |

- Best arm about -6..-9%. The softmax stage drops 11.0-11.3 s -> 9.0-9.5 s
  on 4B 3842 (cpu -> g65/g100); at g65 the CPU waits 4.5 s for the GPU past
  its own share: both sides are bandwidth-bound and share the DDR.
- This kit's cpu arm (66 s at 3842) is slower than r510's p8 arm (48-52 s)
  on the same model and length: the kit predates or does not take the PARTS
  default, or runs differently (as root); compare arms only within a run.

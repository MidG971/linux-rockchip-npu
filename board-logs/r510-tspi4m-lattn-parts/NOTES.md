# r510 (TSPI 4M, RK3588): long-prompt attention, pipelined parts and a fast exp (wf/lsoftmax ad6ee7a)

Arms interleaved, 3 reps (0.6B) / 2 reps (4B): r503 (old code), p2 (r506's
sq2), p4 (new default: 4 parts), p8, t8 (p4 with -t 8), fexp (p4 + FEXP=1,
not exact). Text hashes: r503/p2/p4/p8/t8 identical at every length; fexp
its own hash, stable across reps.

| prompt | r503 | p2 | p4 | p8 | t8 | fexp |
|---|---|---|---|---|---|---|
| 0.6B 3407 | 14434-14529 | 13126-13154 | 12741-12866 | 12530-12600 | 20544-21561 | 12462-12623 |
| 0.6B 3842 | 17463-17548 | 15759-15909 | 15370-15466 | 15058-15252 | 24123-24945 | 15033-15080 |
| 4B 3407 | 43710, 49390 | 42056, 44496 | 43728, 45333 | 41126, 42441 | 63043, 74437 | 40854, 42593 |
| 4B 3842 | 54687, 56520 | 50113, 52186 | 49802, 52711 | 47645, 52306 | 77757, 83485 | 47167, 48881 |

- 0.6B: r503 -> p8 -13%; 4B: about -8..-13% (noisier).
- -t 8 is much slower everywhere (+50-60%): little cores in the pool hurt.
- fast exp: ppl at 3407 positions 24.1617 vs p4 24.1797 (p2 = p4 bit-exact,
  fnv64 8137bf2e573b6507); chat_quality PASS for p4 and fexp. It passes the
  gates; its speed gain over p4/p8 is small (0-2% on 0.6B, a few % on 4B).

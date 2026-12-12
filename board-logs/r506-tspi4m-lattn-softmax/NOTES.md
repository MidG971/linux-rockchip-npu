# r506 (TSPI 4M, RK3588): long-prompt attention softmax/sum rewrite (wf/lsoftmax 7da031d)

Six arms interleaved in one boot (r503 = old code, lean = old code minus the
end-of-call syncs, r504 = new softmax+sum SQ 4 PF 8 (the branch default), sq1,
sq2, pf0), fan on. Text hashes identical across all arms at every length
(0.6B 3407: 38cdba83, 3842: 6be3130b; 4B 3407: 22808acb, 3842: a5b38d61).

| prompt | r503 arm | r504 (SQ4 PF8) | sq2 (SQ2 PF8) |
|---|---|---|---|
| 0.6B 3407 tok | 13383 ms | 12149 | 11980 (-10%) |
| 0.6B 3842 tok | 16101 / 15927 | 14827 / 14666 | 14430 / 14417 (-10%) |
| 4B 3407 tok | 44616 | 43585 | 41390 (-7%) |
| 4B 3842 tok | 53632 | 51678 | 51023 (-5%) |

Stages, 4B 3842 (r503 -> sq2): softmax 12771 -> 10684 ms, sum 4018 -> 1025,
but values 896 -> 1843 (the values stage roughly doubles with the new sum in
every r504/sq arm: the cost moved, part of the sum saving is lost there).
SQ 2 is the best arm on every row; PF 0 loses most of the softmax gain.

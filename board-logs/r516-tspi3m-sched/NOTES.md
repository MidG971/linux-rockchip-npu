# r516 (TSPI 3M, RK3576): adaptive scheduling (wf/sched cf83de1), CHARSIU_SCHED=1

Arms fixed (today), sched (topology + speed-scaled guided chunks), chunk
(chunks only), and fixed8/sched8 (-t 8), 3 reps interleaved; one text hash
per model and workload across all arms. Topology read right: CPUs 0-3 cap
442 (A53), 4-7 cap 1024 (A72); pool speeds measured 0.3-0.5 on the A53s.

| | fixed | sched | chunk | fixed8 | sched8 |
|---|---|---|---|---|---|
| 0.6B decode tok/s (rep1) | 27.20 | 26.82 | 26.78 | 25.33 | 25.48 |
| 0.6B p512 prompt ms | 4321, 3467, 3213 | 3413, 3190, 3063 | 3835, 3111, 2893 | 10686, 13076, 12345 | 5731, 13963, 6887 |
| 0.6B p3400 prompt ms | 40971, 38111, 39091 | 45290, 42035, 40914 | 43117, 42007, 41669 | 184563, 184772, 188329 | 170145, 176356, 184644 |
| 1.7B p512 prompt ms | 6788, 8418, 7036 | 6695, 7278, 6064 | 6769, 6890, 5810 | 22888, 13838, 21734 | 14673, 10067, 12915 |
| 1.7B p3400 prompt ms | 52566, 55410, 57538 | 52177, 51846, 55350 | 52779, 50199, 54445 | 213777, 202841, 203505 | 215229, 197747, 216522 |

- -t 8 on the RK3576 is a disaster: long prompts 4-4.5x slower, p512 3x;
  the speed-scaled chunks (sched8) do not rescue it. Pool work must not go
  to the A53s for these stages: cap the pool to the big cluster.
- sched at -t 4: decode -1..-2% (noise level), prompts within noise of
  fixed (p512 slightly better on some reps, p3400 mixed). No clear win.

# r521 (both boards): the pool join fix and the big-cluster thread cap (wf/sched 4cc5c05)

Arms: fixed (-t 4), chunk (CHARSIU_SCHED=1 guided chunks), notd (no -t: the
new default caps to the fast cluster), little8 (-t 8 + CHARSIU_POOL_LITTLE=1,
new join), old8 (little8 + CHARSIU_POOL_JOIN=0 = r516's -t 8). One text hash
per model and workload across all arms on both boards.

| | old8 | little8 | fixed |
|---|---|---|---|
| 3M 0.6B p3400 prompt | 166-179 s | 64.5-66.5 s | 37-44 s |
| 4M 0.6B decode 128 tok | 8.5 s | 6.2 s | 3.0 s |
| 4M 1.7B p3400 prompt | 50-58 s | 34-35 s | 25.4 s |

- The join fix makes 8 threads 1.5-2.7x faster; the little cores still cost,
  so capping the default to the fast cluster is right. notd == fixed.
- chunk: 4M prompts -1..-2%, decode equal; 3M mixed: stays opt-in.

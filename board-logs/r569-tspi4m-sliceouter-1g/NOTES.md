# r569: RK3588 slice-outer at 1 GHz (TaishanPi 4M)

r568 ran at 200 MHz because the board had booted with the stock rocket.ko.
This is r547's setup: ~/r438/rocket.ko (with NPU DVFS) loaded by hand, NPU
devfreq min = cur = 1 GHz, governor performance. Same binary and protocol.

| arm | prompt ms | mean | sums+fini ms |
|---|---|---:|---|
| SLICE_OUTER=0, PROF | 4861, 4408, 4579 | 4616 | 536, 496, 536 |
| SLICE_OUTER=1, PROF | 4389, 4368, 4633 | 4463 | 452, 454, 474 |
| SLICE_OUTER=0 | 4534, 4542, 4804 | 4627 | |
| SLICE_OUTER=1 | 4402, 4948, 4651 | 4667 | |

The host sums drop 12% (523 -> 460 ms) in every rep, but at 1 GHz they are
about 0.5 s of a 4.6 s prompt and the 60 ms saved is inside the run-to-run
spread (plain arms overlap). Same text hash in all 12 runs. Kept (exact,
never slower in the sums), no prompt number claimed for it.

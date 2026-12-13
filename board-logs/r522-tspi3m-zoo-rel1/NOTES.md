# r522 (both boards): zoo sweep of wf/rel1 78ca7d4 (.deb), pushed to charsiu dev

wf/rel1 = dev 0651312 + wf/q4b + wf/smollm2 (T 32 outlier split, Phi-3
<|end|>) + wf/lsoftmax (8-part long-prompt softmax) + wf/port3576 (RK3576
code + packed weight cache, on by default in the runner) + wf/decode4b (quad
decode attention, pooled sums, CPU share 0.15 under W4) + the slash_menu fix.
make test rc=0 (42139 lines).

All six models chat 5/5, 0 broken, on BOTH boards (Phi-3.5 too, now that a
turn ends on <|end|>). 3M staging with the cache: 0.6B 1.4 s, 1.7B 4.0 s
(first start after the install). The 3M prompt column looked slower than
r511; r523 (same boot, interleaved old/new) shows it is not: the 3M's prompt
times swing run to run under the ondemand governor.

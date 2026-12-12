# r511 (TSPI 3M, RK3576): zoo sweep with wf/general d7ba63a (.deb)

The regression check of wf/general on the RK3576 (dev 0651312 + wf/q4b +
wf/smollm2; the outlier split is off on the RK3576 by design).

All five NPU models chat 5/5, 0 broken; decode in line with r498/r501 (the
sweep's figures speculate on copied text; see r497 NOTES). Phi-3.5 runs on
the CPU (memory plan) at 2.53 tok/s and its chat FAILs 1 of 5 (greedy "hi"
loops) ON THE CPU PATH: so the Phi-3.5 "hi" loop seen in r505 on the RK3588
is the model at greedy on this prompt, not the NPU quantisation.

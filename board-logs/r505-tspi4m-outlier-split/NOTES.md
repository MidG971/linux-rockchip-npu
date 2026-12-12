# r505 (TSPI 4M, RK3588): the int8 outlier split (wf/smollm2 cbe16e6)

charsiu wf/general d7ba63a (dev 0651312 + wf/q4b + wf/smollm2) installed
from the .deb, fan on (kernel step_wise). NOTE: the "make test rc=0" this
build was checked with ran nothing: the 3778ada merge had dropped the
test target (restored afterwards). Zoo sweep, plain-loop decode with the
split on and off, chat_quality 30 at the defaults.

## The fix works

- SmolLM2-1.7B Q4_0 w8a8: sweep chat 5/5 (r497: 0/5, all "controvers ..."),
  chat_quality 29/30 PASS (1 MISS, sampled 7x8).
- Qwen3-0.6B W4 29/30 (1 MISS), Qwen3-1.7B W4 30/30.

## It costs too much to be a default as it stands

Plain loop, long.txt (520 tokens), --spec 0, 2 reps, CHARSIU_NPU_ASPLIT=1 / =0:

| model | decode tok/s | prompt ms |
|---|---|---|
| Qwen3-0.6B W4 | 37.4, 37.5 / 40.7, 40.6 (-8%) | 1492, 1367 / 1078, 1084 (+30%) |
| Qwen3-1.7B W4 | 17.8, 18.0 / 21.6, 21.8 (-17%) | 3124, 2992 / 1904, 1832 (+60%) |
| SmolLM2-1.7B w8a8 | 12.9, 12.8 / 14.3, 14.2 (-10%) | 3258, 3299 / 2373, 2129 (+45%) |

Not pushed to dev: the split goes back to its branch to be gated (off for
the chat-validated Qwen files) and made cheaper.

## Also

- Phi-3.5 w8a8 runs under the memory budget's release plan, which turns
  both the CPU share and the split off: chat 4/5, 1 broken (greedy "hi"
  loops). It passed 5/5 in r497's chat run. Open.
- gemma-3-1b w8a8 0.89x the CPU (NPU<CPU flag): the second open cliff.
- Sweep decode figures speculate on copied text (see r497 NOTES).

# r518 (TSPI 4M, RK3588): GPU softmax after the handle-reuse fix (wf/g610 c2076fb kit, with lsoftmax PARTS=8)

Qwen3-1.7B Q8_0, 1 rep, ppl over 3407 positions (--batch, chunk 256), chat.

- The ppl bug is fixed: cpu 20.8242, g65 20.8166, g100 20.8354 (r512: 7715
  and 18760). chat_quality PASS for cpu and g65.
- But now the GPU loses: with the CPU side at PARTS=8 the CPU softmax takes
  3.4 s (3407) / 4.3 s (3842), while every GPU arm takes 6.9 / 9.1 s;
  prompts 3407: cpu 23.8 s vs GPU arms 27.1-27.8; 3842: 27.6 vs 31.9-32.1.

Verdict: the G610 softmax stays opt-in and is not worth defaulting; the
faster CPU path (lsoftmax) wins.

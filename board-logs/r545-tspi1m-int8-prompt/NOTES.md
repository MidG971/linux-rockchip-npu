# r545: RK3566 (TaishanPi 1M) charsiu prompt on the NPU, fp16 and int8 arms

charsiu r544b build (v0.2.0-333), Qwen3-0.6B Q8_0, rocket with the RK356x
fixes; the log does not record the NPU clock (the overlay lets devfreq run
it at 200-700 MHz). Ran while the desk could not reach the board; read back
2026-12-14.

- The int8 arm (fp16 out) runs the first r544 sequence without the hang:
  the int8 control passes after an fp16-out job.
- Per tensor against the CPU, M 80: the fp16 arm is within 1.1e-4 of
  sum|wx| everywhere; int8 at K slice 1024 is 2.6e-3 to 5.9e-3 (flagged BAD
  by the probe's fp16 bar), K slice 256 1.5e-3 to 3.7e-3.
- ppl (512 tokens, two texts; CPU 34.2756 / 50.7764, fp16 arm 34.4323 /
  50.7531): int8 K 1024 35.1708 / 50.4447 (+2.6% / -0.7%), K 256 34.2741 /
  50.5678 but 58-62 calls given back for inf or NaN.
- Speed, 141-token prompt, same boot, second run of each pair:
  CPU 9.9 tok/s, NPU fp16 12.8, fp16 with the weight cache 16.3, int8
  with the cache 19.3 (the first run of a cached arm pays the packing:
  5-10 s). Decode stays ~7.1 tok/s on every arm (the CPU does it).
- chat_quality on int8 K 1024, all 30: 29/30, PASS, no timeouts.

So on the RK3566 the NPU roughly doubles the prompt over the four A55
once the packed weights are cached; decode is the CPU's.

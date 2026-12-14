# r576: CHARSIU_NPU3588_DEFER on the TaishanPi 4M (Qwen3-4B W4A8, 512-token prompt)

charsiu wf/defer 6fdb22f (df4b406 on dev ac9310c): a pipelined prompt round's
sums and dequant run under the next round's device time. r575's environment
(NPU 1 GHz, interrupts on cpu7, governor performance, W4_SLICE_OUTER=1,
ASPLIT=0), one boot, arms interleaved, -n 16.

Exact: def1 and def0 print the same text at 512 and 3800 tokens.

| | def1 (defer) | def0 (old order) |
|---|---:|---:|
| p512, 3 pairs (ms) | 4217, 4152, 4239 | 4257, 4958, 4438 |
| p3800, once (ms) | 47449 | 44997 |
| exposed device wait, p512 (ms) | 354-369 | 843-923 |
| PROF pair, p512 (ms) | 4593 | 4281 |
| PROF: sums+dequant (ms) | 1999.7 | 1389.6 |
| PROF: time on the device, whole run (ms) | 5289.9 | 3851.1 |

The wait it hides (~500 ms) comes back as slower sums (+44%) and slower
device jobs (+37%): with the sums running while the NPU runs, the two share
DRAM. The paired p512 gain (1%, 16%, 4%) does not clear def0's own spread
(4257-4958), p3800 goes the other way. Not merged; the branch stays.

What the numbers say about the prompt: each slice of 1024 writes 4 bytes an
output (two int16 nibble rows), so Qwen3-4B moves ~450 KB a token a layer of
partials (qkv 3 slices, o 4, gate+up 3, down 10): ~8.3 GB written by the NPU
and read back by the CPU for 512 tokens, the same order as the int4 weights
read once a 64-token job (~2 GB x 8). Moving the sums in time cannot shrink
that; fewer bytes (fewer slices or fewer weight passes) can. r526's
128-token jobs cut device time 11% without a prompt gain.

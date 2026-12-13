# r550-r551: MobileNet V2 handoffs, the 1x1 pad term, and the add that never ran

handoff.txt: for each op N, op N alone on the NPU's own output of ops 0..N-1,
on the NPU and on the CPU, and against the NPU's chained prefix N. Every op
alone is within 1 of the CPU. Every handoff is byte identical except op 6 and
op 10 (27% and 36% equal, largest 50-53): both are 1x1 convs over 24 channels
written by an NPU layer.

ch24.txt: chain op 5 -> op 6 under every padding knob. Only
ROCKET_NO_ICPAD_SUM=1 fixes it (99.9%, largest 5). The 1x1 pad term in the
weight sum assumes the pad channels hold what the input converter writes
(zero_point - 0x80); a DPU told the real channel count leaves something else.
Fix: apply the term only when the input is not written by an earlier NPU layer.

r550.txt: with that and the depthwise tail at 16 by default, the V2 prefixes
improve (op 6: largest 73 -> 26, op 7: 235 -> 38, op 8: 75 -> 7), but the first
add (op 9) jumps to 78. r551, desk analysis of dumped tensors: the NPU's add
output equals op 8's output in all 75264 bytes, fitted exactly as 1.0 a + 0.0 b.
The add is fused into the conv as the DPU element-wise stage, and
fill_regcmd_rk3576_normal() programs none of that stage, so every add in V2
was silently dropped on the RK3576. Mesa now declines ADD on the RK3576 so it
runs on the CPU (ROCKET_RK3576_ADD=1 keeps it on the NPU).

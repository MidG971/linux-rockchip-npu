# r580: the vision-1 runtime against the CPU on three SoCs

charsiu_classify from dev (v0.2.0-382), the release vision-1 files
(SHA256SUMS checked on each board), grace_hopper.jpg, --compare.

| board | model | NPU against CPU | NPU | CPU (TensorFlow Lite) |
|---|---|---|---:|---:|
| TaishanPi 4M, RK3588, rocket r438, NPU 1 GHz | MobileNet V1 | top-1 653 = 653, 997/1001 equal, largest 9 | 3.9 ms | 9.6 ms |
| | MobileNet V2 | top-1 653 = 653, 393/1001 equal, largest 4 | 4.9 ms | 7.1 ms |
| TaishanPi 1M, RK3566, rocket of armbian/build#11860 | MobileNet V1 | top-1 653 = 653, 999/1001 equal, largest 2 | 6.1 ms (17.2 before devfreq ramps) | 18.1 ms |
| | MobileNet V2 | top-1 829 against 653, largest 132, 3 NPU job timeouts | 1056 ms | |
| TaishanPi 3M, RK3576 (r579) | V1 / V2 | 653 = CPU, largest 9 / 3 | 4.7-5.5 / 5.5-7.1 ms | |

On the 1M the release libteflon-rk356x (85b2fa4d) runs on a rocket without
the task-chaining uAPI: the delegate falls back to a job per operation and
V1 is right. V2's residual adds are not supported on RK356x and come out
wrong; the NPU recovers (V1 correct again right after). charsiu's table now
lists V1 and V2 on the RK3588 and V1 on the RK3566/RK3568.

The CPU column replaces the 110 ms quoted in r527/r579 for the RK3566: that
was infer_rk.py's CPU arm, about six times slower than TensorFlow Lite on
the four A55 through charsiu_classify.

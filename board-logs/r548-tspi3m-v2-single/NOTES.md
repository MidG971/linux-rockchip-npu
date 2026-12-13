# r548: MobileNet V2 on the RK3576, one operation at a time (TaishanPi 3M, v19 kernel)

Each model is one operation of MobileNet V2 1.0 224 quant; its input is the
CPU's output of every earlier operation on grace_hopper.jpg, so a failure
belongs to that operation alone. Two runs each, identical.

| op | kind | shape (in -> out) | equal | largest diff |
|---:|---|---|---:|---:|
| 4 | depthwise s2 | 112x112x96 -> 56x56x96 | 76.6% | 255 |
| 5 | 1x1 conv | 56x56x96 -> 56x56x24 | **0%** | 235 |
| 6 | 1x1 conv | 56x56x24 -> 56x56x144 | 100% | 0 |
| 7 | depthwise s1 | 56x56x144 -> 56x56x144 | 85.0% | 255 |
| 8 | 1x1 conv | 56x56x144 -> 56x56x24 | 99.92% | 1 |
| 10 | 1x1 conv | 56x56x24 -> 56x56x144 | 99.96% | 1 |
| 11 | depthwise s2 | 56x56x144 -> 28x28x144 | 90.0% | 255 |
| 12-19 | 1x1 and depthwise s1 at 28x28 | | 97.6-99.96% | 1 |

Four operations are wrong on their own: the three depthwise layers whose
input is 56x56 or larger with 96 or 144 channels, and the 1x1 conv with 96
input channels at 56x56. Depthwise at 28x28x192 (ops 14, 18) is within 1.
So the wrong top-1 is not rounding carried down the chain (r546) but these
four layers.

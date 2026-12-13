#!/bin/sh
# r556: the main operand's address, in the registers the vendor writes as zero
# that r554 did not try (0x5078/0x507c are not in the RK3588 map at all).
cd "$(dirname "$0")" || exit 1
C="./charsiu_classify --runtime fix5"
for r in 0x5078 0x507c 0x5064 0x506c 0x4028 0x403c 0x40b8 0x40bc 0x40c8 0x40cc 0x4090 0x4094 0x409c; do
	echo "$r  $(ROCKET_EW_MAIN_REG=$r timeout 60 $C single/c_op05_09.tflite --input-raw single/in_op05.bin --npu-anyway --compare --runs 0 --dump-output ho/r556_$r.bin 2>&1 >/dev/null | grep -E 'NPU against' | sed 's/^charsiu: NPU against CPU: //')"
done

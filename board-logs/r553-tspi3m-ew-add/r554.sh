#!/bin/sh
# r554: where does the RK3576 element-wise task read its MAIN operand? The
# main address is written to 0x5018 always and, per arm, to one more register
# (ROCKET_EW_MAIN_REG). The element-wise scale is now kept signed-16 (r553).
cd "$(dirname "$0")" || exit 1
C="./charsiu_classify --runtime fix5"
for r in none 0x5020 0x5024 0x5028 0x502c 0x5030 0x4010 0x4014 0x5048 0x504c; do
	if [ $r = none ]; then e=X=0; else e=ROCKET_EW_MAIN_REG=$r; fi
	echo "$r  $(env $e timeout 60 $C single/c_op05_09.tflite --input-raw single/in_op05.bin --npu-anyway --compare --runs 0 --dump-output ho/r554_$r.bin 2>&1 >/dev/null | grep -E 'NPU against' | sed 's/^charsiu: //')"
done

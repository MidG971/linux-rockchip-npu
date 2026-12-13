#!/bin/sh
# r555: the element-wise task reads its EW operand right (r554, fitted 0.6378
# against 0.6383) and its main operand as zero. One mode word per arm.
cd "$(dirname "$0")" || exit 1
C="./charsiu_classify --runtime fix5"
for e in X=0 ROCKET_EW_SWAP=1 \
	ROCKET_EW_REG_SET=0x5044=0x1 ROCKET_EW_REG_SET=0x5044=0x8 ROCKET_EW_REG_SET=0x5044=0x0 \
	ROCKET_EW_REG_SET=0x400c=0x4 ROCKET_EW_REG_SET=0x400c=0x1 \
	ROCKET_EW_REG_SET=0x4038=0x00100013 ROCKET_EW_REG_SET=0x4038=0x00120080 \
	ROCKET_EW_REG_SET=0x4050=0x80011111 ROCKET_EW_REG_SET=0x4044=0x1 \
	ROCKET_EW_REG_SET=0x501c=0x2 ROCKET_EW_REG_SET=0x4060=0x0 ; do
	t=$(echo $e | tr '=,' '__')
	echo "$e  $(env $e timeout 60 $C single/c_op05_09.tflite --input-raw single/in_op05.bin --npu-anyway --compare --runs 0 --dump-output ho/r555_$t.bin 2>&1 >/dev/null | grep -E 'NPU against' | sed 's/^charsiu: NPU against CPU: //')"
done

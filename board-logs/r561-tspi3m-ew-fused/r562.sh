#!/bin/sh
# r562: the RK3576 add as an identity 1x1 conv with the element-wise stage
# (fix7, ROCKET_RK3576_ADD=1). Ops 5..9 of MobileNet V2 from the CPU's op 4;
# outputs dumped for the desk fit o = alpha a + beta b + gamma.
cd "$(dirname "$0")" || exit 1
C="./charsiu_classify --runtime fix7"
export ROCKET_RK3576_ADD=1
for e in X=0 ROCKET_NO_LIFT=1 ROCKET_EWF_KADJ=1 ROCKET_EWF_KADJ=-1 ROCKET_EW_SWAP=1 ROCKET_REG_SET=0x5044=0x40000000 ROCKET_RK3576_ADD=0; do
	t=$(echo $e | tr '=,' '__')
	echo "$e  $(env $e timeout 60 $C single/c_op05_09.tflite --input-raw single/in_op05.bin --npu-anyway --compare --runs 0 --dump-output ho/r562_$t.bin 2>&1 >/dev/null | grep -E 'NPU against|ran on' | sed 's/^charsiu: //' | tr '\n' ' ')"
done

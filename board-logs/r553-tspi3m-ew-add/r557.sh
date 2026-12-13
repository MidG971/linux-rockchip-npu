#!/bin/sh
# r557: fix6 = element-wise main operand at unit scale (r554-556), the other operand brought to it.
# Arms name every knob. ROCKET_RK3576_ADD=0 is the CPU-add control (r552).
cd "$(dirname "$0")" || exit 1
C="./charsiu_classify --runtime fix6"
one() {   # one LABEL MODEL INPUTARGS... -- ENV...
	l=$1; m=$2; shift 2
	echo "$l $(basename $m .tflite)  $(env "$@" $C $m $IN --npu-anyway --compare --runs 3 2>&1 >/dev/null | grep -E 'NPU against|ran on|rocket: ew' | sed 's/^charsiu: //' | tr '\n' ' ')"
}
IN="--input-raw single/in_op05.bin"
for e in "ROCKET_RK3576_ADD=0" "X=0" "ROCKET_EW_NO_MAINZP=1" "ROCKET_EW_SWAP=1" "ROCKET_EW_MAIN_SHIFT=14"; do
	one "$e" single/c_op05_09.tflite ROCKET_EW_DEBUG=1 $e
done
IN=grace_hopper.jpg
for e in "ROCKET_RK3576_ADD=0" "X=0" "ROCKET_EW_NO_MAINZP=1" "ROCKET_EW_SWAP=1" "ROCKET_EW_MAIN_SHIFT=14"; do
	one "$e" mobilenet_v2_1.0_224_quant.tflite $e
	echo "   top3 $(env $e $C mobilenet_v2_1.0_224_quant.tflite grace_hopper.jpg --npu-anyway --runs 0 --top 3 2>/dev/null | head -3 | tr -s ' ' | tr '\n' '|')"
done
one "X=0" mobilenet_v1_1.0_224_quant.tflite X=0
echo "== timing (governor performance)"; for i in 1 2 3; do echo "cpu $(./charsiu_classify mobilenet_v2_1.0_224_quant.tflite grace_hopper.jpg --cpu --runs 20 2>&1 | grep -o "[0-9.]* ms")  npu-cpuadd $(ROCKET_RK3576_ADD=0 $C mobilenet_v2_1.0_224_quant.tflite grace_hopper.jpg --npu-anyway --runs 20 2>&1 | grep -o "[0-9.]* ms a picture ([0-9]* of")  npu-ewadd $($C mobilenet_v2_1.0_224_quant.tflite grace_hopper.jpg --npu-anyway --runs 20 2>&1 | grep -o "[0-9.]* ms a picture ([0-9]* of")"; done

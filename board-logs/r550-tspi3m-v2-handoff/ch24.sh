#!/bin/sh
# r550b: the 24-channel handoff op 5 -> op 6, chained, under every knob that
# touches channel padding. Runtime dwtail/, input = the CPU's output of 0..4.
cd "$(dirname "$0")" || exit 1
export ROCKET_DW_TAIL_ALIGN=16
for e in X=0 ROCKET_OC_ATOM=1 ROCKET_OC_ODD=1 ROCKET_PW_ICPAD32=1 ROCKET_NO_ICPAD_REGS=1 ROCKET_NO_ICPAD_SUM=1 ROCKET_PW_NO_ICPAD=1 ROCKET_NO_LIFT=1; do
	echo "$e  $(env $e ./charsiu_classify single/c_op05_op06.tflite --runtime dwtail --input-raw single/in_op05.bin --npu-anyway --compare --runs 0 2>&1 >/dev/null | sed -n 's/^charsiu: NPU against CPU: //p')"
done

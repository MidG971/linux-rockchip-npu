#!/bin/sh
# r549: mesa rk3576-dwtail (depthwise last-group layout knob, input CBUF
# budget 4.5 banks, and the untested output-lift commit) in dwtail/, the old
# runtime left where it is. Arms name every knob:
#   old      the r548 runtime (control)
#   new/64   ROCKET_DW_TAIL_ALIGN=64  (old tail layout, new budget)
#   new/32   ROCKET_DW_TAIL_ALIGN=32
#   new/16   ROCKET_DW_TAIL_ALIGN=16
#   each new arm with and without ROCKET_NO_LIFT=1 (the lift commit's control)
cd "$(dirname "$0")" || exit 1
cmpline() { sed -n 's/^charsiu: NPU against CPU: //p'; }
arm() {   # arm LABEL RUNTIME ENV...
	l=$1; rt=$2; shift 2
	for n in 04 05 07 11 14; do
		echo "$l op$n  $(env "$@" ./charsiu_classify single/s_op$n.tflite --runtime $rt --input-raw single/in_op$n.bin --npu-anyway --compare --runs 0 2>&1 >/dev/null | cmpline)"
	done
	for m in mobilenet_v1_1.0_224_quant mobilenet_v2_1.0_224_quant; do
		echo "$l ${m%%_1.0*}  $(env "$@" ./charsiu_classify $m.tflite grace_hopper.jpg --runtime $rt --npu-anyway --compare --runs 3 2>&1 >/dev/null | grep -E 'NPU against|ran on' | sed 's/^charsiu: //' | tr '\n' ' ')"
		echo "$l ${m%%_1.0*} top5  $(env "$@" ./charsiu_classify $m.tflite grace_hopper.jpg --runtime $rt --npu-anyway --runs 0 --top 3 2>/dev/null | head -3 | tr -s ' ' | tr '\n' '|')"
	done
}
arm old .           X=0
for a in 64 32 16; do
	arm new/$a        dwtail ROCKET_DW_TAIL_ALIGN=$a
	arm new/$a/nolift dwtail ROCKET_DW_TAIL_ALIGN=$a ROCKET_NO_LIFT=1
done

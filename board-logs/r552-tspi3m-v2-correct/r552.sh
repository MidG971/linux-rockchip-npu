#!/bin/sh
# r552: fix3 = fix2 + ADD declined on the RK3576 (ROCKET_RK3576_ADD=1 keeps it).
# pad term only for converter-written inputs). Every arm names its knobs.
cd "$(dirname "$0")" || exit 1
C="./charsiu_classify --runtime fix3"
full() {   # full LABEL ENV...
	l=$1; shift
	for m in mobilenet_v1_1.0_224_quant mobilenet_v2_1.0_224_quant; do
		echo "$l ${m%%_1.0*}  $(env "$@" $C $m.tflite grace_hopper.jpg --npu-anyway --compare --runs 5 2>&1 >/dev/null | grep -E 'NPU against|ran on' | sed 's/^charsiu: //' | tr '\n' ' ')"
		echo "$l ${m%%_1.0*} top3  $(env "$@" $C $m.tflite grace_hopper.jpg --npu-anyway --runs 0 --top 3 2>/dev/null | head -3 | tr -s ' ' | tr '\n' '|')"
	done
}
full default            X=0
full icpad_always       ROCKET_ICPAD_SUM_ALWAYS=1
full tail64             ROCKET_DW_TAIL_ALIGN=64
full nolift             ROCKET_NO_LIFT=1
full add_on_npu         ROCKET_RK3576_ADD=1
echo "== CPU top3 v2: $(./charsiu_classify mobilenet_v2_1.0_224_quant.tflite grace_hopper.jpg --cpu --runs 0 --top 3 2>/dev/null | head -3 | tr -s ' ' | tr '\n' '|')"
echo "== prefixes, default"
for p in v2pre/*.tflite; do n=$(basename $p .tflite); n=${n#mobilenet_v2_1.0_224_quant_}
	printf "%-26s %s\n" $n "$($C $p grace_hopper.jpg --npu-anyway --compare --runs 0 --top 1 2>&1 >/dev/null | sed -n 's/^charsiu: NPU against CPU: //p')"
done

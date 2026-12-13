#!/bin/sh
# r549: the four ops r548 found wrong alone (4, 5, 7, 11), under Mesa's own
# row-window knobs. Does the error move with the window split?
cd "$(dirname "$0")" || exit 1
one() {   # one LABEL OP [ENV=VAL ...]
	l=$1; n=$2; shift 2
	out=$(env "$@" ./charsiu_classify "single/s_op$n.tflite" --input-raw "single/in_op$n.bin" --npu-anyway --compare --runs 0 --top 1 2>&1 >/dev/null)
	printf '%-14s op%s  %s\n' "$l" "$n" "$(echo "$out" | sed -n 's/^charsiu: NPU against CPU: //p')"
}
for n in 04 05 07 11 08 14; do
	one base       $n X=0
	one rowwin200  $n ROCKET_ROWWIN=200
	one rowwin16   $n ROCKET_ROWWIN=16
	one stageall   $n ROCKET_STAGE_ALL=1
	one cbuf1500   $n ROCKET_CBUF_ENTRIES=1500
	one total99999 $n ROCKET_CBUF_TOTAL=99999
	one nostridewin $n ROCKET_STRIDE_WIN=0
done

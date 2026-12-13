#!/bin/sh
# r550: for each op N, take the NPU's own output of ops 0..N-1 (prefix N-1),
# run op N alone on it on the NPU and on the CPU, and compare both with the
# NPU's chained prefix N. Runtime dwtail/, ROCKET_DW_TAIL_ALIGN=16.
#   alone   NPU op N vs CPU op N, same (NPU-made) input: is op N right?
#   chain   NPU prefix N vs NPU op N alone on prefix N-1's output: handoff
cd "$(dirname "$0")" || exit 1
export ROCKET_DW_TAIL_ALIGN=16
C="./charsiu_classify --runtime dwtail"
mkdir -p ho
cmpb() {
	[ -s "$1" ] && [ -s "$2" ] || { echo "MISSING"; return; }
	n=$(wc -c <"$1")
	cmp -l "$1" "$2" | awk -v n="$n" '{ a=0;b=0; for(i=1;i<=length($2);i++)a=a*8+substr($2,i,1); for(i=1;i<=length($3);i++)b=b*8+substr($3,i,1); d=a-b; if(d<0)d=-d; if(d>m)m=d; c++ } END { printf "%.2f%% equal, max %d", 100*(n-c)/n, m }'
}
pre() { ls v2pre/*upto$1_*.tflite; }
for n in 01 02 03 04 05 06 07 08 10 11 12 13 14 15; do
	p=$(printf %02d $(( $(echo $n | sed "s/^0//") - 1 )))
	[ -f single/s_op$n.tflite ] || [ -f chain/s_op$n.tflite ] || continue
	s=single/s_op$n.tflite; [ -f $s ] || s=chain/s_op$n.tflite
	$C $(pre $p) grace_hopper.jpg --npu-anyway --runs 0 --dump-output ho/pre$p.bin >/dev/null 2>&1
	$C $(pre $n) grace_hopper.jpg --npu-anyway --runs 0 --dump-output ho/pre$n.bin >/dev/null 2>&1
	$C $s --input-raw ho/pre$p.bin --npu-anyway --runs 0 --dump-output ho/npu$n.bin >/dev/null 2>&1
	$C $s --input-raw ho/pre$p.bin --cpu --runs 0 --dump-output ho/cpu$n.bin >/dev/null 2>&1
	echo "op$n  alone: $(cmpb ho/npu$n.bin ho/cpu$n.bin)   chain: $(cmpb ho/pre$n.bin ho/npu$n.bin)"
done

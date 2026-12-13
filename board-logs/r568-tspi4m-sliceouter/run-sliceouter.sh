#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (c) 2026 Jiaxing Hu <gahing@gahingwoo.com>
#
# r553: the RK3588 int4 slice sums, slice-outer (111a987) against the row
# loop, Qwen3-4B W4A8 p512 on the TaishanPi 4M, r547's settings. One binary,
# the knob alone moves:
#   so0-prof  CHARSIU_NPU3588_W4_SLICE_OUTER=0 CHARSIU_NPU3588_PROF=1
#   so1-prof  CHARSIU_NPU3588_W4_SLICE_OUTER=1 CHARSIU_NPU3588_PROF=1
#   so0-plain CHARSIU_NPU3588_W4_SLICE_OUTER=0 (no clocks: the real prompt ms)
#   so1-plain CHARSIU_NPU3588_W4_SLICE_OUTER=1
# REPS interleaved. The text must hash the same in every arm.
#   ./run-sliceouter.sh Q4BKIT MODEL [REPS] 2>&1 | tee sliceouter.txt
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
QK=${1:?usage}; MF=${2:?usage}; REPS=${3:-3}
RUN=$HERE/charsiu_run
M=Qwen3-4B-Q8_0
for f in "$MF" "$QK/$M.gguf.aclip" "$QK/p512.txt" "$RUN"; do
	[ -f "$f" ] || { echo "missing $f"; exit 2; }
done
W4="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 \
CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 \
CHARSIU_NPU_W4_ACLIP=$QK/$M.gguf.aclip CHARSIU_NPU_W4_GROUP_TAIL=1 \
CHARSIU_NPU_INT8_LAYERS=1:ffn_down CHARSIU_NPU_ASPLIT=0"
arm_env() {
	case $1 in
	so0-prof)  echo "$W4 CHARSIU_NPU3588_W4_SLICE_OUTER=0 CHARSIU_NPU3588_PROF=1" ;;
	so1-prof)  echo "$W4 CHARSIU_NPU3588_W4_SLICE_OUTER=1 CHARSIU_NPU3588_PROF=1" ;;
	so0-plain) echo "$W4 CHARSIU_NPU3588_W4_SLICE_OUTER=0" ;;
	so1-plain) echo "$W4 CHARSIU_NPU3588_W4_SLICE_OUTER=1" ;;
	esac
}
temps() {
	t=""
	for z in /sys/class/thermal/thermal_zone*/temp; do
		[ -r "$z" ] && t="$t $(( $(cat "$z") / 1000 ))"
	done
	echo "# temps C:$t  memavail $(awk '/MemAvailable/ {print int($2/1024)}' /proc/meminfo) MB"
}
echo "# run-sliceouter $(sha256sum "$RUN" | cut -c1-12) charsiu_run ($("$RUN" --version 2>&1 | head -1)), $(date -u +%FT%TZ) $(uname -r) boot $(cut -c1-8 /proc/sys/kernel/random/boot_id)"
echo "# governor $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | tr '\n' ' ')"
echo "# other NPU users: $(pgrep -a 'charsiu|rknn' | grep -v run-sliceouter || echo none)"
temps
for rep in $(seq "$REPS"); do
	for a in so0-prof so1-prof so0-plain so1-plain; do
		tag=R$rep-$a
		# shellcheck disable=SC2046
		env $(arm_env $a) "$RUN" "$MF" -n 4 -c 4096 -t 4 --spec 0 --ignore-eos \
			-f "$QK/p512.txt" > "o-$tag.txt" 2> "e-$tag.txt"
		if grep -q "failed on core\|timed out" "e-$tag.txt"; then
			echo "STOP: an NPU job failed in e-$tag.txt; reboot is the user's call"
			exit 3
		fi
		h=$(sed '/^\[load /,$d' "o-$tag.txt" | sha256sum | cut -c1-16)
		echo "$tag $h $(grep -o 'prompt [0-9]* tok in [0-9]* ms' "o-$tag.txt")"
		grep -o "rk3588 NPU batched rounds.*\|rk3588 NPU prompt pipeline.*" "e-$tag.txt" | sed 's/^/#   /'
	done
	temps
done
echo "# done $(date -u +%FT%TZ)"

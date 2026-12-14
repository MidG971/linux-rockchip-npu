#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (c) 2026 Jiaxing Hu <gahing@gahingwoo.com>
#
# r576: CHARSIU_NPU3588_DEFER (a pipelined prompt round's sums and dequant
# under the next round's device time) on the TaishanPi 4M, Qwen3-4B W4A8,
# r575's environment. One boot, arms interleaved, nothing else on the NPU.
#
#   ./run-defer.sh Q4BKIT MODEL [REPS] 2>&1 | tee defer.txt
#
#   def1  CHARSIU_NPU3588_DEFER=1 (the commit's default)
#   def0  CHARSIU_NPU3588_DEFER=0 (the old order)
#   p512 x REPS each with -n 16, then p3800 once each with -n 16, then one
#   p512 PROF pair. def1 and def0 must print the same text (exact).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
QK=${1:?usage}; MF=${2:?usage}; REPS=${3:-3}
RUN=$HERE/charsiu_run
M=Qwen3-4B-Q8_0
for f in "$MF" "$QK/$M.gguf.aclip" "$QK/p512.txt" "$QK/p3800.txt" "$RUN"; do
	[ -f "$f" ] || { echo "missing $f"; exit 2; }
done
W4="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 \
CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 \
CHARSIU_NPU_W4_ACLIP=$QK/$M.gguf.aclip CHARSIU_NPU_W4_GROUP_TAIL=1 \
CHARSIU_NPU_INT8_LAYERS=1:ffn_down CHARSIU_NPU_ASPLIT=0 CHARSIU_NPU3588_W4_SLICE_OUTER=1"
temps() {
	t=""
	for z in /sys/class/thermal/thermal_zone*/temp; do
		[ -r "$z" ] && t="$t $(( $(cat "$z") / 1000 ))"
	done
	echo "# temps C:$t"
}
one() { # TAG ARM PROMPT EXTRA
	tag=$1
	# shellcheck disable=SC2086
	env $W4 CHARSIU_NPU3588_DEFER=$2 $4 "$RUN" "$MF" -n 16 -c 4096 -t 4 --spec 0 \
		--ignore-eos -f "$QK/$3.txt" > "o-$tag.txt" 2> "e-$tag.txt"
	if grep -q "failed on core\|timed out" "e-$tag.txt"; then
		echo "STOP: an NPU job failed in e-$tag.txt; reboot is the user's call"
		exit 3
	fi
	h=$(sed '/^\[load /,$d' "o-$tag.txt" | sha256sum | cut -c1-12)
	echo "$tag $h $(grep -o 'prompt [0-9]* tok in [0-9]* ms' "o-$tag.txt")"
	grep -o "deferred.*\|rk3588 NPU prompt pipeline.*" "e-$tag.txt" | sed 's/^/#   /'
}
echo "# run-defer $(sha256sum "$RUN" | cut -c1-12) ($("$RUN" --version 2>&1 | head -1)) $(date -u +%FT%TZ) $(uname -r) boot $(cut -c1-8 /proc/sys/kernel/random/boot_id)"
echo "# governor $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | sort -u | tr '\n' ' ') npu $(cat /sys/class/devfreq/*npu*/cur_freq 2>/dev/null | head -1)"
echo "# npu irqs on cpu: $(for d in /proc/irq/[0-9]*; do ls "$d" | grep -q 'npu' && cat "$d/smp_affinity_list"; done | tr '\n' ' ')"
echo "# other NPU users: $(pgrep -a 'charsiu|rknn' | grep -v run-defer || echo none)"
temps
for rep in $(seq "$REPS"); do
	one R$rep-p512-def1 1 p512 ""
	one R$rep-p512-def0 0 p512 ""
	temps
done
one p3800-def1 1 p3800 ""
one p3800-def0 0 p3800 ""
temps
one prof-def1 1 p512 CHARSIU_NPU3588_PROF=1
one prof-def0 0 p512 CHARSIU_NPU3588_PROF=1
temps
echo "# done $(date -u +%FT%TZ)"

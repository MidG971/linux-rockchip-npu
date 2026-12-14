#!/bin/sh
# r577: the W4 decode CPU share (CHARSIU_NPU3588_CPU_FRAC) on Qwen3-4B after
# the NPU interrupts moved to cpu7 (r572). 512 tokens of history, -n 64,
# arms interleaved, REPS rounds. Text must match across arms (exact split).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
QK=${1:?usage}; MF=${2:?usage}; REPS=${3:-2}
M=Qwen3-4B-Q8_0
W4="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 \
CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 \
CHARSIU_NPU_W4_ACLIP=$QK/$M.gguf.aclip CHARSIU_NPU_W4_GROUP_TAIL=1 \
CHARSIU_NPU_INT8_LAYERS=1:ffn_down CHARSIU_NPU_ASPLIT=0"
temps() { t=""; for z in /sys/class/thermal/thermal_zone*/temp; do t="$t $(( $(cat $z) / 1000 ))"; done; echo "# temps C:$t"; }
echo "# run-frac $(sha256sum $HERE/charsiu_run | cut -c1-12) $(date -u +%FT%TZ) boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) npu $(cat /sys/class/devfreq/*npu*/cur_freq) gov $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | sort -u | tr '\n' ' ')"
temps
for rep in $(seq $REPS); do
	for f in 0 0.08 0.12 0.15 0.20; do
		tag=R$rep-f$f
		# shellcheck disable=SC2086
		env $W4 CHARSIU_NPU3588_CPU_FRAC=$f $HERE/charsiu_run "$MF" -n 64 -c 4096 -t 4 --spec 0 \
			--ignore-eos -f $QK/p512.txt > o-$tag.txt 2> e-$tag.txt
		grep -q "failed on core\|timed out" e-$tag.txt && { echo "STOP: NPU job failed ($tag)"; exit 3; }
		echo "$tag $(sed '/^\[load /,$d' o-$tag.txt | sha256sum | cut -c1-12) $(grep -o 'gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o-$tag.txt)"
	done
	temps
done
echo "# done $(date -u +%FT%TZ)"

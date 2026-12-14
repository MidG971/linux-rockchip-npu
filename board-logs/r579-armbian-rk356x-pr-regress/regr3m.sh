#!/bin/sh
# 3M regression arm: charsiu Qwen3-0.6B on the NPU (r573 env) and MobileNet V1/V2 via Teflon (r571 lib)
set -u
TAG=$1; V=$HOME/vision-rel; O=$HOME/regr3m; mkdir -p $O
P=$HOME/regr3m/prompt.txt
[ -f $P ] || printf 'Write a short story about a lighthouse keeper who finds a message in a bottle. Describe the storm, the bottle, and what the message says, in plain words.\n' > $P
echo "# $TAG $(uname -r) $(date -u +%FT%TZ) rocket $(cat /sys/module/rocket/srcversion 2>/dev/null) gov $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | sort -u | tr '\n' ' ')"
for r in 1 2; do
	CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 charsiu run $HOME/zoo/Qwen3-0.6B-Q8_0.gguf -n 128 -t 4 --spec 0 --ignore-eos -f $P > $O/o-$TAG-$r.txt 2> $O/e-$TAG-$r.txt
	echo "$TAG llm r$r $(sed '/^\[load /,$d' $O/o-$TAG-$r.txt | sha256sum | cut -c1-12) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' $O/o-$TAG-$r.txt | tr '\n' ' ') npu=$(grep -c 'NPU' $O/e-$TAG-$r.txt) fail=$(grep -c 'failed on core\|timed out' $O/e-$TAG-$r.txt)"
done
for m in mobilenet_v1 mobilenet_v2; do
	cd $V && LD_LIBRARY_PATH=$V ./charsiu_classify ${m}_1.0_224_quant.tflite grace_hopper.jpg --labels imagenet_1001.labels --compare 2>&1 | grep -E "NPU against CPU|ms a picture|refus|error" | head -3 | sed "s/^/$TAG $m: /"
done
dmesg 2>/dev/null | grep -ciE "rocket.*(timed out|fault)|iommu.*fault" | sed "s/^/$TAG dmesg-bad: /"

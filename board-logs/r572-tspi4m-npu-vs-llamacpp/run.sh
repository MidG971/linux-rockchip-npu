#!/bin/sh
# r572: RK3588 Qwen3-0.6B, charsiu on the NPU against llama.cpp on the CPU,
# one boot. charsiu: r491 protocol (-t 4, --spec 0, 540 bytes of long.txt,
# -n 128, CHARSIU_NO_WCACHE=1). llama.cpp: llama-bench pp128/tg128, -t 4,
# taskset to the four A76 (cpu4-7).
cd "$(dirname "$0")"
Z=~/zoo; M=$Z/Qwen3-0.6B-Q8_0.gguf; PROMPT=$(head -c 540 ~/r440/long.txt)
echo "# $(date -u +%FT%TZ) $(uname -r) governors $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | sort -u | tr "\n" " ") npu $(cat /sys/class/devfreq/fdab0000.npu/cur_freq) Hz min $(cat /sys/class/devfreq/fdab0000.npu/min_freq)"
B="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3"
W4="$B CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_ACLIP=$M.aclip"
W8="$B CHARSIU_NPU_W4V=0"
for r in 1 2 3; do
  for a in w4 w8; do
    [ $a = w4 ] && E=$W4 || E=$W8
    env $E ./charsiu_run $M -n 128 -t 4 --spec 0 -p "$PROMPT" > o-$a-$r.txt 2> e-$a-$r.txt
    echo "charsiu $a r$r: $(grep -h -E "tok/s|prompt" e-$a-$r.txt | tail -2 | tr "\n" " ") text $(sha256sum < o-$a-$r.txt | cut -c1-16)"
  done
done
for q in Q4_0 Q8_0; do
  f=$(ls ~/r440/Qwen3-0.6B-$q.gguf $Z/Qwen3-0.6B-$q.gguf 2>/dev/null | head -1)
  echo "## llama-bench $q ($f)"
  taskset -c 4-7 ~/r445/llama-bench -m $f -t 4 -p 128 -n 128 -r 3 2>/dev/null | grep -E "pp128|tg128"
done

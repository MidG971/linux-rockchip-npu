#!/bin/sh
# r523: 3M prompt A/B, wf/general f3bbc2b (old) vs wf/rel1 78ca7d4 (new), same boot, interleaved
cd ~/zoo-kit
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536 CHARSIU_CPUS=4-7 CHARSIU_KV16=1"
for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor; do echo "# $g $(cat $g)"; done
for m in Qwen3-0.6B-Q8_0 SmolLM2-1.7B-Instruct-Q4_0 Qwen3-1.7B-Q8_0; do
 for r in 1 2 3; do for a in old new newnc; do
  case $a in old) B=~/run.old; X="CHARSIU_WCACHE=0";; new) B=~/run.new; X="";; newnc) B=~/run.new; X="CHARSIU_WCACHE=0";; esac
  o=$(env $E $X $B /home/gahingwoo/zoo/$m.gguf -f long.txt -n 32 --spec 0 --ignore-eos -c 2048 -t 4 2>/dev/null)
  echo "$m rep$r $a $(echo "$o" | sed '/^\[load/d' | sha256sum | cut -c1-12) $(echo "$o" | grep -o '\[load[^]]*\]')"
 done; done
done
echo R523DONE

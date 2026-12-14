#!/bin/sh
# r581: Qwen3-4B W4A8 decode (7-token prompt, -n 128), interleaved, 2 rounds:
# the decode sum pool threshold and the head's CPU share
set -u
K=$HOME/charsiu-rk3588-kit-defer; QK=$HOME/charsiu-rk3588-kit-q4b; M=Qwen3-4B-Q8_0
W4="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_ACLIP=$QK/$M.gguf.aclip CHARSIU_NPU_W4_GROUP_TAIL=1 CHARSIU_NPU_INT8_LAYERS=1:ffn_down CHARSIU_NPU_ASPLIT=0"
echo "Tell me about lighthouses." > /tmp/short.txt
temps() { t=""; for z in /sys/class/thermal/thermal_zone*/temp; do t="$t $(( $(cat $z) / 1000 ))"; done; echo "# temps C:$t"; }
echo "# run-dknobs $(date -u +%FT%TZ) npu $(cat /sys/class/devfreq/*npu*/cur_freq) gov $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | sort -u | tr '\n' ' ')"
temps
for rep in 1 2; do
	for a in base sp512 sp2048 sp0 fh010 fh020; do
		case $a in
		base) E="CHARSIU_NPU3588_SUM_POOL=1024 CHARSIU_NPU3588_CPU_FRAC_HEAD=0" ;;
		sp512) E="CHARSIU_NPU3588_SUM_POOL=512 CHARSIU_NPU3588_CPU_FRAC_HEAD=0" ;;
		sp2048) E="CHARSIU_NPU3588_SUM_POOL=2048 CHARSIU_NPU3588_CPU_FRAC_HEAD=0" ;;
		sp0) E="CHARSIU_NPU3588_SUM_POOL=0 CHARSIU_NPU3588_CPU_FRAC_HEAD=0" ;;
		fh010) E="CHARSIU_NPU3588_SUM_POOL=1024 CHARSIU_NPU3588_CPU_FRAC_HEAD=0.10" ;;
		fh020) E="CHARSIU_NPU3588_SUM_POOL=1024 CHARSIU_NPU3588_CPU_FRAC_HEAD=0.20" ;;
		esac
		env $W4 $E $K/charsiu_run $HOME/r466-models/$M.gguf -n 128 -c 4096 -t 4 --spec 0 --ignore-eos -f /tmp/short.txt > $K/o-dk-$rep-$a.txt 2> $K/e-dk-$rep-$a.txt
		grep -q "failed on core\|timed out" $K/e-dk-$rep-$a.txt && { echo "STOP $a"; exit 3; }
		echo "R$rep $a $(sed '/^\[load /,$d' $K/o-dk-$rep-$a.txt | sha256sum | cut -c1-12) $(grep -o 'gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' $K/o-dk-$rep-$a.txt)"
	done
	temps
done

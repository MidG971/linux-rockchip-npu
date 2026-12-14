#!/bin/sh
# 4M regression arm: Qwen3-4B W4A8 (r575 env) p512 -n 16 and Qwen3-0.6B w8a8 -n 64 on the NPU, twice each
# (the 0.6B arm needs CHARSIU_NPU=1: without it it runs on the CPU and prints another text)
set -u
K=$HOME/charsiu-rk3588-kit-defer; QK=$HOME/charsiu-rk3588-kit-q4b; M=Qwen3-4B-Q8_0; TAG=$1
W4="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_ACLIP=$QK/$M.gguf.aclip CHARSIU_NPU_W4_GROUP_TAIL=1 CHARSIU_NPU_INT8_LAYERS=1:ffn_down CHARSIU_NPU_ASPLIT=0"
echo "# $TAG rocket $(sha256sum /sys/module/rocket/notes/.note.gnu.build-id 2>/dev/null | cut -c1-12) $(date -u +%FT%TZ) npu $(cat /sys/class/devfreq/*npu*/cur_freq)"
for r in 1 2; do
	env $W4 $K/charsiu_run $HOME/r466-models/$M.gguf -n 16 -c 4096 -t 4 --spec 0 --ignore-eos -f $QK/p512.txt > $K/o-$TAG-4b-$r.txt 2> $K/e-$TAG-4b-$r.txt
	echo "$TAG 4b r$r $(sed '/^\[load /,$d' $K/o-$TAG-4b-$r.txt | sha256sum | cut -c1-12) $(grep -o 'prompt [0-9]* tok in [0-9]* ms' $K/o-$TAG-4b-$r.txt) fail=$(grep -c 'failed on core\|timed out' $K/e-$TAG-4b-$r.txt)"
	CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 $K/charsiu_run $HOME/zoo/Qwen3-0.6B-Q8_0.gguf -n 64 -t 4 --spec 0 --ignore-eos -f $QK/p512.txt > $K/o-$TAG-06-$r.txt 2> $K/e-$TAG-06-$r.txt
	echo "$TAG 0.6b r$r $(sed '/^\[load /,$d' $K/o-$TAG-06-$r.txt | sha256sum | cut -c1-12) $(grep -o 'prompt [0-9]* tok in [0-9]* ms\|gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' $K/o-$TAG-06-$r.txt | tr '\n' ' ') npu=$(grep -c 'rk3588 NPU' $K/e-$TAG-06-$r.txt) fail=$(grep -c 'failed on core\|timed out' $K/e-$TAG-06-$r.txt)"
done

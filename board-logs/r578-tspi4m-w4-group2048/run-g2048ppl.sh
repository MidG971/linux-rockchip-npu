#!/bin/sh
# r578: W4 scale group 2048 against 1024 on Qwen3-4B (TaishanPi 4M): WikiText-2 ppl, 32 x 512, --batch
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
QK=$HOME/charsiu-rk3588-kit-q4b; M=Qwen3-4B-Q8_0; MF=$HOME/r466-models/$M.gguf
B="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP_TAIL=1 CHARSIU_NPU_INT8_LAYERS=1:ffn_down CHARSIU_NPU_ASPLIT=0"
echo "# run-g2048ppl $(sha256sum $HERE/charsiu_ppl | cut -c1-12) $(date -u +%FT%TZ) boot $(cut -c1-8 /proc/sys/kernel/random/boot_id)"
for a in g1024aclip g1024plain g2048plain; do
	case $a in
	g1024aclip) E="CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU3588_KSLICE=1024 CHARSIU_NPU_W4_ACLIP=$QK/$M.gguf.aclip" ;;
	g1024plain) E="CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU3588_KSLICE=1024" ;;
	g2048plain) E="CHARSIU_NPU_W4_GROUP=2048 CHARSIU_NPU_KMAX=2048 CHARSIU_NPU3588_KSLICE=2048" ;;
	esac
	# shellcheck disable=SC2086
	env $B $E $HERE/charsiu_ppl $MF $QK/wiki.test.raw -c 512 --prefix 257 --windows 32 --batch > p-$a.txt 2>&1
	grep -q "failed on core\|timed out" p-$a.txt && { echo "STOP $a"; exit 3; }
	echo "$a $(grep -o 'fnv64 [0-9a-f]*\|ppl [0-9.]*  over' p-$a.txt | tail -2 | tr '\n' ' ')"
done
echo "# done $(date -u +%FT%TZ)"

#!/bin/sh
# r585b: the same module A/B on Qwen3-4B W4A8 (r575 env), 7-token prompt, -n 128
# W4A8, 540 bytes of long.txt, -n 128, --spec 0), r572's charsiu_run, one boot,
# rocket r438 (DVFS only) against the PR build (adds Midgy's "keep the IOMMU
# domain attached across jobs"), interleaved twice. Run as root.
set -u
H=/home/gahingwoo; C=$H/cmp-r572
QK=$H/charsiu-rk3588-kit-q4b; M=$H/r466-models/Qwen3-4B-Q8_0.gguf; PROMPT="Tell me about lighthouses."
W4="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_ACLIP=$QK/Qwen3-4B-Q8_0.gguf.aclip CHARSIU_NPU_W4_GROUP_TAIL=1 CHARSIU_NPU_INT8_LAYERS=1:ffn_down CHARSIU_NPU_ASPLIT=0"
swap() { rmmod rocket; insmod $1; sleep 2; sh $H/npu1g.sh; }
echo "# r585 $(date -u +%FT%TZ) boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) irqs $(for d in /proc/irq/[0-9]*; do ls $d | grep -q npu && printf '%s ' $(cat $d/smp_affinity_list); done)"
for round in 1 2; do
	for k in r438 pr2; do
		[ $k = r438 ] && swap $H/r438/rocket.ko || swap $H/rocket-pr2.ko
		for r in 1 2; do
			env $W4 $H/charsiu-rk3588-kit-defer/charsiu_run $M -n 128 -c 4096 -t 4 --ignore-eos --spec 0 -p "$PROMPT" > /tmp/m-o.txt 2> /tmp/m-e.txt
			echo "$k round$round r$r: $(grep -h -o 'gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' /tmp/m-e.txt /tmp/m-o.txt | head -1) text $(sha256sum < /tmp/m-o.txt | cut -c1-12)"
		done
	done
done
swap $H/r438/rocket.ko
echo "# irqs after $(for d in /proc/irq/[0-9]*; do ls $d | grep -q npu && printf '%s ' $(cat $d/smp_affinity_list); done)"

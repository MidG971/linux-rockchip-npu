#!/bin/sh
# r587: kernel-preview-1's own rocket.ko against rocket-pr2.ko (r585), r585's protocol, one boot, interleaved. Run as root.
set -u
H=/home/gahingwoo; C=$H/cmp-r572
M=$H/zoo/Qwen3-0.6B-Q8_0.gguf; PROMPT=$(head -c 540 $H/r440/long.txt)
W4="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_ACLIP=$M.aclip"
IT=/lib/modules/$(uname -r)/kernel/drivers/accel/rocket/rocket.ko
swap() { rmmod rocket; insmod $1; sleep 2; sh $H/npu1g.sh; }
irqs() { for d in /proc/irq/[0-9]*; do ls $d | grep -q npu && printf '%s ' $(cat $d/smp_affinity_list); done; }
echo "# r587 $(date -u +%FT%TZ) boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) irqs $(irqs)"
for round in 1 2; do
	for k in preview pr2; do
		[ $k = preview ] && swap $IT || swap $H/rocket-pr2.ko
		for r in 1 2 3; do
			env $W4 $C/charsiu_run $M -n 128 -t 4 --spec 0 -p "$PROMPT" > /tmp/m-o.txt 2> /tmp/m-e.txt
			echo "$k round$round r$r: $(grep -h -o 'gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' /tmp/m-e.txt /tmp/m-o.txt | head -1) text $(sha256sum < /tmp/m-o.txt | cut -c1-12) irqs $(irqs)"
		done
	done
done
swap $IT

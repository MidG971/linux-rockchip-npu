#!/bin/sh
# r584: the TaishanPi 4M boot-to-boot spread. Run once per boot, as root,
# right after the boot (setup included), and once more later in the same
# boot. Appends to ~gahingwoo/boot2boot.txt.
#
#   A  charsiu Qwen3-4B W4A8 (r575 env), 7-token prompt, -n 128: decode
#   B  the same with CHARSIU_NPU3588_CPU_FRAC=0: the NPU alone reads weights
#   C  llama.cpp llama-bench Qwen3-0.6B Q4_0 tg128 -t 4 on 4-7: CPU alone
# three interleaved rounds, plus the state a slow boot could come from.
set -u
H=/home/gahingwoo
OUT=$H/boot2boot.txt
K=$H/charsiu-rk3588-kit-defer; QK=$H/charsiu-rk3588-kit-q4b; M=Qwen3-4B-Q8_0
TAG=${1:-run}
if ! lsmod | grep -q '^rocket '; then
	modprobe -a drm_shmem_helper gpu_sched
	insmod $H/r438/rocket.ko
	sleep 2
fi
D=/sys/class/devfreq/fdab0000.npu
echo 1000000000 > $D/max_freq; echo 1000000000 > $D/min_freq
for g in /sys/devices/system/cpu/cpufreq/policy*/scaling_governor; do echo performance > $g; done
echo "Tell me about lighthouses." > /tmp/b2b-short.txt
W4="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU3588_W4=1 CHARSIU_NPU_W4V=1 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_ACLIP=$QK/$M.gguf.aclip CHARSIU_NPU_W4_GROUP_TAIL=1 CHARSIU_NPU_INT8_LAYERS=1:ffn_down CHARSIU_NPU_ASPLIT=0"
state() {
	echo "#  temps C: $(for z in /sys/class/thermal/thermal_zone*/temp; do printf ' %d' $(( $(cat $z) / 1000 )); done)"
	echo "#  memavail $(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo) MB, swap used $(awk '/SwapTotal/{t=$2}/SwapFree/{f=$2}END{print int((t-f)/1024)}' /proc/meminfo) MB, anon huge $(awk '/AnonHugePages/{print int($2/1024)}' /proc/meminfo) MB"
	echo "#  buddy Normal: $(awk '/Normal/{$1=$2=$3=$4="";print}' /proc/buddyinfo)"
	echo "#  cpufreq cur: $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_cur_freq | tr '\n' ' ') npu $(cat $D/cur_freq)"
}
{
echo "== $TAG $(date -u +%FT%TZ) boot $(cut -c1-8 /proc/sys/kernel/random/boot_id) up $(awk '{print int($1)}' /proc/uptime) s $(uname -r)"
echo "#  npu irqs: $(for d in /proc/irq/[0-9]*; do ls $d | grep -q npu && printf '%s->%s ' $(basename $d) $(cat $d/smp_affinity_list); done)"
echo "#  thp $(cat /sys/kernel/mm/transparent_hugepage/enabled) / defrag $(cat /sys/kernel/mm/transparent_hugepage/defrag)"
state
for r in 1 2 3; do
	env $W4 $K/charsiu_run $H/r466-models/$M.gguf -n 128 -c 4096 -t 4 --spec 0 --ignore-eos -f /tmp/b2b-short.txt > /tmp/b2b-a.txt 2> /tmp/b2b-ae.txt
	a=$(grep -o 'gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' /tmp/b2b-a.txt | grep -o '[0-9.]* tok/s')
	env $W4 CHARSIU_NPU3588_CPU_FRAC=0 $K/charsiu_run $H/r466-models/$M.gguf -n 128 -c 4096 -t 4 --spec 0 --ignore-eos -f /tmp/b2b-short.txt > /tmp/b2b-b.txt 2> /tmp/b2b-be.txt
	b=$(grep -o 'gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' /tmp/b2b-b.txt | grep -o '[0-9.]* tok/s')
	c=$(taskset -c 4-7 $H/r445/llama-bench -m $H/r440/Qwen3-0.6B-Q4_0.gguf -t 4 -p 0 -n 128 -r 2 2>/dev/null | grep tg128 | awk -F'|' '{print $(NF-1)}' | tr -d ' ')
	echo "R$r A $a  B $b  C $c t/s  textA $(sed '/^\[load /,$d' /tmp/b2b-a.txt | sha256sum | cut -c1-8) failA $(grep -c 'failed on core\|timed out' /tmp/b2b-ae.txt)"
done
state
} >> $OUT 2>&1

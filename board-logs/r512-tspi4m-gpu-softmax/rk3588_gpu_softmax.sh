#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (c) 2026 Jiaxing Hu <gahing@gahingwoo.com>
#
# CHARSIU_GPU_SOFTMAX on the RK3588 (TaishanPi 4M): the long-prompt
# attention's softmax shared between the Mali-G610 (Vulkan, panvk, on the
# NPU's BOs imported as dma-bufs) and the CPU pool, against the CPU alone,
# in one boot, arms interleaved rep by rep.
#
#   sudo sh rk3588_gpu_softmax.sh MODEL.gguf [REPS] 2>&1 | tee gsoft.txt
#
# Root, because it pins the GPU at its top OPP for the run (devfreq governor
# performance with the GPU's runtime PM held on: with the 200 MHz
# opp-suspend in the Armbian DT, every runtime suspend otherwise leaves it
# at 200 MHz, docs/mali-notes.md) and the CPU governors at performance; all
# put back at exit.
#
# The kit directory (this script's) holds charsiu_run and charsiu_ppl (the
# dynamic desk builds: the static ones cannot load libvulkan), chat_quality.sh,
# .py and .txt, and longcat.txt (whole: about 3790 Qwen3 tokens; the first
# 12513 bytes 3407). REPS defaults to 3; LENS (default "12513 13930").
# EXTRA: the model's own knobs (the Qwen3-4B W4 kit's, for instance).
#
# Arms (on top of E and EXTRA; LATTN at its defaults: from 1024, PARTS 4,
# SQ 2, FEXP 0):
#   cpu   CHARSIU_GPU_SOFTMAX=0: the control
#   g50   CHARSIU_GPU_SOFTMAX=1 CHARSIU_GPU_SOFTMAX_FRAC=0.5
#   g65   ... FRAC=0.65 (the default)
#   g80   ... FRAC=0.8
#   g100  ... FRAC=1: the GPU alone
# NOT EXACT: the GPU arms' text may differ from cpu's (each arm's own sha
# should repeat across reps). What to read: (1) prompt ms per arm; (2) the
# lattn line's softmax ms, and the GPU line: "ms CPU share A, wait for the
# GPU past it B" -- B near 0 means the GPU finished first (raise FRAC), B
# large means the CPU did (lower it); "0 fallbacks"; (3) PPL=1 (default):
# charsiu_ppl over longcat.txt at 3407 positions, cpu against g65 and g100,
# within noise is the gate; CHAT=1 (default): tests/chat_quality.sh with g65
# and LATTN_MIN=0, 0 FAIL and at most 2 MISS is the gate.
#
# A wait that times out turns the NPU off for the rest of that process
# ("failed"); this script then STOPS, and reboot by hand.
set -u
KIT=$(cd "$(dirname "$0")" && pwd)
MF=${1:?usage: rk3588_gpu_softmax.sh MODEL.gguf [REPS]}
REPS=${2:-3}
LENS=${LENS:-"12513 13930"}
PPL=${PPL:-1}
CHAT=${CHAT:-1}
EXTRA=${EXTRA:-}
RUN=$KIT/charsiu_run
W=${W:-$HOME/gsoft}
mkdir -p "$W" && cd "$W" || exit 2
[ -f "$MF" ] || { echo "no $MF"; exit 2; }
[ -x "$RUN" ] || { echo "no $RUN"; exit 2; }
[ -f "$KIT/longcat.txt" ] || { echo "no $KIT/longcat.txt"; exit 2; }
[ "$(id -u)" = 0 ] || echo "# WARN: not root: the GPU and CPU clocks cannot be pinned"

E="CHARSIU_NO_WCACHE=1 CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU3588_LATTN=1 CHARSIU_NPU3588_LATTN_MIN=1024 CHARSIU_DIAG=1"
ARMS=${ARMS:-"cpu g50 g65 g80 g100"}
arm_env() {
	case $1 in
	cpu) echo "CHARSIU_GPU_SOFTMAX=0" ;;
	g50) echo "CHARSIU_GPU_SOFTMAX=1 CHARSIU_GPU_SOFTMAX_FRAC=0.5" ;;
	g65) echo "CHARSIU_GPU_SOFTMAX=1 CHARSIU_GPU_SOFTMAX_FRAC=0.65" ;;
	g80) echo "CHARSIU_GPU_SOFTMAX=1 CHARSIU_GPU_SOFTMAX_FRAC=0.8" ;;
	g100) echo "CHARSIU_GPU_SOFTMAX=1 CHARSIU_GPU_SOFTMAX_FRAC=1" ;;
	esac
}

# the GPU at its top OPP, runtime PM held on; restored at exit
GDF=$(ls -d /sys/class/devfreq/*gpu* 2>/dev/null | head -1)
CPUGOV=""
for p in /sys/devices/system/cpu/cpufreq/policy*; do CPUGOV="$CPUGOV $p=$(cat $p/scaling_governor)"; done
if [ -n "$GDF" ]; then
	GDEV=$(readlink -f "$GDF/device")
	GGOV=$(cat "$GDF/governor")
	GCTL=$(cat "$GDEV/power/control")
fi
restore() {
	for pg in $CPUGOV; do echo "${pg#*=}" > "${pg%%=*}/scaling_governor" 2>/dev/null; done
	if [ -n "$GDF" ]; then
		echo on > "$GDEV/power/control" 2>/dev/null
		echo "$GGOV" > "$GDF/governor" 2>/dev/null
		echo "$GCTL" > "$GDEV/power/control" 2>/dev/null
	fi
}
trap restore EXIT
for p in /sys/devices/system/cpu/cpufreq/policy*; do echo performance > $p/scaling_governor 2>/dev/null; done
if [ -n "$GDF" ]; then
	echo on > "$GDEV/power/control" 2>/dev/null
	sleep 0.3
	echo simple_ondemand > "$GDF/governor" 2>/dev/null
	echo performance > "$GDF/governor" 2>/dev/null
fi

echo "# gsoft $(sha256sum "$RUN" | cut -c1-12) charsiu_run, $(date -u +%FT%TZ) $(uname -r) boot $(cut -c1-8 /proc/sys/kernel/random/boot_id)"
"$RUN" --version 2>&1 | head -1 | sed 's/^/# /'
echo "# model $MF $(ls -l "$MF" | awk '{print $5}') bytes; fixed: $E $EXTRA -c 4096 -n 16 -t 4 --spec 0"
echo "# cpu governors: $(cat /sys/devices/system/cpu/cpufreq/policy*/scaling_governor | sort | uniq -c | tr '\n' ' ')"
[ -n "$GDF" ] && echo "# gpu: governor $(cat $GDF/governor) cur $(cat $GDF/cur_freq) runtime PM $(cat $GDEV/power/control)"
echo "# mesa: $(dpkg-query -W -f '${Package} ${Version};' 'mesa-vulkan-drivers' 'libvulkan1' 2>/dev/null)"
echo "# other NPU users: $(pgrep -a 'charsiu|rknn' | grep -v rk3588_gpu_softmax || echo none)"
echo "# mem: $(free -m | awk '/Mem:/ {print $2" total, "$7" available"}') MB; temps $(cat /sys/class/thermal/thermal_zone*/temp | tr '\n' ' ')"
for n in $LENS; do head -c "$n" "$KIT/longcat.txt" > "long-$n.txt"; done

stop_if_failed() { # FILE
	if grep -q "failed on core\|long-prompt attention failed" "$1"; then
		echo "STOP: an NPU job failed in $1:"
		grep "failed" "$1"
		echo "the NPU is off for that process; nothing else is run. Reboot by hand."
		exit 3
	fi
}

echo "== REP BYTES ARM text SHA | prompt N tok in T ms | lattn stage ms | GPU softmax | gpu MHz"
for r in $(seq 1 "$REPS"); do
	for n in $LENS; do
		for a in $ARMS; do
			env $E $EXTRA $(arm_env "$a") "$RUN" "$MF" -c 4096 -n 16 -t 4 --spec 0 \
				-f "long-$n.txt" > o.txt 2> "e-$a-$n-$r.txt"
			stop_if_failed "e-$a-$n-$r.txt"
			echo "$r $n $a text $(sed '/^\[load/,$d' o.txt | sha256sum | cut -c1-8)" \
				"| $(grep -o 'prompt [0-9]* tok in [0-9]* ms' o.txt)" \
				"| $(grep -m1 'long-prompt attention (' "e-$a-$n-$r.txt" |
					grep -oE '[0-9]+ refused|ms mirror.*' | tr '\n' ' ')" \
				"| $(grep -m1 -E 'rk3588 GPU softmax|GPU softmax .CHARSIU_GPU_SOFTMAX. off' "e-$a-$n-$r.txt" | sed 's/^charsiu: //')" \
				"| $([ -n "$GDF" ] && echo $(( $(cat $GDF/cur_freq) / 1000000 )))"
		done
		echo "# temps $(cat /sys/class/thermal/thermal_zone*/temp | tr '\n' ' ')"
	done
done

if [ "$PPL" = 1 ]; then
	echo "== ppl (charsiu_ppl longcat.txt -n 3407 --batch, CHARSIU_PREFILL_CHUNK=256): fnv64, ppl"
	for a in cpu g65 g100; do
		env $E $EXTRA $(arm_env "$a") CHARSIU_PREFILL_CHUNK=256 "$KIT/charsiu_ppl" "$MF" "$KIT/longcat.txt" \
			-c 4096 -n 3407 --batch > p.txt 2> "pe-$a.txt"
		stop_if_failed "pe-$a.txt"
		echo "ppl $a $(grep -oE 'fnv64 [0-9a-f]+' "pe-$a.txt") $(grep -oE '^ppl [0-9.]+' p.txt)" \
			"| $(grep -m1 -E 'rk3588 GPU softmax|GPU softmax .CHARSIU_GPU_SOFTMAX. off' "pe-$a.txt" | sed 's/^charsiu: //')"
	done
fi
if [ "$CHAT" = 1 ]; then
	echo "== chat quality (tests/chat_quality.sh), LATTN_MIN=0 so every prompt takes the arm"
	for a in cpu g65; do
		CHARSIU_RUN=$RUN sh "$KIT/chat_quality.sh" "$MF" $E $EXTRA $(arm_env "$a") \
			CHARSIU_NPU3588_LATTN_MIN=0 > "cq-$a.txt" 2>&1
		echo "chat $a rc $? $(tail -1 "cq-$a.txt")"
	done
fi
echo GSOFTDONE

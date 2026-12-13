#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (c) 2026 Jiaxing Hu <gahing@gahingwoo.com>
#
# RK3576 PROMPT-PATH ARMS, ONE BOOT, INTERLEAVED (wf/pipe3576).
#
# Every arm must leave the numbers alone, so every arm is judged twice: the
# greedy text of each prompt and charsiu_ppl's logits fnv64 must equal the
# def arm's, model by model. Only then does its prompt time count.
#
#   def      today's path
#   pipe     CHARSIU_PREFILL_PIPE76=1: a chunk as two halves, every round
#            deferred, each half's read gathered in the other half's fence
#   group0   CHARSIU_NPU_BATCH_GROUP=0: q k v and gate up as deferred per
#            tensor calls instead of one group call ("UNMEASURED ON BATCHED
#            PREFILL" in llama.c)
#   rsplit   CHARSIU_NPU_ROWSPLIT=32: each deferred call cut in two halves of
#            rows (an older form of the same overlap, o not included)
#   pchunk   pipe with CHARSIU_PREFILL_CHUNK=240 (halves of 120)
#   pread    CHARSIU_NPU_POOL_READ=1: every batched read on the pool, not
#            only above the derived threshold
#
# Models: Qwen3-0.6B Q8_0, Qwen3-1.7B Q8_0 (validated, tables beside them),
# SmolLM2-1.7B Q4_0 (not validated). Prompts: ~520 and ~1500 tokens cut from
# long.txt; -n 32, greedy, 2 reps. charsiu_ppl: long.txt -n 320 --batch,
# chunks of 160 (240 in pchunk).
# The weight cache is on (CHARSIU_WCACHE=1, under $OUT/xdg) so a start is
# not mostly staging; the first run of each model writes it.
#
# usage: sh board_pipe_3576.sh [charsiu_run] [charsiu_ppl] [zoo]
#   defaults ~/charsiu_run.pipe3576 ~/charsiu_ppl.pipe3576 /home/gahingwoo/zoo
#   long.txt in KIT (default: beside this script). ARMS="def pipe" to narrow.
set -u
KIT=${KIT:-$(cd "$(dirname "$0")" && pwd)}
RUN=${1:-$HOME/charsiu_run.pipe3576}
PPL=${2:-$HOME/charsiu_ppl.pipe3576}
ZOO=${3:-/home/gahingwoo/zoo}
OUT=${OUT:-$HOME/pipe-3576}
ARMS=${ARMS:-"def pipe group0 rsplit pchunk pread"}
MODELS=${MODELS:-"Qwen3-0.6B-Q8_0 Qwen3-1.7B-Q8_0 SmolLM2-1.7B-Instruct-Q4_0"}
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU_W4V=1 CHARSIU_DIAG=1 CHARSIU_WCACHE=1"
mkdir -p "$OUT/xdg" && cd "$OUT" || exit 1
[ -x "$RUN" ] || { echo "no $RUN"; exit 1; }
[ -r "$KIT/long.txt" ] || { echo "no $KIT/long.txt"; exit 1; }

# ~520 and ~1500 tokens: words of long.txt, wrapped round if short
awk -v w=400  'BEGIN{RS="[ \t\n]+"} {a[n++]=$0} END{for(i=0;i<w;i++) printf "%s ", a[i%n]; print ""}' "$KIT/long.txt" > p520.txt
awk -v w=1150 'BEGIN{RS="[ \t\n]+"} {a[n++]=$0} END{for(i=0;i<w;i++) printf "%s ", a[i%n]; print ""}' "$KIT/long.txt" > p1500.txt

cool() {
	w=0
	while [ "$(cat /sys/class/thermal/thermal_zone1/temp)" -gt 65000 ] && [ $w -lt 300 ]; do
		sleep 5; w=$((w + 5))
	done
}
temp() { echo $(( $(cat /sys/class/thermal/thermal_zone1/temp) / 1000 )); }
hash() { sed '/^\[load/,$d' "$1" | sha256sum | cut -c1-8; }
arm_env() {
	case $1 in
	def)    echo "" ;;
	pipe)   echo "CHARSIU_PREFILL_PIPE76=1" ;;
	group0) echo "CHARSIU_NPU_BATCH_GROUP=0" ;;
	rsplit) echo "CHARSIU_NPU_ROWSPLIT=32" ;;
	pchunk) echo "CHARSIU_PREFILL_PIPE76=1 CHARSIU_PREFILL_CHUNK=240" ;;
	pread)  echo "CHARSIU_NPU_POOL_READ=1" ;;
	esac
}

echo "# pipe-3576 $(date -u +%FT%TZ) $(uname -r) $($RUN --version 2>&1 | head -1)"
echo "# governor $(cat /sys/devices/system/cpu/cpufreq/policy4/scaling_governor)"
echo "== prompt time and text (2 reps, arms interleaved)"
for M in $MODELS; do
	[ -f "$ZOO/$M.gguf" ] || { echo "skip $M: not in $ZOO"; continue; }
	# warm the weight cache once, outside the timed arms
	env $E XDG_CACHE_HOME="$OUT/xdg" "$RUN" "$ZOO/$M.gguf" -n 1 -t 4 --spec 0 -p "Hi" > /dev/null 2>&1
	for P in p520 p1500; do
		for rep in 1 2; do
			for a in $ARMS; do
				cool; t0=$(temp)
				env $E XDG_CACHE_HOME="$OUT/xdg" $(arm_env $a) "$RUN" "$ZOO/$M.gguf" \
					-f "$P.txt" -n 32 -t 4 -c 2048 --spec 0 > o.txt 2> e.txt
				rc=$?
				echo "$M $P $a rep$rep rc=$rc text $(hash o.txt) | $(grep -o 'prompt [0-9]* tok in [0-9]* ms' o.txt | head -1) | $(grep -o 'gen [0-9]* tok in [0-9]* ms, [0-9.]* tok/s' o.txt | head -1) | ${t0}->$(temp)C$(grep -q 'RK3576 prompt pipeline' e.txt && echo ' | piped')"
			done
		done
	done
done

echo "== charsiu_ppl logits fnv64 per arm (must equal def's)"
if [ -x "$PPL" ]; then
	for M in $MODELS; do
		[ -f "$ZOO/$M.gguf" ] || continue
		for a in $ARMS; do
			cool
			env $E CHARSIU_PREFILL_CHUNK=160 $(arm_env $a) "$PPL" "$ZOO/$M.gguf" "$KIT/long.txt" -n 320 --batch > p.txt 2>&1
			echo "$M ppl $a $(grep -o 'fnv64 [0-9a-f]*' p.txt | tail -1) $(grep -o 'ppl [0-9.]*  over' p.txt | tail -1)$(grep -q 'RK3576 prompt pipeline' p.txt && echo ' | piped')"
		done
	done
else
	echo "skipped: no $PPL"
fi
echo PIPE3576DONE

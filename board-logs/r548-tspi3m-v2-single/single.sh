#!/bin/sh
# r548: MobileNet V2 on the RK3576, one operation at a time. Each s_opNN is
# that single operation; its input is the CPU's output of ops 0..NN-1 on the
# same picture, so a failure here belongs to op NN alone (r546: the chain
# error first appears at prefixes 04-05). Run here:
#   sh single.sh 2>&1 | tee single.txt
cd "$(dirname "$0")" || exit 1
for m in single/s_op*.tflite; do
	n=$(basename "$m" .tflite); n=${n#s_op}
	for rep in 1 2; do
		out=$(./charsiu_classify "$m" --input-raw "single/in_op$n.bin" --npu-anyway --compare --runs 0 --top 1 2>&1 >/dev/null)
		printf 'op%s.%s  %s | %s\n' "$n" "$rep" \
			"$(echo "$out" | sed -n 's/^charsiu: NPU against CPU: //p')" \
			"$(echo "$out" | sed -n 's/^charsiu: ran on the \([^,]*\), \([^ ]*\) ms.*/\1 \2 ms/p')"
	done
done

#!/bin/sh
# r558: with RDMA flying mode off (0x5044 bit 0 = 0) the main operand shows up
# weakly and scrambled (r555: 0.0178 a, residual 43): the MRDMA reads but with
# zero line/surface notch. Try notch values in atoms and in bytes.
cd "$(dirname "$0")" || exit 1
C="./charsiu_classify --runtime fix6"
L=$((56 << 19)); L1=$((55 << 19)); LB=$((896 << 19))
for s in "0x5044=0x8,0x5048=$L" "0x5044=0x8,0x5048=$L,0x504c=3136" "0x5044=0x8,0x5048=$L1,0x504c=3135" \
	"0x5044=0x8,0x5048=$LB,0x504c=50176" "0x5044=0x8,0x504c=3136" "0x5044=0x0,0x5048=$L,0x504c=3136" \
	"0x5044=0x8,0x5048=$L,0x504c=3136,0x400c=0x4" "0x5044=0x9,0x5048=$L,0x504c=3136"; do
	t=$(echo "$s" | tr '=,' '__')
	echo "$s  $(ROCKET_EW_REG_SET=$s timeout 60 $C single/c_op05_09.tflite --input-raw single/in_op05.bin --npu-anyway --compare --runs 0 --dump-output ho/r558_$t.bin 2>&1 >/dev/null | grep -E 'NPU against' | sed 's/^charsiu: NPU against CPU: //')"
done

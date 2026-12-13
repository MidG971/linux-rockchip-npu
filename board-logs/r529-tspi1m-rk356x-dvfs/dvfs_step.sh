#!/bin/sh
# One devfreq step with rocket already loaded: pin the NPU at RATE (Hz),
# run MobileNet N times, record correctness, time, vdd_npu, temps, clock regs.
#   ./dvfs_step.sh LABEL RATE [N]
D=/sys/class/devfreq/fde40000.npu; M=/root/rk3566-mesa; L=$1; R=$2; N=${3:-50}
OUT=$M/results/$L; mkdir -p $OUT
cur=$(cat $D/cur_freq)
if [ "$R" -ge "$cur" ]; then echo $R > $D/max_freq; echo $R > $D/min_freq; else echo $R > $D/min_freq; echo $R > $D/max_freq; fi
echo "rkt-step-begin $L-$$" > /dev/kmsg
cd $M; LD_LIBRARY_PATH=$M PYTHONPATH=$M/site timeout 120 python3 infer_rk.py mobilenet_v1_1.0_224_quant.tflite gracehopper.jpg --runs $N > $OUT/test.txt 2>&1; rc=$?
echo "exit=$rc" >> $OUT/test.txt
{ echo "cur_freq $(cat $D/cur_freq) min $(cat $D/min_freq) max $(cat $D/max_freq)"
  echo "vdd_npu $(cat /sys/class/regulator/regulator.10/microvolts)"
  echo "temps $(cat /sys/class/thermal/thermal_zone*/temp | tr '\n' ' ')"
  python3 /root/rk3566-npu-fix/rdreg.py fdd2011c fdd20120 fdc60740; } > $OUT/state.txt
echo "rkt-step-end $L-$$" > /dev/kmsg
dmesg | sed -n "/rkt-step-begin $L-$$\$/,/rkt-step-end $L-$$\$/p" > $OUT/dmesg.txt
bad=$(grep -c -E 'timed out|Oops|BUG:|SError|Unhandled|WARNING|iommu.*fault|failed to set' $OUT/dmesg.txt)
echo "== $L rate=$R rc=$rc dmesg-bad=$bad"
grep -E "^NPU|^diff|TOP1" $OUT/test.txt; cat $OUT/state.txt
[ $rc != 0 ] || [ $bad != 0 ] && exit 3
exit 0

#!/bin/sh
# r505: wf/general d7ba63a (dev + q4b + the int8 outlier split) on the 4M, fan on
cd ~/zoo-kit
echo "# r505 $(date -u +%FT%TZ) $(uname -r) $(/opt/charsiu/charsiu_run --version 2>&1 | head -1), fan on (kernel step_wise)"
sh run-zoo-sweep.sh /home/gahingwoo/zoo 2
R=/opt/charsiu/charsiu_run
E="CHARSIU_NPU=1 CHARSIU_NPU_QUANT=1 CHARSIU_NPU3588_CORES=3 CHARSIU_NPU_KMAX=1024 CHARSIU_NPU_W4_GROUP=1024 CHARSIU_NPU_MAXN=262144 CHARSIU_COEF_ELEMS=65536 CHARSIU_CPUS=4-7"
echo "## plain-loop decode, ASPLIT 1 vs 0 (--spec 0 --ignore-eos, long.txt, -n 128)"
for m in Qwen3-0.6B-Q8_0 Qwen3-1.7B-Q8_0 SmolLM2-1.7B-Instruct-Q4_0; do
  for r in 1 2; do for a in 1 0; do
    o=$(env $E CHARSIU_NPU_ASPLIT=$a $R /home/gahingwoo/zoo/$m.gguf -f long.txt -n 128 --spec 0 --ignore-eos -c 2048 -t 4 2>/dev/null)
    echo "$m rep $r ASPLIT=$a $(echo "$o" | sed '/^\[load/d' | sha256sum | cut -c1-16) $(echo "$o" | grep -o '\[load[^]]*\]')"
  done; done
done
echo "## chat_quality 30 at the defaults"
for m in SmolLM2-1.7B-Instruct-Q4_0 Qwen3-0.6B-Q8_0 Qwen3-1.7B-Q8_0; do
  CHARSIU_RUN=$R sh chat_quality.sh /home/gahingwoo/zoo/$m.gguf $E 2>&1 | grep -vE '^PASS|^ +\|' | sed "s|^|$m: |"
done
echo R505DONE

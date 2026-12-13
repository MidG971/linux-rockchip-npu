# The RK3576 element-wise add, as the vendor toolkit emits it

build_ew.py compiles two ONNX graphs for the RK3576 with rknn-toolkit2 2.3.2
on the desk, identical but for one residual add:

    noadd: out = conv2(relu(conv1(x)))
    add:   out = conv2(relu(conv1(x))) + x

(The skip has to be x: `conv2(a) + a` is `(W2 + I) a` and the toolkit folds it
into conv2's weights, which is what the first two attempts measured.)

The register streams (rk3566-npu/work/tools/rknn_regcmd.py) differ only by an
extra task after the conv, per row tile: DPU and RDMA only, no CNA and no core,
OP_EN 0x18 where a conv task has 0x1d. Both operands come in through the RDMA.
ew_task_tile0.txt is the first tile. Its non-zero words:

    DPU  400c=5  401c=0c40  4020=37  4024=37  402c=1f  4030=001f0f00
         4034=00370037  4038=00100012  4060=903
         407c=8002c0c0 (a conv task: 010041c1)
         4080=80       (a conv task: 0)
         4084=00024839 (a conv task: 1)
         40ac/40b0/40b4 = output offset / scale / shift
         40c0=04440000 40d0=0040ffff
    RDMA 500c=37 5010=37 5014=1f  501c=1a (a conv task: 710)
         5034=40000044 (a conv task: 41)  5040=0c40  5044=9 (conv: 40000010)

Addresses are relocated at load time and read as zero here. Mesa's RK3576
emitter programs none of this, which is why an ADD fused into a conv was a
no-op on the RK3576 (board r551) and is now declined to the CPU.

To bring it on: lower ADD on the RK3576 to its own DPU/RDMA-only operation and
task (not fused), emit the words above with the shape, strides, three base
addresses and the two conversions, and derive the conversions from the tensors'
scales by sweeping one operand's scale in this builder and reading 4080/4084
and 40ac..40b4 back.

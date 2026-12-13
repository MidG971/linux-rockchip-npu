# Copyright (c) 2026 Jiaxing Hu <gahing@gahingwoo.com>
# SPDX-License-Identifier: GPL-2.0
# Two ONNX graphs that differ only by one residual add, compiled for the
# RK3576, so the register streams can be diffed for the element-wise stage:
#   noadd: a = relu(conv1(x)), b = conv2(a), out = b
#   add:   a = relu(conv1(x)), b = conv2(a), out = b + x
# (b + a would fold into conv2: (W2 + I) a; the skip has to be x)
import numpy as np, onnx, sys
from onnx import helper, TensorProto, numpy_helper
from rknn.api import RKNN
rng = np.random.default_rng(0)
W1 = (rng.standard_normal((32, 32, 1, 1)) * 0.2).astype(np.float32)
W2 = (rng.standard_normal((32, 32, 1, 1)) * 0.2).astype(np.float32)
B1 = (rng.standard_normal(32) * 0.1).astype(np.float32)
B2 = (rng.standard_normal(32) * 0.1).astype(np.float32)
np.save("cal.npy", rng.random((1, 32, 56, 56)).astype(np.float32))
open("ds.txt", "w").write("cal.npy\n")
for name, add in (("noadd", False), ("add", True)):
    inits = [numpy_helper.from_array(a, n) for a, n in ((W1, "W1"), (B1, "B1"), (W2, "W2"), (B2, "B2"))]
    nodes = [helper.make_node("Conv", ["x", "W1", "B1"], ["a0"]),
             helper.make_node("Relu", ["a0"], ["a"]),
             helper.make_node("Conv", ["a", "W2", "B2"], ["b" if add else "y"])]
    if add:
        nodes.append(helper.make_node("Add", ["b", "x"], ["y"]))
    g = helper.make_graph(nodes, name,
                          [helper.make_tensor_value_info("x", TensorProto.FLOAT, [1, 32, 56, 56])],
                          [helper.make_tensor_value_info("y", TensorProto.FLOAT, [1, 32, 56, 56])], inits)
    mo = helper.make_model(g, opset_imports=[helper.make_opsetid("", 12)]); mo.ir_version = 7
    onnx.save(mo, f"{name}.onnx")
    r = RKNN(verbose=False); r.config(target_platform="rk3576")
    assert r.load_onnx(model=f"{name}.onnx") == 0
    assert r.build(do_quantization=True, dataset="ds.txt") == 0
    assert r.export_rknn(f"{name}_rk3576.rknn") == 0
    r.release(); print("OK", name)

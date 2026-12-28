# SpacemiT Linux RISC-V backend

The `spacemit` provider uses the standard ONNX Runtime Plugin EP API with
[SpacemiT ORT + EP 2.1.0-a4](https://github.com/spacemit-com/spacemit-ep/releases/tag/2.1.0-a4)
(ONNX Runtime 1.31.1). The build downloads and verifies the matching SDK;
it does not use an unrelated system ONNX Runtime. Shared libraries are required.

## Build

Use the [SpacemiT v1.2.4 toolchain](https://github.com/spacemit-com/toolchain/releases/tag/v1.2.4):

```sh
export RISCV_ROOT_PATH=/path/to/spacemit-toolchain-linux-glibc-x86_64-v1.2.4
./build-riscv64-linux-gnu-spacemit.sh
```

The installed `lib/` contains ONNX Runtime, the dynamically loaded SpacemiT
EP and the matching core library. The SDK does not include SpeRT. Install
[spine-runtime 0.7.6](https://github.com/spacemit-com/spine-runtime/releases/tag/0.7.6)
separately for the target architecture, and make sure `libspert.so.1` is in the
dynamic loader search path.

## Run

```sh
export SHERPA_INSTALL=/path/to/sherpa/install
export SPERT_DIR=/path/to/spine-runtime.riscv64.0.7.6
export LD_LIBRARY_PATH="$SHERPA_INSTALL/lib:$SPERT_DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export SPACEMIT_EP_LIB="$SHERPA_INSTALL/lib/libonnxruntime_ep_spacemit.so"
"$SHERPA_INSTALL/bin/sherpa-onnx" --provider=spacemit --help
```

Select `--provider=spacemit` when running a model. `--num-threads` controls
SpacemiT workers; ORT's own inter/intra-op thread counts remain one. The EP is
registered once in the process-wide OrtEnv, and each session uses the standard
plugin device API. A registration or device-selection failure is an error;
unsupported graph nodes may still be assigned to ORT's CPU EP.

Use the streaming Zipformer example in
[the RISC-V CI workflow](../.github/workflows/riscv64-spacemit-linux.yaml) to
run model inference. For QEMU, use the matching RISC-V sysroot, SpacemiT QEMU
with RVV VLEN 256, and `SPERT_BACKEND=spacemit-k1`. Pass library paths to the
guest using `qemu-riscv64 -E` (not the host dynamic loader). QEMU tests validate
software functionality, not K1/K3 hardware timing or performance.

The opt-in CMake target `sherpa-onnx-spacemit-ep-smoke` checks three separate
Ort sessions against a deterministic constant MatMul, with CPU fallback
disabled. The test does not install the binary. Its 64×64 fixture represents
`Y = X @ (2 * I)` with FP32 inputs/output (ONNX opset 13).

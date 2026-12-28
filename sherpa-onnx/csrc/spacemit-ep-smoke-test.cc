// A small Plugin EP integration test for the RISC-V/QEMU build. The fixture
// is a single MatMul with constant W = 2 * I (64 x 64), ONNX opset 13.
#include <array>
#include <cstdio>
#include <vector>

#include "sherpa-onnx/csrc/session.h"

int main(int argc, char **argv) {
  if (argc != 2) {
    std::fprintf(stderr, "Usage: %s model.onnx\n", argv[0]);
    return 2;
  }

  std::vector<float> input(64 * 64);
  for (size_t i = 0; i < input.size(); ++i) {
    input[i] = static_cast<float>(static_cast<int>(i % 17) - 8) / 8;
  }

  // Repeated environments/sessions cover registration lifetime and duplicate
  // registration. Disable CPU fallback so CPU-only inference cannot pass.
  for (int iteration = 0; iteration < 3; ++iteration) {
    Ort::Env env(ORT_LOGGING_LEVEL_WARNING, "spacemit-ep-smoke");
    auto options = sherpa_onnx::GetSessionOptions(1, "spacemit");
    options.AddConfigEntry("session.disable_cpu_ep_fallback", "1");
    Ort::Session session(env, argv[1], options);

    auto memory = Ort::MemoryInfo::CreateCpu(OrtArenaAllocator, OrtMemTypeDefault);
    const std::array<int64_t, 2> shape{64, 64};
    auto tensor = Ort::Value::CreateTensor<float>(
        memory, input.data(), input.size(), shape.data(), shape.size());
    const char *input_names[] = {"X"};
    const char *output_names[] = {"Y"};
    auto outputs = session.Run(Ort::RunOptions{nullptr}, input_names, &tensor, 1,
                               output_names, 1);
    const float *result = outputs[0].GetTensorData<float>();
    for (size_t i = 0; i < input.size(); ++i) {
      if (result[i] != 2 * input[i]) {
        std::fprintf(stderr, "Session %d, index %zu: expected %g, got %g\n",
                     iteration, i, 2 * input[i], result[i]);
        return 1;
      }
    }
    std::printf("Session %d: %zu correct values (CPU fallback disabled)\n",
                iteration + 1, input.size());
  }
  return 0;
}

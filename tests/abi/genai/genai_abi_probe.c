// SPDX-License-Identifier: Apache-2.0

// 只读取固定头文件的布局和常量；不链接或调用 GenAI 动态库。
#include <stddef.h>

#include "openvino/genai/c/chat_history.h"
#include "openvino/genai/c/generation_config.h"
#include "openvino/genai/c/json_container.h"
#include "openvino/genai/c/llm_pipeline.h"

size_t genai_probe_size(int index) {
  const size_t sizes[] = {
      sizeof(StopCriteria), sizeof(ov_genai_chat_history_status_e),
      sizeof(ov_genai_json_container_status_e),
      sizeof(ov_genai_streaming_status_e), sizeof(streamer_callback)};
  return sizes[index];
}

size_t genai_probe_alignment(void) {
  struct aligned_callback {
    char prefix;
    streamer_callback callback;
  };
  return offsetof(struct aligned_callback, callback);
}

size_t genai_probe_offset(int index) {
  return index == 0 ? offsetof(streamer_callback, callback_func)
                    : offsetof(streamer_callback, args);
}

int genai_probe_constant(int index) {
  const int values[] = {
      EARLY,
      HEURISTIC,
      NEVER,
      OV_GENAI_CHAT_HISTORY_OK,
      OV_GENAI_CHAT_HISTORY_INVALID_PARAM,
      OV_GENAI_CHAT_HISTORY_OUT_OF_BOUNDS,
      OV_GENAI_CHAT_HISTORY_EMPTY,
      OV_GENAI_CHAT_HISTORY_INVALID_JSON,
      OV_GENAI_CHAT_HISTORY_ERROR,
      OV_GENAI_JSON_CONTAINER_OK,
      OV_GENAI_JSON_CONTAINER_INVALID_PARAM,
      OV_GENAI_JSON_CONTAINER_INVALID_JSON,
      OV_GENAI_JSON_CONTAINER_OUT_OF_BOUNDS,
      OV_GENAI_JSON_CONTAINER_ERROR,
      OV_GENAI_STREAMING_STATUS_RUNNING,
      OV_GENAI_STREAMING_STATUS_STOP,
      OV_GENAI_STREAMING_STATUS_CANCEL};
  return values[index];
}

ov_genai_streaming_status_e genai_probe_call(
    ov_genai_streaming_status_e(OPENVINO_C_API_CALLBACK* callback)(const char*,
                                                                void*),
    void* args) {
  // 直接赋值，让 C 编译器检查调用约定，不使用强制转换。
  const streamer_callback streamer = {callback, args};
  return streamer.callback_func("ABI callback", streamer.args);
}

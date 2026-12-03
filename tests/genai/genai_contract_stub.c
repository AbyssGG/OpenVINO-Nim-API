// SPDX-License-Identifier: Apache-2.0

// 离线生命周期探针，只实现测试需要的入口；不模拟推理或替代 ABI 探针。
#include <stddef.h>
#include <stdlib.h>
#include <string.h>

#if defined(_WIN32)
#define EXPORT __declspec(dllexport)
#define CALLBACK __cdecl
#else
#define EXPORT __attribute__((visibility("default")))
#define CALLBACK
#endif

// 这些类型仅属于 stub；真实头文件的布局和调用约定由 testGenAiAbi 检查。
typedef struct {
  int(CALLBACK* callback_func)(const char*, void*);
  void* args;
} streamer_callback;

typedef struct {
  int marker;
} object;

static int created;
static int released;
static int released_inside;
static int calls;
static int result_releases;
static int metric_releases;
static int last_status;
static int callbacks;
static int depth;
static int fail_next;
static void(CALLBACK* hook)(void);

static void* new_object(void) {
  object* value = (object*)malloc(sizeof(object));
  if (!value) abort();
  value->marker = 123;
  return value;
}

static void require_object(const void* value) {
  if (!value || ((const object*)value)->marker != 123) abort();
}

EXPORT int contract_probe(int index) {
  const int values[] = {created, released, released_inside, calls,
                        result_releases, metric_releases, last_status,
                        callbacks, depth};
  return values[index];
}

EXPORT void contract_fail_next(void) { fail_next = 1; }

EXPORT void contract_set_hook(void(CALLBACK* value)(void)) { hook = value; }

static int enter(const void* value) {
  require_object(value);
  ++calls;
  if (fail_next) {
    fail_next = 0;
    return -1;
  }
  return 0;
}

static int create_pipeline(const char* path, void** output) {
  *output = NULL;
  if (strcmp(path, "fail") == 0) return -1;
  if (strcmp(path, "null") == 0) return 0;
  *output = new_object();
  ++created;
  return 0;
}

static void release_pipeline(void* value) {
  require_object(value);
  ++released;
  if (depth) ++released_inside;
  free(value);
}

// varargs 入口仅由生产 C 桥调用，本 stub 不读取属性值。
#define PIPELINE_BASE(kind)                                                     \
  EXPORT int ov_genai_##kind##_pipeline_create(                                 \
      const char* path, const char* device, size_t count, void** output, ...) {  \
    (void)device;                                                              \
    (void)count;                                                               \
    return create_pipeline(path, output);                                      \
  }                                                                           \
  EXPORT void ov_genai_##kind##_pipeline_free(void* value) {                    \
    release_pipeline(value);                                                  \
  }                                                                           \
  EXPORT int ov_genai_##kind##_pipeline_get_generation_config(                  \
      const void* value, void** output) {                                      \
    int status = enter(value);                                                 \
    if (status) return status;                                                 \
    *output = new_object();                                                    \
    return 0;                                                                 \
  }                                                                           \
  EXPORT int ov_genai_##kind##_pipeline_set_generation_config(                  \
      void* value, const void* config) {                                       \
    require_object(config);                                                   \
    return enter(value);                                                      \
  }

PIPELINE_BASE(llm)
PIPELINE_BASE(vlm)
PIPELINE_BASE(whisper)

EXPORT int ov_genai_llm_pipeline_start_chat(void* value) { return enter(value); }
EXPORT int ov_genai_vlm_pipeline_start_chat(void* value) { return enter(value); }
// 刻意不导出 finish_chat，用于验证缺符号异常后的 active 清理。

static int generate(void* value, const streamer_callback* streamer,
                    void** output) {
  int status = enter(value);
  if (status) return status;
  ++depth;
  if (hook) hook();
  if (streamer) {
    for (int index = 0; index < 2; ++index) {
      ++callbacks;
      last_status = streamer->callback_func("piece", streamer->args);
      if (last_status != 0) break;
    }
  }
  // 回调关闭或重绑定变量后，原生对象必须仍然存活。
  require_object(value);
  --depth;
  if (output) *output = new_object();
  return 0;
}

EXPORT int ov_genai_llm_pipeline_generate(
    void* pipe, const char* prompt, const void* config,
    const streamer_callback* streamer, void** output) {
  (void)prompt;
  (void)config;
  return generate(pipe, streamer, output);
}

EXPORT int ov_genai_llm_pipeline_generate_with_history(
    void* pipe, const void* history, const void* config,
    const streamer_callback* streamer, void** output) {
  require_object(history);
  (void)config;
  return generate(pipe, streamer, output);
}

EXPORT int ov_genai_vlm_pipeline_generate(
    void* pipe, const char* prompt, void* const* images, size_t count,
    const void* config, const streamer_callback* streamer, void** output) {
  (void)prompt;
  (void)images;
  (void)count;
  (void)config;
  return generate(pipe, streamer, output);
}

EXPORT int ov_genai_vlm_pipeline_generate_with_history(
    void* pipe, const void* history, void* const* images, size_t count,
    const void* config, const streamer_callback* streamer, void** output) {
  require_object(history);
  (void)images;
  (void)count;
  (void)config;
  return generate(pipe, streamer, output);
}

EXPORT int ov_genai_whisper_pipeline_generate(void* pipe, const float* audio,
                                             size_t count, const void* config,
                                             void** output) {
  (void)audio;
  (void)count;
  (void)config;
  return generate(pipe, NULL, output);
}

EXPORT int ov_genai_chat_history_create(void** output) {
  *output = new_object();
  return 0;
}

EXPORT void ov_genai_chat_history_free(void* value) { free(value); }

EXPORT int ov_genai_generation_config_create(void** output) {
  *output = new_object();
  return 0;
}

EXPORT void ov_genai_generation_config_free(void* value) { free(value); }

EXPORT int ov_genai_whisper_generation_config_create(void** output) {
  *output = new_object();
  return 0;
}

EXPORT void ov_genai_whisper_generation_config_free(void* value) { free(value); }

static int get_string(const void* value, char* buffer, size_t* size) {
  require_object(value);
  if (buffer) {
    if (*size < 5) return -6;
    memcpy(buffer, "text", 5);
  }
  *size = 5;
  return 0;
}

#define RESULT_API(kind)                                                      \
  EXPORT void ov_genai_##kind##_free(void* value) {                             \
    require_object(value);                                                    \
    ++result_releases;                                                        \
    free(value);                                                              \
  }                                                                           \
  EXPORT int ov_genai_##kind##_get_string(const void* value, char* buffer,      \
                                          size_t* size) {                     \
    return get_string(value, buffer, size);                                    \
  }                                                                           \
  EXPORT int ov_genai_##kind##_get_perf_metrics(const void* value,             \
                                                void** output) {              \
    require_object(value);                                                    \
    *output = new_object();                                                    \
    return 0;                                                                 \
  }

RESULT_API(decoded_results)
RESULT_API(vlm_decoded_results)
RESULT_API(whisper_decoded_results)

EXPORT void ov_genai_decoded_results_perf_metrics_free(void* value) {
  require_object(value);
  ++metric_releases;
  free(value);
}

EXPORT int ov_genai_perf_metrics_get_load_time(const void* value, float* time) {
  require_object(value);
  *time = 12.5f;
  return 0;
}

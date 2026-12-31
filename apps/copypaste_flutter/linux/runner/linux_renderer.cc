#include "linux_renderer.h"

#include <dlfcn.h>
#include <sys/wait.h>
#include <unistd.h>

#include <cstring>

namespace {

// Inherited by the Quick Paste process, which then skips the probe.
constexpr char kRasterizer[] = "COPYPASTE_GL_RASTERIZER";
constexpr char kCpu[] = "cpu";
constexpr char kGpu[] = "gpu";
constexpr int kCpuExit = 3;
constexpr unsigned kProbeSeconds = 3;

// Runs in a child so the driver it loads never enters this process.
// EGL_MESA_query_driver names the driver without creating a context; every
// CPU rasterizer Mesa ships is the "swrast" driver.
[[noreturn]] void probe_in_child() {
  alarm(kProbeSeconds);
  void* egl = dlopen("libEGL.so.1", RTLD_NOW | RTLD_LOCAL);
  if (egl == nullptr) _exit(0);
  using GetDisplay = void* (*)(void*);
  using Initialize = unsigned (*)(void*, int*, int*);
  using DriverName = const char* (*)(void*);
  auto get_display = reinterpret_cast<GetDisplay>(dlsym(egl, "eglGetDisplay"));
  auto initialize = reinterpret_cast<Initialize>(dlsym(egl, "eglInitialize"));
  using GetProcAddress = void* (*)(const char*);
  auto extension =
      reinterpret_cast<GetProcAddress>(dlsym(egl, "eglGetProcAddress"));
  if (get_display == nullptr || initialize == nullptr || extension == nullptr) {
    _exit(0);
  }
  void* display = get_display(nullptr);
  if (display == nullptr || !initialize(display, nullptr, nullptr)) _exit(0);
  // An extension function, so it is not an exported symbol.
  auto driver_name =
      reinterpret_cast<DriverName>(extension("eglGetDisplayDriverName"));
  if (driver_name == nullptr) _exit(0);
  const char* name = driver_name(display);
  _exit(name != nullptr && std::strstr(name, "swrast") != nullptr ? kCpuExit : 0);
}

}  // namespace

void probe_linux_renderer() {
  if (g_getenv(kRasterizer) != nullptr) return;
  const pid_t child = fork();
  if (child == 0) probe_in_child();
  int status = 0;
  const bool cpu = child > 0 && waitpid(child, &status, 0) == child &&
                   WIFEXITED(status) && WEXITSTATUS(status) == kCpuExit;
  g_setenv(kRasterizer, cpu ? kCpu : kGpu, TRUE);
}

void apply_linux_renderer(FlDartProject* project) {
  if (g_strcmp0(g_getenv(kRasterizer), kCpu) != 0) return;
  // The engine's CPU rasterizer draws with Skia only.
  fl_dart_project_set_enable_impeller(project, FALSE);
  g_setenv("FLUTTER_LINUX_RENDERER", "software", FALSE);
}

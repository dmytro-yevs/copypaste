#include "linux_renderer.h"

#include <cstring>

namespace {

// A GPU that Mesa can draw with has a DRM render node; the proprietary NVIDIA
// driver has its control device. A machine with neither gets Mesa's CPU
// rasterizer, whatever the session type.
bool has_gpu() {
  if (g_file_test("/dev/nvidiactl", G_FILE_TEST_EXISTS)) return true;
  g_autoptr(GDir) nodes = g_dir_open("/dev/dri", 0, nullptr);
  if (nodes == nullptr) return false;
  for (const gchar* name = g_dir_read_name(nodes); name != nullptr;
       name = g_dir_read_name(nodes)) {
    if (std::strncmp(name, "renderD", 7) == 0) return true;
  }
  return false;
}

}  // namespace

void apply_linux_renderer(FlDartProject* project) {
  if (has_gpu()) return;
  // The engine's CPU rasterizer draws with Skia only.
  fl_dart_project_set_enable_impeller(project, FALSE);
  g_setenv("FLUTTER_LINUX_RENDERER", "software", FALSE);
}

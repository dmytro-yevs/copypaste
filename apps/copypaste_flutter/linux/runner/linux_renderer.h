#ifndef COPYPASTE_LINUX_RENDERER_H_
#define COPYPASTE_LINUX_RENDERER_H_

#include <flutter_linux/flutter_linux.h>

// Selects the engine's own CPU rasterizer on a machine where OpenGL would be
// emulated by one: Mesa's emulation keeps an LLVM compiler and its own copies
// of every surface in the process. Call before the project's view is created.
void apply_linux_renderer(FlDartProject* project);

#endif  // COPYPASTE_LINUX_RENDERER_H_

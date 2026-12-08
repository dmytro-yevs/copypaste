#ifndef COPYPASTE_LINUX_QUICK_PASTE_WINDOW_H_
#define COPYPASTE_LINUX_QUICK_PASTE_WINDOW_H_

#include <gtk/gtk.h>
#include <functional>

struct LinuxQuickPasteFrame {
  int x;
  int y;
  int width;
  int height;
};

// GTK uses logical monitor coordinates, matching the shared Flutter layout.
LinuxQuickPasteFrame linux_quick_paste_frame(
    const LinuxQuickPasteFrame& current,
    const LinuxQuickPasteFrame& work_area, bool inspector_visible);
bool resize_linux_quick_paste_window(GtkWindow* window, bool inspector_visible,
                                    bool reposition = true);

// X11 offers no caret to read, so caret placement opens at the pointer.
enum class LinuxQuickPastePlacement { kCaret, kPointer, kCenter };
LinuxQuickPastePlacement linux_quick_paste_placement(const char* name);
const char* linux_quick_paste_placement_name(LinuxQuickPastePlacement placement);
LinuxQuickPasteFrame linux_quick_paste_placed_frame(
    LinuxQuickPastePlacement placement, int pointer_x, int pointer_y,
    const LinuxQuickPasteFrame& work_area);
// Moves the not yet shown window to the pointer's monitor.
bool place_linux_quick_paste_window(GtkWindow* window,
                                    LinuxQuickPastePlacement placement);
void configure_linux_quick_paste_window(
    GtkWindow* window, std::function<void()> on_close = {});

#endif  // COPYPASTE_LINUX_QUICK_PASTE_WINDOW_H_

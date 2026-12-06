#include "linux_quick_paste_window.h"

#include <algorithm>
#include <utility>

namespace {
// Keep these native dimensions aligned with AppLayoutSize and the other
// desktop presentation hosts: 448 menu + 8 gap + 360 inspector.
constexpr int kMenuWidth = 448;
constexpr int kExpandedWidth = 816;
constexpr int kHeight = 800;
constexpr int kGap = 8;

struct CloseRequest {
  std::function<void()> close;
  bool requested = false;

  void request() {
    if (requested) return;
    requested = true;
    close();
  }
};
}  // namespace

LinuxQuickPasteFrame linux_quick_paste_frame(
    const LinuxQuickPasteFrame& current,
    const LinuxQuickPasteFrame& work_area, bool inspector_visible) {
  const int width = std::min(inspector_visible ? kExpandedWidth : kMenuWidth,
                             std::max(1, work_area.width));
  const int height = std::min(kHeight, std::max(1, work_area.height));
  return {std::clamp(current.x, work_area.x,
                     work_area.x + std::max(0, work_area.width - width)),
          std::clamp(current.y, work_area.y,
                     work_area.y + std::max(0, work_area.height - height)),
          width, height};
}

bool resize_linux_quick_paste_window(GtkWindow* window, bool inspector_visible,
                                    bool reposition) {
  if (window == nullptr) return false;
  GtkWidget* widget = GTK_WIDGET(window);
  GdkDisplay* display = gtk_widget_get_display(widget);
  if (display == nullptr) return false;
  GdkWindow* surface = gtk_widget_get_window(widget);
  if (surface == nullptr || !gtk_widget_get_mapped(widget)) return false;
  GdkMonitor* monitor = gdk_display_get_monitor_at_window(display, surface);
  if (monitor == nullptr && gdk_display_get_n_monitors(display) > 0)
    monitor = gdk_display_get_monitor(display, 0);
  if (monitor == nullptr) return false;
  GdkRectangle work{};
  gdk_monitor_get_workarea(monitor, &work);
  if (work.width <= 0 || work.height <= 0) return false;
  int x = work.x;
  int y = work.y;
  gtk_window_get_position(window, &x, &y);
  const auto frame = linux_quick_paste_frame(
      {x, y, kMenuWidth, kHeight}, {work.x, work.y, work.width, work.height},
      inspector_visible);
  gtk_window_set_default_size(window, frame.width, frame.height);
  gtk_window_resize(window, frame.width, frame.height);
  // Wayland positions top-levels through the compositor. GTK keeps the resize
  // contract there and applies the clamped position where the backend allows it.
  if (reposition) gtk_window_move(window, frame.x, frame.y);
  return true;
}

LinuxQuickPastePlacement linux_quick_paste_placement(const char* name) {
  if (g_strcmp0(name, "pointer") == 0) return LinuxQuickPastePlacement::kPointer;
  if (g_strcmp0(name, "center") == 0) return LinuxQuickPastePlacement::kCenter;
  return LinuxQuickPastePlacement::kCaret;
}

const char* linux_quick_paste_placement_name(LinuxQuickPastePlacement placement) {
  switch (placement) {
    case LinuxQuickPastePlacement::kPointer:
      return "pointer";
    case LinuxQuickPastePlacement::kCenter:
      return "center";
    case LinuxQuickPastePlacement::kCaret:
      break;
  }
  return "caret";
}

LinuxQuickPasteFrame linux_quick_paste_placed_frame(
    LinuxQuickPastePlacement placement, int pointer_x, int pointer_y,
    const LinuxQuickPasteFrame& work_area) {
  const int width = std::min(kMenuWidth, std::max(1, work_area.width));
  const int height = std::min(kHeight, std::max(1, work_area.height));
  if (placement == LinuxQuickPastePlacement::kCenter) {
    return {work_area.x + (work_area.width - width) / 2,
            work_area.y + (work_area.height - height) / 2, width, height};
  }
  return linux_quick_paste_frame({pointer_x, pointer_y + kGap, width, height},
                                 work_area, false);
}

bool place_linux_quick_paste_window(GtkWindow* window,
                                    LinuxQuickPastePlacement placement) {
  if (window == nullptr) return false;
  GdkDisplay* display = gtk_widget_get_display(GTK_WIDGET(window));
  GdkSeat* seat = display == nullptr ? nullptr : gdk_display_get_default_seat(display);
  GdkDevice* pointer = seat == nullptr ? nullptr : gdk_seat_get_pointer(seat);
  if (pointer == nullptr) return false;
  int x = 0;
  int y = 0;
  gdk_device_get_position(pointer, nullptr, &x, &y);
  GdkMonitor* monitor = gdk_display_get_monitor_at_point(display, x, y);
  if (monitor == nullptr) return false;
  GdkRectangle work{};
  gdk_monitor_get_workarea(monitor, &work);
  if (work.width <= 0 || work.height <= 0) return false;
  const auto frame = linux_quick_paste_placed_frame(
      placement, x, y, {work.x, work.y, work.width, work.height});
  gtk_window_move(window, frame.x, frame.y);
  return true;
}

void configure_linux_quick_paste_window(GtkWindow* window,
                                       std::function<void()> on_close) {
  gtk_window_set_default_size(window, kMenuWidth, kHeight);
  gtk_window_set_role(window, "copypaste-quick-paste");
  gtk_window_set_decorated(window, FALSE);
  gtk_window_set_resizable(window, FALSE);
  gtk_window_set_skip_taskbar_hint(window, TRUE);
  gtk_window_set_keep_above(window, TRUE);
  gtk_window_set_type_hint(window, GDK_WINDOW_TYPE_HINT_DIALOG);
  GtkWidget* widget = GTK_WIDGET(window);
  GdkVisual* visual = gdk_screen_get_rgba_visual(gtk_widget_get_screen(widget));
  if (visual != nullptr) gtk_widget_set_visual(widget, visual);
  gtk_widget_set_app_paintable(widget, TRUE);
  if (on_close) {
    auto* close = new CloseRequest{std::move(on_close), false};
    g_object_set_data_full(G_OBJECT(window), "copypaste-close-request", close,
        +[](gpointer data) { delete static_cast<CloseRequest*>(data); });
    g_signal_connect(
        window, "delete-event",
        G_CALLBACK(+[](GtkWidget*, GdkEvent*, gpointer data) -> gboolean {
          // The owner cancels the transaction and exits after this GTK event.
          static_cast<CloseRequest*>(data)->request();
          return TRUE;
        }), close);
    g_signal_connect(
        window, "window-state-event",
        G_CALLBACK(+[](GtkWidget*, GdkEventWindowState* event, gpointer data) -> gboolean {
          if ((event->new_window_state & GDK_WINDOW_STATE_ICONIFIED) == 0) return FALSE;
          // A temporary popup must not leave an unreachable hidden process.
          static_cast<CloseRequest*>(data)->request();
          return TRUE;
        }), close);
  }
}

#ifndef MARKER_WINDOW_CORNERS_H_
#define MARKER_WINDOW_CORNERS_H_

#include <gtk/gtk.h>
#include <cmath>
#include <algorithm>

// GTK's header bar rounds its own background, but Flutter's opaque surface
// still fills the bottom corners. Shape the native surface as a whole on X11.
inline void update_window_corners(GtkWidget* widget) {
  GdkWindow* surface = gtk_widget_get_window(widget);
  if (!surface) return;
#ifdef GDK_WINDOWING_X11
  if (!GDK_IS_X11_WINDOW(surface)) return;
#else
  return;
#endif
  const auto state = gdk_window_get_state(surface);
  if (state & (GDK_WINDOW_STATE_MAXIMIZED | GDK_WINDOW_STATE_FULLSCREEN)) {
    gdk_window_shape_combine_region(surface, nullptr, 0, 0);
    return;
  }
  const int width = gdk_window_get_width(surface);
  const int height = gdk_window_get_height(surface);
  const int radius = std::min(10, std::min(width, height) / 2);
  cairo_region_t* region = cairo_region_create();
  for (int y = 0; y < height; ++y) {
    const double dy = y < radius ? radius - y - 0.5
        : y >= height - radius ? y - (height - radius) + 0.5 : 0;
    const int inset = dy > 0
        ? static_cast<int>(std::ceil(radius - std::sqrt(radius * radius - dy * dy))) : 0;
    cairo_rectangle_int_t row = {inset, y, width - inset * 2, 1};
    cairo_region_union_rectangle(region, &row);
  }
  gdk_window_shape_combine_region(surface, region, 0, 0);
  cairo_region_destroy(region);
}

inline void install_window_corners(GtkWindow* window) {
  g_signal_connect(window, "size-allocate", G_CALLBACK(+[](
      GtkWidget* widget, GtkAllocation*, gpointer) {
    update_window_corners(widget);
  }), nullptr);
  g_signal_connect(window, "window-state-event", G_CALLBACK(+[](
      GtkWidget* widget, GdkEventWindowState*, gpointer) -> gboolean {
    update_window_corners(widget);
    return FALSE;
  }), nullptr);
  g_signal_connect(window, "realize", G_CALLBACK(+[](GtkWidget* widget, gpointer) {
    update_window_corners(widget);
  }), nullptr);
}

#endif  // MARKER_WINDOW_CORNERS_H_

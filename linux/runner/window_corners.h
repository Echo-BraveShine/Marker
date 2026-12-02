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
  // Let the compositor blend Flutter's transparent corner pixels on Wayland too.
  gdk_window_set_opaque_region(surface, nullptr);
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

// GTK may replace the CSD shape during allocation; reapply after it finishes.
inline void schedule_window_corners(GtkWidget* widget) {
  if (g_object_get_data(G_OBJECT(widget), "marker-corners-pending")) return;
  g_object_set_data(G_OBJECT(widget), "marker-corners-pending", GINT_TO_POINTER(1));
  g_idle_add_full(G_PRIORITY_DEFAULT_IDLE, +[](gpointer data) -> gboolean {
    auto* widget = GTK_WIDGET(data);
    g_object_set_data(G_OBJECT(widget), "marker-corners-pending", nullptr);
    if (!gtk_widget_in_destruction(widget)) update_window_corners(widget);
    return G_SOURCE_REMOVE;
  }, g_object_ref(widget), g_object_unref);
}

inline void install_window_corners(GtkWindow* window) {
  auto* widget = GTK_WIDGET(window);
  auto* screen = gtk_widget_get_screen(widget);
  if (auto* visual = gdk_screen_get_rgba_visual(screen)) gtk_widget_set_visual(widget, visual);
  gtk_widget_set_app_paintable(widget, TRUE);
  auto* style = gtk_widget_get_style_context(widget);
  gtk_style_context_add_class(style, "marker-rounded");
  auto* provider = gtk_css_provider_new();
  gtk_css_provider_load_from_data(provider,
      "window.marker-rounded { background-color:transparent; }"
      "window.marker-rounded decoration { background-color:transparent; border-radius:10px; }"
      "window.marker-rounded.maximized decoration, window.marker-rounded.fullscreen decoration { border-radius:0; }", -1, nullptr);
  gtk_style_context_add_provider(style, GTK_STYLE_PROVIDER(provider), GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
  g_object_unref(provider);
  g_signal_connect_after(window, "size-allocate", G_CALLBACK(+[](
      GtkWidget* widget, GtkAllocation*, gpointer) {
    schedule_window_corners(widget);
  }), nullptr);
  g_signal_connect_after(window, "window-state-event", G_CALLBACK(+[](
      GtkWidget* widget, GdkEventWindowState*, gpointer) -> gboolean {
    schedule_window_corners(widget);
    return FALSE;
  }), nullptr);
  g_signal_connect_after(window, "realize", G_CALLBACK(+[](GtkWidget* widget, gpointer) {
    schedule_window_corners(widget);
  }), nullptr);
}

#endif  // MARKER_WINDOW_CORNERS_H_

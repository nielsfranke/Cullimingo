#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#include <string.h>
#ifdef GDK_WINDOWING_WAYLAND
#include <gdk/gdkwayland.h>
#endif
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

#ifdef GDK_WINDOWING_WAYLAND
// GTK 3 tells KWin to draw a frame when it realizes a window without a
// header bar. window_manager hides that frame later, before show(). The
// decorated property alone doesn't update the Wayland decoration request.
static void on_decorated_changed(GtkWindow* window, GParamSpec*, gpointer) {
  GdkWindow* surface = gtk_widget_get_window(GTK_WIDGET(window));
  if (!gtk_window_get_decorated(window) && surface != nullptr &&
      GDK_IS_WAYLAND_WINDOW(surface)) {
    gdk_wayland_window_announce_csd(surface);
  }
}
#endif

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);
  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  // Use a header bar only in GNOME, whose Wayland compositor draws no window
  // decorations of its own. Everywhere else (KDE Plasma, tiling WMs, ...)
  // keep the native title bar: on KWin a GTK header bar replaces Breeze with
  // a close-only bar that can't maximise, and the window can end up partly
  // off-screen with no way to grab it back (GitHub #21).
  gboolean use_header_bar = FALSE;
#ifdef GDK_WINDOWING_X11
  GdkScreen* screen = gtk_window_get_screen(window);
  if (GDK_IS_X11_SCREEN(screen)) {
    const gchar* wm_name = gdk_x11_screen_get_window_manager_name(screen);
    use_header_bar = g_strcmp0(wm_name, "GNOME Shell") == 0;
  } else
#endif
  {
    const gchar* desktop = g_getenv("XDG_CURRENT_DESKTOP");
    use_header_bar = desktop != nullptr && strstr(desktop, "GNOME") != nullptr;
  }
  if (use_header_bar) {
    GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "Cullimingo");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  } else {
    gtk_window_set_title(window, "Cullimingo");
  }

  gtk_window_set_default_size(window, 1280, 720);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

#ifdef GDK_WINDOWING_WAYLAND
  if (!use_header_bar) {
    g_signal_connect(window, "notify::decorated",
                     G_CALLBACK(on_decorated_changed), nullptr);
  }
#endif

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

// The application ID: the compiled-in APPLICATION_ID, except under Flatpak,
// which sets FLATPAK_ID in every sandbox. The Flatpak
// (io.github.nielsfranke.Cullimingo) builds this same runner with the same
// APPLICATION_ID, so its ID comes in at runtime; it has to match the
// Flatpak's .desktop file for the Wayland app_id / dock icon. Everywhere else
// the compiled-in ID stays, because path_provider names the settings + database
// folder after it.
static const gchar* application_id() {
  const gchar* flatpak_id = g_getenv("FLATPAK_ID");
  if (flatpak_id != nullptr && g_application_id_is_valid(flatpak_id)) {
    return flatpak_id;
  }
  return APPLICATION_ID;
}

MyApplication* my_application_new() {
  const gchar* app_id = application_id();

  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(app_id);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", app_id, "flags",
                                     G_APPLICATION_NON_UNIQUE, nullptr));
}

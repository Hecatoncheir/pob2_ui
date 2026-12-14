#include "my_application.h"
#include "window_state.h"

#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Сначала Flutter проверяет диалоги и сохраняет сборку, затем закрывает PoB.
static void close_response_cb(GObject* channel, GAsyncResult* result,
                              gpointer user_data) {
  g_autoptr(GtkWidget) window = GTK_WIDGET(user_data);
  g_object_set_data(G_OBJECT(window), "pob2-close-pending", nullptr);

  g_autoptr(FlMethodResponse) response = fl_method_channel_invoke_method_finish(
      FL_METHOD_CHANNEL(channel), result, nullptr);
  if (!response) return;
  FlValue* allowed = fl_method_response_get_result(response, nullptr);
  if (allowed && fl_value_get_type(allowed) == FL_VALUE_TYPE_BOOL &&
      fl_value_get_bool(allowed)) {
    gtk_widget_destroy(window);
  }
}

static gboolean request_close_cb(GtkWidget* window, GdkEvent*, FlView* view) {
  if (g_object_get_data(G_OBJECT(window), "pob2-close-pending")) return TRUE;
  g_object_set_data(G_OBJECT(window), "pob2-close-pending", GINT_TO_POINTER(1));

  FlEngine* engine = fl_view_get_engine(view);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_autoptr(FlMethodChannel) channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(engine), "pob2_ui/window",
      FL_METHOD_CODEC(codec));
  fl_method_channel_invoke_method(channel, "requestClose", nullptr, nullptr,
                                  close_response_cb, g_object_ref(window));
  return TRUE;
}

// Меняем только оформление этого окна. Системную яркость читает Flutter.
static void set_frame_cb(FlMethodChannel*, FlMethodCall* call, gpointer data) {
  FlValue* args = fl_method_call_get_args(call);
  if (g_strcmp0(fl_method_call_get_name(call), "setFrame") != 0 ||
      !args || fl_value_get_type(args) != FL_VALUE_TYPE_INT) {
    fl_method_call_respond_not_implemented(call, nullptr);
    return;
  }
  FlView* view = FL_VIEW(data);
  GtkWidget* window = gtk_widget_get_toplevel(GTK_WIDGET(view));
  const guint value = static_cast<guint>(fl_value_get_int(args));
  const gboolean dark = (value & 0x1000000) != 0;
  g_autofree gchar* background = g_strdup_printf("#%06x", value & 0xffffff);
  GdkRGBA color;
  gdk_rgba_parse(&color, background);
  fl_view_set_background_color(view, &color);
  const char* text = dark ? "#ebdbb2" : "#242722";
  g_autofree gchar* css = g_strdup_printf(
      "window.pob, window.pob decoration, window.pob headerbar, "
      "window.pob headerbar:backdrop { background-image: none; "
      "background-color: %s; border-color: %s; color: %s; } "
      "window.pob headerbar button.titlebutton { color: %s; "
      "text-shadow: none; -gtk-icon-shadow: none; } "
      "window.pob headerbar button.titlebutton:hover { "
      "background: alpha(%s,0.15); }", background, background, text, text, text);
  auto* provider = GTK_CSS_PROVIDER(g_object_get_data(G_OBJECT(window), "pob-css"));
  gtk_css_provider_load_from_data(provider, css, -1, nullptr);
  fl_method_call_respond_success(call, nullptr, nullptr);
}

static void install_frame_channel(GtkWindow* window, FlView* view) {
  GtkCssProvider* provider = gtk_css_provider_new();
  gtk_style_context_add_class(gtk_widget_get_style_context(GTK_WIDGET(window)), "pob");
  gtk_style_context_add_provider_for_screen(
      gtk_widget_get_screen(GTK_WIDGET(window)), GTK_STYLE_PROVIDER(provider),
      GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
  g_object_set_data_full(G_OBJECT(window), "pob-css", provider, g_object_unref);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  FlMethodChannel* channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)), "pob2_ui/window",
      FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(channel, set_frame_cb, view, nullptr);
  g_object_set_data_full(G_OBJECT(view), "pob-frame", channel, g_object_unref);
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);
  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  // Use a header bar when running in GNOME as this is the common style used
  // by applications and is the setup most users will be using (e.g. Ubuntu
  // desktop).
  // If running on X and not using GNOME then just use a traditional title bar
  // in case the window manager does more exotic layout, e.g. tiling.
  // If running on Wayland assume the header bar will work (may need changing
  // if future cases occur).
  gboolean use_header_bar = TRUE;
#ifdef GDK_WINDOWING_X11
  GdkScreen* screen = gtk_window_get_screen(window);
  if (GDK_IS_X11_SCREEN(screen)) {
    const gchar* wm_name = gdk_x11_screen_get_window_manager_name(screen);
    if (g_strcmp0(wm_name, "GNOME Shell") != 0) {
      use_header_bar = FALSE;
    }
  }
#endif
  if (use_header_bar) {
    GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  } else {
    gtk_window_set_title(window, "");
  }

  restore_window_state(window);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  install_frame_channel(window, view);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  g_signal_connect(window, "delete-event", G_CALLBACK(request_close_cb), view);
  gtk_widget_realize(GTK_WIDGET(view));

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

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, "flags",
                                     G_APPLICATION_NON_UNIQUE, nullptr));
}

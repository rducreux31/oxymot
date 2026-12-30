project('oxymot', ['vala', 'c'],
  version: '1.8.0',
  meson_version: '>= 0.59.0',
  default_options: [
    'warning_level=2',
    'c_std=c11',
  ],
)

# Core GLib dependencies — available to all subprojects.
# GTK4 / libadwaita are declared ONLY in src/ui/meson.build (constitution I:
# core libraries stay GTK-free).
glib_dep = dependency('glib-2.0')
gobject_dep = dependency('gobject-2.0')
gio_dep = dependency('gio-2.0')
gio_unix_dep = dependency('gio-unix-2.0', required: false)

gnome = import('gnome')
fs = import('fs')

subdir('data')
subdir('src')
subdir('tests')

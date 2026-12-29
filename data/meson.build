# Data: bundled GResource (dictionaries + UI assets) and GSettings schema.

oxymot_resources = gnome.compile_resources('oxymot-resources',
  'oxymot.gresource.xml',
  source_dir: [meson.current_source_dir(), meson.current_source_dir() / '..' / 'assets'],
  c_name: 'oxymot',
)

# US1 (T003): application icon artwork + desktop entry, installed under the
# application ID (org.oxymot.App) so the desktop icon theme resolves them.
install_data('../assets/oxymot-icon.svg',
  install_dir: get_option('datadir') / 'icons' / 'hicolor' / 'scalable' / 'apps',
  rename: 'org.oxymot.App.svg',
)
install_data('../assets/oxymot-icon.png',
  install_dir: get_option('datadir') / 'icons' / 'hicolor' / '1024x1024' / 'apps',
  rename: 'org.oxymot.App.png',
)
# Desktop entry generated with the absolute binary path: a bare `Exec=oxymot`
# is resolved via PATH, which does not include ~/.local/bin in graphical
# sessions (GDM/Wayland does not source ~/.profile) — GNOME Shell then hides
# the entry entirely. An absolute path works for any install prefix.
desktop_conf = configuration_data()
desktop_conf.set('BINDIR', get_option('prefix') / get_option('bindir'))
configure_file(
  input: 'org.oxymot.App.desktop.in',
  output: 'org.oxymot.App.desktop',
  configuration: desktop_conf,
  install: true,
  install_dir: get_option('datadir') / 'applications',
)
# glib_compile_schemas: the schema XML is installed above but gnome.compile_schemas()
# only compiles in the build dir — without this, an installed copy aborts at
# startup with "GSettings schema 'org.oxymot' not found".
gnome.post_install(gtk_update_icon_cache: true, update_desktop_database: true,
  glib_compile_schemas: true)

# GSettings schema (org.oxymot) — added in US2 (T028). Compiled + installed here
# when the schema file exists.
if fs.exists(meson.current_source_dir() / 'org.oxymot.gschema.xml')
  install_data('org.oxymot.gschema.xml',
    install_dir: get_option('datadir') / 'glib-2.0' / 'schemas',
  )
  gnome.compile_schemas()
endif

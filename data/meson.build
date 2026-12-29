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
install_data('org.oxymot.App.desktop',
  install_dir: get_option('datadir') / 'applications',
)
gnome.post_install(gtk_update_icon_cache: true, update_desktop_database: true)

# GSettings schema (org.oxymot) — added in US2 (T028). Compiled + installed here
# when the schema file exists.
if fs.exists(meson.current_source_dir() / 'org.oxymot.gschema.xml')
  install_data('org.oxymot.gschema.xml',
    install_dir: get_option('datadir') / 'glib-2.0' / 'schemas',
  )
  gnome.compile_schemas()
endif

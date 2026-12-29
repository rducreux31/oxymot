# Data: bundled GResource (dictionaries + UI assets) and GSettings schema.

oxymot_resources = gnome.compile_resources('oxymot-resources',
  'oxymot.gresource.xml',
  source_dir: meson.current_source_dir(),
  c_name: 'oxymot',
)

# GSettings schema (org.oxymot) — added in US2 (T028). Compiled + installed here
# when the schema file exists.
if fs.exists(meson.current_source_dir() / 'org.oxymot.gschema.xml')
  install_data('org.oxymot.gschema.xml',
    install_dir: get_option('datadir') / 'glib-2.0' / 'schemas',
  )
  gnome.compile_schemas()
endif

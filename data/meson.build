# Data: bundled GResource (dictionaries + UI assets) and GSettings schema.

motus_resources = gnome.compile_resources('motus-resources',
  'motus.gresource.xml',
  source_dir: meson.current_source_dir(),
  c_name: 'motus',
)

# GSettings schema (org.motus) — added in US2 (T028). Compiled + installed here
# when the schema file exists.
if fs.exists(meson.current_source_dir() / 'org.motus.gschema.xml')
  install_data('org.motus.gschema.xml',
    install_dir: get_option('datadir') / 'glib-2.0' / 'schemas',
  )
  gnome.compile_schemas()
endif

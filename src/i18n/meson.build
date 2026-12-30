# liboxymot-i18n — GTK-free string catalog library (constitution I).
# Provides: StringId enum, Catalog lookup + format helpers (FR/EN).
# Depends only on liboxymot-dict (for the Language enum).

liboxymot_i18n = static_library('oxymot-i18n',
  files(
    'string-id.vala',
    'catalog.vala',
  ),
  dependencies: [glib_dep, gobject_dep, gio_dep, oxymot_dict_dep],
  vala_args: [
    '--vapidir=' + oxymot_dict_vapi_dir,
    '--pkg', 'oxymot-dict',
  ],
  vala_vapi: 'oxymot-i18n.vapi',
  install: false,
)

# Directory where the generated vapi lands — consumers add this via --vapidir.
oxymot_i18n_vapi_dir = meson.current_build_dir()

oxymot_i18n_dep = declare_dependency(
  link_with: liboxymot_i18n,
  # Consumers' generated C does #include "oxymot-i18n.h"; that header is generated
  # into this target's build dir, so export it on the C include path.
  compile_args: ['-I' + meson.current_build_dir()],
  dependencies: [glib_dep, gobject_dep, gio_dep, oxymot_dict_dep],
)

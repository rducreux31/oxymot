# liboxymot-dict — GTK-free dictionary library (constitution I).
# Provides: accent normalization, Language enum, Dictionary load/validate/pick.

liboxymot_dict = static_library('oxymot-dict',
  files(
    'normalize.vala',
    'language.vala',
    'difficulty.vala',
    'dictionary.vala',
    'curated-dictionary.vala',
  ),
  dependencies: [glib_dep, gobject_dep, gio_dep],
  vala_vapi: 'oxymot-dict.vapi',
  install: false,
)

# Directory where the generated vapi lands — consumers add this via --vapidir.
oxymot_dict_vapi_dir = meson.current_build_dir()

oxymot_dict_dep = declare_dependency(
  link_with: liboxymot_dict,
  # Consumers' generated C does #include "oxymot-dict.h"; that header is generated
  # into this target's build dir, so export it on the C include path.
  compile_args: ['-I' + meson.current_build_dir()],
  dependencies: [glib_dep, gobject_dep, gio_dep],
)

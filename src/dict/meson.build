# libmotus-dict — GTK-free dictionary library (constitution I).
# Provides: accent normalization, Language enum, Dictionary load/validate/pick.

libmotus_dict = static_library('motus-dict',
  files(
    'normalize.vala',
    'language.vala',
    'dictionary.vala',
  ),
  dependencies: [glib_dep, gobject_dep, gio_dep],
  vala_vapi: 'motus-dict.vapi',
  install: false,
)

# Directory where the generated vapi lands — consumers add this via --vapidir.
motus_dict_vapi_dir = meson.current_build_dir()

motus_dict_dep = declare_dependency(
  link_with: libmotus_dict,
  # Consumers' generated C does #include "motus-dict.h"; that header is generated
  # into this target's build dir, so export it on the C include path.
  compile_args: ['-I' + meson.current_build_dir()],
  dependencies: [glib_dep, gobject_dep, gio_dep],
)

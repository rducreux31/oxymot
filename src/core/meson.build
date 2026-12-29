# libmotus-core — GTK-free game-logic library (constitution I).
# Provides: Word entity, two-pass scoring, Round state machine, logging helper.
# Depends on libmotus-dict (Word.language, Round dictionary validation).

libmotus_core = static_library('motus-core',
  files(
    'word.vala',
    'scoring.vala',
    'round.vala',
    'logging.vala',
    'settings.vala',
  ),
  dependencies: [glib_dep, gobject_dep, gio_dep, motus_dict_dep],
  vala_args: [
    '--vapidir=' + motus_dict_vapi_dir,
    '--pkg', 'motus-dict',
  ],
  vala_vapi: 'motus-core.vapi',
  install: false,
)

motus_core_vapi_dir = meson.current_build_dir()

motus_core_dep = declare_dependency(
  link_with: libmotus_core,
  # Export this target's build dir so consumers can #include "motus-core.h".
  compile_args: ['-I' + meson.current_build_dir()],
  dependencies: [glib_dep, gobject_dep, gio_dep, motus_dict_dep],
)

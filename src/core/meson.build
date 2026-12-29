# liboxymot-core — GTK-free game-logic library (constitution I).
# Provides: Word entity, two-pass scoring, Round state machine, logging helper.
# Depends on liboxymot-dict (Word.language, Round dictionary validation).

liboxymot_core = static_library('oxymot-core',
  files(
    'word.vala',
    'scoring.vala',
    'round.vala',
    'logging.vala',
    'settings.vala',
  ),
  dependencies: [glib_dep, gobject_dep, gio_dep, oxymot_dict_dep],
  vala_args: [
    '--vapidir=' + oxymot_dict_vapi_dir,
    '--pkg', 'oxymot-dict',
  ],
  vala_vapi: 'oxymot-core.vapi',
  install: false,
)

oxymot_core_vapi_dir = meson.current_build_dir()

oxymot_core_dep = declare_dependency(
  link_with: liboxymot_core,
  # Export this target's build dir so consumers can #include "oxymot-core.h".
  compile_args: ['-I' + meson.current_build_dir()],
  dependencies: [glib_dep, gobject_dep, gio_dep, oxymot_dict_dep],
)

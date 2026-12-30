# oxymot — GTK 4 / libadwaita application (thin renderer of the core/dict
# libraries; no game logic here — constitution I).
# GTK4 + libadwaita dependencies are declared ONLY here.
#
# Feature 012 (T003, research R-03): the UI sources (except main.vala) build as
# the liboxymot-ui static library so GUI test executables link the exact
# production widget code in-process. The oxymot executable keeps only
# int main() and links the library.

gtk_dep = dependency('gtk4')
adwaita_dep = dependency('libadwaita-1')

oxymot_ui_vala_args = [
  '--vapidir=' + oxymot_core_vapi_dir,
  '--vapidir=' + oxymot_dict_vapi_dir,
  '--vapidir=' + oxymot_i18n_vapi_dir,
  '--pkg', 'oxymot-core',
  '--pkg', 'oxymot-dict',
  '--pkg', 'oxymot-i18n',
]

liboxymot_ui = static_library('oxymot-ui',
  files(
    'application.vala',
    'starting-page.vala',
    'game-page.vala',
    'end-round-dialog.vala',
    'confirm-dialog.vala', # T042 — reusable confirmation dialog (FR-010)
  ),
  dependencies: [
    glib_dep, gobject_dep, gio_dep,
    gtk_dep, adwaita_dep,
    oxymot_core_dep, oxymot_dict_dep, oxymot_i18n_dep,
  ],
  vala_args: oxymot_ui_vala_args,
  vala_vapi: 'oxymot-ui.vapi',
  install: false,
)

oxymot_ui_vapi_dir = meson.current_build_dir()

# Consumers (the oxymot executable and the tests/gui executables) link the
# library and compile the Vala sources against the generated vapi. The
# GResource bundle is NOT archived into the static library: its registration
# constructor lives in an object file no symbol references, so the linker
# would drop it from the archive. It is compiled directly into each consuming
# executable instead (the pattern tests/integration already uses).
oxymot_ui_dep = declare_dependency(
  link_with: liboxymot_ui,
  # Export this target's build dir so consumers can #include "oxymot-ui.h".
  compile_args: ['-I' + meson.current_build_dir()],
  dependencies: [
    glib_dep, gobject_dep, gio_dep,
    gtk_dep, adwaita_dep,
    oxymot_core_dep, oxymot_dict_dep, oxymot_i18n_dep,
  ],
)

oxymot_ui = executable('oxymot',
  files('main.vala'),
  oxymot_resources,
  dependencies: [oxymot_ui_dep],
  vala_args: [
    '--vapidir=' + oxymot_ui_vapi_dir,
    '--pkg', 'oxymot-ui',
  ] + oxymot_ui_vala_args,
  install: true,
)

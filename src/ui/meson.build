# oxymot — GTK 4 / libadwaita application (thin renderer of the core/dict
# libraries; no game logic here — constitution I).
# GTK4 + libadwaita dependencies are declared ONLY here.

gtk_dep = dependency('gtk4')
adwaita_dep = dependency('libadwaita-1')

oxymot_ui_sources = files(
  'main.vala',
  'starting-page.vala',
  'game-page.vala',
  'end-round-dialog.vala',
  'confirm-dialog.vala', # T042 — reusable confirmation dialog (FR-010)
)

oxymot_ui = executable('oxymot',
  oxymot_ui_sources,
  oxymot_resources,
  dependencies: [
    glib_dep, gobject_dep, gio_dep,
    gtk_dep, adwaita_dep,
    oxymot_core_dep, oxymot_dict_dep, oxymot_i18n_dep,
  ],
  vala_args: [
    '--vapidir=' + oxymot_core_vapi_dir,
    '--vapidir=' + oxymot_dict_vapi_dir,
    '--vapidir=' + oxymot_i18n_vapi_dir,
    '--pkg', 'oxymot-core',
    '--pkg', 'oxymot-dict',
    '--pkg', 'oxymot-i18n',
  ],
  install: true,
)

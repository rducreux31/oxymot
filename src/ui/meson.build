# motus — GTK 4 / libadwaita application (thin renderer of the core/dict
# libraries; no game logic here — constitution I).
# GTK4 + libadwaita dependencies are declared ONLY here.

gtk_dep = dependency('gtk4')
adwaita_dep = dependency('libadwaita-1')

motus_ui_sources = files(
  'main.vala',
  'starting-page.vala',
  'game-page.vala',
  'end-round-dialog.vala',
  'confirm-dialog.vala', # T042 — reusable confirmation dialog (FR-010)
)

motus_ui = executable('motus',
  motus_ui_sources,
  motus_resources,
  dependencies: [
    glib_dep, gobject_dep, gio_dep,
    gtk_dep, adwaita_dep,
    motus_core_dep, motus_dict_dep,
  ],
  vala_args: [
    '--vapidir=' + motus_core_vapi_dir,
    '--vapidir=' + motus_dict_vapi_dir,
    '--pkg', 'motus-core',
    '--pkg', 'motus-dict',
  ],
  install: true,
)

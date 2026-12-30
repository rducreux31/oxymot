# GUI tests (feature 012): in-process GTK4/libadwaita suites driving the
# production widgets via signal emission (contracts/gui-tests.md).
# Each test_*.vala is a standalone GLib.Test executable linking liboxymot-ui
# and the bundled GResource bundle, run with an in-memory GSettings backend
# and a private D-Bus session bus (helpers.vala init_env).

gui_vala_args = [
  '--vapidir=' + oxymot_dict_vapi_dir,
  '--vapidir=' + oxymot_i18n_vapi_dir,
  '--vapidir=' + oxymot_core_vapi_dir,
  '--vapidir=' + oxymot_ui_vapi_dir,
  '--pkg', 'oxymot-dict',
  '--pkg', 'oxymot-i18n',
  '--pkg', 'oxymot-core',
  '--pkg', 'oxymot-ui',
  '--pkg', 'posix',
]

gui_test_env = [
  'GSETTINGS_BACKEND=memory',
  'OXYMOT_SCHEMA_DIR=' + meson.project_source_root() / 'data',
  'OXYMOT_ASSETS_DIR=' + meson.project_source_root() / 'assets',
]

foreach t : ['test_starting_page', 'test_game_page', 'test_dialogs', 'test_app_flow', 'test_i18n_ui']
  exe = executable(t,
    files(t + '.vala', 'helpers.vala'),
    oxymot_resources,
    dependencies: [oxymot_ui_dep],
    vala_args: gui_vala_args,
    install: false,
  )
  test(t, exe, suite: 'gui', env: gui_test_env)
endforeach

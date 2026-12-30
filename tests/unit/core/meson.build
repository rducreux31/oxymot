# Unit tests for liboxymot-core (GLib.Test). Each file is a standalone executable.

core_test_deps = [glib_dep, gobject_dep, gio_dep, oxymot_core_dep, oxymot_dict_dep]
core_test_vala_args = [
  '--vapidir=' + oxymot_core_vapi_dir,
  '--vapidir=' + oxymot_dict_vapi_dir,
  '--pkg', 'oxymot-core',
  '--pkg', 'oxymot-dict',
]

foreach t : ['test_word', 'test_scoring', 'test_round', 'test_help', 'test_discovery', 'test_timeout']
  exe = executable(t,
    files(t + '.vala'),
    oxymot_resources,
    dependencies: core_test_deps,
    vala_args: core_test_vala_args,
    install: false,
  )
  test(t, exe, suite: 'unit-core')
endforeach

# T003: settings unit test — needs GSettings schema compiled to a temp dir.
settings_test_env = [
  'GSETTINGS_BACKEND=memory',
  'OXYMOT_SCHEMA_DIR=' + meson.project_source_root() / 'data',
]
exe = executable('test_settings',
  files('test_settings.vala'),
  oxymot_resources,
  dependencies: core_test_deps,
  vala_args: core_test_vala_args,
  install: false,
)
test('test_settings', exe, suite: 'unit-core', env: settings_test_env)

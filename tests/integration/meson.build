# Integration tests (constitution IV): GResource dictionary loading,
# full round flow, settings schema, help flow, replay, i18n catalog × settings.

integration_deps = [glib_dep, gobject_dep, gio_dep, oxymot_core_dep, oxymot_dict_dep, oxymot_i18n_dep]
integration_vala_args = [
  '--vapidir=' + oxymot_core_vapi_dir,
  '--vapidir=' + oxymot_dict_vapi_dir,
  '--vapidir=' + oxymot_i18n_vapi_dir,
  '--pkg', 'oxymot-core',
  '--pkg', 'oxymot-dict',
  '--pkg', 'oxymot-i18n',
]

# Tests that link the libraries directly (headless round flow).
foreach t : ['test_game_flow', 'test_discovery_flow', 'test_timeout_flow', 'test_difficulty_flow']
  exe = executable(t,
    files(t + '.vala'),
    oxymot_resources,
    dependencies: integration_deps,
    vala_args: integration_vala_args,
    install: false,
  )
  test(t, exe, suite: 'integration')
endforeach

# Settings tests need the GSettings schema compiled to a temp dir and the
# in-memory backend; each test compiles the schema itself from OXYMOT_SCHEMA_DIR.
settings_test_env = [
  'GSETTINGS_BACKEND=memory',
  'OXYMOT_SCHEMA_DIR=' + meson.project_source_root() / 'data',
]
foreach t : ['test_settings', 'test_settings_lock', 'test_replay', 'test_help_flow', 'test_i18n_settings']
  exe = executable(t,
    files(t + '.vala'),
    oxymot_resources,
    dependencies: integration_deps,
    vala_args: integration_vala_args,
    install: false,
  )
  test(t, exe, suite: 'integration', env: settings_test_env)
endforeach

# Integration tests (constitution IV): GResource dictionary loading,
# full round flow, settings schema, help flow, replay.

integration_deps = [glib_dep, gobject_dep, gio_dep, motus_core_dep, motus_dict_dep]
integration_vala_args = [
  '--vapidir=' + motus_core_vapi_dir,
  '--vapidir=' + motus_dict_vapi_dir,
  '--pkg', 'motus-core',
  '--pkg', 'motus-dict',
]

# Tests that link the libraries directly (headless round flow).
foreach t : ['test_game_flow', 'test_discovery_flow', 'test_timeout_flow']
  exe = executable(t,
    files(t + '.vala'),
    motus_resources,
    dependencies: integration_deps,
    vala_args: integration_vala_args,
    install: false,
  )
  test(t, exe, suite: 'integration')
endforeach

# Settings tests need the GSettings schema compiled to a temp dir and the
# in-memory backend; each test compiles the schema itself from MOTUS_SCHEMA_DIR.
settings_test_env = [
  'GSETTINGS_BACKEND=memory',
  'MOTUS_SCHEMA_DIR=' + meson.project_source_root() / 'data',
]
foreach t : ['test_settings', 'test_settings_lock', 'test_replay', 'test_help_flow']
  exe = executable(t,
    files(t + '.vala'),
    motus_resources,
    dependencies: integration_deps,
    vala_args: integration_vala_args,
    install: false,
  )
  test(t, exe, suite: 'integration', env: settings_test_env)
endforeach

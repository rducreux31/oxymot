# Unit tests for libmotus-core (GLib.Test). Each file is a standalone executable.

core_test_deps = [glib_dep, gobject_dep, gio_dep, motus_core_dep, motus_dict_dep]
core_test_vala_args = [
  '--vapidir=' + motus_core_vapi_dir,
  '--vapidir=' + motus_dict_vapi_dir,
  '--pkg', 'motus-core',
  '--pkg', 'motus-dict',
]

foreach t : ['test_word', 'test_scoring', 'test_round', 'test_help', 'test_discovery', 'test_timeout']
  exe = executable(t,
    files(t + '.vala'),
    motus_resources,
    dependencies: core_test_deps,
    vala_args: core_test_vala_args,
    install: false,
  )
  test(t, exe, suite: 'unit-core')
endforeach

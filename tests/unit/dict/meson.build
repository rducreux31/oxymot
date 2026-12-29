# Unit tests for libmotus-dict (GLib.Test). Each file is a standalone executable.

dict_test_deps = [glib_dep, gobject_dep, gio_dep, motus_dict_dep]
dict_test_vala_args = [
  '--vapidir=' + motus_dict_vapi_dir,
  '--pkg', 'motus-dict',
]

foreach t : ['test_normalize', 'test_language', 'test_dictionary']
  exe = executable(t,
    files(t + '.vala'),
    motus_resources,
    dependencies: dict_test_deps,
    vala_args: dict_test_vala_args,
    install: false,
  )
  test(t, exe, suite: 'unit-dict')
endforeach

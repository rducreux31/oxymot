# Unit tests for liboxymot-dict (GLib.Test). Each file is a standalone executable.

dict_test_deps = [glib_dep, gobject_dep, gio_dep, oxymot_dict_dep]
dict_test_vala_args = [
  '--vapidir=' + oxymot_dict_vapi_dir,
  '--pkg', 'oxymot-dict',
]

foreach t : ['test_normalize', 'test_language', 'test_dictionary']
  exe = executable(t,
    files(t + '.vala'),
    oxymot_resources,
    dependencies: dict_test_deps,
    vala_args: dict_test_vala_args,
    install: false,
  )
  test(t, exe, suite: 'unit-dict')
endforeach

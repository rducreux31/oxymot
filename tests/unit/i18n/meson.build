# Unit tests for liboxymot-i18n (GLib.Test). Each file is a standalone executable.

i18n_test_deps = [glib_dep, gobject_dep, gio_dep, oxymot_i18n_dep, oxymot_dict_dep]
i18n_test_vala_args = [
  '--vapidir=' + oxymot_i18n_vapi_dir,
  '--vapidir=' + oxymot_dict_vapi_dir,
  '--pkg', 'oxymot-i18n',
  '--pkg', 'oxymot-dict',
]

foreach t : ['test_catalog', 'test_format', 'test_language_switch']
  exe = executable(t,
    files(t + '.vala'),
    dependencies: i18n_test_deps,
    vala_args: i18n_test_vala_args,
    install: false,
  )
  test(t, exe, suite: 'unit-i18n')
endforeach

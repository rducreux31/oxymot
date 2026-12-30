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

# T001/T002: new suites for feature 008 — need fixture files via OXYMOT_TEST_SRC_DIR.
# These do NOT link oxymot_resources (they load fixtures from the source tree).
foreach t : ['test_difficulty', 'test_curated_dictionary']
  exe = executable(t,
    files(t + '.vala'),
    dependencies: dict_test_deps,
    vala_args: dict_test_vala_args,
    install: false,
  )
  test(t, exe, suite: 'unit-dict',
    env: ['OXYMOT_TEST_SRC_DIR=' + meson.current_source_dir()])
endforeach

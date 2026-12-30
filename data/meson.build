# Data: bundled GResource (dictionaries + UI assets) and GSettings schema.

oxymot_resources = gnome.compile_resources('oxymot-resources',
  'oxymot.gresource.xml',
  source_dir: [meson.current_source_dir(), meson.current_source_dir() / '..' / 'assets'],
  c_name: 'oxymot',
)

# US1 (T003): application icon artwork + desktop entry, installed under the
# application ID (org.oxymot.App) so the desktop icon theme resolves them.
install_data('../assets/oxymot-icon.svg',
  install_dir: get_option('datadir') / 'icons' / 'hicolor' / 'scalable' / 'apps',
  rename: 'org.oxymot.App.svg',
)
# Flatpak rejects raster icons larger than 512×512. Ship a pre-resized
# derivative of the existing 1024×1024 master so local, Snap and Flatpak
# installs all use the same compliant raster icon without a build-time dependency.
install_data('../assets/oxymot-icon-512.png',
  install_dir: get_option('datadir') / 'icons' / 'hicolor' / '512x512' / 'apps',
  rename: 'org.oxymot.App.png',
)
# Desktop entry generated with the absolute binary path: a bare `Exec=oxymot`
# is resolved via PATH, which does not include ~/.local/bin in graphical
# sessions (GDM/Wayland does not source ~/.profile) — GNOME Shell then hides
# the entry entirely. An absolute path works for any install prefix.
desktop_conf = configuration_data()
desktop_conf.set('BINDIR', get_option('prefix') / get_option('bindir'))
configure_file(
  input: 'org.oxymot.App.desktop.in',
  output: 'org.oxymot.App.desktop',
  configuration: desktop_conf,
  install: true,
  install_dir: get_option('datadir') / 'applications',
)
# Refresh caches for real (non-DESTDIR) installs. GSettings schemas are compiled
# and installed by the target below so Snap/Flatpak builds using DESTDIR also
# contain gschemas.compiled.
gnome.post_install(gtk_update_icon_cache: true, update_desktop_database: true)

# GSettings schema (org.oxymot) — added in US2 (T028). Compiled + installed here
# when the schema file exists.
if fs.exists(meson.current_source_dir() / 'org.oxymot.gschema.xml')
  install_data('org.oxymot.gschema.xml',
    install_dir: get_option('datadir') / 'glib-2.0' / 'schemas',
  )
  custom_target('oxymot-gschemas',
    input: 'org.oxymot.gschema.xml',
    output: 'gschemas.compiled',
    command: [
      find_program('glib-compile-schemas'),
      '--targetdir', '@OUTDIR@',
      meson.current_source_dir(),
    ],
    install: true,
    install_dir: get_option('datadir') / 'glib-2.0' / 'schemas',
  )
endif

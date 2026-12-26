{
  lib,
  rustPlatform,
  pkg-config,
  wrapGAppsHook4,
  gobject-introspection,
  gettext,
  glib,
  gtk4,
  libadwaita,
  poppler,
  sqlite,
  gdk-pixbuf,
  librsvg,
  wayland,
  python3,
  shared-mime-info,
  adwaita-icon-theme,
  binutils-unwrapped,
  curl,
  exiftool,
  ffmpeg,
  file,
  fontconfig,
  gitMinimal,
  gvfs,
  icoutils,
  imagemagick,
  p7zip,
  unar,
  util-linux,
  which,
  xdg-utils,
}:

let
  python = python3.withPackages (ps: [
    ps.pygobject3
    ps.img2pdf
  ]);
in
rustPlatform.buildRustPackage {
  pname = "flux-fm";
  version = (lib.importTOML ./Cargo.toml).package.version;

  # Leaves out packaging files, so editing them does not rebuild the crate.
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.difference (lib.fileset.gitTracked ./.) (
      lib.fileset.unions [
        ./package.nix
        ./flake.nix
        ./flake.lock
        ./screenshots
        ./docs
        ./README.md
        ./CHANGELOG.md
        ./fuzz
        ./.github
      ]
    );
  };
  cargoLock.lockFile = ./Cargo.lock;

  cargoBuildFlags = [ "--bin=flux-fm" ];

  # The tests would compile the whole crate again under fat LTO.
  # Run them in the dev shell: xvfb-run cargo test --tests -- --test-threads=1
  doCheck = false;

  nativeBuildInputs = [
    pkg-config
    wrapGAppsHook4
    gobject-introspection
    gettext
    glib
  ];

  buildInputs = [
    glib
    gtk4
    libadwaita
    poppler
    # The nixpkgs Rust hook links system SQLite instead of the bundled copy.
    sqlite
    gdk-pixbuf
    librsvg
    wayland
  ];

  # A non-empty DESTDIR stops the Makefile from writing to $HOME.
  postInstall = ''
    make install-assets DESTDIR=/ PREFIX=$out
    install -Dm644 completions/flux-fm.fish -t $out/share/fish/vendor_completions.d
  '';

  # PATH is a suffix so the user's own tools win. gvfs is here only so Flux finds
  # gvfsd and its backends; the running service comes from services.gvfs.enable.
  preFixup = ''
    gappsWrapperArgs+=(
      --set-default FLUX_SCRIPTS $out/share/flux/scripts
      --set-default FLUX_PYTHON ${python}/bin/python3
      --suffix XDG_DATA_DIRS : ${shared-mime-info}/share:${adwaita-icon-theme}/share
      --suffix PATH : ${
        lib.makeBinPath [
          binutils-unwrapped
          curl
          exiftool
          ffmpeg
          file
          fontconfig
          gitMinimal
          glib
          icoutils
          imagemagick
          p7zip
          unar
          util-linux
          which
          xdg-utils
        ]
      }:${gvfs}/libexec
    )
  '';

  meta = {
    description = "GTK4/libadwaita file manager";
    homepage = "https://github.com/killown/flux";
    license = lib.licenses.gpl3Only;
    mainProgram = "flux-fm";
    platforms = lib.platforms.linux;
  };
}

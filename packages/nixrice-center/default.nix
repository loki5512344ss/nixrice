# nixrice-center: our own GTK4 popup (clock/weather, wallpapers, music+lyrics).
# Python only because PyGObject gives GTK4 widgets without a big Rust GUI
# dependency; it is a native GTK app, not a web view. Data comes from
# Open-Meteo, lrclib.net and MPRIS over the session bus.
{ lib
, stdenv
, python3
, python3Packages
, gtk4
, gobject-introspection
, adwaita-icon-theme
, wrapGAppsHook4
, makeWrapper
, fish
, ffmpeg
}:

let
  python = python3.withPackages (ps: [ ps.pygobject3 ]);
in
stdenv.mkDerivation {
  pname = "nixrice-center";
  version = "0.1.0";

  src = ./.;

  nativeBuildInputs = [ wrapGAppsHook4 makeWrapper ];
  buildInputs = [ gtk4 gobject-introspection adwaita-icon-theme ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/nixrice-center
    cp main.py services.py style.css $out/share/nixrice-center/

    makeWrapper ${python}/bin/python3 $out/bin/nixrice-center \
      --add-flags "$out/share/nixrice-center/main.py" \
      --prefix PATH : ${lib.makeBinPath [ fish ffmpeg ]}

    runHook postInstall
  '';

  meta = {
    description = "nixrice clock, wallpaper and lyrics popup for ashell";
    homepage = "https://github.com/loki5512344ss/nixrice";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "nixrice-center";
  };
}

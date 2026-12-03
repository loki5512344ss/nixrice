# Native Spotify client: https://github.com/crmne/spotifast
{ lib
, stdenv
, fetchurl
, autoPatchelfHook
, pipewire
, alsa-lib
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "spotifast";
  version = "0.16.0";

  src = fetchurl {
    url = "https://github.com/crmne/spotifast/releases/download/v${finalAttrs.version}/spotifast-v${finalAttrs.version}-x86_64-unknown-linux-gnu.tar.gz";
    hash = "sha256-JSvrD6Q9Y1vSb67F7G2wW4oHCQIyNWztJvVL9ONqaGo=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ pipewire alsa-lib stdenv.cc.cc.lib ];

  installPhase = ''
    install -Dm755 spotifast $out/bin/spotifast
    install -Dm644 packaging/applications/spotifast.desktop $out/share/applications/spotifast.desktop
    install -Dm644 packaging/icons/spotifast.svg $out/share/icons/hicolor/scalable/apps/spotifast.svg
  '';

  meta = {
    description = "Native Spotify client";
    homepage = "https://github.com/crmne/spotifast";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "spotifast";
  };
})

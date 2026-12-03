# Readex Pro variable font (Latin + Arabic, OFL) from google/fonts.
{ stdenvNoCC
, fetchurl
}:

stdenvNoCC.mkDerivation {
  pname = "readex-pro";
  version = "1.0";

  src = fetchurl {
    url = "https://raw.githubusercontent.com/google/fonts/main/ofl/readexpro/ReadexPro%5BHEXP%2Cwght%5D.ttf";
    hash = "sha256-Jou6fh6POxTXmLP7DkDrqj/DkwjJrAAg4vr23xgcww4=";
  };

  dontUnpack = true;

  installPhase = ''
    install -Dm644 $src $out/share/fonts/truetype/ReadexPro.ttf
  '';

  meta.description = "Readex Pro variable font";
}

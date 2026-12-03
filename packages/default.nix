# Packages that are not in nixpkgs.
{ pkgs }:
{
  spotifast = pkgs.callPackage ./spotifast.nix { };
  readex-pro = pkgs.callPackage ./readex-pro.nix { };
}

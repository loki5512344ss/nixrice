# Dev shells per decision #39: versioned JDKs, C++ dev-libs and project
# toolchains live here, never in the system profile. Usage:
#   nix develop .#rust / .#java / .#cpp / .#riscv
{ pkgs }: {
  default = pkgs.mkShell {
    packages = with pkgs; [
      git delta jq yq-go ripgrep fzf fd bat hyperfine tokei
      shellcheck
    ];
  };

  rust = pkgs.mkShell {
    packages = with pkgs; [ rustup mold lldb cargo-expand ];
    RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
  };

  java = pkgs.mkShell {
    packages = with pkgs; [ jdk17_headless jdk21_headless jdk25_headless maven gradle jdt-language-server ];
  };

  cpp = pkgs.mkShell {
    packages = with pkgs; [
      cmake meson ninja mold lldb valgrind cpptrace
      glew glfw glm libdwarf libspng musl
    ];
  };

  riscv = pkgs.mkShell {
    packages = [
      pkgs.pkgsCross.riscv64-embedded.stdenv.cc          # riscv64-elf-gcc
      pkgs.pkgsCross.riscv64-embedded.buildPackages.binutils
      pkgs.pkgsCross.riscv64-embedded.buildPackages.newlib
      pkgs.pkgsCross.riscv64.stdenv.cc                    # riscv64-linux-gnu-gcc
      pkgs.qemu
    ];
  };
}

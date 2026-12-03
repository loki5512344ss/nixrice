# Development toolchains and SDKs. Per decision #39/#49: one system JDK,
# bun as the only JS runtime+manager, versioned JDKs and C++ libs live in
# devShells (TODO: devshells/), not in the system profile.
{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    # --- languages / runtimes
    bun
    uv
    rustup
    go
    dotnet-sdk
    jdk

    # --- JVM build tools
    maven
    gradle
    jdt-language-server

    # --- C/C++ / cross
    meson
    ninja
    mold
    patchelf
    pkgs.pkgsCross.mingwW64.stdenv.cc   # mingw-w64 cross gcc for Windows targets
    qemu           # x86_64 + riscv system emulation

    # --- debugging / tracing
    lld
    lldb
    ltrace
    strace
    valgrind
    perf

    # --- security / reversing
    radare2
    jadx
    yara
  ];
}

# Terminal programs: system shells, CLI utilities, media CLI, network CLI.
# GUI apps -> gui.nix, toolchains/SDKs -> dev.nix.
{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    # --- core shell / editor
    fish
    neovim
    starship
    tmux
    gum
    less

    # --- files / search / archive
    eza
    bat
    fd
    fzf
    ripgrep
    jq
    yq-go
    _7zz
    yazi
    zoxide
    dust
    tokei

    # --- git
    git
    delta
    github-cli
    gitleaks
    lazygit

    # --- clipboard / input / brightness (wayland)
    wl-clipboard
    cliphist
    wtype
    brightnessctl
    ddcutil
    wev

    # --- system info / monitoring
    fastfetch
    btop
    inotify-tools
    hwinfo
    inxi
    dmidecode
    hdparm
    nvme-cli
    smartmontools

    # --- media CLI
    ffmpeg
    ffmpegthumbnailer
    atomicparsley
    cava
    kew
    yt-dlp
    hyprsunset

    # --- network CLI
    bind
    nmap
    netcat
    socat
    sshpass
    nethogs
    cloudflared

    # --- hardware / vaapi diagnostics
    libva-utils
    bpftools        # bpftool / bpf_asm / bpf_dbg
    linuxPackages.usbip

    # --- AI agent in terminal
    opencode

    # --- misc
    xdg-terminal-exec
    udiskie
    satty
    hypridle
    sway-audio-idle-inhibit
  ];

  # --- terminals: foot is the single terminal (programs.foot wires config path)
  programs.foot.enable = true;
}

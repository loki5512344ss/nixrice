{ pkgs, config, ... }: {
  boot.kernelParams = [ "nvidia-drm.fbdev=1" "nvidia-drm.modeset=1" ];
  boot.kernelModules = [ "nvidia_drm" "nvidia" ];

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.graphics = {
    enable = true;
    extraPackages = [ pkgs.nvidia-vaapi-driver ];
  };

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement = {
      enable = true;
      finegrained = false;
    };
    nvidiaSettings = true;
    open = false;
    package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
      version = "590.48.01";
      sha256_64bit = "sha256-ueL4BpN4FDHMh/TNKRCeEz3Oy1ClDWto1LO/LWlr1ok=";
      sha256_aarch64 = "sha256-FOz7f6pW1NGM2f74kbP6LbNijxKj5ZtZ08bm0aC+/YA=";
      openSha256 = "sha256-hECHfguzwduEfPo5pCDjWE/MjtRDhINVr4b1awFdP44=";
      settingsSha256 = "sha256-NWsqUciPa4f1ZX6f0By3yScz3pqKJV1ei9GvOF8qIEE=";
      persistencedSha256 = "sha256-wsNeuw7IaY6Qc/i/AzT/4N82lPjkwfrhxidKWUtcwW8=";
      usePersistenced = true;
    };
  };

  users.users.loki.extraGroups = [ "video" "render" ];

  # Avoid the niri VRAM growth caused by NVIDIA's GL buffer-pool reuse.
  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-niri-vram-fix.json".text = ''
    {
      "rules": [
        {
          "pattern": {
            "feature": "procname",
            "matches": "^niri$"
          },
          "profile": "Niri VRAM reuse workaround"
        }
      ],
      "profiles": [
        {
          "name": "Niri VRAM reuse workaround",
          "settings": [
            {
              "key": "GLVidHeapReuseRatio",
              "value": 0
            }
          ]
        }
      ]
    }
  '';

  # Allow gpu-screen-recorder to use NVIDIA GPU profiling without root.
  environment.etc."modprobe.d/gsr-nvidia.conf".text = ''
    options nvidia NVreg_RegistryDwords="RmProfilingAdminOnly=0x0"
  '';
}

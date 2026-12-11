{
  pkgs,
  lib,
  ...
}: {
  imports = [
    # Shared host configuration
    ./_shared.nix
    # Hardware configuration
    ../hardware/styx.nix
    # Users
    ../users/maik.nix
    # plasma desktop environment
    ../gui/plasma.nix
    # Basic capabilities
    ../capabilities/chipcards.nix
    ../capabilities/kiot.nix
    ../capabilities/mpv.nix
    ../capabilities/networking-with-network-manager.nix
    ../capabilities/pipewire.nix
    ../capabilities/plasma-pim.nix
    ../capabilities/printing.nix
    ../capabilities/resolve-domains-with-unbound.nix
    ../capabilities/ssh.nix
    ../capabilities/steam.nix
    ../capabilities/virtual-surround.nix
  ];

  # Use latest stable kernel
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Lanzaboote currently replaces the systemd-boot module.
  boot.loader.systemd-boot.enable = lib.mkForce false;

  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
    autoEnrollKeys = {
      enable = true;
      autoReboot = true;
    };
    autoGenerateKeys.enable = true;
    measuredBoot = {
      enable = false;
      pcrs = [
        0
        4
        7
      ];
    };
  };

  # Network configuration
  networking.hostName = "styx";

  # Enable bluetooth
  hardware.bluetooth.enable = true;

  # Enable firmware updates via fwupd
  services.fwupd.enable = true;

  # Autologin with plasma login manager
  services.displayManager = {
    autoLogin = {
      enable = true;
      user = "maik";
    };
    plasma-login-manager.enable = true;
  };

  # Fonts
  fonts.packages = with pkgs; [
    inter
    jetbrains-mono
  ];

  # List of system-wide packages
  environment.systemPackages = with pkgs; [
    (kdePackages.callPackage ../pkgs/kiot {})
    firefox
    fooyin
    google-chrome
    kdePackages.neochat
    kdePackages.tokodon
    kdePackages.tokodon
    transmission_4-qt
  ];

  # Not all software is free
  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [
      "google-chrome"
      "libvgm" # dependency of fooyin
      "steam"
      "steam-original"
      "steam-run"
      "steam-unwrapped"
    ];

  # Customize kde plasma
  nixpkgs.overlays = [
    (final: prev: {
      kdePackages = prev.kdePackages.overrideScope (sfinal: sprev: {
        # smaller systemtray icons with more spacing
        # FIXME: this compiles plasma-workspace just to patch qml script
        plasma-workspace = sprev.plasma-workspace.overrideAttrs (oldAttrs: {
          patches =
            oldAttrs.patches
            ++ [
              ../patches/0001-plasma-workspaces-systemtray-icon-sizes.patch
            ];
        });
      });
      # Java (BD-J) support only on 64-bit: the overlay also applies to
      # pkgsi686Linux (pulled in by pipewire's 32-bit ALSA plugins), and
      # the Temurin JDK bootstrap has no i686-linux build.
      libbluray =
        if prev.stdenv.hostPlatform.isi686
        then prev.libbluray
        else
          prev.libbluray.override {
            withJava = true;
            withAACS = true;
            withBDplus = true;
          };
    })
  ];

  # Make sure mount point of user home exists
  environment.etc."tmpfiles.d/home-maik.conf".text = ''
    d /home/maik               700 1000 100 -
  '';

  # Mount subvolume that contains the user home
  systemd.mounts = [
    {
      type = "btrfs";
      mountConfig = {
        Options = "subvol=@maik";
      };
      what = "LABEL=NIXOS";
      where = "/home/maik";
    }
  ];

  ############
  # Services #
  ############

  services.tuned = {
    enable = true;
    profiles = {
      styx-performance = {
        audio = {
          timeout = 30;
        };
        usb = {
          autosuspend = 0;
        };
        net = {
          devices = "wlp0s20f3";
          wake_on_lan = "d";
        };
        sysfs = {
          # Increase writeback time
          "/proc/sys/vm/dirty_writeback_centisecs" = 1500;
          # Disable nmi watchdog
          "/proc/sys/kernel/nmi_watchdog" = 0;
          # Power save for audio
          "/sys/module/snd_hda_intel/parameters/power_save" = 0;
          # Power policy for PCI devices
          "/sys/module/pcie_aspm/parameters/policy" = "performance";
          "/sys/bus/pci/devices/0000:00:0a.0/power/control" = "on";
          "/sys/bus/pci/devices/0000:00:04.0/power/control" = "on";
          "/sys/bus/pci/devices/0000:00:1f.0/power/control" = "on";
          "/sys/bus/pci/devices/0000:55:00.0/power/control" = "on";
          "/sys/bus/pci/devices/0000:00:13.0/power/control" = "on";
          "/sys/bus/pci/devices/0000:00:14.3/power/control" = "on";
          "/sys/bus/pci/devices/0000:00:1f.5/power/control" = "on";
          "/sys/bus/pci/devices/0000:00:00.0/power/control" = "on";
          "/sys/bus/pci/devices/0000:00:14.2/power/control" = "on";
          "/sys/bus/pci/devices/0000:56:00.0/power/control" = "on";
          "/sys/bus/pci/devices/0000:00:1f.4/power/control" = "on";
          # iGPU
          "/sys/devices/pci0000:00/0000:00:02.0/tile0/gt0/freq0/power_profile" = "base";
          "/sys/devices/pci0000:00/0000:00:02.0/tile0/gt1/freq0/power_profile" = "base";
        };
      };
      styx-performance-battery = {
        audio = {
          timeout = 5;
        };
        usb = {
          autosuspend = 5;
        };
        net = {
          devices = "wlp0s20f3";
          wake_on_lan = "d";
        };
        sysfs = {
          # Increase writeback time
          "/proc/sys/vm/dirty_writeback_centisecs" = 1500;
          # Disable nmi watchdog
          "/proc/sys/kernel/nmi_watchdog" = 0;
          # Power save for audio
          "/sys/module/snd_hda_intel/parameters/power_save" = 1;
          # Power policy for PCI devices
          "/sys/module/pcie_aspm/parameters/policy" = "powersave";
          "/sys/bus/pci/devices/0000:00:0a.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:04.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:1f.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:55:00.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:13.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:14.3/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:1f.5/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:00.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:14.2/power/control" = "auto";
          "/sys/bus/pci/devices/0000:56:00.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:1f.4/power/control" = "auto";
          # iGPU
          "/sys/devices/pci0000:00/0000:00:02.0/tile0/gt0/freq0/power_profile" = "base";
          "/sys/devices/pci0000:00/0000:00:02.0/tile0/gt1/freq0/power_profile" = "base";
        };
      };
      styx-balanced-battery = {
        audio = {
          timeout = 5;
        };
        usb = {
          autosuspend = 5;
        };
        net = {
          devices = "wlp0s20f3";
          wake_on_lan = "d";
        };
        sysfs = {
          # Increase writeback time
          "/proc/sys/vm/dirty_writeback_centisecs" = 1500;
          # Disable nmi watchdog
          "/proc/sys/kernel/nmi_watchdog" = 0;
          # Power save for audio
          "/sys/module/snd_hda_intel/parameters/power_save" = 1;
          # Power policy for PCI devices
          "/sys/module/pcie_aspm/parameters/policy" = "powersupersave";
          "/sys/bus/pci/devices/0000:00:0a.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:04.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:1f.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:55:00.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:13.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:14.3/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:1f.5/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:00.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:14.2/power/control" = "auto";
          "/sys/bus/pci/devices/0000:56:00.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:1f.4/power/control" = "auto";
          # iGPU
          "/sys/devices/pci0000:00/0000:00:02.0/tile0/gt0/freq0/power_profile" = "power_saving";
          "/sys/devices/pci0000:00/0000:00:02.0/tile0/gt1/freq0/power_profile" = "power_saving";
        };
      };
      styx-powersave-battery = {
        audio = {
          timeout = 5;
        };
        usb = {
          autosuspend = 5;
        };
        net = {
          devices = "wlp0s20f3";
          wake_on_lan = "d";
        };
        sysfs = {
          # Increase writeback time
          "/proc/sys/vm/dirty_writeback_centisecs" = 1500;
          # Disable nmi watchdog
          "/proc/sys/kernel/nmi_watchdog" = 0;
          # Power save for audio
          "/sys/module/snd_hda_intel/parameters/power_save" = 1;
          # Power policy for PCI devices
          "/sys/module/pcie_aspm/parameters/policy" = "powersupersave";
          "/sys/bus/pci/devices/0000:00:0a.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:04.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:1f.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:55:00.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:13.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:14.3/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:1f.5/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:00.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:14.2/power/control" = "auto";
          "/sys/bus/pci/devices/0000:56:00.0/power/control" = "auto";
          "/sys/bus/pci/devices/0000:00:1f.4/power/control" = "auto";
          # iGPU
          "/sys/devices/pci0000:00/0000:00:02.0/tile0/gt0/freq0/power_profile" = "power_saving";
          "/sys/devices/pci0000:00/0000:00:02.0/tile0/gt1/freq0/power_profile" = "power_saving";
        };
      };
    };
    ppdSettings = {
      profiles = {
        balanced = "styx-balanced-battery";
        performance = "styx-performance";
        power-saver = "styx-powersave-battery";
      };
      battery = {
        balanced = "styx-balanced-battery";
        power-saver = "styx-powersave-battery";
        performance = "styx-performance-battery";
      };
    };
  };

  # Restrict system-level daemons to efficency cores after start-up
  systemd.slices."system".sliceConfig = {
    AllowedCPUs = "4-7";
    StartupAllowedCPUs = "";
  };

  # Restrict user session components to efficency cores after start-up
  systemd.user.slices."session".sliceConfig = {
    AllowedCPUs = "4-7";
    StartupAllowedCPUs = "";
  };

  # Restrict user background tasks to efficency cores after start-up
  systemd.user.slices."background".sliceConfig = {
    AllowedCPUs = "4-7";
    StartupAllowedCPUs = "";
  };

  services.intel-lpmd = {
    enable = true;
    configFile = ../hardware/styx.xml;
  };

  services.thermald.enable = true;

  # Allow usage of tpm chip
  security.tpm2.enable = true;

  ############
  # Universe #
  ############

  # Expose this hosts information to home assistant
  universe.kiot.enable = true;

  ############
  # Programs #
  ############

  # Enable direnv
  programs.direnv.enable = true;

  # NixOS state version
  system.stateVersion = "24.05";
}

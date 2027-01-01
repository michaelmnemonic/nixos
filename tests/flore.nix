{agenix}: {
  name = "flore";

  nodes.machine = {lib, ...}: {
    imports = [
      ../hosts/flore.nix
      agenix.nixosModules.default
    ];

    # Increase memory and cores for the VM
    virtualisation.memorySize = 2048;
    virtualisation.cores = 2;

    # Override filesystem configuration to be compatible with the test VM
    fileSystems = lib.mkForce {
      "/" = {
        device = "/dev/vda";
        fsType = "ext4";
      };
    };

    # Disable LUKS encryption setup expected on real hardware
    boot.initrd.luks.devices = lib.mkForce {};

    # Prevent conflict with the externally created nixpkgs instance
    nixpkgs.config = lib.mkForce {};

    # Resolve conflict with test-instrumentation
    boot.consoleLogLevel = lib.mkForce 0;
  };

  # Fail fast instead of waiting out the 900 s default
  globalTimeout = 300;

  testScript = ''
    machine.wait_for_unit("multi-user.target")
    machine.succeed("echo 'Flore configuration booted successfully!'")

    # Check if plasma login manager is running
    machine.wait_for_unit("plasmalogin.service")

    # Check if user katrin (UID 1001) has a wayland session.
    # The compositor socket name is not guaranteed to be wayland-0:
    # during plasmalogin's autologin/compositor handover KWin may
    # bind wayland-1 (or higher), so match any wayland-N socket.
    machine.wait_until_succeeds("ls /run/user/1001/wayland-[0-9]* >/dev/null", timeout = 180)
    machine.succeed("pgrep -u katrin -f startplasma")
  '';
}

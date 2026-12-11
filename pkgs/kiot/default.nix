{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  extra-cmake-modules,
  wrapQtAppsHook,
  # Qt
  qtbase,
  qtdeclarative,
  qtmqtt,
  # KF6 / kdePackages
  bluez-qt,
  kcmutils,
  kconfig,
  kcoreaddons,
  kdbusaddons,
  kglobalaccel,
  ki18n,
  kidletime,
  kio,
  knotifications,
  kservice,
  libkscreen,
  pulseaudio-qt,
  solid,
  # other libraries
  systemd, # libudev, for the gamepad integration
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "kiot";
  version = "a79ed91f7386fd4bc15dde62a4b3199dd1a78ee1";

  src = fetchFromGitHub {
    owner = "davidedmundson";
    repo = "kiot";
    rev = finalAttrs.version;
    hash = "sha256-9scRELq6Jbr+9iB/ttWcvB16eOS6DqyRwVxw3596OQE=";
  };

  # Needs to be called with a scope providing Qt6/KF6, e.g.
  #   kdePackages.callPackage ./pkgs/kiot { }
  # because it requires qtmqtt and the KF6 set.
  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    extra-cmake-modules
    wrapQtAppsHook
  ];

  buildInputs = [
    bluez-qt
    kcmutils
    kconfig
    kcoreaddons
    kdbusaddons
    kglobalaccel
    ki18n
    kidletime
    kio
    knotifications
    kservice
    libkscreen
    pulseaudio-qt
    qtbase
    qtdeclarative
    qtmqtt
    solid
    systemd
  ];

  meta = {
    description = "KDE Internet of Things desktop integration for home automation";
    longDescription = ''
      KIOT is a background daemon that exposes useful information and actions
      from your desktop session to a home automation controller such as Home
      Assistant via MQTT.
    '';
    homepage = "https://github.com/davidedmundson/kiot";
    # Upstream repository carries no license file; do not redistribute.
    mainProgram = "kiot";
    platforms = lib.platforms.linux;
  };
})

{
  inputs,
  lib,
  pkgs,
  ...
}: let
  overlays = inputs.self.overlays;
  overlayNames = builtins.attrNames overlays;
  darwin = inputs.self.darwinConfigurations.wang-lin;
  appliedOverlays = darwin.config.nixpkgs.overlays;
  linuxSystem = "x86_64-linux";
  baseLinuxPkgs = import inputs.nixpkgs {
    system = linuxSystem;
    config.allowUnfree = true;
  };
  overlaidLinuxPkgs = import inputs.nixpkgs {
    system = linuxSystem;
    overlays = lib.attrValues overlays;
    config.allowUnfree = true;
  };
  tests = [
    (builtins.hasAttr "default" overlays)
    (!(builtins.hasAttr "aytordev" overlays))
    (builtins.length appliedOverlays == builtins.length overlayNames)
    (builtins.hasAttr "pen-dev" darwin.pkgs.aytordev)
    (!darwin.pkgs.chromaprint.doCheck)
    (!darwin.pkgs.kvazaar.doCheck)
    (lib.hasInfix "internal/updater/install_darwin.go" darwin.pkgs.protonmail-bridge.postPatch)
    (lib.elem (lib.cmakeFeature "CMAKE_CODESIGN" "codesign") darwin.pkgs.lldb.cmakeFlags)
    (builtins.any (input: lib.hasPrefix "sigtool" (input.name or "")) darwin.pkgs.lldb.nativeBuildInputs)
    (darwin.pkgs.gitlint.dontCheckPythonMetadata == true)
    (lib.hasInfix "-Wno-error=incompatible-pointer-types" darwin.pkgs.zig_0_16.env.NIX_CFLAGS_COMPILE)
    (lib.hasInfix "IOSurfaceRef surface = (IOSurfaceRef)iosurface" darwin.pkgs.gfxstream.postPatch)
    (!darwin.pkgs.nix-du.doCheck)
    (overlaidLinuxPkgs.lldb.drvPath == baseLinuxPkgs.lldb.drvPath)
    (overlaidLinuxPkgs.gitlint.drvPath == baseLinuxPkgs.gitlint.drvPath)
    (overlaidLinuxPkgs.zig_0_16.drvPath == baseLinuxPkgs.zig_0_16.drvPath)
    (overlaidLinuxPkgs.gfxstream.drvPath == baseLinuxPkgs.gfxstream.drvPath)
    (overlaidLinuxPkgs.nix-du.drvPath == baseLinuxPkgs.nix-du.drvPath)
    (overlaidLinuxPkgs.kvazaar.drvPath == baseLinuxPkgs.kvazaar.drvPath)
    (overlaidLinuxPkgs.chromaprint.drvPath == baseLinuxPkgs.chromaprint.drvPath)
    (overlaidLinuxPkgs.protonmail-bridge.drvPath == baseLinuxPkgs.protonmail-bridge.drvPath)
  ];
in
  assert builtins.all (test: test) tests;
    pkgs.runCommand "overlay-composition-tests" {} ''
      touch "$out"
    ''

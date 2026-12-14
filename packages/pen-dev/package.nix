{
  lib,
  stdenvNoCC,
  fetchurl,
  undmg,
  ...
}: let
  version = "2.0.3";
in
  stdenvNoCC.mkDerivation {
    pname = "pen-dev";
    inherit version;

    # Pen is the rebranded Pencil canvas app (renamed upstream on 2026-09-17).
    # Releases moved to a new repository, so pin the versioned release
    # asset instead of the site's /download/<name>.dmg alias, which is a moving
    # target that follows whatever build upstream publishes last.
    src = fetchurl {
      url = "https://github.com/highagency/pen-desktop-releases/releases/download/v${version}/Pen-${version}-mac-arm64.dmg";
      hash = "sha256-5TivTGU5X3P5kfuq/sPtSVlFYXua0rnJGwvnnUCJTz4=";
    };

    nativeBuildInputs = [undmg];

    sourceRoot = ".";
    # The vendor signature seals the bundled scripts, including their shebangs.
    dontPatchShebangs = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/Applications"
      cp -r "Pen.app" "$out/Applications/"
      runHook postInstall
    '';

    meta = {
      description = "Design on canvas. Land in code.";
      homepage = "https://pen.dev";
      platforms = ["aarch64-darwin"];
      license = lib.licenses.unfree;
    };
  }

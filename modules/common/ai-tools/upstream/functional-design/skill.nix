{
  lib,
  stdenvNoCC,
  fetchzip,
  python3,
  ...
}: let
  version = "3.3.0";
  upstreamRev = "e4c19d74dc36e52bc7e8e4eca14768fe1bbc0adb";
  homepage = "https://github.com/yutna/functional-design-skills";
  names = import ./names.nix;
in
  stdenvNoCC.mkDerivation {
    pname = "functional-design-skills";
    inherit version;

    src = fetchzip {
      url = "https://codeload.github.com/yutna/functional-design-skills/tar.gz/${upstreamRev}";
      hash = "sha256-BLP1klR6C835CXvaafUv0R15pKYm9Wt6ktefnBMqcd0=";
      extension = "tar.gz";
    };
    patches = [./portable.patch];
    patchFlags = ["-p1" "--fuzz=0"];

    dontBuild = true;
    dontFixup = true;
    installPhase = ''
      runHook preInstall
      destination="$out/share/functional-design-skills"
      mkdir -p "$destination"
      cp -R plugin/skills/. "$destination/"
      cp LICENSE "$destination/"
      runHook postInstall
    '';

    doInstallCheck = true;
    nativeInstallCheckInputs = [(python3.withPackages (ps: [ps.markdown-it-py]))];
    installCheckPhase = ''
      runHook preInstallCheck
      python3 -B ${./test-payload.py} "$src" "$out" ${lib.escapeShellArg (builtins.toJSON names)}
      runHook postInstallCheck
    '';

    passthru = {inherit upstreamRev;};

    meta = {
      description = "Portable adaptation of Yutna's Functional Design skill collection";
      inherit homepage;
      license = lib.licenses.mit;
      platforms = lib.platforms.all;
    };
  }

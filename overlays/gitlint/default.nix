# Overlay: skip the python metadata check for gitlint.
#
# The PyPI distribution is named "gitlint-core" (gitlint-core/pyproject.toml)
# while nixpkgs sets pname = "gitlint", so the metadata lookup by pname finds
# nothing. Since nixpkgs cdaea047 (PR #586294) pythonMetadataCheckHook also
# runs for application derivations, which turned that mismatch into a build
# failure. Mirrors upstream NixOS/nixpkgs#601346 (rename to gitlint-core)
# until it lands.
#
# The mismatch is platform independent; scoping to Darwin keeps the Linux
# parity assertions in checks/overlay-composition/default.nix meaningful.
_final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  gitlint = prev.gitlint.overrideAttrs (_oldAttrs: {
    dontCheckPythonMetadata = true;
  });
}

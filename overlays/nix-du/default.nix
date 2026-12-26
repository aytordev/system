# Overlay: disable nix-du tests on Darwin.
#
# Cargo 1.100 (rust 1.100.1, now in the darwin stdenv closure) moved
# integration-test binaries to target/<triple>/<profile>/build/<pkg>/<hash>/out/.
# cli_test_dir 0.1.8 derives the nix-du binary path from current_exe() by
# popping a single "deps" directory, so it falls back to a PATH lookup and every
# test panics with ENOENT (cli_test_dir lib.rs:569). The nix-du binary builds
# fine; only the test harness cannot find it. Upstream nixpkgs' nix-du
# expression is unchanged between revisions, so this is a toolchain break.
_final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  nix-du = prev.nix-du.overrideAttrs (_oldAttrs: {
    doCheck = false;
  });
}

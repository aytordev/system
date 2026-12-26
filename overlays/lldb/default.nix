# Overlay: make the lldb 23 build find a codesign binary on Darwin.
#
# LLDB 23 signs its binaries by default (LLVM_CODESIGNING_IDENTITY "-") and the
# LLVM CMake helper runs `xcrun codesign` in a POST_BUILD step. The Nix Darwin
# SDK ships no `codesign`, so llvmPackages_23.lldb fails with
# `error: tool 'codesign' not found`. nixpkgs' common/lldb derivation neither
# sets CMAKE_CODESIGN nor depends on darwin.sigtool, which is that drop-in.
# Mirrors upstream NixOS/nixpkgs#567008 until it lands and is pinned here.
_final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  lldb = prev.lldb.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or []) ++ [prev.darwin.sigtool];
    cmakeFlags =
      (old.cmakeFlags or [])
      ++ [(prev.lib.cmakeFeature "CMAKE_CODESIGN" "codesign")];
  });
}

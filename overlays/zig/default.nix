# Overlay: let the zig 0.16 bootstrap C file compile with clang >= 22 on Darwin.
#
# Clang 22 promoted -Wincompatible-pointer-types to an error, and on Darwin the
# prebuilt zig1.wasm emits build/zig2.c passing `uintptr_t *` (unsigned long)
# to the `uint64_t *` out-parameters declared in stage1/zig.h. nixpkgs' zig
# expression carries no workaround yet, so zig_0_16 fails while herdr needs it.
# The downgrade only affects the host bootstrap C compilation, not codegen.
_final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  zig_0_16 = prev.zig_0_16.overrideAttrs (old: {
    env =
      (old.env or {})
      // {
        NIX_CFLAGS_COMPILE =
          (old.env.NIX_CFLAGS_COMPILE or "")
          + " -Wno-error=incompatible-pointer-types";
      };
  });
}

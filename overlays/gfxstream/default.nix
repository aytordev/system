# Overlay: fix the gfxstream 0.1.2 Objective-C pointer-type error on Darwin.
#
# MacNative.m declares `IOSurfaceRef* surface` (one pointer level too many --
# IOSurfaceRef is already `struct __IOSurface *`) and passes it to
# IOSurfaceGetWidth/Height and CGLTexImageIOSurface2D, which take IOSurfaceRef.
# Clang 23, now the Darwin stdenv default (llvmVersion = "23"), promotes
# -Wincompatible-pointer-types to an error. The value is never dereferenced, so
# correcting the type is ABI-neutral. Mirrors NixOS/nixpkgs#607201.
_final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  gfxstream = prev.gfxstream.overrideAttrs (oldAttrs: {
    postPatch =
      (oldAttrs.postPatch or "")
      + ''
        substituteInPlace host/gl/glestranslator/EGL/MacNative.m \
          --replace-fail \
          'IOSurfaceRef* surface = (IOSurfaceRef*)iosurface;' \
          'IOSurfaceRef surface = (IOSurfaceRef)iosurface;'
      '';
  });
}

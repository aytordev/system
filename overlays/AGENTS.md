# Overlays Configuration

Nixpkgs overlays. This directory contains overlays that modify or extend the package set (`pkgs`).

## Directory Structure

```
overlays/
├── chromaprint/
│   └── default.nix         # Disable chromaprint tests on Darwin
├── gfxstream/
│   └── default.nix         # Fix the IOSurfaceRef pointer type on Darwin
├── gitlint/
│   └── default.nix         # Skip the python metadata check on Darwin
├── kvazaar/
│   └── default.nix         # Disable kvazaar tests on Darwin
├── lldb/
│   └── default.nix         # Give lldb 23 a codesign binary on Darwin
├── nix-du/
│   └── default.nix         # Disable nix-du tests on Darwin
├── protonmail-bridge/
│   ├── default.nix         # No-op the self-updater on Darwin
│   └── install_darwin.go   # Replacement updater source
└── zig/
    └── default.nix         # Downgrade the zig 0.16 bootstrap pointer-type error
```

## How It Works

The overlays are automatically discovered by `flake/overlays/default.nix`. It scans this directory for subdirectories containing a `default.nix` file and imports them.

## Creating a New Overlay

1. Create a new directory in `overlays/` (e.g., `overlays/my-fix/`).
2. Create a `default.nix` file inside it.
3. Define the overlay function: `final: prev: { ... }`.

**Example:**

```nix
final: prev: {
  my-package = prev.my-package.overrideAttrs (old: {
    patches = (old.patches or []) ++ [ ./fix.patch ];
  });
}
```

## Loader Logic

The auto-discovery logic resides in `flake/overlays/default.nix`. It scans the directory, filters for subdirectories, and imports them as keys in `flake.overlays`.

## Usage

These overlays are typically consumed by `flake/overlays/default.nix` or directly in the system configuration to apply globally or per-project.

# Upstream AI stack 5.4
Align the Nix-owned public CLI and documented native Shell target with the upstream releases of 2026-12-16. Pi stays channel-owned.

## Specs
S1. “es gentle-shell, engram, gentle-ai y pi. Si hay que actualizarnos para estar al mismo nivel que el upstream hazlo. pi viene de nixpkgs.”

## Tasks
T1 [x] S1 | gentle-ai 5.3.1 pin with four checksums-verified archive digests | 0b2fe987
T2 [x] S1 | engram 3.8.0 pin (source + vendorHash) and check alignment | 0b2fe987
T3 [x] S1 | Gentle Shell 5.4.0 and gentle-engram 0.9.0 documented target; Pi 1.10.0 evidence | 58321a67
T4 [x] S1 | package builds, `nix flake check` on aarch64-darwin, doc record | this commit

## Log
L1 es gentle-shell, engram, gentle-ai y pi. Si hay que actualizarnos para estar al mismo nivel que el upstream hazlo. pi viene de nixpkgs.
L2 Upstream checked 2026-12-16: gentle-ai v5.3.1 (provider contract stays 1.7.0), engram v3.8.0 with companion gentle-engram 0.9.0, gentle-shell v5.4.0 (bundles Gentle AI v5.3.1, peer `@earendil-works/pi-coding-agent >=1.2.0`, Node `^22.19.0 || >=23.6.0`), gga v2.10.1 unchanged. Pi: nixpkgs `pi-coding-agent` is 1.10.0 at both HEAD lock (0e38b80e) and the working lock (23bf3288); upstream pi-mono latest release is v1.10.0, so no pin change is due.
L3 gentle-ai 5.3.1 SRI digests match the release checksums.txt, the GitHub asset digests and gentle-shell v5.4.0's tagged installer pins. engram 3.8.0 builds with src sha256-Zr/5NEMMXgpwVTosjTBnyyEoa61tn8JAj4BJc5x9dHY= and vendorHash sha256-7A9V3N9QNd/YXLKqhS4Mx6NrRu2d26B/IPVJHx9snK4=; `doCheck` stays false because four autosync e2e tests in cmd/engram still open httptest loopback servers. `engram --version` reports 3.8.0 and `gentle-ai version` reports 5.3.1. `nix flake check` on aarch64-darwin passed (x86_64-linux omitted, as CI does). The CI-style `--override-input` command was blocked by the harness guard on the fixture path, so the plain check ran instead. The pre-existing uncommitted flake.lock bumps were left untouched: pi 1.10.0 does not depend on them. The operator profile install remains undone: the `pi install npm:gentle-pi@5.4.0` pin, `engram setup pi` for gentle-engram@0.9.0 and the engine check are operator steps, not repository work.

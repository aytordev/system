# Upstream AI stack 5.3
Align the public CLI and documented native Shell target. Keep Pi channel-owned; prepare but do not activate the profile update.

## Specs
S1. “Ahora subamos el upstream de gentle-ai, pi, engram y gentle-pi”. Target CLI/Shell 5.3.0; verify Engram is current.
S2. “Seguir nixos-unstable (recomendado)”. Coordinate the Pi move with #289 without duplicating unrelated dependency updates or introducing another source.
S3. “Repositorio y preparar la actualización del perfil”. Provide bounded backup, upgrade, rollback and verification instructions; confirm external paths before access and do not install or activate.

## Tasks
T1 [x] S1 | CLI 5.3.0; four archive digests and Darwin version validated | 90095b94
T2 [x] S2 | both nixpkgs nodes match #289; isolated Pi reports 1.8.0 | 72bc165f
T3 [x] S1–S3 | runbook b564fcc7 and npm provisioning correction 2bc4b2bc | independently verified for repository preparation; live inventory denied, no native install or activation

## Log
L1 Ahora subamos el upstream de gentle-ai, pi, engram y gentle-pi
L2 Preserve the configured channel; prepare the native profile upgrade, do not install. Host blocked limited metadata inspection even with user consent. No live version claimed, no backup or activation performed.
L3 Initial combined Darwin evaluation observed changing worktree contents and stopped before the build. Retest on immutable commit 90095b94 passed: civislend Darwin host, native ownership, AI docs links, Pi GUI environment and theme. Docs check on b564fcc7 also passed. Home Manager 26.11 warns about nixpkgs 27.05; do not suppress the warning. Native review of the range through b564fcc7 approved with advisory findings about isolated paths and pin-preservation evidence. Independent npm fixture showed approval must run in the target npm directory and does not execute postinstall.

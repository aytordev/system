# Portable functional design
Replace the single adapted skill with the complete portable Yutna skill set. Preserve the native Pi workflow.

## Specs
S1. “La idea sería ver como podemos sustituir nuestra skill por la de yutna.” Retire `functional` from current publications and publish all Yutna siblings via existing paths.
S2. “No, prefiero enpaquetarlo tal y como viene pero hacer los cambios para que sea agnostica al framework” Preserve each directory, SKILL.md, internal references and license; adapt host-specific operational guidance, not historical claims. Pin one upstream revision and verify the whole payload.
S3. “Que en lugar de a CLAUDE.md será a un AGENTS.md que es el estandar de la industria” / “Y eso debe aplicarse a todo el conjunto del paquete”. Project adoption targets the consumer’s AGENTS.md; never install/modify it automatically.

## Tasks
T1 [x] S2–S3 | package pinned portable set, payload tests | bf11ff8d (package slice)
T2 [ ] S1–S3 | writer: catalog/publication integration, migration, consumer docs/checks | commit pending
T3 [ ] S1–S3 | parent: integration verification, native discovery and review | commit pending

## Log
L1 Bien, hagamoslo.
L2 Base branch chore/upstream-stack-5-1. Exploratory evidence: existing distributor already serves one key per skill. Yutna v3.3.0 candidate contains 43 skills. Use one package `functional-design-skills` with payload `share/functional-design-skills/<skill>/`. Use package-local source pin (independent from catalog), and catalog-local explicit names. Validate chosen revision before freezing.
L3 T1: Yutna v3.3.0, e4c19d74dc36e52bc7e8e4eca14768fe1bbc0adb; package slice bf11ff8d. Observed RED then 4/4 GREEN; 1,646 local links/anchors across 139 Markdown files.
L4 T2: publication and retirement changes in working tree. Inventory, dependencies, docs links and authored-skill contract passed via locked nixpkgs standalone builds. Independent check caught a LICENSE mismatch in the new integration assertion; corrected and executed the assertion on the realized package. Full migration and engine checks via the CI fixture selector were denied by a sensitive-path guard. No real profile activated. T3: native assessment unavailable (package-local-binary-missing), independent verifier running.
L5 Independent Pi SDK DefaultResourceLoader: exact 43 skills, 0 warnings, unchanged consumer AGENTS.md. Clean cache fetchTree failed (network denied); local lock narHash independently reproduced package derivation identity. This proves discovery, not automatic selection or live Home Manager migration.
L6 Host build: `nix build --print-out-paths '.#darwinConfigurations.civislend.system'` passed (17s), including actual Home Manager files and generation; no activation. Output /nix/store/nrb52y1w6jp3d1mll9rzlmiyrgh44mpm-darwin-system-26.11.663d8b9.
L7 Independent verifier final: S1-S3 met for publication/payload; 55 retained mappings unchanged, exact 43 additions and retirement of `functional`, 98 projected targets. No publication targets consumer AGENTS.md. End-to-end transition with/without hm.old and native review still lack evidence. Optional companion mention in event-sourcing is stale, nonblocking; no changes to deployment inputs after the successful host build.

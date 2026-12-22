# Expand Pi's NaN model catalog
Branch: `feat/pi-nan-model-catalog` · Unit: Pi provider catalog and its availability evidence

## Specs

- S1: “Haz los cambios que consideres y amplia el catalogo de modelos de NAN”
- S2: “tambien prueba estos modelos para ver si estan disponibles en nuestra susbcripción.”

## Tasks

- T1 [done] S2 · Parent, bounded live check · commit: `e444ac36` (verified model set)
- T2 [done] S1 · Parent, catalog and credential-free rendering test · commit: `e444ac36`

## Log

- L1: Haz los cambios que consideres y amplia el catalogo de modelos de NAN, tambien prueba estos modelos para ver si estan disponibles en nuestra susbcripción.
- L2: Use the NaN Pi guide and the authenticated model list. One short, synthetic chat request per listed candidate, at most 15 requests with 64 output tokens each. No retries. No private inputs, outputs or credentials in the repository.
- L3: The list endpoint returned 15 of 16 chat candidates. `mimo-v2.5` is absent. Treat the live capability metadata as authoritative over rounded context sizes in the guide.
- L4: The one-shot check is complete. All 15 candidates returned HTTP 200, matching model IDs, the requested OK and a stop finish. Do not repeat the live probes. This covers text availability, not image or function execution.
- L5: Keep agent routes and login unchanged. Use the verified chat models and API context sizes. Keep Pi output budgets conservative and opt in to extended reasoning only where advertised. Source: https://nan.builders/docs/pi and https://nan.builders/docs/choose-a-model.
- L6: Continua justo desde donde lo dejaste.
- L7: The worker timed out on a read permission prompt without changing source. The parent resumed the bounded two-file change. Keep pre-existing changes outside this work unit.
- L8: The old catalog failed the new integration check on model IDs, limits and reasoning controls. The 15-model catalog passed. Pi 1.10.0 loaded all 15 IDs from the rendered file in an offline temporary home; no further inference requests were made.
- L9: Darwin provider and agent integration builds and the Darwin flake checks passed. The Linux provider check was evaluated, not built. The formatting hook changed whitespace; the Nix parser confirmed identical expressions and the hooks passed on the next commit attempt.
- L10: The catalog replaces `mimo-v2.5` with `mimo-v2.6-flash`. It enables extended thinking for 11 models, leaves agent assignments alone and requires a separate host activation.
- L11: Creemos PR si no existe, commiteemos y hagamos push
- L12: Delivery: two dependent PRs. Review the catalog, provider check and this record on `feat/pi-nan-model-catalog` against `main` first. Review agent assignments, their tests and documentation on `feat/pi-agent-model-routing` against the catalog branch. The catalog can ship alone; the new routes require its model IDs.

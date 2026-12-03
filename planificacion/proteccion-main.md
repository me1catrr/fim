# Protección de `main` (activada)

- **Estado:** **activada el 2026-11-28** por decisión del profesor. Es el
  ruleset de repositorio «Proteger main» (id `28300770`), con
  `enforcement: active` y sin exenciones.
- **Antes:** GitHub informaba de que `main` no estaba protegida. No había
  *rulesets* ni protección clásica.
- **Motivo:** con varias sesiones en paralelo, una orden equivocada podía
  hacer push directo a `main` o reescribir su historia.

## Regla aplicada (ruleset de repositorio sobre `main`)

| Ajuste | Valor | Motivo |
|:--|:--|:--|
| Exigir pull request | Sí | Todo cambio pasa por PR, como ya establece `oleada-1.md` |
| Aprobaciones obligatorias | **0** | Los PR se abren con la cuenta del profesor y GitHub no permite aprobar un PR propio; la aprobación docente se da en la conversación y queda registrada en el PR |
| Comprobaciones obligatorias | `pruebas`, `Julia 1.10`, `Julia 1.12.3` | Las tres de `.github/workflows/pruebas.yml` |
| Rama actualizada antes de fusionar | No | Evita rebases forzados; la CI de cada PR ya incluye `main` por merge |
| Bloquear force-push | Sí | Prohibido reescribir la historia (`AGENTS.md`) |
| Bloquear el borrado de `main` | Sí | — |
| Exenciones (*bypass*) | Ninguna, o solo el administrador para emergencias | — |

## Cómo se aplicó (y cómo reproducirla)

Desde **Settings → Rules → Rulesets → New branch ruleset** (destino: rama
por defecto), o con la CLI. Esta orden la ejecutaría el profesor o, con su
permiso explícito, la coordinadora:

```sh
gh api -X POST repos/me1catrr/fim/rulesets --input - <<'JSON'
{
  "name": "Proteger main",
  "target": "branch",
  "enforcement": "active",
  "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": 0,
      "dismiss_stale_reviews_on_push": false,
      "require_code_owner_review": false,
      "require_last_push_approval": false,
      "required_review_thread_resolution": false}},
    {"type": "required_status_checks", "parameters": {
      "strict_required_status_checks_policy": false,
      "required_status_checks": [
        {"context": "pruebas"},
        {"context": "Julia 1.10"},
        {"context": "Julia 1.12.3"}]}}
  ]
}
JSON
```

Para retirarla: Settings → Rules → Rulesets → «Proteger main» → Delete, o
`gh api -X DELETE repos/me1catrr/fim/rulesets/28300770`.

## Consecuencias

- Las sesiones ya no pueden hacer push directo a `main`; las fusiones siguen
  siendo por PR con la aprobación del profesor.
- Si cambian los nombres de los trabajos de CI (por ejemplo, otra versión de
  Julia), hay que actualizar la regla a la vez.
- No afecta a GitHub Pages: la publicación se lanza a mano desde `main`
  (`.github/workflows/publish.yml`, con `ENABLE_PAGES = "true"`) y solo con
  autorización expresa del profesor.

# Relevo de coordinación

Estado para retomar la coordinación desde cualquier equipo. Sustituye a
`oleada-2.md` §6–§7 (tablero y relevo del 2026-11-30), que se conserva como
historia. Lo escribe solo la Coordinadora.

**Actualizado:** 2026-12-10, Mac Studio del despacho.

## 1. Dónde está el trabajo

- **GitHub es la única fuente de verdad del código**
  (<https://github.com/me1catrr/fim>). Cada equipo tiene su clon en
  `~/Proyectos/fim`, fuera de iCloud.
- **`main` = e057393** (PR #66 y #49, fusionados el 2026-12-10). **Pages**
  publica todavía 7263f49 (PR #65), desde el 2026-12-03 13:15. Cada publicación nueva necesita
  autorización expresa del profesor.
- **iCloud** solo guarda la bandeja de ideas
  (`iCloud Drive/Claude/fim/BANDEJA.md`, enlazada como `_bandeja.md`; el enlace
  es local y hay que crearlo en cada equipo). No van a iCloud la copia de trabajo, `.git`, `privado/`,
  `assets/fotos-privadas/` ni `.env`.
- **Push centralizados:** la Coordinadora prepara la orden exacta y la ejecuta
  el profesor. Las fusiones, con la CI en verde (pruebas, Julia 1.10 y
  Julia 1.12.3) y `--match-head-commit` con el hash completo.

## 2. Estado de los capítulos (`_versiones.yml`)

| Unidad | Navegación | Estado | Nota |
|:--|:--|:--|:--|
| F00 | Sesión 0 · Clase de arranque y preparación | aprobado-docente 1.0 | Clase de arranque impartida el 2026-12-04 |
| F01 | Sesión 1 | borrador-ia 0.1 | Limpieza de referencias internas en `coord/f01-f02-sin-referencias` |
| F02 | Sesión 2 | borrador-ia 0.1 | Ídem |
| F03 | Sesión 3 | borrador-ia 0.1 | E03 en grupo (PR #56) |
| F04 | Sesión 4 | borrador-ia 0.1 | Sin referencias internas y E04 en grupo (PR #58) |
| F05 | Sesión 5 | sin contenido | Guion antiguo en el PR #30 |

Fusionado en `main` desde el relevo anterior (2026-11-30 → 2026-12-03): #45,
#52, #55, #57, #59, #62, #56, #58, #61, #51, #64, #63 y #65.

## 3. Ramas de trabajo abiertas el 2026-12-10

| Rama | Contenido | Estado |
|:--|:--|:--|
| `coord/f01-f02-sin-referencias` | F01 y F02 sin «ADR» ni «§» visibles, E01–E02 en grupo, σ = −M ȳ/I en F02; `REFERENCIAS_PENDIENTES` vacía | Local; `check_site.py` en verde |
| `coord/plantilla-sin-referencias` | `proyecto/plantilla-informe.qmd` sin ADR-007/010/012 y su test | Local; `test_plantilla_informe` 5/5 |
| `coord/relevo-2026-12-10` | Este documento y `seguimiento-alumnado.md` | Local |

Trabajo recuperado del 2026-12-03: el commit 5aa3904 (F01, rama
`claude/funny-bhabha-ec80a3`, nunca subida) y los cambios sin commit de F02
del worktree `gracious-chandrasekhar-134551`. Ambos están ya en
`coord/f01-f02-sin-referencias`; los worktrees originales siguen intactos.

Sin recuperar todavía: un cambio sin commit en F04 (worktree
`priceless-easley-e04a57`) que quita «preliminar» del contraste con CALFEM y
actualiza el texto de `geometria_colector`. Pendiente de decisión.

## 4. PR abiertos y propuesta

| PR | Contenido | Propuesta |
|:--|:--|:--|
| #53 | Regla de opciones equilibradas (no está en `AGENTS.md` de `main`) | Fusionar |
| #50 | Fichas BD-01–BD-09 en `fuentes-historia-datos.md` (el `.bib` ya las tiene) | Fusionar |
| #44 | Reparto IA–estudiante en `AGENTS.md` | Fusionar |
| #40 | Revisión en navegador de las páginas interactivas | Cerrar: base del 2026-11-28, el script ha cambiado |
| #30 | Guion de F05 | Cerrar: dice «E04 individual»; servirá de base en la oleada de F05 |

## 5. Desfases detectados en `main`

- `AGENTS.md`, «Estado actual»: dice que la Fase 1 está pendiente de revisión;
  hoy F00 está aprobado y F01–F04 están en borrador-ia.
- `AGENTS.md`, tabla del marco docente: F00 figura como «Preparación autónoma
  (≈3 h)» y no como Sesión 0 (2 h presenciales + 3 h autónomas).
- `AGENTS.md`, ejercicio vertebrador: la progresión termina con «(E05 en
  grupo)», cuando ya son todas en grupo.
- `planificacion/plan-maestro.md`: el estado dice «Fase 0 documental en
  ejecución» y la fila de F00 no recoge la Sesión 0.
- Hook `SessionStart`: con HEAD separado, el aviso dice «rama HEAD sin remoto».

## 6. Pendiente, por orden

1. Decisiones del profesor sobre los PR de §4 (#66 y #49 ya fusionados el
   2026-12-10).
2. Commit, push y PR de las tres ramas de §3.
3. Decisión sobre el seguimiento del alumnado
   (`planificacion/seguimiento-alumnado.md`, §5).
4. Corregir los desfases de §5 en `AGENTS.md` y en el Plan Maestro.
5. Nueva publicación en Pages cuando el profesor lo autorice.

## 7. Al empezar en otro equipo

1. `git switch main && git pull --ff-only`; el hook `SessionStart` avisa si
   la copia va por detrás o tiene cambios sin subir. Si falta, crear el enlace
   de la bandeja:
   `ln -s "$HOME/Library/Mobile Documents/com~apple~CloudDocs/Claude/fim/BANDEJA.md" _bandeja.md`.
2. Leer `AGENTS.md`, `CLAUDE.md` y este documento.
3. Los worktrees de `.claude/worktrees/` y sus ramas sin subir existen solo en
   el equipo donde se crearon. Antes de cambiar de equipo, el trabajo tiene
   que estar en GitHub.

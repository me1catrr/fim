"""Comprueba temario.toml: sesiones de 240 min y carga autónoma de 30 h.

Solo lee y valida; nunca genera páginas ni modifica el libro. Código original
de FIM (MIT). Uso: python3 scripts/comprobar_temario.py [ruta/temario.toml]
"""

import sys
import tomllib
from pathlib import Path

TIPOS = {"evaluacion-formativa", "docencia", "problemas", "practica-julia", "defensa", "descanso"}
UNIDADES = [f"F0{i}" for i in range(6)]


def comprobar(datos):
    """Devuelve la lista de errores del temario (vacía si es correcto)."""
    errores = []
    bloque = datos.get("bloque", {})
    por_sesion = bloque.get("minutos_por_sesion")
    horas = bloque.get("horas_autonomas")
    if por_sesion != 240:
        errores.append(f"minutos_por_sesion debe ser 240 (es {por_sesion})")
    unidades = datos.get("unidad", [])
    ids = [u.get("id") for u in unidades]
    if ids != UNIDADES:
        errores.append(f"las unidades deben ser {UNIDADES} en orden (son {ids})")
    entregables = [u.get("entregable") for u in unidades]
    for u, e in zip(unidades, entregables):
        if u.get("id") and e != "E" + u["id"][1:]:
            errores.append(f"{u.get('id')}: entregable {e} no corresponde (debe ser E{u['id'][1:]})")
    # E00–E05 se elaboran y se defienden en grupo (decisión del 2026-12-03).
    individuales = [u.get("id") for u in unidades if u.get("grupo") is not True]
    if individuales:
        errores.append(f"todas las secciones E00–E05 se hacen en grupo (individuales: {individuales})")

    presencial = 0
    autonomo = 0
    for u in unidades:
        uid = u.get("id", "?")
        if uid == "F00":
            if "sesion" in u:
                errores.append("F00 es preparación autónoma: no tiene sesión presencial")
            autonomo += sum(a.get("minutos", 0) for a in u.get("autonomo", []))
            continue
        sesion = u.get("sesion", [])
        total = 0
        descansos = 0
        for act in sesion:
            tipo = act.get("tipo")
            minutos = act.get("minutos")
            if tipo not in TIPOS:
                errores.append(f"{uid}: tipo de actividad desconocido «{tipo}»")
            if not isinstance(minutos, int) or minutos <= 0:
                errores.append(f"{uid}: minutos no válidos en «{tipo}»")
                continue
            total += minutos
            descansos += tipo == "descanso"
        if total != 240:
            errores.append(f"{uid}: la sesión suma {total} min (deben ser 240)")
        if descansos != 1:
            errores.append(f"{uid}: debe tener exactamente un descanso (tiene {descansos})")
        for tipo in ("docencia", "practica-julia", "defensa"):
            if not any(a.get("tipo") == tipo for a in sesion):
                errores.append(f"{uid}: falta la actividad «{tipo}»")
        presencial += total
        autonomo += u.get("antes_minutos", 0) + u.get("despues_minutos", 0)
        reparto = u.get("despues")
        if reparto is not None:
            if any(not isinstance(a.get("minutos"), int) or a["minutos"] <= 0 or not a.get("actividad")
                   for a in reparto):
                errores.append(f"{uid}: «despues» necesita actividad y minutos positivos en cada tarea")
            elif sum(a["minutos"] for a in reparto) != u.get("despues_minutos", 0):
                errores.append(f"{uid}: el reparto de «despues» suma "
                               f"{sum(a['minutos'] for a in reparto)} min y no {u.get('despues_minutos', 0)}")

    if presencial != 5 * 240:
        errores.append(f"el total presencial es {presencial} min (deben ser 1200)")
    if horas is None or autonomo != horas * 60:
        errores.append(f"el trabajo autónomo suma {autonomo / 60:g} h (deben ser {horas} h)")
    return errores


def main(argv):
    ruta = Path(argv[1]) if len(argv) > 1 else Path(__file__).resolve().parents[1] / "temario.toml"
    with ruta.open("rb") as f:
        datos = tomllib.load(f)
    errores = comprobar(datos)
    if errores:
        print("\n".join(f"ERROR: {e}" for e in errores))
        return 1
    n = len([u for u in datos["unidad"] if "sesion" in u])
    print(f"Temario: {n} sesiones de 240 min (1200 min) y {datos['bloque']['horas_autonomas']} h autónomas. OK.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

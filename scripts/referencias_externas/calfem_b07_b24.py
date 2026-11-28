#!/usr/bin/env python3
"""Referencias externas de CALFEM para los benchmarks B-07 y B-24 de FIM.jl.

Script de INFRAESTRUCTURA (no es código docente ni parte de FIM.jl). Genera
`data/externos/calfem/b07.json` y `b24.json` ejecutando `calfem-python`
3.6.16 en un entorno virtual temporal, fuera del repositorio. CALFEM no es
dependencia de FIM (ADR-001): sus salidas se guardan como datos con
procedencia y los tests de FIM las leen sin necesitar Python ni CALFEM.

Subórdenes (ver README.md de esta carpeta):

    crear-venv DIR        crea DIR con Python 3.11 y calfem-python==3.6.16
    descargar-fuente DIR  descarga los ejemplos de calfem-python en el commit
                          de la etiqueta v3.6.16 y comprueba su SHA-256
    generar --fuente DIR  (con el Python del venv) resuelve los casos,
                          los contrasta con el ejemplo oficial y escribe
                          los JSON
    comprobar             (con el Python del venv) regenera en memoria y
                          compara con los JSON versionados (reproducibilidad)

Casos:
- B-07: `examples/exs_bar2.py` (celosía de tres barras) y
  `examples/exs_beam2.py` (pórtico plano con carga repartida). Los datos se
  transcriben del ejemplo y el script verifica, ejecutando el ejemplo
  original, que los resultados son los mismos.
- B-24: brazo inclinado de B-22 (ADR-012 §4) con `beam2e`/`beam2s`, en el
  sentido de la conectividad de B-22 (de dentro afuera) y con la
  conectividad invertida (B-23).

Datos adaptados de calfem-python, © 2018-2026 Division of Structural
Mechanics, licencia MIT.
"""

from __future__ import annotations

import argparse
import contextlib
import datetime as dt
import hashlib
import io
import json
import math
import os
import platform
import shutil
import subprocess
import sys
import urllib.request
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
SALIDA = RAIZ / "data" / "externos" / "calfem"
ESTE_SCRIPT = Path(__file__).resolve()

VERSION_CALFEM = "3.6.16"
ETIQUETA_CALFEM = "v3.6.16"
COMMIT_CALFEM = "dc7d250bb7502a45f1b407b9cbc9c7bcc1a00b90"
REPOSITORIO_CALFEM = "https://github.com/CALFEM/calfem-python"
PYTHON_VENV = "3.11"
LICENCIA_CALFEM = "MIT"
COPYRIGHT_CALFEM = "Copyright (c) 2018-2026 Division of Structural Mechanics"
CLASE_DATO = "Resultado numérico (implementación externa)"

# SHA-256 de los ficheros de calfem-python en COMMIT_CALFEM (comprobados el
# 2026-11-28 al descargarlos con la API de GitHub).
FUENTES = {
    "examples/exs_bar2.py": "2726b8bd7654345c86f8f3aed633a87dfb9d19d9001b1554af3f0b8a6f29a22e",
    "examples/exs_beam2.py": "79556f94bb662cb0b492802543b0408b034226eb14088c0ecdb8e8d63ca1754d",
    "tests/example_outputs.py": "28d88313ab9f1f07299fa95a2258662df148f2fc404d594d2cd9a8f0a21bd5e3",
    "LICENSE": "e3db2cbc969c0cbebbee143a983fb753532156086dd15fd8665984d06572a9f2",
}

# Tolerancia de REPRODUCIBILIDAD (subordenes `comprobar` y contraste con el
# ejemplo ejecutado): misma biblioteca y mismas operaciones; solo admite
# diferencias de redondeo de LAPACK entre plataformas. κ(K) ≤ 1e6 en estos
# casos, así que el error relativo esperado es ≲ κ·eps ≈ 2e-10.
RTOL_REPRODUCIBILIDAD = 1e-9
# Salidas publicadas en tests/example_outputs.py: impresas con 5 cifras
# significativas (formato «g» de tabulate), de ahí 1e-4 relativo.
RTOL_PUBLICADAS = 1e-4

UNIDADES = {
    "longitud": "m",
    "fuerza": "N",
    "momento": "N·m",
    "carga_distribuida": "N/m",
    "modulo_elastico": "Pa",
    "area": "m²",
    "inercia": "m⁴",
    "desplazamiento": "m",
    "giro": "rad",
    "angulo": "rad (alpha_grados, en grados)",
}

CONVENIO = {
    "documento": "planificacion/convenio-signos.md; ADR-010 y ADR-012",
    "sistema_global": (
        "Plano X–Y de CALFEM, dextrógiro, X a la derecha, Y hacia arriba, giro antihorario positivo. "
        "En B-07 es el plano del propio ejemplo; en B-24 es el sistema computacional 2D de ADR-012 "
        "(X₂D = −z, Y₂D = y, φ = θ_x)."
    ),
    "ejes_locales": "x̄ de i a j (primer y segundo nudo de ex, ey); ȳ = x̄ girado +90° (beam2e/beam2s: nxY = −dy/L, nyY = dx/L)",
    "gdl": (
        "Numerados desde 1, por nudos y consecutivos: barra (u_X, u_Y); viga (u_X, u_Y, φ). "
        "edof SIN columna de número de elemento (calfem-python). Es el orden de numerar_gdl de FIM.jl."
    ),
    "orden_componentes": "es de bar2s: [N]; es de beam2s: [N, V, M] por punto; edi de beam2s: [ū, v̄] locales",
    "N": "N = EA·ū′ (bar2s, beam2s): tracción positiva. Igual que ADR-010.",
    "V": "V = −EI·v̄‴ (beam2s): según +ȳ en la cara de normal +x̄; dM/dx̄ = −V. Igual que ADR-010.",
    "M": "M = EI·v̄″ (beam2s): positivo si tracciona la fibra ȳ < 0. Igual que ADR-010; cambia de signo al invertir i→j (ADR-012 §4).",
    "reacciones": "r = K·a − f de solveq, en todos los gdl: en los libres es residuo numérico (≈ 0); en los prescritos, la reacción.",
    "conversion": (
        "Ninguna en N, V, M, desplazamientos ni reacciones. Única conversión aplicada por este script: "
        "en B-24, los desplazamientos físicos (u_y, u_z, θ_x) = (u_Y, −u_X, φ) de ADR-012, que se "
        "guardan aparte y marcados como derivados."
    ),
}


# ---------------------------------------------------------------------------
# Utilidades sin CALFEM
# ---------------------------------------------------------------------------


def sha256(ruta: Path) -> str:
    return hashlib.sha256(ruta.read_bytes()).hexdigest()


def relativa(ruta: Path) -> str:
    return ruta.resolve().relative_to(RAIZ).as_posix()


def comprobar_fuente(directorio: Path) -> dict:
    """Comprueba el SHA-256 de los ficheros de calfem-python en `directorio`."""
    registro = {}
    for ruta, esperada in FUENTES.items():
        local = directorio / Path(ruta).name
        if not local.is_file():
            raise SystemExit(f"falta {local}: use `descargar-fuente {directorio}`")
        obtenida = sha256(local)
        if obtenida != esperada:
            raise SystemExit(f"SHA-256 inesperado en {local}: {obtenida} (se esperaba {esperada})")
        registro[ruta] = {
            "url": f"{REPOSITORIO_CALFEM}/blob/{COMMIT_CALFEM}/{ruta}",
            "sha256": esperada,
        }
    return registro


def orden_descargar_fuente(args) -> None:
    destino = Path(args.directorio).resolve()
    destino.mkdir(parents=True, exist_ok=True)
    for ruta in FUENTES:
        url = f"https://raw.githubusercontent.com/CALFEM/calfem-python/{COMMIT_CALFEM}/{ruta}"
        with urllib.request.urlopen(url, timeout=60) as resp:  # noqa: S310 (URL fija, https)
            (destino / Path(ruta).name).write_bytes(resp.read())
    comprobar_fuente(destino)
    print(f"Fuentes de calfem-python {ETIQUETA_CALFEM} descargadas y verificadas en {destino}")


def orden_crear_venv(args) -> None:
    """Crea un venv con Python 3.11 y calfem-python==3.6.16 (fuera del repositorio)."""
    destino = Path(args.directorio).resolve()
    if RAIZ in destino.parents or destino == RAIZ:
        raise SystemExit("el entorno virtual debe crearse FUERA del repositorio")
    if destino.exists():
        raise SystemExit(f"{destino} ya existe")
    py311 = shutil.which(f"python{PYTHON_VENV}")
    uv = shutil.which("uv")
    if py311:
        subprocess.run([py311, "-m", "venv", str(destino)], check=True)
        pip = [str(destino / "bin" / "python"), "-m", "pip", "install"]
    elif uv:
        # uv descarga un CPython 3.11 gestionado; no toca el Python del sistema.
        subprocess.run([uv, "venv", "--python", PYTHON_VENV, str(destino)], check=True)
        pip = [uv, "pip", "install", "--python", str(destino / "bin" / "python")]
    else:
        raise SystemExit(f"se necesita python{PYTHON_VENV} o uv en el PATH")
    subprocess.run(pip + [f"calfem-python=={VERSION_CALFEM}"], check=True)
    print(f"Entorno listo. Siguiente paso:\n  {destino / 'bin' / 'python'} {relativa(ESTE_SCRIPT)} generar --fuente DIR")


# ---------------------------------------------------------------------------
# Casos con CALFEM
# ---------------------------------------------------------------------------


def importar_calfem():
    try:
        import importlib.metadata as md

        import calfem.core as cfc
        import numpy as np
    except ImportError as e:  # pragma: no cover
        raise SystemExit(f"CALFEM no disponible en este intérprete ({e}); use el Python del venv") from e
    version = md.version("calfem-python")
    if version != VERSION_CALFEM:
        raise SystemExit(f"calfem-python {version} instalado; se exige {VERSION_CALFEM}")
    return cfc, np


def lista(x) -> list:
    """Array de NumPy → lista de floats de Python (repr exacta en JSON)."""
    import numpy as np

    return [float(v) for v in np.asarray(x, dtype=float).ravel()]


def caso_exs_bar2(cfc, np) -> dict:
    # Transcripción literal de examples/exs_bar2.py (calfem-python v3.6.16).
    edof = np.array([[1, 2, 5, 6], [5, 6, 7, 8], [3, 4, 5, 6]])
    K = np.zeros((8, 8))
    f = np.zeros((8, 1))
    f[5] = -80e3
    E = 2.0e11
    ep = [[E, 6.0e-4], [E, 3.0e-4], [E, 10.0e-4]]
    ex = [np.array([0.0, 1.6]), np.array([1.6, 1.6]), np.array([0.0, 1.6])]
    ey = [np.array([0.0, 0.0]), np.array([0.0, 1.2]), np.array([1.2, 0.0])]
    for e in range(3):
        K = cfc.assem(edof[e, :], K, cfc.bar2e(ex[e], ey[e], ep[e]))
    f_carga = f.copy()
    bc_dofs = np.array([1, 2, 3, 4, 7, 8])
    bc_vals = np.zeros(6)
    a, r = cfc.solveq(K, f, bc_dofs, bc_vals)
    esf = []
    for e in range(3):
        ed = cfc.extract_ed(edof[e, :], a)
        es, edi, eci = cfc.bar2s(ex[e], ey[e], ep[e], ed, nep=2)
        assert es.shape == (2, 1), es.shape
        esf.append({"elemento": e + 1, "x": lista(eci), "N": lista(es[:, 0]), "u_local": lista(edi)})
    nudos = [[0.0, 0.0], [0.0, 1.2], [1.6, 0.0], [1.6, 1.2]]  # deducidos de ex, ey y edof
    return {
        "descripcion": "Celosía plana de tres barras articuladas (exs_bar2): carga vertical de 80 kN hacia −Y en el nudo 3.",
        "fuente": "examples/exs_bar2.py",
        "funciones_calfem": ["bar2e", "assem", "solveq", "extract_ed", "bar2s"],
        "modelo": {
            "gdl_por_nudo": 2,
            "componentes_gdl": ["u_X", "u_Y"],
            "nudos": nudos,
            "elementos": [
                {"elemento": e + 1, "edof": [int(v) for v in edof[e]], "ex": lista(ex[e]), "ey": lista(ey[e]),
                 "E": ep[e][0], "A": ep[e][1]}
                for e in range(3)
            ],
            "cargas_nodales": lista(f_carga),
            "gdl_prescritos": [int(v) for v in bc_dofs],
            "valores_prescritos": lista(bc_vals),
        },
        "resultados": {
            "desplazamientos": lista(a),
            "reacciones": lista(r),
            "esfuerzos": esf,
        },
        "_arrays": {"a": a, "r": r, "es": [np.array(s["N"]).reshape(-1, 1) for s in esf]},
    }


def caso_exs_beam2(cfc, np) -> dict:
    # Transcripción literal de examples/exs_beam2.py (calfem-python v3.6.16).
    edof = np.array([[4, 5, 6, 1, 2, 3], [7, 8, 9, 10, 11, 12], [4, 5, 6, 7, 8, 9]])
    K = np.zeros((12, 12))
    f = np.zeros((12, 1))
    f[3] = 2.0e3
    f_nodal = f.copy()
    E = 200.0e9
    ep1 = [E, 2.0e-3, 1.6e-5]
    ep3 = [E, 6.0e-3, 5.4e-5]
    ep = [ep1, ep1, ep3]
    ex = [np.array([0, 0]), np.array([6, 6]), np.array([0, 6])]
    ey = [np.array([4, 0]), np.array([4, 0]), np.array([4, 4])]
    eq = [np.array([0, 0]), np.array([0, 0]), np.array([0, -10e3])]
    K = cfc.assem(edof[0, :], K, cfc.beam2e(ex[0], ey[0], ep[0]))
    K = cfc.assem(edof[1, :], K, cfc.beam2e(ex[1], ey[1], ep[1]))
    Ke3, fe3 = cfc.beam2e(ex[2], ey[2], ep[2], eq[2])
    K, f = cfc.assem(edof[2, :], K, Ke3, f, fe3)
    bc_dofs = np.array([1, 2, 3, 10, 11])
    bc_vals = np.zeros(5)
    a, r = cfc.solveq(K, f, bc_dofs, bc_vals)
    ed = cfc.extract_ed(edof, a)
    esf, arrays_es, arrays_edi = [], [], []
    for e in range(3):
        es, edi, eci = cfc.beam2s(ex[e], ey[e], ep[e], ed[e, :], eq[e], nep=21)
        assert es.shape == (21, 3), es.shape
        arrays_es.append(es)
        arrays_edi.append(edi)
        esf.append({"elemento": e + 1, "x": lista(eci), "N": lista(es[:, 0]), "V": lista(es[:, 1]),
                    "M": lista(es[:, 2]), "u_local": lista(edi[:, 0]), "v_local": lista(edi[:, 1])})
    nudos = [[0.0, 0.0], [0.0, 4.0], [6.0, 4.0], [6.0, 0.0]]  # deducidos de ex, ey y edof
    return {
        "descripcion": (
            "Pórtico plano (exs_beam2): pilar izquierdo empotrado, pilar derecho articulado, dintel con carga "
            "repartida de 10 kN/m según −ȳ y carga horizontal de 2 kN según +X en el nudo 2. Los pilares van "
            "de la cabeza a la base (x̄ hacia abajo), lo que fija el signo de M."
        ),
        "fuente": "examples/exs_beam2.py",
        "funciones_calfem": ["beam2e", "assem", "solveq", "extract_ed", "beam2s"],
        "modelo": {
            "gdl_por_nudo": 3,
            "componentes_gdl": ["u_X", "u_Y", "φ"],
            "nudos": nudos,
            "elementos": [
                {"elemento": e + 1, "edof": [int(v) for v in edof[e]], "ex": lista(ex[e]), "ey": lista(ey[e]),
                 "E": ep[e][0], "A": ep[e][1], "I": ep[e][2], "eq_local": {"qx": float(eq[e][0]), "qy": float(eq[e][1])}}
                for e in range(3)
            ],
            "cargas_nodales": lista(f_nodal),
            "cargas_nodales_con_equivalentes": lista(f),
            "gdl_prescritos": [int(v) for v in bc_dofs],
            "valores_prescritos": lista(bc_vals),
            "puntos_por_elemento": 21,
        },
        "resultados": {
            "desplazamientos": lista(a),
            "reacciones": lista(r),
            "esfuerzos": esf,
        },
        "_arrays": {"a": a, "r": r, "es": arrays_es, "edi": arrays_edi},
    }


DATOS_B22 = {"L": 2.8, "alpha_grados": 25.0, "E": 210e9, "A": 4e-3, "I": 2e-5, "P": 1200.0, "n": 4}


def caso_brazo_b22(cfc, np, invertir: bool) -> dict:
    """Brazo de B-22 (ADR-012 §4) en el sistema computacional 2D.

    Nudo k a la distancia s_k = k·L/n del eje: físicas (y, z) = (s sen α, −s cos α);
    2D (X, Y) = (−z, y) = (s cos α, s sen α). Pesos (0, −P, 0) físicos = (0, −P) en 2D,
    en s = L/2 y s = L. Empotramiento en el nudo 1.
    """
    d = DATOS_B22
    L, alpha, E, A, I, P, n = d["L"], math.radians(d["alpha_grados"]), d["E"], d["A"], d["I"], d["P"], d["n"]
    s = [k * L / n for k in range(n + 1)]
    fisicas = [(sk * math.sin(alpha), -sk * math.cos(alpha)) for sk in s]  # (y, z)
    coord = np.array([[-z, y] for (y, z) in fisicas])                    # (X₂D, Y₂D)
    gdl = np.arange(1, 3 * (n + 1) + 1).reshape(n + 1, 3)
    conect = [(e + 1, e) if invertir else (e, e + 1) for e in range(n)]  # índices base 0
    edof = np.array([np.concatenate((gdl[i], gdl[j])) for (i, j) in conect])
    ep = [E, A, I]
    K = np.zeros((3 * (n + 1), 3 * (n + 1)))
    exs, eys = [], []
    for e, (i, j) in enumerate(conect):
        ex = np.array([coord[i, 0], coord[j, 0]])
        ey = np.array([coord[i, 1], coord[j, 1]])
        exs.append(ex)
        eys.append(ey)
        K = cfc.assem(edof[e], K, cfc.beam2e(ex, ey, ep))
    f = np.zeros((3 * (n + 1), 1))
    cargados = [n // 2, n]                    # s = L/2 y s = L (base 0)
    for k in cargados:
        f[gdl[k, 1] - 1] += -P                 # (F_X, F_Y) = (−F_z, F_y) = (0, −P)
    bc = gdl[0].copy()
    a, r = cfc.solveq(K, f, bc, np.zeros(3))
    ed = cfc.extract_ed(edof, a)
    esf = []
    for e in range(n):
        es, edi, eci = cfc.beam2s(exs[e], eys[e], ep, ed[e, :], nep=2)
        assert es.shape == (2, 3), es.shape
        esf.append({"elemento": e + 1, "nudos": [conect[e][0] + 1, conect[e][1] + 1], "x": lista(eci),
                    "N": lista(es[:, 0]), "V": lista(es[:, 1]), "M": lista(es[:, 2]),
                    "u_local": lista(edi[:, 0]), "v_local": lista(edi[:, 1])})
    a_n = a.reshape(n + 1, 3)
    return {
        "descripcion": (
            "Brazo inclinado de B-22 con la conectividad " + ("INVERTIDA (de fuera adentro, B-23)" if invertir
                                                              else "de B-22 (de dentro afuera, alejándose del eje)")
        ),
        "funciones_calfem": ["beam2e", "assem", "solveq", "extract_ed", "beam2s"],
        "modelo": {
            "datos": d,
            "origen_datos": "ADR-012 §4 (planificacion/adr/012-plano-transversal-y-sistema-2d.md); parámetros sintéticos (ADR-007)",
            "gdl_por_nudo": 3,
            "componentes_gdl": ["u_X", "u_Y", "φ"],
            "s": s,
            "nudos_fisicos_yz": [list(p) for p in fisicas],
            "nudos_2d": [lista(c) for c in coord],
            "elementos": [{"elemento": e + 1, "nudos": [i + 1, j + 1], "edof": [int(v) for v in edof[e]],
                           "ex": lista(exs[e]), "ey": lista(eys[e])} for e, (i, j) in enumerate(conect)],
            "nudos_cargados": [k + 1 for k in cargados],
            "cargas_nodales": lista(f),
            "gdl_prescritos": [int(v) for v in bc],
            "valores_prescritos": [0.0, 0.0, 0.0],
        },
        "resultados": {
            "desplazamientos": lista(a),
            "desplazamientos_nudo": [{"nudo": k + 1, "u_X": float(a_n[k, 0]), "u_Y": float(a_n[k, 1]),
                                      "phi": float(a_n[k, 2])} for k in range(n + 1)],
            "reacciones": lista(r),
            "esfuerzos": esf,
        },
        "derivados_adr012": {
            "nota": "Conversión aplicada por este script, no por CALFEM: (u_y, u_z, θ_x) = (u_Y, −u_X, φ).",
            "desplazamientos_fisicos": [{"nudo": k + 1, "u_y": float(a_n[k, 1]), "u_z": float(-a_n[k, 0]),
                                         "theta_x": float(a_n[k, 2])} for k in range(n + 1)],
        },
        "_arrays": {"a": a, "r": r},
    }


# ---------------------------------------------------------------------------
# Equivalencia de convenios (ADR-010, ADR-012): se comprueba, no se supone
# ---------------------------------------------------------------------------


def comprobar_convenios(cfc, np) -> list[dict]:
    """Casos mínimos con solución manual que fijan ejes, orden de gdl y signos de CALFEM."""
    E, A, I, L, P, q = 2.0e11, 1.0e-3, 1.0e-5, 2.0, 1000.0, 500.0
    res = []

    def anotar(nombre, ok, detalle):
        res.append({"comprobacion": nombre, "superada": bool(ok), "detalle": detalle})

    def voladizo(ex, ey, F, invertir=False):
        """Elemento único empotrado en (ex[0], ey[0]); fuerza global F = (FX, FY, M) en el otro extremo."""
        exe, eye = (ex[::-1], ey[::-1]) if invertir else (ex, ey)
        edof = np.array([4, 5, 6, 1, 2, 3]) if invertir else np.array([1, 2, 3, 4, 5, 6])
        K = cfc.assem(edof, np.zeros((6, 6)), cfc.beam2e(exe, eye, [E, A, I]))
        f = np.zeros((6, 1))
        f[3:6, 0] = F
        a, r = cfc.solveq(K, f, np.array([1, 2, 3]), np.zeros(3))
        es, _, _ = cfc.beam2s(exe, eye, [E, A, I], cfc.extract_ed(edof, a), nep=2)
        return a, r, es

    tol = 1e-9
    # 1. Ejes locales: ȳ = x̄ girado +90°. Elemento vertical hacia arriba (x̄ = +Y ⇒ ȳ = −X):
    #    una fuerza −X en la punta es +ȳ, igual que una −Y en un elemento horizontal (x̄ = +X, ȳ = +Y) es −ȳ.
    a, r, es = voladizo(np.array([0.0, 0.0]), np.array([0.0, L]), (-P, 0.0, 0.0))
    anotar("ejes locales: elemento vertical, fuerza −X en la punta = +ȳ ⇒ V = +P (ȳ = x̄ girado +90°)",
           abs(es[0, 1] - P) < tol * P, f"V = {es[0, 1]:.6g} N (esperado +{P:g})")
    # 2. Voladizo horizontal con P hacia −Y en j (comprobación de convenio-signos.md §2).
    a, r, es = voladizo(np.array([0.0, L]), np.array([0.0, 0.0]), (0.0, -P, 0.0))
    anotar("V = −P y M_i = −PL, M_j = 0 en voladizo con P hacia −ȳ (ADR-010: M < 0 tracciona la fibra superior)",
           abs(es[0, 1] + P) < tol * P and abs(es[0, 2] + P * L) < tol * P * L and abs(es[1, 2]) < tol * P * L,
           f"V = {es[0, 1]:.6g} N, M_i = {es[0, 2]:.6g} N·m, M_j = {es[1, 2]:.3g} N·m")
    anotar("flecha PL³/3EI y giro PL²/2EI (orden de gdl u_X, u_Y, φ por nudo; φ antihorario)",
           abs(a[4, 0] + P * L**3 / (3 * E * I)) < tol * P * L**3 / (E * I)
           and abs(a[5, 0] + P * L**2 / (2 * E * I)) < tol * P * L**2 / (E * I),
           f"u_Y = {a[4, 0]:.6g} m, φ = {a[5, 0]:.6g} rad")
    anotar("reacciones r = K·a − f: (R_X, R_Y, M) = (0, P, PL) en el empotramiento",
           abs(r[1, 0] - P) < tol * P and abs(r[2, 0] - P * L) < tol * P * L,
           f"R_Y = {r[1, 0]:.6g} N, M = {r[2, 0]:.6g} N·m")
    # 3. Inversión i→j: N y V se conservan, M cambia de signo (ADR-012 §4).
    _, _, esi = voladizo(np.array([0.0, L]), np.array([0.0, 0.0]), (0.0, -P, 0.0), invertir=True)
    anotar("conectividad invertida: V igual, M(x̄) = −M_directo(L − x̄)",
           abs(esi[0, 1] - es[0, 1]) < tol * P and abs(esi[0, 2] + es[1, 2]) < tol * P * L
           and abs(esi[1, 2] + es[0, 2]) < tol * P * L,
           f"V = {esi[0, 1]:.6g} N; M = ({esi[0, 2]:.3g}, {esi[1, 2]:.6g}) N·m")
    # 4. Axil: tracción positiva (bar2s y beam2s).
    _, _, esN = voladizo(np.array([0.0, L]), np.array([0.0, 0.0]), (P, 0.0, 0.0))
    K = cfc.assem(np.array([1, 2, 3, 4]), np.zeros((4, 4)), cfc.bar2e(np.array([0.0, L]), np.array([0.0, 0.0]), [E, A]))
    ab, _ = cfc.solveq(K, np.array([[0.0], [0.0], [P], [0.0]]), np.array([1, 2, 4]), np.zeros(3))
    Nb = cfc.bar2s(np.array([0.0, L]), np.array([0.0, 0.0]), [E, A], cfc.extract_ed(np.array([1, 2, 3, 4]), ab))
    anotar("N = +P con tracción en beam2s y bar2s",
           abs(esN[0, 0] - P) < tol * P and abs(float(Nb[0, 0]) - P) < tol * P,
           f"beam2s N = {esN[0, 0]:.6g} N; bar2s N = {float(Nb[0, 0]):.6g} N")
    # 5. Con carga repartida: dV/dx̄ = −q_ȳ y dM/dx̄ = −V (biapoyada, q según −ȳ).
    ex, ey = np.array([0.0, L]), np.array([0.0, 0.0])
    edof = np.array([1, 2, 3, 4, 5, 6])
    Ke, fe = cfc.beam2e(ex, ey, [E, A, I], np.array([0.0, -q]))
    K, f = cfc.assem(edof, np.zeros((6, 6)), Ke, np.zeros((6, 1)), fe)
    a, _ = cfc.solveq(K, f, np.array([1, 2, 5]), np.zeros(3))
    es, _, x = cfc.beam2s(ex, ey, [E, A, I], cfc.extract_ed(edof, a), np.array([0.0, -q]), nep=5)
    x = x.ravel()
    dM = np.diff(es[:, 2]) / np.diff(x)
    Vm = (es[:-1, 1] + es[1:, 1]) / 2                       # M parabólico ⇒ diferencia central exacta
    anotar("biapoyada con q hacia −ȳ: M(L/2) = +qL²/8, V(0) = −qL/2, dV/dx̄ = −q_ȳ = q, dM/dx̄ = −V",
           abs(es[2, 2] - q * L**2 / 8) < tol * q * L**2 and abs(es[0, 1] + q * L / 2) < tol * q * L
           and np.allclose(np.diff(es[:, 1]) / np.diff(x), q, rtol=1e-9) and np.allclose(dM, -Vm, rtol=1e-9, atol=1e-9 * q * L),
           f"M(L/2) = {es[2, 2]:.6g} N·m, V(0) = {es[0, 1]:.6g} N")
    if not all(c["superada"] for c in res):
        raise SystemExit("convenios de CALFEM distintos de los supuestos:\n" + json.dumps(res, ensure_ascii=False, indent=1))
    return res


# ---------------------------------------------------------------------------
# Contraste con el ejemplo oficial (ejecución y salidas publicadas)
# ---------------------------------------------------------------------------


def ejecutar_ejemplo(ruta: Path) -> dict:
    """Ejecuta el ejemplo original sin gráficos y devuelve sus variables globales."""
    import runpy

    os.environ["MPLBACKEND"] = "Agg"
    import calfem.vis_mpl as cfv

    original = cfv.show_and_wait
    cfv.show_and_wait = lambda *a, **k: None
    try:
        with contextlib.redirect_stdout(io.StringIO()):
            return runpy.run_path(str(ruta), run_name="__calfem_ejemplo__")
    finally:
        cfv.show_and_wait = original
        import matplotlib.pyplot as plt

        plt.close("all")


def max_rel(a, b, np) -> float:
    a = np.asarray(a, dtype=float).ravel()
    b = np.asarray(b, dtype=float).ravel()
    assert a.shape == b.shape, (a.shape, b.shape)
    escala = max(float(np.max(np.abs(b))), 1e-300)
    return float(np.max(np.abs(a - b)) / escala)


def contrastar_con_ejemplo(caso: dict, directorio: Path, np) -> dict:
    nombre = Path(caso["fuente"]).name
    g = ejecutar_ejemplo(directorio / nombre)
    arr = caso["_arrays"]
    difs = {"a": max_rel(arr["a"], g["a"], np), "r": max_rel(arr["r"], g["r"], np)}
    for e in range(3):
        difs[f"es{e + 1}"] = max_rel(arr["es"][e], g[f"es{e + 1}"], np)
        if "edi" in arr:
            difs[f"edi{e + 1}"] = max_rel(arr["edi"][e], g[f"edi{e + 1}"], np)
    peor = max(difs.values())
    if peor > RTOL_REPRODUCIBILIDAD:
        raise SystemExit(f"{nombre}: la transcripción no reproduce el ejemplo (máx. dif. relativa {peor:.3e})")

    # Salidas publicadas por CALFEM (tests/example_outputs.py), 5 cifras significativas.
    import ast

    texto = (directorio / "example_outputs.py").read_text(encoding="utf-8")
    publicadas = ast.literal_eval(texto.split("=", 1)[1].strip())[nombre]
    # Bloques (nombre, valores propios) en el orden en que el ejemplo los imprime.
    bloques = [("a", np.ravel(arr["a"])), ("r", np.ravel(arr["r"]))]
    if nombre == "exs_bar2.py":
        # Ke1, Ke2, Ke3 (16 c/u), K (64), a (8), r (8), N1, N2, N3 (2 c/u), sfac
        assert len(publicadas) == 3 * 16 + 64 + 8 + 8 + 3 * 2 + 1, len(publicadas)
        inicio = 3 * 16 + 64
        bloques += [(f"N{e + 1}", np.ravel(x)) for e, x in enumerate(arr["es"])]
    else:
        # f (12), a (12), r (12), [es_e (21×3), edi_e (21×2)] × 3, sfac, sfac
        assert len(publicadas) == 12 * 3 + 3 * (63 + 42) + 2, len(publicadas)
        inicio = 12
        for e, (es, edi) in enumerate(zip(arr["es"], arr["edi"])):
            bloques += [(f"es{e + 1}", np.ravel(es)), (f"edi{e + 1}", np.ravel(edi))]
    # Componente a componente; atol = 1e-6 × máx|·| de CADA bloque, para no
    # comparar desplazamientos con la escala de las fuerzas. En r, los gdl
    # libres son residuos ≈ 1e-12 frente a reacciones ≈ 1e4.
    pos, informe = inicio, {}
    for clave, propios in bloques:
        pub = np.array(publicadas[pos:pos + propios.size], dtype=float)
        pos += propios.size
        atol = 1e-6 * float(np.max(np.abs(pub)))
        exceso = np.abs(propios - pub) - (atol + RTOL_PUBLICADAS * np.abs(pub))
        if np.any(exceso > 0):
            raise SystemExit(f"{nombre}: el bloque {clave} discrepa de tests/example_outputs.py "
                             f"en {int(np.sum(exceso > 0))} componentes")
        informe[clave] = {"componentes": int(propios.size), "atol": atol}
    return {
        "ejemplo_ejecutado": {"max_dif_relativa": peor, "tolerancia": RTOL_REPRODUCIBILIDAD,
                              "nota": "ejemplo original ejecutado sin gráficos (runpy, MPLBACKEND=Agg)"},
        "salidas_publicadas": {"fichero": "tests/example_outputs.py", "rtol": RTOL_PUBLICADAS,
                               "bloques": informe,
                               "nota": "valores impresos con 5 cifras significativas; atol = 1e-6 × máx|·| del bloque"},
    }


# ---------------------------------------------------------------------------
# Construcción de los JSON
# ---------------------------------------------------------------------------


def entorno() -> dict:
    import importlib.metadata as md

    return {
        "python": platform.python_version(),
        "calfem_python": md.version("calfem-python"),
        "numpy": md.version("numpy"),
        "scipy": md.version("scipy"),
        "plataforma": f"{platform.system()} {platform.machine()}",
    }


def metadatos(benchmark: str, fecha: str, fuentes: dict | None, contraste: dict | None,
              convenios: list | None = None) -> dict:
    m = {
        "esquema": 1,
        "benchmark": benchmark,
        "clase_dato": CLASE_DATO,
        "estado": "borrador-ia",
        "uso": (
            "Contraste independiente de FIM.jl. CALFEM no es dependencia de FIM (ADR-001): estos datos se leen "
            "sin Python ni CALFEM."
        ),
        "generador": relativa(ESTE_SCRIPT),
        "huella_generador": "sha256:" + sha256(ESTE_SCRIPT),
        "fecha": fecha,
        "implementacion_externa": {
            "paquete": "calfem-python",
            "version": VERSION_CALFEM,
            "repositorio": REPOSITORIO_CALFEM,
            "etiqueta": ETIQUETA_CALFEM,
            "commit": COMMIT_CALFEM,
            "pypi": f"https://pypi.org/project/calfem-python/{VERSION_CALFEM}/",
            "licencia": LICENCIA_CALFEM,
            "copyright": COPYRIGHT_CALFEM,
            "licencia_url": f"{REPOSITORIO_CALFEM}/blob/{COMMIT_CALFEM}/LICENSE",
        },
        "entorno": entorno(),
        "unidades": UNIDADES,
        "convenio": CONVENIO,
    }
    if convenios is not None:
        m["comprobacion_convenios"] = convenios
    if fuentes is not None:
        m["fuentes"] = fuentes
    if contraste is not None:
        m["contraste_con_ejemplo_oficial"] = contraste
    return m


def sin_arrays(caso: dict) -> dict:
    return {k: v for k, v in caso.items() if not k.startswith("_")}


def construir(fecha: str, fuente: Path | None) -> dict[str, dict]:
    cfc, np = importar_calfem()
    convenios = comprobar_convenios(cfc, np)
    bar2, beam2 = caso_exs_bar2(cfc, np), caso_exs_beam2(cfc, np)
    directo, invertido = caso_brazo_b22(cfc, np, False), caso_brazo_b22(cfc, np, True)
    fuentes = contraste = None
    if fuente is not None:
        fuentes = comprobar_fuente(fuente)
        contraste = {"exs_bar2": contrastar_con_ejemplo(bar2, fuente, np),
                     "exs_beam2": contrastar_con_ejemplo(beam2, fuente, np)}
    b07 = {
        "metadatos": metadatos("B-07", fecha, fuentes, contraste, convenios),
        "aviso": ("Geometría, propiedades, cargas y apoyos adaptados de examples/exs_bar2.py y examples/exs_beam2.py "
                  f"de calfem-python {ETIQUETA_CALFEM}, {COPYRIGHT_CALFEM}, licencia MIT."),
        "casos": {"exs_bar2": sin_arrays(bar2), "exs_beam2": sin_arrays(beam2)},
    }
    fuentes_b24 = None
    if fuentes is not None:
        fuentes_b24 = {"LICENSE": fuentes["LICENSE"]}
    b24 = {
        "metadatos": metadatos("B-24", fecha, fuentes_b24, None, convenios),
        "aviso": ("Modelo de FIM (B-22, ADR-012 §4) resuelto con beam2e/beam2s de calfem-python "
                  f"{ETIQUETA_CALFEM}, {COPYRIGHT_CALFEM}, licencia MIT."),
        "casos": {"brazo_b22": sin_arrays(directo), "brazo_b22_invertido": sin_arrays(invertido)},
    }
    return {"b07.json": b07, "b24.json": b24}


def volcar(datos: dict) -> str:
    return json.dumps(datos, ensure_ascii=False, indent=1) + "\n"


def orden_generar(args) -> None:
    fecha = args.fecha or dt.date.today().isoformat()
    datos = construir(fecha, Path(args.fuente).resolve())
    SALIDA.mkdir(parents=True, exist_ok=True)
    for nombre, contenido in datos.items():
        (SALIDA / nombre).write_text(volcar(contenido), encoding="utf-8")
        print(f"escrito {relativa(SALIDA / nombre)}")


def comparar_numeros(nuevo, viejo, ruta: str, errores: list, escala: float) -> None:
    if isinstance(viejo, dict):
        for k in viejo:
            if k in ("metadatos",):
                continue
            comparar_numeros(nuevo.get(k), viejo[k], f"{ruta}.{k}", errores, escala)
    elif isinstance(viejo, list):
        if not isinstance(nuevo, list) or len(nuevo) != len(viejo):
            errores.append(f"{ruta}: longitud distinta")
            return
        numeros = [v for v in viejo if isinstance(v, (int, float)) and not isinstance(v, bool)]
        esc = max([abs(v) for v in numeros], default=0.0)
        for i, (a, b) in enumerate(zip(nuevo, viejo)):
            comparar_numeros(a, b, f"{ruta}[{i}]", errores, esc)
    elif isinstance(viejo, float) or (isinstance(viejo, int) and not isinstance(viejo, bool)):
        tol = RTOL_REPRODUCIBILIDAD * max(abs(viejo), escala) + 1e-300
        if not isinstance(nuevo, (int, float)) or abs(nuevo - viejo) > tol:
            errores.append(f"{ruta}: {nuevo!r} frente a {viejo!r}")
    elif nuevo != viejo:
        errores.append(f"{ruta}: {nuevo!r} frente a {viejo!r}")


def orden_comprobar(args) -> None:
    datos = construir("comprobacion", None)
    errores: list[str] = []
    for nombre, contenido in datos.items():
        viejo = json.loads((SALIDA / nombre).read_text(encoding="utf-8"))
        comparar_numeros(contenido, viejo, nombre, errores, 0.0)
        if viejo["metadatos"]["implementacion_externa"]["version"] != VERSION_CALFEM:
            errores.append(f"{nombre}: versión de CALFEM distinta")
    if errores:
        print("\n".join(errores[:50]))
        raise SystemExit(f"{len(errores)} diferencias por encima de la tolerancia de reproducibilidad")
    print(f"b07.json y b24.json reproducidos (rtol = {RTOL_REPRODUCIBILIDAD:g} sobre la escala de cada bloque)")


def main(argv=None) -> None:
    p = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = p.add_subparsers(dest="orden", required=True)
    s = sub.add_parser("crear-venv", help="crea un venv con Python 3.11 y calfem-python==3.6.16")
    s.add_argument("directorio")
    s.set_defaults(func=orden_crear_venv)
    s = sub.add_parser("descargar-fuente", help="descarga y verifica los ejemplos de calfem-python")
    s.add_argument("directorio")
    s.set_defaults(func=orden_descargar_fuente)
    s = sub.add_parser("generar", help="genera data/externos/calfem/b07.json y b24.json")
    s.add_argument("--fuente", required=True, help="directorio con los ficheros de descargar-fuente")
    s.add_argument("--fecha", help="fecha declarada AAAA-MM-DD (por defecto, hoy)")
    s.set_defaults(func=orden_generar)
    s = sub.add_parser("comprobar", help="regenera en memoria y compara con los JSON versionados")
    s.set_defaults(func=orden_comprobar)
    args = p.parse_args(argv)
    args.func(args)


if __name__ == "__main__":
    main()

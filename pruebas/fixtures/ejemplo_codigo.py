"""Fichero SINTÉTICO para probar el shortcode `codigo` (no es contenido docente).

Se ejecuta y se prueba en tests/test_ejemplo_codigo.py: lo que se muestra en la
página de pruebas es exactamente lo que se prueba.
"""


# region flecha
def flecha_voladizo(P, L, E, I):
    """Flecha en el extremo de un voladizo con carga puntual: P·L³/(3·E·I)."""
    return P * L**3 / (3 * E * I)
# endregion

"""Genera los parciales SVG de F02 (chapters/f02-resistencia-energia/figuras/).
Coordenadas calculadas a partir de las curvas exactas (elástica cúbica,
parábolas de M, parábola del reflector). Uso (desde la raíz):
  python3 chapters/f02-resistencia-energia/figuras/generar_figuras.py chapters/f02-resistencia-energia/figuras data/referencia/f02.json
Código original de FIM (MIT). Las figuras generadas son la fuente editable (ADR-014).
"""
import math, sys, json
from pathlib import Path

OUT = Path(sys.argv[1]); OUT.mkdir(parents=True, exist_ok=True)
REF = json.load(open(sys.argv[2]))

def f(x): return f"{x:.1f}".rstrip("0").rstrip(".")
def coma(x, d): return f"{x:.{d}f}".replace(".", ",")
def path(pts, close=False):
    s = "M" + " L".join(f"{f(x)},{f(y)}" for x, y in pts)
    return s + (" Z" if close else "")
def T(x, y, s, cls="", anchor=None, extra=""):
    c = f' class="{cls}"' if cls else ""
    a = f' text-anchor="{anchor}"' if anchor else ""
    return f'<text{c} x="{f(x)}" y="{f(y)}"{a}{extra}>{s}</text>'
def sub(base, s, cls="fim-fig-mat"):
    return f'{base}<tspan class="fim-fig-sub" dy="5">{s}</tspan>'
def dist_load(x0, y0, L):
    """carga distribuida: L múltiplo de 20; puntas en y0 + 44"""
    return (f'<g transform="translate({f(x0)},{f(y0)})"><rect width="{f(L)}" height="44" fill="url(#fim-p-carga-distribuida)"/>'
            f'<path class="fim-fig-carga" d="M0,0 H{f(L)}"/></g>')

def bloque(nombre, vb, titulo, desc, cuerpo, pie, niveles=None):
    nv = f' data-niveles="{niveles}"' if niveles else ""
    svg = (f'<svg class="fim-fig" id="svg-f02-{nombre}" viewBox="{vb}"{nv}>\n'
           f'  <title>{titulo}</title>\n  <desc>{desc}</desc>\n' + "\n".join("  " + l for l in cuerpo) + "\n</svg>")
    txt = f"::: {{#fig-f02-{nombre}}}\n```{{=html}}\n{svg}\n```\n\n{pie}\n:::\n"
    (OUT / f"_fig-{nombre}.qmd").write_text(txt, encoding="utf-8")

# ---------------------------------------------------------------- tipologías
c = []
# celosía Warren (panel 0..200 x 0..190)
xs = [20, 70, 120, 170]; yb, yt = 130, 80
nodos_b = [(x, yb) for x in xs]; nodos_t = [(45, yt), (95, yt), (145, yt)]
barras = [(nodos_b[0], nodos_b[3]), ((45, yt), (145, yt))]
for i in range(3):
    barras += [(nodos_b[i], nodos_t[i]), (nodos_t[i], nodos_b[i + 1])]
for a, b in barras:
    c.append(f'<path class="fim-fig-trazo" d="M{f(a[0])},{f(a[1])} L{f(b[0])},{f(b[1])}"/>')
for p in nodos_b + nodos_t:
    c.append(f'<circle class="fim-fig-cuerpo" cx="{f(p[0])}" cy="{f(p[1])}" r="3.5"/>')
c.append('<use href="#fim-s-articulacion" class="fim-fig-apoyo" transform="translate(20,130) scale(0.7)"/>')
c.append('<use href="#fim-s-deslizante" class="fim-fig-apoyo" transform="translate(170,130) scale(0.7)"/>')
c.append('<use href="#fim-s-carga-puntual" class="fim-fig-carga" transform="translate(95,76) scale(0.7)"/>')
c.append(T(100, 26, "Celosía", anchor="middle", extra=' font-weight="700"'))
# viga (panel 200..400)
c.append('<rect class="fim-fig-cuerpo" x="220" y="118" width="160" height="12"/>')
c.append(dist_load(220, 70, 160))
c.append('<use href="#fim-s-articulacion" class="fim-fig-apoyo" transform="translate(220,130) scale(0.7)"/>')
c.append('<use href="#fim-s-deslizante" class="fim-fig-apoyo" transform="translate(380,130) scale(0.7)"/>')
c.append(T(300, 26, "Viga", anchor="middle", extra=' font-weight="700"'))
# pórtico (0..200 x 200..400)
c.append('<path class="fim-fig-cuerpo" d="M40,350 V262 H160 V350 H150 V272 H50 V350 Z"/>')
c.append('<use href="#fim-s-empotramiento" class="fim-fig-apoyo" transform="translate(45,350) rotate(-90) scale(0.6)"/>')
c.append('<use href="#fim-s-empotramiento" class="fim-fig-apoyo" transform="translate(155,350) rotate(-90) scale(0.6)"/>')
c.append('<path class="fim-fig-carga" d="M4,267 H34" marker-end="url(#fim-m-carga)"/>')
c.append(T(100, 228, "Pórtico", anchor="middle", extra=' font-weight="700"'))
# costilla del colector (200..400 x 200..400): parábola, tubo y brazos
W, fo = REF["e00"]["W"], REF["e00"]["f"]
esc = 170 / W; vx, vy = 300, 318
par = [(vx + esc * (-W / 2 + i * W / 40), vy - esc * ((-W / 2 + i * W / 40) ** 2 / (4 * fo))) for i in range(41)]
c.append(f'<path class="fim-fig-trazo" d="{path(par)}"/>')
ox, oy = vx, vy + 18          # tubo de torsión detrás del vértice (esquema)
for xi in (-W / 2, -W / 4, W / 4, W / 2):
    px, py = vx + esc * xi, vy - esc * xi ** 2 / (4 * fo)
    c.append(f'<path class="fim-fig-trazo" d="M{f(ox)},{f(oy)} L{f(px)},{f(py)}" stroke-width="3"/>')
c.append(f'<circle class="fim-fig-cuerpo" cx="{f(ox)}" cy="{f(oy)}" r="9"/>')
c.append(f'<circle class="fim-fig-trazo" cx="{f(vx)}" cy="{f(vy - esc * fo)}" r="5"/>')
c.append(T(300, 228, "Colector", anchor="middle", extra=' font-weight="700"'))
c.append('<g class="fim-fig-tecnica">')
c += [T(100, 172, "barras articuladas: N", anchor="middle"),
      T(300, 172, "flexión: V y M", anchor="middle"),
      T(100, 386, "nudos rígidos: N, V, M", anchor="middle"),
      T(300, 386, "brazos en voladizo", anchor="middle")]
c.append('</g>')
c.append('<g class="fim-fig-solo-conceptual">')
c += [T(100, 172, "triángulos de barras", anchor="middle", cls="fim-fig-tenue"),
      T(300, 172, "una pieza que se curva", anchor="middle", cls="fim-fig-tenue"),
      T(100, 386, "pilares y dintel unidos", anchor="middle", cls="fim-fig-tenue"),
      T(300, 386, "brazos desde el tubo", anchor="middle", cls="fim-fig-tenue")]
c.append('</g>')
bloque("tipologias", "0 0 400 400", "Cuatro tipologías estructurales planas",
       "Cuatro paneles. Arriba a la izquierda, una celosía triangulada sobre una articulación y un apoyo deslizante, con una carga puntual en un nudo superior: sus barras articuladas trabajan solo a axil. Arriba a la derecha, una viga biapoyada con carga uniforme: trabaja a flexión, con cortante y flector. Abajo a la izquierda, un pórtico de dos pilares empotrados y un dintel con nudos rígidos y una carga horizontal: axil, cortante y flector. Abajo a la derecha, la sección transversal del colector: la parábola del reflector, el tubo de torsión en el centro, cuatro brazos que salen de él hasta la parábola y el receptor en el foco; los brazos son voladizos.",
       c, "Tipologías estructurales planas del capítulo. Las tres primeras son las del programa oficial; la cuarta, un esquema de la sección del colector docente (parábola de LS-3/EuroTrough a escala, DOC-OP; brazos y tubo de torsión idealizados, HIP), combina brazos en voladizo que en F04 se ensamblarán como pórtico.",
       niveles="conceptual")

# ------------------------------------------------------- barra y viga (ADR-010)
c = []
# fila 1: barra
c.append('<rect class="fim-fig-cuerpo" x="120" y="54" width="160" height="12"/>')
c.append('<path class="fim-fig-esfuerzo" d="M118,60 H64" marker-end="url(#fim-m-esfuerzo)"/>')
c.append('<path class="fim-fig-esfuerzo" d="M282,60 H336" marker-end="url(#fim-m-esfuerzo)"/>')
c.append(T(72, 48, "N", cls="fim-fig-esfuerzo fim-fig-mat"))
c.append(T(320, 48, "N", cls="fim-fig-esfuerzo fim-fig-mat"))
c.append(T(200, 100, "barra: solo N (N &gt; 0 a tracción)", anchor="middle"))
# fila 2: elemento de viga dx
c.append('<rect class="fim-fig-cuerpo" x="130" y="170" width="140" height="60"/>')
# caras
c.append('<path class="fim-fig-esfuerzo" d="M128,200 H74" marker-end="url(#fim-m-esfuerzo)"/>')
c.append('<path class="fim-fig-esfuerzo" d="M272,200 H326" marker-end="url(#fim-m-esfuerzo)"/>')
c.append('<path class="fim-fig-esfuerzo" d="M122,176 V226" marker-end="url(#fim-m-esfuerzo)"/>')
c.append('<path class="fim-fig-esfuerzo" d="M278,224 V174" marker-end="url(#fim-m-esfuerzo)"/>')
c.append('<use href="#fim-s-momento" class="fim-fig-esfuerzo" transform="translate(130,200) scale(-1,1)"/>')
c.append('<use href="#fim-s-momento" class="fim-fig-esfuerzo" transform="translate(270,200)"/>')
c += [T(80, 192, "N", cls="fim-fig-esfuerzo fim-fig-mat"), T(312, 192, "N", cls="fim-fig-esfuerzo fim-fig-mat"),
      T(96, 246, "V", cls="fim-fig-esfuerzo fim-fig-mat"), T(288, 172, "V", cls="fim-fig-esfuerzo fim-fig-mat"),
      T(92, 164, "M", cls="fim-fig-esfuerzo fim-fig-mat"), T(300, 238, "M", cls="fim-fig-esfuerzo fim-fig-mat")]
c.append('<path class="fim-fig-guia" d="M136,226 H264"/>')
c.append(T(200, 222, "tracción", anchor="middle", cls="fim-fig-tenue", extra=' font-size="15"'))
c.append('<g class="fim-fig-tecnica">')
c.append('<use href="#fim-s-ejes-locales" class="fim-fig-eje" transform="translate(20,296)"/>')
c.append(T(80, 302, "x̄", cls="fim-fig-eje fim-fig-mat"))
c.append(T(26, 246, "ȳ", cls="fim-fig-eje fim-fig-mat"))
c.append(T(200, 270, "dM/dx̄ = −V", anchor="middle", cls="fim-fig-mat"))
c.append(T(200, 298, "cara +x̄: V según +ȳ", anchor="middle"))
c.append('<path class="fim-fig-cota" d="M130,316 H270" marker-start="url(#fim-m-cota)" marker-end="url(#fim-m-cota)"/>')
c.append(T(200, 338, "dx̄", anchor="middle", cls="fim-fig-cota fim-fig-mat"))
c.append('</g>')
bloque("barra-viga", "0 0 400 345", "Esfuerzos positivos en una barra y en un elemento de viga",
       "Arriba, una barra con el axil N positivo saliendo de ambas caras (tracción). Abajo, un elemento de viga de longitud dx̄ con los esfuerzos positivos del convenio del curso: en la cara derecha, de normal +x̄, N hacia la derecha, V hacia arriba (según +ȳ) y M antihorario; en la cara izquierda, de normal −x̄, N hacia la izquierda, V hacia abajo y M horario. Con M positivo la fibra inferior (ȳ negativo) está traccionada. Ejes locales: x̄ hacia la derecha e ȳ hacia arriba. Se cumple dM/dx̄ = −V.",
       c, "Convenio de signos de los esfuerzos internos, el mismo de ERM-I y ERM-II y de CALFEM: N positivo a tracción; M positivo si tracciona la fibra inferior ($\\bar y < 0$); V positivo según $+\\bar y$ en la cara de normal $+\\bar x$. Con él, $\\mathrm dM/\\mathrm d\\bar x = -V$.")

# --------------------------------------------------------------- elástica
c = []
x0, xL, y0 = 60, 340, 100
Lp = xL - x0; amp = 70
def vnorm(s): return s * s * (3 - s) / 2   # v(x)/δ con P en el extremo
c.append(f'<rect class="fim-fig-cuerpo" x="{x0}" y="{y0-7}" width="{Lp}" height="14"/>')
c.append(f'<use href="#fim-s-empotramiento" class="fim-fig-apoyo" transform="translate({x0},{y0})"/>')
defo = [(x0 + Lp * s, y0 + amp * vnorm(s)) for s in [i / 40 for i in range(41)]]
c.append(f'<path class="fim-fig-deformada" d="{path(defo)}"/>')
c.append(f'<use href="#fim-s-carga-puntual" class="fim-fig-carga" transform="translate({xL},{y0+amp-9})"/>')
c.append(T(xL + 10, y0 + 18, "P", cls="fim-fig-carga fim-fig-mat"))
c.append(f'<path class="fim-fig-desplazamiento" d="M{xL+24},{y0} V{y0+amp}" marker-end="url(#fim-m-desplazamiento)"/>')
c.append(T(xL + 30, y0 + 44, "δ", cls="fim-fig-desplazamiento fim-fig-mat"))
# tangente en el extremo: pendiente dv/dx = amp*1.5/Lp
sl = amp * 1.5 / Lp
c.append(f'<path class="fim-fig-guia" d="M{f(xL-110)},{f(y0+amp-110*sl)} L{f(xL+40)},{f(y0+amp+40*sl)}"/>')
c.append(f'<path class="fim-fig-guia" d="M{xL-110},{y0+amp} H{xL+40}"/>')
ang = math.atan(sl)
r = 80
c.append(f'<path class="fim-fig-trazo" d="M{f(xL-r)},{f(y0+amp)} A{r},{r} 0 0 1 {f(xL-r*math.cos(ang))},{f(y0+amp-r*math.sin(ang))}" stroke-width="1.6"/>')
c.append(T(xL - r - 22, y0 + amp - 6, "φ", cls="fim-fig-mat fim-fig-halo"))
c.append('<g class="fim-fig-tecnica">')
c.append(f'<use href="#fim-s-ejes-locales" class="fim-fig-eje" transform="translate({x0+20},{y0+120}) scale(0.8)"/>')
c.append(T(x0 + 70, y0 + 126, "x̄", cls="fim-fig-eje fim-fig-mat"))
c.append(T(x0 + 26, y0 + 80, "ȳ", cls="fim-fig-eje fim-fig-mat"))
c.append(T(200, 40, "EI v̄″ = M(x̄)", anchor="middle", cls="fim-fig-mat"))
c.append(T(150, y0 + 70, "v̄(x̄)", cls="fim-fig-desplazamiento fim-fig-mat fim-fig-halo"))
c.append(f'<path class="fim-fig-cota" d="M{x0},{y0+142} H{xL}" marker-start="url(#fim-m-cota)" marker-end="url(#fim-m-cota)"/>')
c.append(T(200, y0 + 134, "L", anchor="middle", cls="fim-fig-cota fim-fig-mat fim-fig-halo"))
c.append('</g>')
c.append('<g class="fim-fig-solo-conceptual">')
c.append(T(200, 40, "la curvatura sigue al flector", anchor="middle", cls="fim-fig-tenue"))
c.append(T(160, y0 + 64, "deformada", cls="fim-fig-desplazamiento fim-fig-halo"))
c.append('</g>')
bloque("elastica", "0 0 400 260", "Elástica de un voladizo con carga en el extremo",
       "Voladizo empotrado a la izquierda, de longitud L, con una carga P hacia abajo en el extremo libre. En discontinuo, la deformada exagerada v̄(x̄), con tangente horizontal en el empotramiento y curvatura máxima allí. En el extremo, la flecha δ hacia abajo y el giro φ, ángulo entre la tangente a la deformada y la horizontal. Arriba, la ecuación de la elástica EI v̄″ = M(x̄). Ejes locales x̄ hacia la derecha e ȳ hacia arriba.",
       c, "Elástica del voladizo de B-08: la forma dibujada es la exacta, $v(x)\\propto x^2(3L - x)$, con la amplitud exagerada. La flecha $\\delta$ y el giro $\\varphi$ del extremo son los que buscan todos los métodos del capítulo. Con los ejes de la figura, $v < 0$ y el giro es horario.",
       niveles="tecnica")

# -------------------------------------------------- diagramas del voladizo
c = []
x0, xL = 70, 330; Lp = xL - x0
c.append(f'<rect class="fim-fig-cuerpo" x="{x0}" y="80" width="{Lp}" height="12"/>')
c.append(f'<use href="#fim-s-empotramiento" class="fim-fig-apoyo" transform="translate({x0},86)"/>')
c.append(dist_load(x0, 36, 260))
c.append(f'<use href="#fim-s-carga-puntual" class="fim-fig-carga" transform="translate({xL},80) scale(1)"/>')
c.append(T(xL + 8, 30, "P", cls="fim-fig-carga fim-fig-mat"))
c.append(T(194, 28, "q", cls="fim-fig-carga fim-fig-mat"))
# V: de −(P+qL) en x=0 a −P en x=L (escala: P+qL -> 60, P -> 12 con P/(P+qL)=0.2)
Pf = REF["voladizo"]["P_kN"]; R = REF["voladizo"]["R_kN"]
yV = 150; sV = 60 / R
Vpts = [(x0, yV), (x0, yV + sV * R), (xL, yV + sV * Pf), (xL, yV)]
c.append(f'<path class="fim-fig-diagrama" d="{path(Vpts, True)}"/>')
c.append(f'<path class="fim-fig-trazo" d="M{x0-10},{yV} H{xL+20}" stroke-width="1.4"/>')
c.append(T(16, yV + 6, "V", cls="fim-fig-esfuerzo fim-fig-mat"))
c.append(T(250, yV + 22, "⊖", anchor="middle", cls="fim-fig-esfuerzo"))
# M: −P(L−x) − q(L−x)²/2, dibujado del lado traccionado (arriba)
yM = 322; Mmax = abs(REF["voladizo"]["M_emp_kNm"]); sM = 70 / Mmax
qk = REF["voladizo"]["q_kN_m"]; Lr = REF["voladizo"]["L"]
Mpts = [(x0, yM)]
for i in range(41):
    s = i / 40; xr = s * Lr
    Mv = Pf * (Lr - xr) + qk * (Lr - xr) ** 2 / 2
    Mpts.append((x0 + s * Lp, yM - sM * Mv))
Mpts.append((xL, yM))
c.append(f'<path class="fim-fig-diagrama" d="{path(Mpts, True)}"/>')
c.append(f'<path class="fim-fig-trazo" d="M{x0-10},{yM} H{xL+20}" stroke-width="1.4"/>')
c.append(T(16, yM + 6, "M", cls="fim-fig-esfuerzo fim-fig-mat"))
c.append(T(150, yM - 12, "⊖", anchor="middle", cls="fim-fig-esfuerzo"))
c.append('<g class="fim-fig-tecnica">')
c.append(T(x0 + 8, yV + sV * R + 24, "−(P + qL)", cls="fim-fig-esfuerzo fim-fig-mat fim-fig-halo"))
c.append(T(xL - 4, yV + sV * Pf + 24, "−P", anchor="end", cls="fim-fig-esfuerzo fim-fig-mat fim-fig-halo"))
c.append(T(x0 + 60, yM - 56, "−(PL + qL²/2)", cls="fim-fig-esfuerzo fim-fig-mat fim-fig-halo"))
c.append(T(200, 370, "M del lado traccionado (fibra superior)", anchor="middle", cls="fim-fig-tenue"))
c.append(T(200, 394, "N = 0 en toda la pieza", anchor="middle", cls="fim-fig-tenue"))
c.append('</g>')
bloque("diagramas-voladizo", "0 0 400 405", "Diagramas de cortante y flector del voladizo común",
       "Voladizo empotrado a la izquierda con carga uniforme q en toda su longitud y carga puntual P en el extremo, ambas hacia abajo. Debajo, el diagrama de cortante V, negativo en toda la pieza: vale −(P + qL) en el empotramiento y −P en el extremo, con variación lineal. Más abajo, el diagrama de flector M, negativo: parábola que vale −(PL + qL²/2) en el empotramiento y cero en el extremo; se dibuja hacia arriba, del lado de la fibra superior, que es la traccionada. El axil es nulo.",
       c, "Esfuerzos del problema común, con el convenio de signos del curso. V y M son negativos: el empotramiento tracciona la fibra **superior**, y M se dibuja de ese lado. La forma de cada diagrama está a escala con los datos sintéticos del apartado 3.3; los valores, en la tabla de ese apartado.",
       niveles="tecnica")

# ----------------------------------------------------- fuerza unidad
c = []
def voladizo_mini(y, conq=True, unidad=False):
    out = [f'<rect class="fim-fig-cuerpo" x="70" y="{y}" width="240" height="10"/>',
           f'<use href="#fim-s-empotramiento" class="fim-fig-apoyo" transform="translate(70,{y+5}) scale(0.8)"/>']
    if conq: out.append(dist_load(70, y - 40, 240))
    if unidad:
        out.append(f'<use href="#fim-s-carga-puntual" class="fim-fig-carga" transform="translate(310,{y})"/>')
        out.append(T(320, y - 34, "1", cls="fim-fig-carga fim-fig-mat"))
    else:
        out.append(f'<use href="#fim-s-carga-puntual" class="fim-fig-carga" transform="translate(310,{y})"/>')
        out.append(T(320, y - 34, "P", cls="fim-fig-carga fim-fig-mat"))
    return out
c += voladizo_mini(84)
c.append(T(10, 22, "Sistema real", extra=' font-weight="700"'))
yM = 172; Mpts = [(70, yM)]
for i in range(41):
    s = i / 40; xr = s * Lr; Mv = Pf * (Lr - xr) + qk * (Lr - xr) ** 2 / 2
    Mpts.append((70 + 240 * s, yM - 50 / Mmax * Mv))
Mpts.append((310, yM))
c.append(f'<path class="fim-fig-diagrama" d="{path(Mpts, True)}"/>')
c.append(f'<path class="fim-fig-trazo" d="M60,{yM} H330" stroke-width="1.4"/>')
c.append(T(340, yM + 6, "M(x)", cls="fim-fig-esfuerzo fim-fig-mat"))
c += voladizo_mini(268, conq=False, unidad=True)
c.append(T(10, 214, "Sistema virtual", extra=' font-weight="700"'))
yM = 346
c.append(f'<path class="fim-fig-diagrama" d="M70,{yM} L70,{yM-50} L310,{yM} Z"/>')
c.append(f'<path class="fim-fig-trazo" d="M60,{yM} H330" stroke-width="1.4"/>')
c.append(T(340, yM + 6, "m(x)", cls="fim-fig-esfuerzo fim-fig-mat"))
c.append('<g class="fim-fig-tecnica">')
c.append(T(76, 196, "−(PL + qL²/2)", cls="fim-fig-esfuerzo fim-fig-mat fim-fig-halo", extra=' font-size="18"'))
c.append(T(76, yM + 24, "−L", cls="fim-fig-esfuerzo fim-fig-mat fim-fig-halo"))
c.append(T(200, 396, "δ = ∫ M m ⁄ EI dx", anchor="middle", cls="fim-fig-mat"))
c.append('</g>')
c.append('<g class="fim-fig-solo-conceptual">')
c.append(T(200, 396, "flecha = «producto» de los dos diagramas", anchor="middle", cls="fim-fig-tenue"))
c.append('</g>')
bloque("fuerza-unidad", "0 0 400 406", "Método de la fuerza unidad en el voladizo común",
       "Dos voladizos iguales, empotrados a la izquierda. Arriba, el sistema real, con carga uniforme q y carga P en el extremo, y debajo su diagrama de flectores M(x), parabólico y negativo, dibujado hacia arriba (lado traccionado), con valor −(PL + qL²/2) en el empotramiento. Abajo, el sistema virtual: el mismo voladizo sin cargas reales y con una fuerza unidad hacia abajo en el extremo, y su diagrama m(x), triangular y negativo, con valor −L en el empotramiento. La flecha del extremo es la integral a lo largo de la pieza del producto M m dividido por EI.",
       c, "Fuerza unidad: el sistema virtual tiene **la misma estructura** y una fuerza unidad en el punto y la dirección del desplazamiento buscado. Como $M$ y $m$ tienen el mismo signo en toda la pieza, el integrando es positivo y la flecha sale hacia abajo, como la fuerza unidad.",
       niveles="tecnica")

# ----------------------------------------------------------- celosía
c = []
al = math.radians(REF["celosia"]["alpha_deg"])
Lb_px = 150
Ax, Ay = 200 - Lb_px * math.cos(al), 220
Bx, By = 200 + Lb_px * math.cos(al), 220
Cx, Cy = 200, 220 - Lb_px * math.sin(al)
for (a, b) in (((Ax, Ay), (Cx, Cy)), ((Bx, By), (Cx, Cy))):
    c.append(f'<path class="fim-fig-trazo" d="M{f(a[0])},{f(a[1])} L{f(b[0])},{f(b[1])}" stroke-width="6"/>')
for p in ((Ax, Ay), (Bx, By), (Cx, Cy)):
    c.append(f'<circle class="fim-fig-cuerpo" cx="{f(p[0])}" cy="{f(p[1])}" r="5"/>')
c.append(f'<use href="#fim-s-articulacion" class="fim-fig-apoyo" transform="translate({f(Ax)},{f(Ay)})"/>')
c.append(f'<use href="#fim-s-articulacion" class="fim-fig-apoyo" transform="translate({f(Bx)},{f(By)})"/>')
c.append(f'<use href="#fim-s-carga-puntual" class="fim-fig-carga" transform="translate({f(Cx)},{f(Cy-6)})"/>')
c.append(T(Cx + 10, Cy - 40, "P", cls="fim-fig-carga fim-fig-mat"))
c.append(T(110, 150, "①", anchor="middle"))
c.append(T(290, 150, "②", anchor="middle"))
c.append(f'<path class="fim-fig-guia" d="M{f(Ax)},{f(Ay)} H{f(Ax+80)}"/>')
r = 55
c.append(f'<path class="fim-fig-trazo" d="M{f(Ax+r)},{f(Ay)} A{r},{r} 0 0 0 {f(Ax+r*math.cos(al))},{f(Ay-r*math.sin(al))}" stroke-width="1.6"/>')
c.append(T(Ax + r + 6, Ay - 10, "α", cls="fim-fig-mat fim-fig-halo"))
c.append('<g class="fim-fig-tecnica">')
c.append(T(200, 302, "N = −P ⁄ (2 sen α)", anchor="middle", cls="fim-fig-esfuerzo fim-fig-mat"))
c.append(T(200, 330, "n = −1 ⁄ (2 sen α)", anchor="middle", cls="fim-fig-esfuerzo fim-fig-mat"))
c.append(T((Bx + Cx) / 2 + 14, (By + Cy) / 2 - 8, "L", cls="fim-fig-cota fim-fig-mat fim-fig-halo"))
c.append(T(200, 272, "δ = Σ N n L ⁄ EA", anchor="middle", cls="fim-fig-mat"))
c.append('</g>')
c.append('<g class="fim-fig-solo-conceptual">')
c.append(T(200, 272, "las dos barras se comprimen", anchor="middle", cls="fim-fig-tenue"))
c.append('</g>')
bloque("celosia", "0 0 400 342", "Celosía simétrica de dos barras con carga en el vértice",
       "Dos barras iguales de longitud L, inclinadas un ángulo α sobre la horizontal, articuladas en dos apoyos fijos a la misma altura y unidas en el vértice superior, donde actúa una carga P hacia abajo. Por simetría, las dos barras soportan el mismo axil N = −P/(2 sen α), de compresión; con una fuerza unidad en el vértice, n = −1/(2 sen α). La flecha del vértice es la suma, en las dos barras, de N n L dividido por EA.",
       c, "Celosía sintética del problema resuelto 1. En una barra articulada solo hay axil, y la integral de la fuerza unidad se convierte en una suma sobre las barras.",
       niveles="tecnica")

# ---------------------------------------------------------- Castigliano
c = []
# panel izquierdo: P–δ lineal (0..190)
c.append('<path class="fim-fig-eje" d="M30,230 H185" marker-end="url(#fim-m-eje)"/>')
c.append('<path class="fim-fig-eje" d="M30,230 V40" marker-end="url(#fim-m-eje)"/>')
c.append(T(176, 254, "δ", cls="fim-fig-eje fim-fig-mat"))
c.append(T(40, 46, "P", cls="fim-fig-eje fim-fig-mat"))
c.append('<path class="fim-fig-diagrama" d="M30,230 L150,90 L150,230 Z"/>')
c.append('<path class="fim-fig-trazo" d="M30,230 L165,72"/>')
c.append(T(112, 205, "U", anchor="middle", cls="fim-fig-esfuerzo fim-fig-mat fim-fig-halo"))
# panel derecho: U(P) parábola
c.append('<path class="fim-fig-eje" d="M225,230 H385" marker-end="url(#fim-m-eje)"/>')
c.append('<path class="fim-fig-eje" d="M225,230 V40" marker-end="url(#fim-m-eje)"/>')
c.append(T(374, 254, "P", cls="fim-fig-eje fim-fig-mat"))
c.append(T(235, 46, "U", cls="fim-fig-eje fim-fig-mat"))
par = [(225 + 150 * s, 230 - 170 * s * s) for s in [i / 40 for i in range(41)]]
c.append(f'<path class="fim-fig-trazo" d="{path(par)}"/>')
s0 = 0.65; px, py = 225 + 150 * s0, 230 - 170 * s0 * s0
sl = 2 * 170 * s0 / 150
c.append(f'<path class="fim-fig-esfuerzo" d="M{f(px-60)},{f(py+60*sl)} L{f(px+55)},{f(py-55*sl)}"/>')
c.append(f'<circle class="fim-fig-punto" cx="{f(px)}" cy="{f(py)}" r="4"/>')
c.append('<g class="fim-fig-tecnica">')
c.append(T(70, 290, "U = ½ P δ", cls="fim-fig-mat"))
c.append(T(250, 290, "δ = ∂U ⁄ ∂P", cls="fim-fig-mat"))
c.append(T(396, py + 40, "pendiente δ", anchor="end", cls="fim-fig-esfuerzo fim-fig-halo", extra=' font-size="18"'))
c.append('</g>')
c.append('<g class="fim-fig-solo-conceptual">')
c.append(T(40, 290, "energía = área", cls="fim-fig-tenue"))
c.append(T(240, 290, "flecha = pendiente", cls="fim-fig-tenue"))
c.append('</g>')
bloque("castigliano", "0 0 400 300", "Energía de deformación y teorema de Castigliano",
       "Dos gráficas. A la izquierda, la recta carga–desplazamiento P frente a δ de una estructura elástica lineal con una sola carga; el triángulo sombreado bajo la recta es la energía de deformación U = ½ P δ. A la derecha, la energía U como función de la carga P, una parábola que pasa por el origen; en un punto se dibuja su tangente, cuya pendiente es el desplazamiento δ = ∂U/∂P en el punto y la dirección de la carga.",
       c, "Izquierda: con una sola carga y comportamiento lineal, el trabajo de la carga, que crece desde cero, es el área del triángulo, $U = \\tfrac12 P\\delta$. Derecha: $U(P)$ es cuadrática y su pendiente es el desplazamiento conjugado (teorema de Castigliano).",
       niveles="tecnica")

# ---------------------------------------------------------- biapoyada
c = []
x0, xL, y0 = 60, 340, 110
c.append(dist_load(60, 56, 280))
c.append(f'<rect class="fim-fig-cuerpo" x="{x0}" y="{y0-6}" width="{xL-x0}" height="12"/>')
c.append(f'<use href="#fim-s-articulacion" class="fim-fig-apoyo" transform="translate({x0},{y0+6})"/>')
c.append(f'<use href="#fim-s-deslizante" class="fim-fig-apoyo" transform="translate({xL},{y0+6})"/>')
amp = 34
def vb(s): return 16 / 5 * (s - 2 * s ** 3 + s ** 4)   # normalizada a 1 en el centro
defo = [(x0 + (xL - x0) * s, y0 + amp * vb(s)) for s in [i / 40 for i in range(41)]]
c.append(f'<path class="fim-fig-deformada" d="{path(defo)}"/>')
c.append(T(196, 48, "q", cls="fim-fig-carga fim-fig-mat"))
c.append('<g class="fim-fig-tecnica">')
c.append(f'<path class="fim-fig-desplazamiento" d="M224,{y0} V{y0+amp}" marker-end="url(#fim-m-desplazamiento)"/>')
c.append(T(232, y0 + 32, "δ", cls="fim-fig-desplazamiento fim-fig-mat fim-fig-halo"))
c.append(f'<path class="fim-fig-carga" d="M200,{y0+60} V{y0+100}" marker-end="url(#fim-m-carga)" stroke-dasharray="6 4"/>')
c.append(T(186, y0 + 92, "1", anchor="end", cls="fim-fig-carga fim-fig-mat"))
c.append(f'<path class="fim-fig-cota" d="M{x0},{y0+128} H{xL}" marker-start="url(#fim-m-cota)" marker-end="url(#fim-m-cota)"/>')
c.append(T(200, y0 + 122, "L", anchor="middle", cls="fim-fig-cota fim-fig-mat fim-fig-halo"))
c.append('</g>')
bloque("biapoyada", "0 0 400 250", "Viga biapoyada con carga uniforme",
       "Viga de longitud L sobre una articulación a la izquierda y un apoyo deslizante a la derecha, con carga uniforme q hacia abajo en toda la luz. En discontinuo, la deformada simétrica, con la flecha máxima δ en el centro. En trazo discontinuo de carga, la fuerza unidad virtual aplicada en el centro, hacia abajo.",
       c, "Viga biapoyada de B-10. Para la flecha central con la fuerza unidad, el diagrama virtual $m(x)$ es un triángulo con su máximo $L/4$ en el centro; la integral se parte en dos tramos.",
       niveles="tecnica")

# ---------------------------------------------------------- E02 brazo
c = []
ox, oy = 80, 252
alpha = math.radians(REF["brazo_sin"]["alpha_deg"])
Lpx = 250
ca, sa = math.cos(alpha), math.sin(alpha)
def en(sx, dn=0.0):
    """punto a la fracción sx del brazo, desplazado dn (px) según −ȳ (abajo-derecha)"""
    return (ox + Lpx * sx * ca + dn * sa, oy - Lpx * sx * sa + dn * ca)
tip = en(1); mid = en(0.5)
c.append(f'<path class="fim-fig-trazo" d="M{f(ox)},{f(oy)} L{f(tip[0])},{f(tip[1])}" stroke-width="9"/>')
c.append(f'<circle class="fim-fig-cuerpo" cx="{ox}" cy="{oy}" r="16"/>')
c.append(f'<use href="#fim-s-hacia-lector" class="fim-fig-eje" transform="translate({ox},{oy})"/>')
for k in range(9):
    px, py = en(0.1 + 0.1 * k)
    if k in (4, 9): continue
    c.append(f'<path class="fim-fig-carga" d="M{f(px)},{f(py-30)} V{f(py-9)}" marker-end="url(#fim-m-carga)" stroke-width="1.8"/>')
for p, lab in ((mid, "1"), (tip, "2")):
    c.append(f'<path class="fim-fig-carga" d="M{f(p[0])},{f(p[1]-74)} V{f(p[1]-8)}" marker-end="url(#fim-m-carga)"/>')
    c.append(T(p[0] + 8, p[1] - 58, sub("P", lab), cls="fim-fig-carga fim-fig-mat"))
defo = [en(i / 30, 34 * (i / 30) ** 2 * (3 - i / 30) / 2) for i in range(31)]
c.append(f'<path class="fim-fig-deformada" d="{path(defo)}"/>')
c.append(f'<path class="fim-fig-guia" d="M{ox},{oy} H{ox+190}"/>')
r = 120
c.append(f'<path class="fim-fig-trazo" d="M{ox+r},{oy} A{r},{r} 0 0 0 {f(ox+r*ca)},{f(oy-r*sa)}" stroke-width="1.6"/>')
c.append(T(ox + r + 6, oy - 14, "β", cls="fim-fig-mat fim-fig-halo"))
c.append('<g class="fim-fig-tecnica">')
c.append('<use href="#fim-s-ejes-2d" class="fim-fig-eje" transform="translate(40,342) scale(0.8)"/>')
c.append('<use href="#fim-s-ejes-seccion" class="fim-fig-eje" transform="translate(372,342) scale(0.8)"/>')
lx, ly = en(0.3)
lx, ly = lx - 44 * sa, ly - 44 * ca
c.append(f'<use href="#fim-s-ejes-locales" class="fim-fig-eje" transform="translate({f(lx)},{f(ly)}) rotate({f(-math.degrees(alpha))}) scale(0.7)"/>')
xb = (lx + 46 * ca, ly - 46 * sa); yb = (lx - 46 * sa, ly - 46 * ca)
c.append(T(xb[0] + 4, xb[1] + 20, "x̄", cls="fim-fig-eje fim-fig-mat fim-fig-halo"))
c.append(T(yb[0] - 20, yb[1] + 4, "ȳ", cls="fim-fig-eje fim-fig-mat fim-fig-halo"))
c.append(T(ox + 22, oy + 30, sub("O", "g"), cls="fim-fig-mat fim-fig-halo"))
qx, qy = en(0.8)
c.append(T(qx - 34, qy - 32, "q", cls="fim-fig-carga fim-fig-mat fim-fig-halo"))
c.append(T(tip[0] - 10, tip[1] + 64, "δ", cls="fim-fig-desplazamiento fim-fig-mat fim-fig-halo"))
c.append(T(200, 30, "β = α + θ (brazo derecho)", anchor="middle", cls="fim-fig-mat"))
c.append('</g>')
c.append('<g class="fim-fig-solo-conceptual">')
c.append(T(200, 30, "solo flecta la componente", anchor="middle", cls="fim-fig-tenue"))
c.append(T(200, 52, "del peso normal al brazo", anchor="middle", cls="fim-fig-tenue"))
c.append('</g>')
bloque("e02-brazo", "0 0 400 360", "Modelo E02: brazo aislado en voladizo inclinado",
       "Sección transversal del colector. A la izquierda, el eje de seguimiento O_g, perpendicular al dibujo y hacia el lector, en el tubo de torsión. De él sale hacia la derecha y hacia arriba el brazo, una barra de longitud L inclinada un ángulo β sobre la horizontal, empotrada en el tubo. Actúan el peso propio q, repartido a lo largo del brazo y vertical hacia abajo, y dos pesos de espejo verticales, P₁ en el centro y P₂ en el extremo. En discontinuo, la deformada exagerada, perpendicular al brazo, con la flecha δ en el extremo. Ejes locales x̄ a lo largo del brazo, alejándose del eje, e ȳ girado 90° antihorario. Abajo, los ejes computacionales 2D (X₂D a la derecha, Y₂D hacia arriba, φ antihorario) y los globales de la sección (y hacia arriba, z hacia la izquierda, x hacia el lector). Para el brazo derecho, β = α + θ.",
       c, "Modelo E02 del ejercicio vertebrador: empotramiento en el tubo de torsión (HIP), Euler–Bernoulli, peso propio y pesos de espejo verticales. Solo la componente de la gravedad **normal** al brazo, proporcional a $\\cos\\beta$, lo flecta; la componente axial, proporcional a $\\sin\\beta$, lo comprime si $\\beta > 0$ y lo tracciona si $\\beta < 0$. Los ejes son los del curso: el brazo se orienta alejándose del eje de seguimiento.",
       niveles="tecnica")

# ---------------------------------------------------------- E00 centros
c = []
e = REF["e00"]; W, fo, hp = e["W"], e["f"], e["h_p"]; cg = REF["cdg"]
esc = 250 / W; vx, vy = 150, 270
par = [(vx + esc * (-W / 2 + i * W / 60), vy - esc * ((-W / 2 + i * W / 60) ** 2 / (4 * fo))) for i in range(61)]
c.append(f'<path class="fim-fig-trazo" d="{path(par)}" stroke-width="4"/>')
c.append(f'<path class="fim-fig-guia" d="M{f(vx-esc*W/2)},{f(vy-esc*hp)} H{f(vx+esc*W/2)}"/>')
c.append(f'<path class="fim-fig-eje" d="M{vx},{vy+40} V{f(vy-esc*fo-34)}" marker-end="url(#fim-m-eje)"/>')
c.append(T(vx + 8, vy - esc * fo - 30, "η", cls="fim-fig-eje fim-fig-mat"))
yF = vy - esc * fo
c.append(f'<circle class="fim-fig-cuerpo" cx="{vx}" cy="{f(yF)}" r="6"/>')
c.append(T(vx + 12, yF + 6, "F"))
yt = vy - esc * cg["eta_t"]
c.append(f'<circle class="fim-fig-cuerpo" cx="{vx}" cy="{f(yt)}" r="9"/>')
c.append(T(vx - 12, vy - 8, "V", anchor="end"))
# detalle ampliado del eje óptico (×5)
e0, e1 = -0.40, 0.90; Y0, Y1 = 330, 70
def Y(eta): return Y0 + (eta - e0) * (Y1 - Y0) / (e1 - e0)
xd = 330
c.append(f'<path class="fim-fig-trazo" d="M{xd},{Y0} V{Y1}" stroke-width="1.6"/>')
for t in (-0.25, 0.0, 0.25, 0.5, 0.75):
    c.append(f'<path class="fim-fig-trazo" d="M{xd-5},{f(Y(t))} H{xd+5}" stroke-width="1.4"/>')
    c.append(T(xd + 10, Y(t) + 6, f"{t:.2f}".replace(".", ",").replace("-", "−"), extra=' font-size="14"'))
c.append(f'<path class="fim-fig-guia" d="M{vx+10},{f(vy)} L{xd-8},{f(Y(0))} M{vx+10},{f(yt)} L{xd-8},{f(Y(cg["eta_t"]))}"/>')
c.append(T(xd, Y1 - 12, "detalle (m)", anchor="middle", extra=' font-size="14"'))
def marca(eta, lab, forma):
    y = Y(eta); o = []
    if forma == "circulo": o.append(f'<circle class="fim-fig-punto" cx="{xd}" cy="{f(y)}" r="5.5"/>')
    elif forma == "rombo": o.append(f'<path class="fim-fig-cuerpo" d="M{xd},{f(y-7)} L{xd+7},{f(y)} L{xd},{f(y+7)} L{xd-7},{f(y)} Z"/>')
    elif forma == "anillo": o.append(f'<circle class="fim-fig-cuerpo" cx="{xd}" cy="{f(y)}" r="7"/>')
    else: o.append(f'<rect class="fim-fig-cuerpo" x="{xd-5.5}" y="{f(y-5.5)}" width="11" height="11"/>')
    o.append(T(xd - 14, y + 7, lab, anchor="end", cls="fim-fig-mat fim-fig-halo"))
    return o
c += marca(e["eta_area"], sub("C", "A"), "cuadrado")
c += marca(e["eta_arco"], sub("C", "s"), "circulo")
c += marca(cg["eta_G"], "G", "rombo")
c += marca(cg["eta_t"], "eje", "anillo")
c.append('<g class="fim-fig-tecnica">')
c.append(f'<path class="fim-fig-cota" d="M{f(vx-esc*W/2-10)},{vy} V{f(vy-esc*hp)}" marker-start="url(#fim-m-cota)" marker-end="url(#fim-m-cota)"/>')
c.append(T(vx - esc * W / 2 - 2, vy - esc * hp / 2 + 8, sub("h", "p"), cls="fim-fig-cota fim-fig-mat fim-fig-halo"))
c.append(f'<path class="fim-fig-guia" d="M{f(vx-esc*W/2-16)},{vy} H{vx}"/>')
c.append(f'<path class="fim-fig-cota" d="M{f(vx-esc*W/2)},{vy+60} H{f(vx+esc*W/2)}" marker-start="url(#fim-m-cota)" marker-end="url(#fim-m-cota)"/>')
c.append(T(vx + 60, vy + 54, "W", anchor="middle", cls="fim-fig-cota fim-fig-mat fim-fig-halo"))
c.append(f'<path class="fim-fig-cota" d="M{vx-26},{vy} V{f(yF)}" marker-start="url(#fim-m-cota)" marker-end="url(#fim-m-cota)"/>')
c.append(T(vx - 32, (vy + yF) / 2, "f", anchor="end", cls="fim-fig-cota fim-fig-mat fim-fig-halo"))
c.append('</g>')
c.append('<g class="fim-fig-solo-conceptual">')
c.append(T(xd - 30, Y(e["eta_arco"]) + 32, "espejo", anchor="end", cls="fim-fig-tenue", extra=' font-size="15"'))
c.append('</g>')
bloque("e00-centros", "0 0 400 345", "Centroide del arco, centroide de la superficie y centro de gravedad",
       "A la izquierda, la sección del reflector parabólico a escala, con el vértice V abajo, el eje óptico η vertical, el receptor en el foco F a la distancia f del vértice, la apertura W y la profundidad h_p, y el tubo de torsión detrás del vértice. A la derecha, un detalle ampliado del eje óptico, graduado en metros entre −0,25 y 0,75, con cuatro puntos: el tubo de torsión, por cuyo centro pasa el eje de seguimiento, por debajo de cero; G, centro de gravedad del ejemplo con masas ficticias, poco por encima de cero; C_s, centroide de la línea parabólica del espejo; y C_A, centroide de la superficie entre la parábola y la cuerda, el más alto.",
       c, "Tres «centros» distintos sobre el eje óptico, con la geometría DOC-OP de LS-3/EuroTrough a escala y un detalle ampliado a la derecha: el centroide de la **línea** del espejo ($C_s$), el de la **superficie** de la apertura ($C_A$, a $3h_p/5$) y el **centro de gravedad** $G$ de un conjunto con masas relativas ficticias (SIN) y el tubo de torsión, por cuyo centro pasa el eje de seguimiento, en una posición ilustrativa detrás del vértice ($e_g < 0$, HIP). El par gravitatorio depende de la distancia de $G$ al eje del tubo.",
       niveles="tecnica")

# ---------------------------------------------------------- Galileo
c = []
c.append('<use href="#fim-s-empotramiento" class="fim-fig-apoyo" transform="translate(40,90) scale(1.4)"/>')
c.append('<rect class="fim-fig-cuerpo" x="40" y="70" width="200" height="40"/>')
c.append('<path class="fim-fig-trazo" d="M226,110 V150"/>')
c.append('<rect class="fim-fig-cuerpo" x="212" y="150" width="28" height="30"/>')
c.append(T(250, 172, "peso", cls="fim-fig-carga"))
c.append(f'<circle class="fim-fig-punto" cx="40" cy="110" r="5"/>')
c.append(T(16, 140, "B"))
# secciones: Galileo (uniforme) y Euler–Bernoulli (lineal)
c.append(T(300, 40, "Sección", anchor="middle", extra=' font-weight="700"'))
c.append('<path class="fim-fig-trazo" d="M290,70 V110" stroke-width="3"/>')
c.append('<path class="fim-fig-diagrama" d="M290,70 H340 V110 H290 Z"/>')
c.append(T(345, 96, "(a)"))
c.append('<path class="fim-fig-trazo" d="M290,160 V200" stroke-width="3"/>')
c.append('<path class="fim-fig-diagrama" d="M290,160 L340,160 L240,200 L290,200 Z"/>')
c.append(T(345, 186, "(b)"))
c.append('<g class="fim-fig-tecnica">')
c.append(T(20, 230, "(a) tracción uniforme, giro en B: M = σ b h² ⁄ 2", extra=' font-size="15"'))
c.append(T(20, 252, "(b) lineal, fibra neutra centrada: M = σ b h² ⁄ 6", extra=' font-size="15"'))
c.append('</g>')
bloque("galileo", "0 0 400 262", "El voladizo: modelo de rotura sin fibra neutra frente a la teoría lineal",
       "Esquema propio. Una viga de sección rectangular empotrada en un muro, con un peso colgado del extremo. B es el borde inferior de la sección del empotramiento. A la derecha, dos distribuciones de tensión normal en la sección del empotramiento: (a) tracción uniforme en todo el canto, con la sección girando alrededor del borde inferior B; (b) distribución lineal con fibra neutra en el centro, tracción arriba y compresión abajo. Con la misma tensión máxima, el momento resistente vale σbh²/2 en (a) y σbh²/6 en (b).",
       c, "Esquema propio (no reproduce la lámina de los *Discorsi*). (a) Hipótesis sin fibra neutra que la historiografía suele atribuir a Galileo (pendiente de contrastar con el original, H-01); (b) teoría elástica lineal (apartado 3.3). Con la misma tensión máxima, (a) da un momento tres veces mayor: la relación de escala que buscaba Galileo ($M \\propto b h^2$) se conserva, el coeficiente no.",
       niveles="tecnica")

# ---------------------------------------------------------- elegir método
c = []
def caja(x, y, w, h, txt, cls="fim-fig-cuerpo"):
    o = [f'<rect class="{cls}" x="{x}" y="{y}" width="{w}" height="{h}" rx="8"/>']
    lineas = txt.split("|")
    for i, l in enumerate(lineas):
        o.append(T(x + w / 2, y + h / 2 + 6 + (i - (len(lineas) - 1) / 2) * 20, l, anchor="middle", extra=' font-size="16"'))
    return o
c += caja(110, 10, 180, 44, "¿Qué necesito?")
c += caja(4, 100, 124, 66, "toda la|deformada v(x)")
c += caja(138, 100, 124, 66, "un movimiento|en un punto")
c += caja(272, 100, 124, 66, "muchas barras|o nudos")
c += caja(4, 220, 124, 66, "elástica|EI v″ = M")
c += caja(138, 220, 124, 66, "fuerza unidad|o Castigliano")
c += caja(272, 220, 124, 66, "rigidez|(F04)")
for x1, x2 in ((150, 66), (200, 200), (250, 334)):
    c.append(f'<path class="fim-fig-trazo" d="M{x1},56 L{x2},96" marker-end="url(#fim-m-trazo)"/>')
for x in (66, 200, 334):
    c.append(f'<path class="fim-fig-trazo" d="M{x},168 V216" marker-end="url(#fim-m-trazo)"/>')
c.append('<g class="fim-fig-tecnica">')
c.append(T(200, 316, "hiperestática: compatibilidad (F03)", anchor="middle", cls="fim-fig-tenue"))
c.append(T(200, 340, "los cuatro dan la misma flecha", anchor="middle", cls="fim-fig-tenue"))
c.append('</g>')
bloque("metodos", "0 0 400 350", "Cuándo usar cada método",
       "Diagrama de decisión. Arriba, «¿Qué necesito?». Tres ramas: si se necesita toda la deformada v(x), la elástica, EI v″ = M; si se necesita un movimiento en un punto, la fuerza unidad o Castigliano; si hay muchas barras o nudos, el método de rigidez de F04. Debajo, dos notas: si la estructura es hiperestática, hace falta la compatibilidad de F03; los cuatro métodos dan la misma flecha.",
       c, "Guía para elegir método. No es una regla rígida: en el problema común del apartado 3.7 los cuatro métodos dan la misma flecha, y conviene saber hacerlo con al menos dos para **verificar**.",
       niveles="tecnica")
# ======================== figuras añadidas (máxima densidad gráfica) =====
def flecha(x1, y1, x2, y2, cls="fim-fig-trazo", extra=""):
    fam = cls.split()[0].replace("fim-fig-", "")
    return f'<path class="{cls}" d="M{f(x1)},{f(y1)} L{f(x2)},{f(y2)}" marker-end="url(#fim-m-{fam})"{extra}/>'

# ---------------------------------------------------- 3.0 tensión y esfuerzo
c = []
yt, yb, ym = 80, 160, 120          # canto de 80 unidades, fibra neutra en 120
c.append(f'<rect class="fim-fig-cuerpo" x="20" y="{yt}" width="150" height="{yb-yt}"/>')
c.append(f'<path class="fim-fig-guia" d="M14,{ym} H176"/>')
c.append(f'<use href="#fim-s-momento" class="fim-fig-esfuerzo" transform="translate(196,{ym}) scale(0.9)"/>')
c.append(T(180, 94, "M", cls="fim-fig-esfuerzo fim-fig-mat fim-fig-halo"))
x0 = 268
c.append(f'<path class="fim-fig-trazo" d="M{x0},{yt-6} V{yb+6}" stroke-width="3"/>')
c.append(f'<path class="fim-fig-diagrama" d="M{x0},{yt} L{x0-56},{yt} L{x0+56},{yb} L{x0},{yb} Z"/>')
for k in range(1, 8):
    y = yt + k * (yb - yt) / 8
    lon = 56 * (y - ym) / (yb - ym)
    if abs(lon) < 6: continue
    c.append(flecha(x0, y, x0 + lon, y, "fim-fig-esfuerzo", ' stroke-width="1.8"'))
c.append(f'<path class="fim-fig-guia" d="M{x0-70},{ym} H{x0+20}"/>')
c.append(T(x0 - 60, yt - 12, "compresión", extra=' font-size="18"'))
c.append(T(x0 + 60, yb + 26, "tracción", anchor="end", extra=' font-size="18"'))
c.append('<g class="fim-fig-tecnica">')
c.append(T(396, ym - 8, "fibra neutra", anchor="end", cls="fim-fig-tenue", extra=' font-size="18"'))
c.append(flecha(8, ym, 8, yt - 20, "fim-fig-eje"))
c.append(T(14, yt - 8, "ȳ", cls="fim-fig-eje fim-fig-mat"))
c.append(T(200, 226, "σ = −M ȳ ⁄ I", anchor="middle", cls="fim-fig-mat"))
c.append(T(200, 254, "M = −∫ σ ȳ dA", anchor="middle", cls="fim-fig-mat"))
c.append('</g>')
c.append('<g class="fim-fig-solo-conceptual">')
c.append(T(200, 226, "muchas tensiones σ en la sección…", anchor="middle", cls="fim-fig-tenue"))
c.append(T(200, 254, "…una sola resultante: el flector M", anchor="middle", cls="fim-fig-tenue"))
c.append('</g>')
bloque("tension-esfuerzo", "0 0 400 266", "De las tensiones al esfuerzo: flexión en una sección",
       "A la izquierda, un tramo de viga cortado por una sección, con el flector positivo M antihorario sobre la cara de normal +x̄ y la fibra neutra discontinua a media altura. A la derecha, la distribución de la tensión normal en esa cara: lineal, de compresión por encima de la fibra neutra y de tracción por debajo, con flechas proporcionales al valor de σ. Abajo, σ = −M ȳ/I y M = −∫σ ȳ dA: el flector es la resultante en momento de las tensiones.",
       c, "Tensión frente a esfuerzo. Con M positivo se tracciona la fibra inferior: $\\sigma = -M\\bar y/I$ es lineal en el canto y nula en la fibra neutra. El esfuerzo $M$ es la resultante de todas esas tensiones; el modelo de viga trabaja con él y no con cada $\\sigma$.",
       niveles="tecnica")

# ------------------------------------------- 3.6 Castigliano con carga ficticia
c = []
x0, xL, y0 = 60, 340, 86
c.append(dist_load(60, 32, 280))
c.append(f'<rect class="fim-fig-cuerpo" x="{x0}" y="{y0-6}" width="{xL-x0}" height="12"/>')
c.append(f'<use href="#fim-s-articulacion" class="fim-fig-apoyo" transform="translate({x0},{y0+6})"/>')
c.append(f'<use href="#fim-s-deslizante" class="fim-fig-apoyo" transform="translate({xL},{y0+6})"/>')
c.append(T(196, 24, "q", cls="fim-fig-carga fim-fig-mat"))
c.append(flecha(200, y0 + 22, 200, y0 + 64, "fim-fig-carga", ' stroke-dasharray="6 4"'))
c.append(T(212, y0 + 54, "F → 0", cls="fim-fig-carga fim-fig-mat fim-fig-halo"))
# gráfica U(F) = U0 + δ F + k F²/2, con el vértice en F < 0
gx0, gy0, gw, gh = 70, 300, 300, 140      # origen de F en gx0 + gw/2
fx = lambda F: gx0 + gw / 2 + F * 120
uy = lambda U: gy0 - U * 120
U0, dlt, kk = 0.35, 0.45, 0.9
c.append(flecha(gx0, gy0, gx0 + gw + 10, gy0, "fim-fig-eje"))
c.append(flecha(fx(0), gy0 + 6, fx(0), gy0 - gh, "fim-fig-eje"))
c.append(T(gx0 + gw + 4, gy0 + 24, "F", anchor="end", cls="fim-fig-eje fim-fig-mat"))
c.append(T(fx(0) + 8, gy0 - gh + 14, "U", cls="fim-fig-eje fim-fig-mat"))
pts = [(fx(F), uy(U0 + dlt * F + kk * F * F / 2)) for F in [-1.0 + i * 0.05 for i in range(41)]]
pts = [p for p in pts if gy0 - gh <= p[1] <= gy0 and gx0 <= p[0] <= gx0 + gw]
c.append(f'<path class="fim-fig-trazo" d="{path(pts)}"/>')
c.append(f'<path class="fim-fig-esfuerzo" d="M{f(fx(-0.45))},{f(uy(U0 - dlt*0.45))} L{f(fx(0.55))},{f(uy(U0 + dlt*0.55))}"/>')
c.append(f'<circle class="fim-fig-punto" cx="{f(fx(0))}" cy="{f(uy(U0))}" r="4.5"/>')
c.append('<g class="fim-fig-tecnica">')
c.append(T(fx(0.08), uy(U0) + 30, "pendiente en F = 0: δ", cls="fim-fig-esfuerzo fim-fig-halo", extra=' font-size="18"'))
c.append(T(200, gy0 + 30, "δ = ∂U ⁄ ∂F |F = 0", anchor="middle", cls="fim-fig-mat"))
c.append('</g>')
c.append('<g class="fim-fig-solo-conceptual">')
c.append(T(200, gy0 + 30, "la flecha es la pendiente de U en F = 0", anchor="middle", cls="fim-fig-tenue"))
c.append('</g>')
bloque("castigliano-ficticia", "0 0 400 340", "Castigliano con una carga ficticia",
       "Arriba, una viga biapoyada con carga uniforme q y, en el centro, una carga ficticia F hacia abajo, dibujada en discontinuo, que se hará tender a cero. Abajo, la gráfica de la energía de deformación U frente a F: una parábola que corta el eje de U en F = 0 con pendiente positiva; la recta tangente en ese punto tiene pendiente igual a la flecha del centro, δ = ∂U/∂F evaluada en F = 0.",
       c, "Carga ficticia: para la flecha en un punto sin carga se añade $F$, se escribe $U(F)$, se deriva y se hace $F = 0$. La pendiente de $U(F)$ en $F = 0$ no es nula porque $q$ ya flecta la viga; el vértice de la parábola está en $F < 0$. Esquema cualitativo: los valores de la viga están en el problema resuelto 2.",
       niveles="tecnica")

# ------------------------------------------------ 6.1 especificación
c = []
def caja2(x, y, w, h, titulo, lineas, cls="fim-fig-cuerpo", extra=""):
    o = [f'<rect class="{cls}" x="{x}" y="{y}" width="{w}" height="{h}" rx="8"{extra}/>',
         T(x + 12, y + 24, titulo, extra=' font-weight="700"')]
    for i, l in enumerate(lineas):
        o.append(T(x + 12, y + 48 + 22 * i, l, extra=' font-size="18"'))
    return o
c += caja2(10, 8, 380, 76, "Entradas (SI)", ["L, a_k [m] · E [Pa] · I [m⁴]", "q [N/m] · P_k [N] · β [rad]"])
c.append(flecha(200, 86, 200, 112))
c += caja2(10, 116, 380, 76, "brazo(β)", ["gravedad (0, −g); x̄ alejándose del eje", "signos y ejes del curso"])
c.append(flecha(200, 194, 200, 220))
c += caja2(10, 224, 380, 76, "Salidas", ["δ [m] hacia −ȳ · φ [rad] horario", "M, V [N·m, N] · N [N] en el empotramiento"])
c.append(flecha(200, 302, 200, 328))
c += caja2(10, 332, 380, 76, "Verificación independiente", ["elástica = fuerza unidad = rigidez", "q = 0 → B-22 · β = 90° → sin flexión"], extra=' stroke-dasharray="6 4"')
bloque("especificacion", "0 0 400 416", "Especificación de la función del brazo",
       "Cuatro cajas encadenadas de arriba abajo. Entradas en unidades SI: longitudes y posiciones de las cargas en metros, módulo E en pascales, inercia en metros a la cuarta, peso propio en newtons por metro, pesos de espejo en newtons y ángulo β en radianes. Función brazo de β, con la gravedad (0, −g), el eje x̄ alejándose del eje de seguimiento y los convenios de signos y de ejes del curso. Salidas: flecha en metros hacia −ȳ, giro horario en radianes y M, V y N en el empotramiento. Verificación independiente, con borde discontinuo: la elástica, la fuerza unidad y la rigidez deben coincidir; con q = 0 se recupera B-22, y con β = 90° no hay flexión.",
       c, "Especificación antes del código: unidades, convenios y resultados esperados. La última caja no la escribe la función: son los **tests** que la contrastan con referencias independientes.")

# ------------------------------------------------ 6.2 modelo de un elemento
c = []
xa, xb, yy = 80, 320, 170
c.append(f'<rect class="fim-fig-cuerpo" x="{xa}" y="{yy-6}" width="{xb-xa}" height="12"/>')
c.append(f'<use href="#fim-s-empotramiento" class="fim-fig-apoyo" transform="translate({xa},{yy})"/>')
for x, n in ((xa, "1"), (xb, "2")):
    c.append(f'<circle class="fim-fig-cuerpo" cx="{x}" cy="{yy}" r="6"/>')
    c.append(T(x, yy + 44, n, anchor="middle", extra=' font-weight="700"'))
# cargas nodales equivalentes en el nudo 2 (las del nudo 1 las absorbe el empotramiento)
c.append(flecha(xb, yy - 92, xb, yy - 10, "fim-fig-carga"))
c.append(T(xb - 10, yy - 70, "qL⁄2 + P", anchor="end", cls="fim-fig-carga fim-fig-mat fim-fig-halo"))
c.append(f'<use href="#fim-s-momento" class="fim-fig-carga" transform="translate({xb},{yy}) scale(1.1)"/>')
c.append(T(xb - 28, yy + 32, "qL²⁄12", anchor="end", cls="fim-fig-carga fim-fig-mat fim-fig-halo"))
c.append(flecha(xa, yy - 92, xa, yy - 10, "fim-fig-carga", ' stroke-dasharray="6 4"'))
c.append(T(xa + 10, yy - 70, "qL⁄2", cls="fim-fig-carga fim-fig-mat fim-fig-halo"))
c.append(f'<use href="#fim-s-momento" class="fim-fig-carga" transform="translate({xa},{yy}) scale(-1.1,1.1)" opacity="0.6"/>')
c.append(T(xa + 28, yy + 32, "qL²⁄12", cls="fim-fig-carga fim-fig-mat fim-fig-halo"))
c.append('<g class="fim-fig-tecnica">')
c.append(T(10, 28, "gdl 1, 2, 3 (nudo 1): prescritos", extra=' font-size="18"'))
c.append(T(10, 52, "gdl 4, 5, 6 (nudo 2): libres", extra=' font-size="18"'))
c.append('<use href="#fim-s-ejes-2d" class="fim-fig-eje" transform="translate(30,296) scale(0.8)"/>')
c.append(T(392, 262, "f₅ = −qL⁄2 − P", anchor="end", cls="fim-fig-mat"))
c.append(T(392, 290, "f₆ = +qL²⁄12", anchor="end", cls="fim-fig-mat"))
c.append('</g>')
bloque("un-elemento", "0 0 400 326", "El voladizo común con un elemento de viga",
       "Un solo elemento de viga entre el nudo 1, empotrado a la izquierda, y el nudo 2, libre a la derecha. Cada nudo tiene tres grados de libertad (u_X, u_Y, φ): los 1, 2 y 3 del nudo 1 están prescritos; los 4, 5 y 6 del nudo 2 son libres. La carga uniforme q se sustituye por cargas nodales equivalentes: qL/2 hacia abajo y qL²/12 en cada extremo, horario en el nudo 1 y antihorario en el nudo 2; en el nudo 2 se suma la carga P. En el nudo 1 se dibujan también, la fuerza en discontinuo y el momento horario atenuado, porque las absorbe el empotramiento. Abajo, f₅ = −qL/2 − P y f₆ = +qL²/12, y los ejes 2D.",
       c, "Modelo de `voladizo_matricial`: un elemento de Hermite, cargas nodales equivalentes de `cargas_nodales_equivalentes_viga2d` (en globales, con el giro antihorario positivo) y la carga $P$ en el nudo 2. Los momentos $\\pm qL^2/12$ son los que hacen exacta la flecha nodal.",
       niveles="tecnica")

# ------------------------------------------------ 6.3 verificación (gráfica)
c = []
v = REF["voladizo"]
dif = [("fuerza unidad", v["dif_unidad_rel"]), ("Castigliano", v["dif_castigliano_rel"]), ("rigidez (FIM.jl)", v["dif_matricial_rel"])]
lx0, lx1, e0, e1 = 150, 380, -17, -8          # escala logarítmica de 10^-17 a 10^-8
X = lambda e: lx0 + (e - e0) * (lx1 - lx0) / (e1 - e0)
for k, (nom, d) in enumerate(dif):
    e = math.log10(max(d, 1e-17))
    y = 40 + 46 * k
    c.append(T(lx0 - 8, y + 22, nom, anchor="end", extra=' font-size="18"'))
    c.append(f'<rect class="fim-fig-diagrama" x="{lx0}" y="{y+6}" width="{f(X(e)-lx0)}" height="24"/>')
c.append(f'<path class="fim-fig-trazo" d="M{lx0},{186} H{lx1}" stroke-width="1.4"/>')
for e in range(e0, e1 + 1, 3):
    c.append(f'<path class="fim-fig-trazo" d="M{f(X(e))},186 V192" stroke-width="1.4"/>')
    exp_ = str(e).replace("-", "−")
    c.append(T(X(e), 216, f'10<tspan dy="-9">{exp_}</tspan>', anchor="middle", extra=' font-size="18"'))
c.append(f'<path class="fim-fig-cota" d="M{f(X(-9))},30 V186" stroke-dasharray="6 4"/>')
c.append(T(X(-9) - 4, 26, "tolerancia 10⁻⁹", anchor="end", cls="fim-fig-cota", extra=' font-size="18"'))
c.append(f'<path class="fim-fig-guia" d="M{f(X(math.log10(2.22e-16)))},30 V186"/>')
c.append(T(X(math.log10(2.22e-16)) + 4, 250, "épsilon de máquina", cls="fim-fig-tenue", extra=' font-size="18"'))
c.append(T(200, 280, "diferencia relativa con la elástica", anchor="middle", extra=' font-size="18"'))
_ex = [math.log10(max(d, 1e-17)) for _, d in dif]
_lo, _hi = math.floor(min(_ex)), math.ceil(max(_ex))
bloque("verificacion", "0 0 400 290", "Diferencias entre métodos frente a la tolerancia",
       f"Gráfica de barras horizontales en escala logarítmica, de 10 elevado a −17 a 10 elevado a −8. Tres barras, una por método (fuerza unidad, Castigliano y rigidez con FIM.jl), con la diferencia relativa de su flecha frente a la de la elástica en el problema común: todas quedan entre 10 elevado a {_lo} y 10 elevado a {_hi}".replace("-", "−") + ", cerca del épsilon de máquina (línea vertical punteada) y muy por debajo de la tolerancia de 10 elevado a −9 que exige el generador (línea vertical discontinua).",
       c, "Resultado de la verificación de `generar_f02.jl` (valores de `f02.json`): las tres vías coinciden con la elástica hasta el redondeo, varios órdenes de magnitud por debajo de la tolerancia. Una barra que cruzara la línea de la tolerancia detendría el generador.")

# ------------------------------------------------ 6.4 ciclo con IA
c = []
pasos = [("1 · especificación física y matemática", False), ("2 · predicción", False),
         ("3 · prompt razonado", False), ("4 · plantilla y código", True),
         ("5 · tests propuestos", True), ("6 · validación con tus referencias", False),
         ("7 · depuración y explicaciones", True), ("8 · interpretación", False),
         ("9 · registro del uso de IA", False)]
for k, (txt, ia) in enumerate(pasos):
    y = 8 + 42 * k
    extra = ' stroke-dasharray="6 4"' if ia else ""
    c.append(f'<rect class="fim-fig-cuerpo" x="10" y="{y}" width="330" height="32" rx="8"{extra}/>')
    c.append(T(22, y + 22, txt, extra=' font-size="18"'))
    c.append(T(394, y + 22, "IA" if ia else "tú", anchor="end", extra=' font-size="18" font-weight="700"'))
    if k < len(pasos) - 1:
        c.append(flecha(175, y + 32, 175, y + 41))
c.append(f'<path class="fim-fig-trazo" d="M340,{8+42*6+16} H356 V{8+42*3+16} H344" marker-end="url(#fim-m-trazo)"/>')
bloque("ciclo-ia", "0 0 400 386", "Laboratorio con IA: qué propone la IA y qué te corresponde",
       "Nueve pasos en una columna unidos por flechas: 1 especificación física y matemática, 2 predicción, 3 prompt razonado, 4 plantilla y código, 5 tests propuestos, 6 validación con tus referencias independientes, 7 depuración y explicaciones, 8 interpretación y 9 registro del uso de IA. A la derecha de cada paso se indica quién lo hace: los pasos 4, 5 y 7, con borde discontinuo, los puede proponer la IA; los demás te corresponden a ti. Una flecha de retorno lleva de la depuración a la plantilla y el código.",
       c, "Secuencia de cada laboratorio con IA (criterio del profesor, como en F01): la IA puede proponer código, tests, depuración y explicaciones (borde discontinuo); a ti te corresponden la especificación, la predicción, el prompt, fijar las referencias independientes y validar con ellas todo lo que propone la IA, interpretar y registrar. Siempre hay una vía equivalente sin IA.")

# ------------------------------------------------ 07 trabajo posterior
c = []
# Minutos tomados de la tabla del apartado 07 de index.qmd (fuente única)
import re as _re
_tabla = (OUT.parent / "index.qmd").read_text(encoding="utf-8")
def _min(id_):
    m = _re.search(r"^\| " + _re.escape(id_) + r" ·.*\| (\d+) \|$", _tabla, _re.M)
    assert m, id_
    return int(m.group(1))
tareas = [("E02.1 analítica", _min("E02.1"), False), ("E02.2 Julia", _min("E02.2"), False),
          ("E02.3 métodos", _min("E02.3"), False), ("E02.4 dimensiones y θ", _min("E02.4"), True),
          ("E02.5 informe", _min("E02.5"), True), ("E00.3 secciones y masas", _min("E00.3"), True),
          ("E00.4 G, par y peso", _min("E00.4"), True)]
y = 6
for nom, mins, n3 in tareas:
    extra = ' stroke-dasharray="6 4"' if n3 else ""
    c.append(T(10, y + 18, nom, extra=' font-size="18"'))
    c.append(f'<rect class="fim-fig-cuerpo" x="10" y="{y+24}" width="{mins*6}" height="18" rx="4"{extra}/>')
    y += 52
c.append(f'<rect class="fim-fig-cuerpo" x="10" y="{y+4}" width="40" height="18" rx="4" stroke-dasharray="6 4"/>')
c.append(T(58, y + 19, "cifras finales con datos reales", extra=' font-size="18"'))
bloque("trabajo-posterior", "0 0 400 394", "Tareas del trabajo posterior",
       "Siete barras horizontales, una por tarea, con longitud proporcional a sus minutos: E02.1 analítica, E02.2 Julia, E02.3 comparación de métodos, E02.4 dimensiones y θ, E02.5 informe, E00.3 secciones y masas y E00.4 centro de gravedad, par gravitatorio y peso propio. Las cuatro últimas, con borde discontinuo, necesitan los datos del colector para sus cifras finales; hasta entonces se hacen en forma simbólica o con el brazo sintético.",
       c, "Reparto del trabajo posterior (la tabla da los minutos). Con borde discontinuo, las tareas cuyas cifras finales esperan a los datos del colector: se pueden hacer ya en forma simbólica y con el brazo sintético, y se completan sin cambiar el código cuando lleguen los datos.")

# ------------------------------------------------ 09 contribución del cortante
c = []
ct = REF["cortante"]
gx0, gx1, gy0, gy1 = 56, 320, 230, 30         # L/h de 2 a 22; % de 0 a 10
X = lambda l: gx0 + (l - 2) * (gx1 - gx0) / 20
Y = lambda p: gy0 - p * (gy0 - gy1) / 10
coef = ct["delta_V_sobre_M_pct"][0] * ct["L_sobre_h"][0] ** 2     # = 100·E/(4κG)
curva = [(X(l), Y(coef / l ** 2)) for l in [2.9 + 0.2 * i for i in range(97)] if coef / l ** 2 <= 10]
c.append(f'<rect class="fim-fig-diagrama" x="{f(X(10))}" y="{gy1}" width="{f(X(22)-X(10))}" height="{gy0-gy1}" fill-opacity="0.08"/>')
c.append(flecha(gx0, gy0, gx1 + 10, gy0, "fim-fig-eje"))
c.append(flecha(gx0, gy0, gx0, gy1 - 10, "fim-fig-eje"))
c.append(f'<path class="fim-fig-trazo" d="{path(curva)}"/>')
for l, pc in zip(ct["L_sobre_h"], ct["delta_V_sobre_M_pct"]):
    c.append(f'<circle class="fim-fig-punto" cx="{f(X(l))}" cy="{f(Y(pc))}" r="5"/>')
for l in (5, 10, 15, 20):
    c.append(T(X(l), gy0 + 24, str(l), anchor="middle", extra=' font-size="18"'))
for p_ in (0, 5, 10):
    c.append(T(gx0 - 8, Y(p_) + 6, str(p_), anchor="end", extra=' font-size="18"'))
c.append(T(gx1, gy0 + 46, "L ⁄ h", anchor="end", cls="fim-fig-mat"))
c.append(T(gx0 + 6, gy1 - 12, 'δ<tspan class="fim-fig-sub" dy="5">V</tspan><tspan dy="-5"> ⁄ δ</tspan><tspan class="fim-fig-sub" dy="5">M</tspan><tspan dy="-5"> (%)</tspan>', cls="fim-fig-mat"))
c.append(T(X(16), gy1 + 30, "Euler–Bernoulli", anchor="middle", extra=' font-size="18"'))
c.append(T(X(16), gy1 + 52, "suficiente", anchor="middle", extra=' font-size="18"'))
_pc = ", ".join(f"{coma(pc, 2 if pc < 1 else 1)} % con L/h = {int(l)}" for l, pc in zip(ct["L_sobre_h"], ct["delta_V_sobre_M_pct"]))
bloque("cortante", "0 0 336 290", "Contribución del cortante a la flecha",
       "Gráfica del cociente entre la flecha por cortante y la flecha por flexión, en porcentaje, frente a la esbeltez L/h de un voladizo de sección rectangular con carga en el extremo. La curva decrece como 1/(L/h)²; los cuatro puntos son los valores de la tabla: " + _pc + ". La zona sombreada, a partir de L/h = 10, es el ámbito en que basta Euler–Bernoulli.",
       c, "Curva $\\delta_V/\\delta_M = \\tfrac{E}{4\\kappa G}(h/L)^2$ con los puntos de la tabla (Julia, `f02.json`). A partir de $L/h \\approx 10$ el cortante aporta menos del 1 %.")

print("figuras escritas en", OUT)

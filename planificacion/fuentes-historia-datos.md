# Fuentes históricas, cronología termosolar, datos y geometría

Fase 0 · Investigación de solo lectura realizada el 27/11/2026 · Estado: `borrador-ia`, pendiente de revisión del profesorado.

Identificadores permanentes: **H-xx** hitos históricos, **T-xx** cronología termosolar, **D-xx** conjuntos de datos, **G-xx** geometrías de colectores. (Los **B-xx** designan los [benchmarks](benchmarks.md).) Ningún dato marcado «pendiente» puede presentarse como hecho en el libro.

**Estados.** «verificado»: se ha consultado la fuente indicada y el dato aparece en ella. «verificado (sec.)»: confirmado solo en fuente secundaria fiable (catálogo, edición de obras, revisión histórica). «pendiente»: no se ha podido confirmar; no usar sin comprobar.

**Aviso de acceso.** El 27/11/2026 los dominios `nrel.gov` (incluido `solarpaces.nrel.gov`) no resolvían por DNS. El pie de OpenEI ya remite a `nlr.gov`, lo que sugiere un cambio de dominio; esto está **pendiente** de confirmar. Las fichas SolarPACES se leyeron en copias de Wayback Machine, con la URL indicada. No se usó Wikipedia como fuente de ningún dato marcado «verificado».

---

## Parte A. Hitos históricos (H-xx)

Capítulos: F01 elasticidad · F02 vigas y energía · F03 flexibilidad e hiperestaticidad · F04 rigidez matricial · F05 MEF.

| ID | Entrada (personaje · obra · aportación · problema de origen) | Año | Fuente (URL) | Estado | Notas / capítulo |
|---|---|---|---|---|---|
| H-01 | Galileo, *Discorsi e dimostrazioni matematiche intorno à due nuove scienze* (Leida, Elsevirii). En la Jornada II trata la resistencia a rotura de vigas en voladizo y su escala. Problema de origen: por qué las estructuras grandes no se escalan sin más. | 1638 | Facsímil: https://archive.org/details/discorsiedimostr00gali · Trad. inglesa de 1914: https://archive.org/details/dialoguesconcern00gali_0 | verificado (edición y facsímil) | F02. La hipótesis de distribución de tensiones de Galileo no coincide con la teoría actual: conviene presentarla como antecedente. |
| H-02 | R. Hooke, *Lectures de potentia restitutiva, or of spring* (Londres, J. Martyn). Da la solución del anagrama «ceiiinosssttuv»: *ut tensio sic vis*, es decir, proporcionalidad entre fuerza y extensión. Problema de origen: los muelles y la relojería. | 1678 | https://archive.org/details/bim_early-english-books-1641-1700_lectures-de-potentia-res_hooke-robert_1678 | verificado (la frase aparece en el OCR del facsímil) | F01. La publicación previa del anagrama en 1676 queda **pendiente**. |
| H-03 | E. Mariotte, *Traité du mouvement des eaux et des autres corps fluides* (obra póstuma). Incluye ensayos de flexión de vigas. | 1686 (1.ª ed.) | Facsímil de la ed. de 1700: https://archive.org/details/traitdumouvemen00marigoog | pendiente (año de la 1.ª ed. y contenido concreto) | F02. Solo se ha localizado el facsímil de 1700. |
| H-04 | Jacob Bernoulli, «Curvatura laminae elasticae», *Acta Eruditorum*: la elástica. | 1694 | https://dbnl.org/tekst/huyg003oeuv10_01/huyg003oeuv10_01_0217.php (nota en *Œuvres* de Huygens) | verificado (sec.) | F02. Volumen y páginas: **pendientes**. |
| H-05 | L. Euler, *Methodus inveniendi lineas curvas…*, Additamentum I «De curvis elasticis» (Lausana y Ginebra, Bousquet), E65. Clasifica las elásticas y obtiene la carga crítica de la columna (pandeo). La sugerencia del problema procede de una carta de Daniel Bernoulli de 1742. | 1744 | https://scholarlycommons.pacific.edu/euler-works/65/ (Euler Archive, con PDF) | verificado | F02 y F05 (pandeo, autovalores). Algunas fuentes dan 1743 como año de impresión. |
| H-06 | C.-L. Navier, «Mémoire sur les lois de l'équilibre et du mouvement des corps solides élastiques», leída el 14/05/1821 y publicada en *Mém. Acad. Sci.* t. 7, p. 375. Primeras ecuaciones generales de la elasticidad (modelo molecular, una sola constante). | 1821 / 1827 | Texto: https://fr.wikisource.org/wiki/M%C3%A9moires_de_l%E2%80%99Acad%C3%A9mie_des_sciences,_Tome_7 · Gallica: https://gallica.bnf.fr/ark:/12148/bpt6k32227 | verificado | F01. |
| H-07 | Navier, *Résumé des leçons données à l'École des ponts et chaussées sur l'application de la mécanique…* Sistematiza la flexión de vigas y la línea neutra para ingenieros. | 1826 (2.ª ed. 1833) | https://archive.org/details/bub_gb_XNxymwWaTDkC (1826) · https://archive.org/details/rsumdesleonsdon02margoog (1833) | verificado (facsímiles) | F02 y F03 (vigas hiperestáticas). |
| H-08 | A.-L. Cauchy, «Recherches sur l'équilibre et le mouvement intérieur des corps solides ou fluides…», *Bull. Soc. Philomathique*: concepto de tensión sobre un plano. Desarrollo posterior: «De la pression ou tension dans un corps solide», *Exercices de mathématiques*. | 1823; 1827 | https://rd.springer.com/chapter/10.1007/978-3-319-05374-5_3 (bibliografía) | verificado (sec.) | F01. El año de los *Exercices* (1827 o 1828) y el título exacto difieren entre fuentes: **pendiente** de consultar el original. |
| H-09 | G. Lamé y B. Clapeyron, «Mémoire sur l'équilibre intérieur des corps solides homogènes», *J. reine angew. Math.* 7, en tres entregas: pp. 145–169, 237–252 y 381–413 (las dos últimas, «(Suite)»). | 1831 | https://eudml.org/doc/146738 · https://eudml.org/doc/146746 · https://eudml.org/doc/146751 | verificado (fichas de EuDML, 2026-11-28) | F01. La versión en *Mém. savants étrangers* (≈1833) queda **pendiente**. Pendiente también en qué obra aparece por primera vez la notación λ, μ. |
| H-10 | G. Green, «On the laws of the reflexion and refraction of light at the common surface of two non-crystallized media», *Trans. Camb. Phil. Soc.* 7. Introduce una función potencial (energía de deformación) para el medio elástico. | leído 1837, impreso 1839 | Facsímil del vol. 7: https://archive.org/download/transactionsofca07camb/transactionsofca07camb_bw.pdf · https://mathshistory.st-andrews.ac.uk/DNB/Green.html | verificado (sec.) | F01 y F02. La forma exacta de la función en el original queda **pendiente**. |
| H-11 | É. Clapeyron, «Calcul d'une poutre élastique reposant librement sur des appuis inégalement espacés», *C. R. Acad. Sci.* 45: teorema de los tres momentos. Problema de origen: los puentes de vigas continuas. | 1857 | Cita de K. Pearson (1890): https://rcin.org.pl//Content/105938/PDF/WA35_87300_cz294-1890-t19_Art1.pdf | verificado (sec.) | F03. Páginas **pendientes**. La atribución del «teorema de Clapeyron» sobre el trabajo (W = U) a Lamé (1852) también está **pendiente**. |
| H-12 | L. F. Menabrea, «Nouveau principe sur la distribution des tensions dans les systèmes élastiques», *C. R.* 46, p. 1056: principio del trabajo mínimo, con demostración insuficiente. | 1858 | https://link.springer.com/doi/10.1007/s11012-009-9237-8 (Capecchi y Ruta, *Meccanica* 45, 2010) | verificado (sec.) | F03. |
| H-13 | J. C. Maxwell, «On the calculation of the equilibrium and stiffness of frames», *Phil. Mag.* 27, 294–299. Método para celosías hiperestáticas y reciprocidad de desplazamientos. | 1864 | https://doi.org/10.1080/14786446408643668 | verificado (metadatos Crossref) | F03. |
| H-14 | E. Betti, «Teoria della elasticità», *Il Nuovo Cimento*, serie II, t. 7–8 (1872), con continuación en t. 9–10. Teorema de reciprocidad. | 1872 | Lista de obras de Betti, recogida en https://www.numdam.org/item/ASNSP_1895_1_7__A6_0.pdf (Somigliana, 1895) | verificado (sec.) | F01 y F03. No consta DOI. |
| H-15 | A. Castigliano, tesis *Intorno ai sistemi elastici* (Turín, 1873) y *Théorie de l'équilibre des systèmes élastiques et ses applications* (Turín, Negro, 1879). Teoremas de las derivadas de la energía. | 1873; 1879 | Tesis: https://architettura.unige.it/bma/PDF/Castigliano_1873_Tesi.pdf · Biografía DSB: https://mathshistory.st-andrews.ac.uk/DSB/Castigliano.pdf | verificado (sec.) | F02 y F03. No se ha localizado el facsímil de 1879 en archive.org; el registro de Göttingen confirma «Turin: Negro, 1879». |
| H-16 | O. Mohr, artículo de 1874 en *Z. Architekten- u. Ingenieur-Verein Hannover*: estructuras hiperestáticas y trabajos virtuales. «Über die Darstellung des Spannungszustandes…», *Der Civilingenieur* 28, 113–156: círculo de Mohr. | 1874; 1882 | https://www.encyclopedia.com/science/dictionaries-thesauruses-pictures-and-press-releases/mohr-christian-otto | 1882: verificado (sec.); 1874: pendiente | F01 (círculo) y F03. El título exacto de 1874 («…Fachwerks» o «…Bogenfachwerksträger») está sin resolver. |
| H-17 | H. Müller-Breslau, *Die neueren Methoden der Festigkeitslehre und der Statik der Baukonstruktionen*. | 1886 (1.ª ed.) | Facsímiles de ediciones posteriores: https://archive.org/details/dieneuerenmetho01mlgoog (1893) · https://archive.org/details/dieneuerenmethod00mluoft (1913) | pendiente (año de la 1.ª ed.) | F03 (líneas de influencia, principio de Müller-Breslau). |
| H-18 | W. Ritz, «Über eine neue Methode zur Lösung gewisser Variationsprobleme der mathematischen Physik», *J. reine angew. Math.* 135, 1–61. | 1909 | https://doi.org/10.1515/crll.1909.135.1 | verificado | F05. La versión de 1908 queda **pendiente**. |
| H-19 | B. G. Galerkin, «Rods and plates…», *Vestnik Inzhenerov i Tekhnikov* 19, 897–908. | 1915 | https://mathshistory.st-andrews.ac.uk/DSB/Galerkin.pdf · https://www.mathnet.ru/PresentFiles/29594/galerkin_150_bubnov_galerkin_method.pdf | verificado (sec.) | F05. La numeración del volumen difiere entre fuentes. |
| H-20 | H. Cross, «Analysis of continuous frames by distributing fixed-end moments»: método de distribución de momentos. | 1930 (*Proc.*); 1932 (*Trans. ASCE* 96, 1–10) | https://doi.org/10.1061/TACEAT.0004333 | 1932: verificado; 1930: pendiente | F03 y F04. Los datos de *Proc. ASCE* 56 (1930, pp. 919–928) solo constan en Wikipedia. |
| H-21 | R. Courant, «Variational methods for the solution of problems of equilibrium and vibrations», *Bull. AMS* 49, 1–23. | 1943 | https://doi.org/10.1090/S0002-9904-1943-07818-4 | verificado | F05. |
| H-22 | J. H. Argyris, serie «Energy theorems and structural analysis», *Aircraft Engineering* (oct. 1954–may. 1955). Libro: Butterworths, 1960 (con S. Kelsey). | 1954–55 | https://www.emerald.com/insight/content/doi/10.1108/eb032525/full/html (Parte I, vol. 27 n.º 2) · https://bibsok.no/?tnr=811870 | verificado | F04. |
| H-23 | M. J. Turner, R. W. Clough, H. C. Martin y L. J. Topp, «Stiffness and deflection analysis of complex structures», *J. Aeronautical Sciences* 23(9), 805–823. | 1956 | https://doi.org/10.2514/8.3664 | verificado | F04 y F05. |
| H-24 | R. W. Clough, «The finite element method in plane stress analysis», *Proc. 2nd ASCE Conf. on Electronic Computation*, Pittsburgh, pp. 345–378. Primera aparición del término *finite element*. | 1960 | https://www.ce.memphis.edu/7117/notes/presentations/papers/Clough%20and%20Wilson%20(1999)%20Early%20FEM%20Research%20at%20Berkeley.pdf | verificado (sec.) | F05. |
| H-25 | O. C. Zienkiewicz (con Y. K. Cheung), *The Finite Element Method in Structural and Continuum Mechanics* (McGraw-Hill). | 1967 | https://libcat.library.tamu.edu/Record/in00000365377 | verificado (catálogo) | F05. |
| H-26 | CALFEM (*Computer Aided Learning of the Finite Element Method*), División de Mecánica Estructural, Universidad de Lund. Desarrollado «a partir de finales de los 70», primero en FORTRAN y después en MATLAB. | finales de los 70 | https://calfem-matlab-manual.readthedocs.io · https://openjournals.library.sydney.edu.au/CAL/article/view/6135 | verificado (fecha imprecisa) | F04 y F05. No consta un año exacto. Licencia MIT de calfem-python y calfem-matlab, verificada el 2026-11-28 en sus ficheros `LICENSE` de GitHub (procedencia R-24 y R-25). |
| H-27 | Julia: J. Bezanson, S. Karpinski, V. B. Shah y A. Edelman, «Why We Created Julia» (blog, 14/02/2012). J. Bezanson, A. Edelman, S. Karpinski y V. B. Shah, «Julia: A Fresh Approach to Numerical Computing», *SIAM Review* 59(1), 65–98. | 2012; 2017 | https://julialang.org/blog/2012/02/why-we-created-julia/ · https://doi.org/10.1137/141000671 | verificado | Herramienta transversal (F00). |
| H-28 | The Royal Society, «History of the Royal Society». Sitúa en 1662 el nombramiento de Robert Hooke como *Curator of Experiments*, encargado de las demostraciones; Primera Carta en 1662; primera reunión el 28 de noviembre de 1660. | consultado 2026-11-28 | https://royalsociety.org/about-us/who-we-are/history/ | verificado (sec.; página institucional) | F01 (ficha de Hooke). |

---

## Parte B. Cronología termosolar (cilindroparabólicos, T-xx)

| ID | Entrada | Año | Fuente (URL) | Estado | Notas |
|---|---|---|---|---|---|
| T-01 | J. Ericsson, planta solar de 1883 (lámina «Ericsson's sun-power plant of 1883»). Según Ackermann, Ericsson había usado un reflector y una caldera «muy similares» al diseño de Meadi. | 1883 | Ackermann, «The utilization of solar energy», *Annual Report Smithsonian Institution 1915* (pub. 1916): https://archive.org/details/annualreportofbo1915smits | verificado (fuente de época) | Antecedente. |
| T-02 | F. Shuman, con la propuesta de C. V. Boys: reflector de sección parabólica con calderas en el foco, ejes N-S y seguimiento E-O. Instalado en Meadi (Nilo, 7 millas al sur de El Cairo) en 1912; caldera de cinc sustituida por una de fundición en 1913; ensayos en julio-agosto de 1913. Área de captación: 13 269 ft². | 1912–1913 | Ibídem, pp. ≈163–165 | verificado (fuente de época) | Problema original: bombeo de agua para riego. |
| T-03 | SEGS I–IX (Luz), desierto de Mojave (California). SEGS I en 1985 (13,8 MW) y SEGS IX en 1991 (80 MW); 354 MW en total. | 1985–1991 | Price et al., *J. Sol. Energy Eng.* 124 (2002) 109–125, Tabla 1, https://doi.org/10.1115/1.1467922. Copia abierta: https://lepten.ufsc.br/disciplinas/emc5489/arquivos/pdf/textos/solar/advances_in_solar_parabolic_trough.pdf | verificado | Colectores LS-1, LS-2 y LS-3. |
| T-04 | Plataforma Solar de Almería (Tabernas). Construcción iniciada por la AIE en 1979; integrada en 1986 en el Instituto de Energías Renovables del CIEMAT. | 1979 / 1986 | https://www.ciencia.gob.es/en/Organismos-y-Centros/ICTS/Energia/PSA.html · Acuerdo hispano-alemán (Bonn, 05/12/1978): https://boe.gob.es/boe/dias/1979/10/30/pdfs/A25167-25171.pdf | verificado | Otras fuentes dan fechas distintas (1980, 1981, 1987). Usar las del Ministerio. |
| T-05 | EuroTrough I: proyecto del 4.º Programa Marco de la UE, 1998–2001. | 1998–2001 | Informe final de EuroTrough II (ref. abajo), p. 6 | verificado | Consorcio de la fase I según Price et al. (2002): Inabensa, Fichtner Solar, Flabeg Solar, SBP, Iberdrola, CIEMAT, DLR, Solel y CRES. El anexo DLR añade Pilkington. |
| T-06 | EuroTrough II, «Extension, Test and Qualification of EUROTROUGH from 4 to 6 Segments at PSA», contrato ERK6-CT1999-00018. Duración: 01/10/2000–12/2002 (27 meses). Coordinador: Inabensa. Socios: Inabensa/Solúcar, Iberdrola, Flabeg Solar, SBP, CIEMAT, DLR y Solel. Prototipo montado en marzo de 2002. | 2000–2002 | https://cordis.europa.eu/docs/projects/files/ERK6/ERK6-CT-1999-00018/66682891-6_en.pdf | verificado | Incluye análisis MEF de la estructura con peso propio y viento, ensayos en túnel de viento (cargas mayores en el borde del campo) y ensayos de torsión. Muy útil para F05. |
| T-07 | SENERtrough (Sener). Tubo de torsión con brazos de chapa estampada; SENERtrough-2 tiene una apertura ≈25 % mayor. | — | https://elib.dlr.de/130864/ (anexo B de la tesis de Fredriksson, DLR) | verificado (sec.) | La geometría numérica oficial está **pendiente** (véase la Parte D). |
| T-08 | Nevada Solar One, Boulder City (NV), 72 MW, en servicio desde 2007. Colector SGNX-1 (Acciona; IP de Gossamer Space Frames): 760 SCA, 8 SCA por lazo, SCA de 100 m y 470 m². Almacenamiento de 0,5 h. | 2007 | https://web.archive.org/web/20250121193332/https://solarpaces.nrel.gov/project/nevada-solar-one | verificado | Es la planta de los datos de viento de D-01. |
| T-09 | Andasol 1 (referencia de un colector EuroTrough comercial): SKAL-ET 150, 12 módulos por SCA, SCA de 144 m y 817 m², 7,5 h de almacenamiento, 2008. | 2008 | https://web.archive.org/web/20250121181144/https://solarpaces.nrel.gov/project/andasol-1 | verificado | Comparación con La Africana. |
| T-10 | **La Africana.** Ficha SolarPACES: Posadas (Córdoba), coordenadas 37.755, −5.057; 50 MW; en servicio en 2012; promotores Ortiz, TSK y Magtel; EPC Sener; 672 SCA, 168 lazos, 4 SCA por lazo, 12 módulos por SCA, SCA de 150 m; colector SenerTrough (Sener); espejos Flabeg RP3; receptores Schott; HTF Dowtherm A, 293→393 °C; turbina Siemens SST-700; almacenamiento indirecto en 2 tanques de 7,5 h (60 % NaNO₃ y 40 % KNO₃); área total de 2,5 km²; coste de 387 M€ (2012). | 2012 | https://web.archive.org/web/20241206095234/https://solarpaces.nrel.gov/project/la-africana (datos IASS y otros, CC BY 4.0) | verificado | — |
| T-11 | La Africana, ficha de Sener: cliente TSK-Ortiz; contrato de ene. 2011 a ene. 2012; Sener se encargó de la ingeniería, el suministro, el montaje y la puesta en marcha de los colectores del campo solar (EPC del campo solar). Superficie de espejo: 549 360 m²; 672/168 SCA/lazos (SENERtrough®); campo de 215 ha; 262 MWt. | 2011–2012 | https://www.group.sener/en/project/parabolic-trough-plant-la-africana/ (PDF: https://www.group.sener/wp-content/uploads/proyectos/parabolic-trough-plant-la-africana.pdf) | verificado | Fuente primaria del fabricante del colector. |
| T-12 | La Africana, prensa: inversión de 387 M€, 168 lazos, unos 550 000 m² de espejo, conexión prevista para septiembre de 2012. | 09/04/2012 | https://www.energias-renovables.com/termosolar/la-planta-termosolar-a-la-africanaa- | verificado | **No usar** la cifra de «sales a más de 800 °C» de este artículo: contradice los 293–393 °C de SolarPACES. |
| T-13 | La Africana, ubicación según la prensa local: 270 ha repartidas entre Fuente Palmera, Posadas, Almodóvar del Río y Guadalcázar. | 2024 | https://fuentepalmerainformacion.es/llamada-a-la-tranquilidad-tras-el-vertido-en-la-planta-termosolar-de-la-africana/ | verificado (prensa local) | La superficie no coincide entre fuentes (2,5 km², 215 ha, 270 ha). En las fichas técnicas el municipio es Posadas. |
| T-14 | **Incidente (único registrado).** El 17/10/2024 una fisura en la planta provocó un vertido de líquido usado (aceite de la instalación) con fuerte olor, que se percibió a varios kilómetros. Según el alcalde de Fuente Palmera, la avería estaba en una **junta rotativa de una tubería**. La empresa afirmó que el líquido no era nocivo. | 2024 | Ibídem (E. G. Morán, 18/10/2024) | verificado (una sola fuente de prensa) | **No se ha encontrado ninguna fuente sobre una fisura en un tanque de sales.** La noticia localizada habla de una junta rotativa del circuito de HTF, no de un tanque. No presentarlo como fallo estructural. |

---

## Parte C. Conjuntos de datos (D-xx)

| ID | Entrada | Año | Fuente (URL) | Estado | Notas |
|---|---|---|---|---|---|
| D-01 | **Artículo de datos.** U. Egerer, S. Dana, D. Jager, G. Xia, B. J. Stanislawski y S. Yellapantula, «Wind and structural loads data measured on parabolic trough solar collectors at an operational power plant», *Scientific Data* 11, 98, publicado el 18–19/01/2024. Artículo con licencia CC BY. NREL/JA-5000-87183. | 2024 | https://doi.org/10.1038/s41597-023-02896-4 · PMC: https://pmc.ncbi.nlm.nih.gov/articles/PMC10799005/ · OSTI: https://www.osti.gov/pages/biblio/2281950 | verificado | La planta es **Nevada Solar One**, no La Africana. |
| D-02 | **Conjunto de datos.** «Wind and Structural Loads on Parabolic Trough Solar Collectors at Nevada Solar One», NREL, en el repositorio OEDI. DOI 10.25984/2001061 (OEDI, envío 5938). **Licencia: CC BY 4.0** según data.gov. | 2021 (actualizado el 02/01/2024) | https://catalog.data.gov/dataset/wind-and-structural-loads-on-parabolic-trough-solar-collectors-at-nevada-solar-one · S3: https://data.openei.org/s3_viewer?bucket=oedi-data-lake&prefix=NSO%2F · Documentación: https://github.com/openEDI/documentation/blob/main/NSO.md · Scripts: https://github.com/NREL/NSO_processing_scripts | verificado | El tamaño total no consta (**pendiente**). La página de OEDI devolvía «No data found» el 27/11/2026. |
| D-02a | **Contenido de D-02.** Ficheros Parquet diarios (UTC), particionados por `year/month/day`, en las carpetas `inflow_mast_1min`, `inflow_mast_20Hz`, `wake_masts_1min`, `wake_masts_20Hz`, `loads_1min`, `loads_20Hz` y `lidar`. Mástiles: anemómetros sónicos a 3,5, 5 y 7 m (20 Hz) y cazoleta a 15 m (1 Hz); T, HR y p a 2 m. Cargas (desde nov. 2022, en las 4 filas exteriores): momento flector en pilonos de accionamiento y soporte (kN·m), momento torsor en el accionamiento (kN·m), aceleraciones del bastidor (g), desplazamiento del espejo (mm), inclinación (°) y coeficientes adimensionales C_mb, C_my y C_fx. Periodo: oct. 2021–jun. 2023. | — | Texto completo vía Europe PMC (Tabla 6 y disponibilidad de datos) | verificado | Geometría del colector según el artículo: W = 5 m; segmento de espejo de 8 m; medio SCA (panel) de 49 m; altura máxima de unos 5,5 m; bastidor espacial de aluminio; posición de defensa a 30° por debajo del horizonte hacia el este. **Uso docente:** espectros de carga real, frecuencias propias, comparación estática y dinámica (F02, F05). |
| D-03 | Artículo complementario: Egerer et al., «Field measurements reveal insights into the impact of turbulent wind on loads experienced by parabolic trough solar collectors», *Solar Energy* 280, 112860. Frecuencias naturales observadas: 2–3 Hz. Cargas mayores que en el túnel de Hosoya, con el máximo en la primera fila. | 2024 | https://doi.org/10.1016/j.solener.2024.112860 · Preprint: https://arxiv.org/abs/2401.13089 | verificado | Licencia Elsevier: preprint abierto. |
| D-04 | N. Hosoya, J. A. Peterka, R. C. Gee y D. Kearney, *Wind Tunnel Tests of Parabolic Trough Solar Collectors: March 2001–August 2003*, NREL/SR-550-32282. Coeficientes de carga para el diseño estructural. | 2008 (mayo) | https://doi.org/10.2172/929597 · PDF: https://www.osti.gov/servlets/purl/929597 | verificado | **Uso docente:** coeficientes de fuerza y momento para definir cargas de viento en el colector (F02–F04). |
| D-05 | Otros informes de viento: Randall, McBride y Tate, *Steady-state wind loading on parabolic-trough solar collectors*, SAND-79-2134 (1980), https://doi.org/10.2172/5114118. Peterka, Tan, Bienkiewicz y Cermak, *Wind loads on heliostats and parabolic dish collectors*, SERI/STR-253-3431 (1988), https://doi.org/10.2172/6374739. Gong et al., *Solar Energy* 86 (2012) 1880–1898, https://doi.org/10.1016/j.solener.2012.02.036. | 1980–2012 | Referencias 7, 8 y 11 de D-01 | verificado (como citas de D-01) | No se han abierto los PDF. |
| D-06 | Base de datos SolarPACES/NREL de proyectos CSP. Datos de IASS y otros, **CC BY 4.0**, descargables en CSV. | 2022– | https://solarpaces.nrel.gov/ (Wayback: https://web.archive.org/web/20241206095234/https://solarpaces.nrel.gov/project/la-africana) | verificado (licencia en el pie de página) | Parámetros de planta y campo solar (T-08 a T-10). |
| D-07 | Propiedades del acero: CTE DB SE-A. Tabla 4.1 (UNE-EN 10025): f_y y f_u; apartado 4.2, punto 3: constantes comunes (comprobado en el PDF por la línea F01, 2026-11-28). Valores de f_y y f_u en N/mm²: S275 → f_y = 275 / 265 / 255 (t ≤ 16 / ≤ 40 / ≤ 63 mm), f_u = 410. S355 → f_y = 355 / 345 / 335, f_u = 470. Valores comunes a todos los aceros: E = 210 000 N/mm², G = 81 000 N/mm², ν = 0,3, α = 1,2·10⁻⁵ °C⁻¹, ρ = 7850 kg/m³. | 2006 (modificado por el RD 1371/2007) | https://www.codigotecnico.org/pdf/Documentos/SE/DBSE-A.pdf | verificado (PDF descargado) | La vigencia frente al Código Estructural (RD 470/2021, BOE-A-2021-13681) y la última versión del DB quedan **pendientes**. Las normas EN son de pago; no se citan sus tablas directamente. |
| D-08 | Viento normativo: CTE DB SE-AE, Anejo D. v_b es la velocidad media en 10 min a 10 m de altura, en entorno II, con periodo de retorno de 50 años. q_b = 0,5 δ v_b² con δ = 1,25 kg/m³. Presión dinámica q_b = 0,42 / 0,45 / 0,52 kN/m² en las zonas A / B / C. | — | https://www.codigotecnico.org/pdf/Documentos/SE/DBSE-AE.pdf | verificado (salvo la zona) | La zona de Córdoba se lee en el mapa D.1, que no se ha podido extraer como texto: **pendiente**. |
| D-09 | **Dimensiones nominales de perfiles IPE** (solo h, b, t_w, t_f y r, en mm) de IPE 120, 160, 200, 240, 270 y 300. Fuente: ArcelorMittal Commercial Sections S.A., «Sales Programme — Sections and Merchant Bars», edición 2026-V3 según el índice de catálogos (el campo `Title` de los metadatos del PDF dice «Sales programme 2023-4»). Dimensiones según EN 10365:2017, como declara el catálogo; tolerancias según EN 10034:1993, que no se modelan. Clase **NOR** para las dimensiones, **HIP** para la elección del perfil y **NUM** para las propiedades (A, I, W, masa lineal, I_t), calculadas con FIM.jl en dos modelos: tres rectángulos y sección con acuerdos. | 2026 | https://sections.arcelormittal.com/repo/Sections/Sections_MB_ArcelorMittal_FR_EN_DE_V2026-3.pdf (índice: https://sections.arcelormittal.com/products_and_solutions/Product_catalogues/EN) | verificado (dimensiones leídas en el PDF por la línea Núcleo, 2026-11-28) | **Derechos:** el catálogo no tiene licencia abierta y sus términos de uso no permiten copiar ni distribuir su contenido. No se versionan el PDF ni las tablas de propiedades; solo se citan las cinco dimensiones nominales, con atribución. Que un dato normativo sea accesible no significa que sea libre. **Uso:** hipótesis de diseño o de estudio paramétrico; **no es la sección real del colector**. **Pendiente:** existe EN 10365:2026, que sustituye a la de 2017; hay que comprobar que estas dimensiones no cambian. **Contraste local** (sin publicar valores del catálogo; diferencia relativa máxima en los seis perfiles): la sección con acuerdos reproduce A, I_y, W_el,y, W_el,z y la masa lineal dentro del redondeo publicado (≤ 0,29 %); I_z queda hasta un 0,05 % por encima, algo más que el redondeo en IPE 120 y IPE 200; la de tres rectángulos subestima A e I_y entre un 3 % y un 6 %; I_t, como suma de rectángulos de Saint-Venant, queda entre un 23 % y un 32 % por debajo y se declara aproximación por defecto. Los tests de FIM.jl contrastan con fórmulas cerradas, nunca con el catálogo (N3, PR #36). |

---

## Parte D. Geometría pública para un colector DOCENTE

| ID | Colector | Apertura W (m) | Focal f (m) | Módulo (m) | Módulos/SCA · SCA (m) | Estructura | Fuente | Estado |
|---|---|---|---|---|---|---|---|---|
| G-01 | LS-2 (Luz) | 5 | 1,49 | 8 | — · 49 | tubo de torsión | Price et al. 2002, Tabla 2 | verificado |
| G-02 | LS-3 (Luz) | 5,76 | 1,71 | 12 | 8 · 99 (545 m² por accionamiento) | celosía en V (*V-truss*) | Price et al. 2002, Tabla 2 | verificado |
| G-03 | EuroTrough ET150 | 5,76 (Tabla 2); «5,8» en el texto; 5,77 (Geyer et al. 2002, según resultado de búsqueda) | 1,71 | 12 | 12 · 150 (817 m²; 817,5 m² en el informe UE) | cajón de torsión (*torque box*) de celosía espacial de acero, sección cuadrada | Price et al. 2002, Tabla 2 y texto; informe ERK6-CT1999-00018 | verificado (W: discrepancia de 1 cm) |
| G-04 | EuroTrough (detalles) | — | — | 12 | ET100: 8 módulos y 100 m; ET150: 12 módulos y 150 m | cajón de unos 1,4 × 1,5 m, 28 brazos (14 por lado), facetas en 4 × 7 filas | https://elib.dlr.de/130864/ (anexo B) | verificado (sec.) |
| G-05 | SENERtrough (SNT-1) | **pendiente** | **pendiente** | **pendiente** | **pendiente** | tubo de torsión con brazos de chapa estampada, acero al carbono | anexo B (DLR) | estructura: verificado (sec.); cotas: pendiente |
| G-06 | SGNX-1 (Nevada Solar One) | 5 | no consta | segmento de 8 | SCA de 100 m (470 m²) | bastidor espacial de aluminio | D-01; T-08 | verificado |

**Ángulo de borde (calculado, no documentado):** φ_r = 2·arctan[W/(4f)]. Para W = 5,76 m y f = 1,71 m resulta φ_r ≈ 80,2°; para LS-2, ≈ 80,0°. Es un cálculo propio que debe presentarse como tal.

**La Africana: lo que está y lo que NO está documentado públicamente**

- Documentado (T-10, T-11): colector SENERtrough, 672 SCA, 168 lazos, 4 SCA por lazo, 12 módulos por SCA, SCA de 150 m, 549 360 m² de espejo (Sener) o 550 000 m² (SolarPACES), espejos Flabeg RP3, receptores Schott y HTF Dowtherm A.
- **Inferido, no publicado:** módulo de unos 12,5 m (150/12) y unos 817,5 m² por SCA (549 360/672), que coinciden con el área por SCA de EuroTrough ET150. Ninguna fuente lo afirma como dato del colector de La Africana.
- **No documentado (no se ha encontrado):** apertura, distancia focal, ángulo de borde, secciones y materiales del tubo de torsión, brazos y pilonos, altura del eje, cimentaciones, velocidad de defensa (*stow*), cargas de diseño y frecuencias propias.
- **Recomendación:** definir el colector docente con la geometría verificada de LS-3/EuroTrough (W = 5,76 m, f = 1,71 m, módulos de 12 m, SCA de 150 m), declararlo como «inspirado en», y no atribuir ningún dimensionado a La Africana.

---

## Parte E. Fotografías propias de La Africana (FOT-xx)

Fotografías del profesor de una visita a la planta. Están en `privado/`: Git
las ignora y **no se versionan** (decisión del profesor, 2026-11-28).

- **Uso (decisiones del profesor, 2026-11-28):**
  - se pueden mostrar en el libro, siempre con referencia a la central;
  - nunca deben estar en el repositorio, ni en ninguna rama ni en el
    historial;
  - solo se guardan en la carpeta local `privado/`, por lo que solo
    aparecen en los renders locales (§E.2).
- **Clase de dato:** DOC-LA, como observación visual. No tienen escala, así
  que **no se miden cotas sobre ellas**.
- **Metadatos EXIF** (comprobados con `mdls`): cámara Panasonic DMC-FZ18;
  3264 × 2448 px; sin coordenadas GPS.

| ID | Fichero (`privado/`) | Fecha EXIF | Qué se ve | Uso docente previsto |
|:--|:--|:--|:--|:--|
| FOT-01 | `P1060023.JPG` (vertical) | 2013-04-15 | Extremo de un colector. Pilono de perfiles galvanizados en celosía sobre zapata circular. Brazos estampados en voladizo desde el tubo de torsión. Soportes del tubo receptor y tubería aislada con codos que acompañan el giro | E00 (componentes y terminología); F02/E02 (brazo como voladizo); F04/E04 (apoyos) |
| FOT-02 | `P1060024.JPG` | 2013-04-15 | Fila de colectores con sus pilonos intermedios y la tubería de campo sobre soportes. Se repiten los soportes del receptor a lo largo del colector | F00 (escala del campo y módulos repetidos); especificación §3.4 |
| FOT-03 | `P1060026.JPG` | 2013-04-15 | Cara posterior: brazos de chapa estampada aligerada, con aberturas triangulares, atornillados a las facetas y unidos al tubo de torsión. A la derecha, el apoyo sobre el pilono | E02/E03 (brazo y refuerzo); F05 (del modelo de barra a una pieza 2D que pide MEF) |
| FOT-04 | `P1060027.JPG` | 2013-04-15 | Vista general del campo con los espejos girados, los brazos vistos por detrás y las tuberías de campo | F00 (contexto); E05 (orientación θ y peso propio) |
| FOT-05 | `P1060030.JPG` | 2013-04-15 | Filas paralelas con los espejos inclinados y sus sombras sobre el terreno | Orientación respecto a la gravedad y separación entre filas (F00, E05) |

**Observaciones útiles para la especificación (cualitativas, sin cotas):**

- Las fotos son coherentes con la estructura documentada de SENERtrough
  (G-05): tubo de torsión con brazos de chapa estampada en voladizo a ambos
  lados.
- Respaldan el modelo de brazo aislado de E02 y la idea de refuerzo de E03.
- Los pilonos son celosías de perfiles sobre cimentación puntual.

### E.2 Publicación en el libro sin que las fotos estén en el repositorio

**Decisiones del profesor (2026-11-28):**

- las fotos se pueden renderizar con referencia a la central;
- **no pueden estar disponibles para descarga en el repositorio**;
- **se guardan solo en la carpeta local**, sin repositorio privado ni
  servidor externo.

Reglas (se implementan en la Fase 1):

1. **Originales.** Permanecen en `privado/`, fuera de Git, y nunca se copian
   tal cual al sitio.
2. **Derivados web.** Un script los genera en `assets/fotos-privadas/`,
   carpeta ignorada por Git:
   - anchura ≤ 1600 px;
   - sin metadatos EXIF;
   - comprimidos;
   - con texto alternativo.
3. **Componente de figura.** Muestra la foto si el derivado existe y, si no,
   una alternativa textual. Así un render sin fotos sigue siendo correcto y
   útil.
4. **Pie obligatorio, que identifica la central:** «Central termosolar La
   Africana (Posadas, Córdoba). Fotografía: R. Castro Triguero, abril de
   2013». La ubicación procede de T-10.
5. **Comprobaciones:**
   - `check_site.py` verificará que en el sitio no hay originales ni
     imágenes con EXIF;
   - **ya activo:** `tests/test_privacidad.py` falla si Git versiona algo de
     `privado/` o de `assets/fotos-privadas/`, y `.gitignore` ignora ambas
     carpetas.

**Dónde se guardan (decisión del profesor, 2026-11-28).** Solo en la carpeta
local `privado/` del ordenador del profesor. No se usará repositorio privado,
servidor externo ni rama `gh-pages`.

**Consecuencias:**

- **Renders locales.** Las fotos aparecen en las vistas previas y en el
  material proyectado en clase.
- **Sitio de GitHub Pages.** Se construye en GitHub Actions desde el
  repositorio público, donde las fotos no existen. Allí el componente de
  figura muestra la **alternativa textual**: descripción y pie con la
  referencia a la central. Ninguna página queda rota.
- **Única forma de tener las fotos en Pages manteniéndolas en local:**
  ejecutar la publicación en el propio ordenador con un *runner*
  autoalojado de GitHub Actions. **No se recomienda**, porque un *runner*
  autoalojado en un repositorio público expone ese ordenador a código de
  terceros. No se adopta salvo decisión expresa del profesor.

---

## Parte F. Bibliografía docente verificada (BD-xx)

Libros de texto que los capítulos citan como lectura de apoyo. Se registran
solo los datos comprobados en una fuente fiable. Se citan, no se copian, y
su convenio de signos puede no coincidir con ADR-010.

**Ampliación del 2026-12-03 (BD-02 a BD-09 y actualización de BD-01).**
Propuesta de la sesión «Bibliografía», integrada por la coordinadora con la
aprobación del profesor. Consultas directas: página del autor
(https://cervera.rmee.upc.edu/, sección «Teaching Books») y fichas de la
librería de CIMNE (https://books.cimne.com/). Consultas secundarias:
catálogos de biblioteca y resultados de búsqueda que citan páginas de
créditos, sin abrir la ficha original. No se pudieron consultar
ResearchGate (HTTP 403) ni los PDF del autor (se sirven como descarga).
**Los DOI `10.13140/RG.*` de BD-02 a BD-04 se resolvieron en DataCite**
(https://api.datacite.org/dois/<DOI>, 2026-12-03, comprobado por la sesión
«Bibliografía» y de nuevo por la coordinadora): título, autores, editorial y
año coinciden. DataCite no da ISBN, edición ni mes; esos datos salen de la
página del autor o de la librería.
Ningún convenio de signos se ha contrastado con ADR-010. Todos los manuales
son de derechos reservados: se citan y se enlazan, nunca se copian texto ni
figuras.

| ID | Entrada | Año | Fuente (URL) | Estado | Notas / capítulo |
|---|---|---|---|---|---|
| BD-01 | M. Cervera y E. Blanco, *Resistencia de Materiales*, Barcelona, Ediciones CIMNE. ISBN 978-84-944244-4-1, 302 pp. | febrero de 2015 | Página del autor, sección «Teaching Books»: https://cervera.rmee.upc.edu/#books (enlaza https://www.researchgate.net/publication/309763299_Resistencia_de_Materiales) · Librería: https://books.cimne.com/product/resistencia-de-materiales-digital/ | verificado (título, autores y año en la página del autor, texto literal, 2026-11-28; editorial, ISBN y páginas en la librería, 2026-12-03) | F00 (recuperación de ERM-I) y F01. La librería da «Year of publication: 2021» para la versión digital; el autor, febrero de 2015. © CIMNE 2015 y DL B-19106-2015: verificado (sec.). Número de edición: no consta. La misma página del autor lista *Strength of Materials* (CIMNE, julio de 2023) y el Libro 1 de UPC (BD-03). **Licencia:** no abierta (© CIMNE). **Pendientes:** índice y convenio de V y M. |
| BD-02 | E. Blanco, M. Cervera y B. Suárez, *Análisis Matricial de Estructuras*, 2.ª ed., Barcelona, Ediciones CIMNE. DOI 10.13140/RG.2.1.1391.8564. | junio de 2015 | https://cervera.rmee.upc.edu/ («2ª edición, Junio, 2015», con el DOI) | verificado (autores, edición, mes, año y DOI en la página del autor; título, autores, editorial y año en DataCite, 2026-12-03); ISBN 978-84-944244-5-8: verificado (sec.) | 1.ª ed.: CIMNE, 2007, ISBN 978-84-96736-07-5, 223 pp. (https://books.cimne.com/product/analisis-matricial-de-estructuras/, verificado). Índice de 2007: método de rigidez, tipologías de barras, matrices de rigidez y equilibrio, subestructuras. Candidato principal para F04, y para F03 en el paso de flexibilidad a rigidez. **Pendientes:** licencia y convenio de signos. |
| BD-03 | M. Cervera y E. Blanco, *Mecánica de Estructuras. Libro 1: Resistencia de Materiales*, Barcelona, Edicions UPC (col. Politex). DOI 10.13140/RG.2.1.4664.1763. | septiembre de 2002 | https://cervera.rmee.upc.edu/ | verificado (autores, colección, mes, año y DOI en la página del autor; título, autores, editorial y año en DataCite, 2026-12-03) | ISBN en catálogos (sec.): 84-8301-622-2 (registro de una ed. de 2001) y 978-84-8301-622-0 (librería, 2002). F00 y F01. **Pendientes:** edición e ISBN de la impresión citada. |
| BD-04 | M. Cervera y E. Blanco, *Mecánica de Estructuras. Libro 2: Métodos de Análisis*, Barcelona, Edicions UPC (col. Politex). DOI 10.13140/RG.2.1.1530.7362. | enero de 2003 | https://cervera.rmee.upc.edu/ | verificado (autores, colección, mes, año y DOI en la página del autor; título, autores, editorial y año en DataCite, 2026-12-03) | ISBN 84-8301-635-4 / 978-84-8301-635-0: verificado (sec., librerías). Una guía de la UPC asocia el ISBN 84-8301-623-0 a una «2.ª ed., 2002» de *Mecánica de estructuras*: sin resolver. La guía docente de FIM fecha este volumen en 2002; el autor, en enero de 2003. F02 y F03. **Pendientes:** edición e ISBN de la impresión citada. |
| BD-05 | M. Cervera y E. Blanco, *Mecánica de Estructuras*, Barcelona, Ediciones CIMNE. ISBN 978-84-942844-8-9, 430 pp. | julio de 2014 | Autor: https://cervera.rmee.upc.edu/ · Librería: https://books.cimne.com/product/mecanica-de-estructuras/ | verificado (2026-12-03) | **No figura en la guía docente de FIM.** Índice según la librería: equilibrio y compatibilidad; esfuerzos y movimientos; trabajo virtual; energía de deformación; métodos de flexibilidad y de rigidez; estructuras articuladas y reticuladas. Que sea la versión CIMNE posterior a BD-03 y BD-04 es una inferencia, no un dato verificado. Candidato para F02–F04, a decisión del profesor. **Pendientes:** licencia y convenio de signos. |
| BD-06 | M. Cervera y J. M. González, *Mecánica Avanzada de Estructuras*, Barcelona, Ediciones CIMNE. ISBN 978-84-121101-3-5, 335 pp. | septiembre de 2020 (autor); 2021 (librería) | Autor: https://cervera.rmee.upc.edu/ · Librería: https://books.cimne.com/product/mecanica-avanzada-de-estructuras-digital/ | verificado (2026-12-03) | Según la descripción del editor, leída solo en parte: líneas de influencia y envolventes; arcos y cables; pandeo y análisis de segundo orden, también matricial. Supone conocida *Mecánica de Estructuras*. Fuera del núcleo: «Para profundizar» en F04 y F05 (pandeo). La guía docente de FIM la fecha en 2020. |
| BD-07 | R. Aguiar Falconí, *Análisis matricial de estructuras: con CEINCI-LAB*, 4.ª ed., Sangolquí (Ecuador), Universidad de las Fuerzas Armadas–ESPE. ISBN 978-9942-9927-4-1, 676 pp. | 2014 (prefacio de septiembre de 2014) | Catálogo ULEAM: https://biblio.uleam.edu.ec/cgi-bin/koha/opac-detail.pl?biblionumber=7850 | verificado (sec.) | Hay otro ISBN, 978-9978-301-27-2, aparentemente de una versión digital: sin aclarar. **No usar como fuente** los sitios de descarga que aparecen en las búsquedas, porque no son del autor ni del editor. Incluye código propio (CEINCI-LAB, MATLAB), que se trata como documentación según ADR-001. F04. |
| BD-08 | S. P. Timoshenko y J. N. Goodier, *Theory of Elasticity*, 3.ª ed., Nueva York, McGraw-Hill. xxiv + 567 pp. ISBN 0-07-064720-8. | 1970 | Catálogos de biblioteca, p. ej. https://nantilus.univ-nantes.fr/vufind/Record/PPN014193566/Description | verificado (sec.) | Algún registro la fecha en 1969 con © 1970. Hay otras impresiones con otro ISBN (p. ej. 0-07-085805-5, serie internacional): se citará la que tenga el profesor. F01 la cita hoy sin registro BD. **Pendientes:** impresión concreta y convenio de signos (texto de elasticidad; probablemente no afecte a V y M). |
| BD-09 | J. M. Gere y S. P. Timoshenko, *Mechanics of Materials*. | **pendiente** | Ediciones localizadas (sec.): 3.ª ed., Boston, PWS-Kent, 1990, ISBN 0-534-92174-4; 4.ª ed., PWS, 1996 o 1997 (año discrepante), ISBN 0-534-93429-3 | pendiente | F02 cita hoy «Timoshenko y Gere», sin edición, año ni páginas. En las ediciones localizadas **Gere es el primer autor**; desde la 7.ª ed. el coautor es Goodno, no Timoshenko. **El profesor debe fijar la edición** que tiene. Mientras tanto, no citarla con datos concretos; alternativa propuesta: BD-04 o BD-05. |

### F.1 Bibliografía complementaria de la guía docente (no citada en el libro)

| Obra | Estado | Datos |
|---|---|---|
| J. M. Iglesias Rodríguez, *Análisis matricial de estructuras de barras*, Lleida, Edicions de la Universitat de Lleida, col. Eines 16, 1997 | verificado (sec.) | e-ISBN 978-84-8409-711-2; 147 pp. (catálogo de biblioteca). ISBN impreso: pendiente |
| M. Durán Lillo, *Análisis matricial de estructuras*, La Serena, Ed. Universidad de La Serena, 2019 | verificado (sec.) | Libro electrónico (catálogo de biblioteca). ISBN: no localizado |
| J. C. Molina Villegas, *Análisis estructural: métodos clásicos y matriciales*, Bogotá, Ecoe Ediciones | verificado (sec.) | 1.ª ed. de octubre de 2021 (la guía dice 2022); ISBN 978-958-503-118-0, e-ISBN 978-958-503-119-7 |
| «Análisis matricial de estructuras» (2020), *Formación Universitaria* 13(2), DOI 10.4067/S0718-500620200001 | pendiente (no localizado) | El DOI parece incompleto: más bien identifica un número en SciELO que un artículo. No usar sin aclarar |

### F.2 Discrepancias con la guía docente de FIM

No afectan al libro; se anotan para una posible corrección de la guía, que
decide el profesor.

1. El Libro 2 de Cervera y Blanco (BD-04) es de enero de 2003, no de 2002.
2. *Mecánica Avanzada de Estructuras* (BD-06): el autor da 2020 y la
   librería 2021. Ambas fechas son defendibles; conviene unificar.
3. Molina Villegas: 2021, no 2022.
4. La entrada de *Formación Universitaria* no se localiza.

---

## Pendientes principales

1. Apertura y focal oficiales de SENERtrough (ficha técnica de Sener).
2. Título y paginación de Mohr (1874), de Clapeyron (1857) y de Cauchy (1827/28).
3. Año de la 1.ª edición de Müller-Breslau y de Mariotte.
4. Tamaño total y estabilidad de las URL de D-02 tras el cambio de dominio de NREL.
5. Zona eólica de Posadas en el CTE y vigencia del DB SE-A.
6. Convenio de signos de BD-01 a BD-08 frente a ADR-010: requiere los
   ejemplares del profesor.
7. Edición de *Mechanics of Materials* (BD-09) que cita F02, y registro de
   BD-08 en la cita de F01.
8. Manual de referencia de F03 y F04 (candidatos: BD-02, BD-04 y BD-05), a
   decisión del profesor.
9. Manual de MEF verificado para F05: ninguno de la guía lo es. La librería
   de CIMNE ofrece una traducción del vol. 2 de Zienkiewicz y Taylor, *El
   método de los elementos finitos*, con datos sin verificar.
10. ISBN y edición de las impresiones de BD-03 y BD-04.

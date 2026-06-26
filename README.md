# Proyecto Movies

Proyecto de análisis de datos sobre la industria cinematográfica, construido sobre **The Movies Dataset** de Rounak Banik (Kaggle). El objetivo es demostrar un flujo completo de trabajo analítico: limpieza de datos, modelado relacional, consultas SQL avanzadas y visualización en Power BI.

Este proyecto forma parte del portfolio profesional de Verónica Canzani, analista de datos en transición desde un background financiero (conciliaciones y pagos). El diferenciador frente a otros portfolios es la lectura de negocio aplicada a los datos: no solo estadística descriptiva, sino métricas con impacto financiero real.

---

## Tecnologías utilizadas

- **Python** (pandas, ast) — limpieza y normalización de archivos con columnas anidadas
- **Power Query (Excel)** — limpieza de archivos de estructura plana
- **PostgreSQL 18** — base de datos relacional, carga y consultas
- **DBeaver** — cliente SQL para consultas y validación
- **Power BI** — visualización y dashboard final

---

## Estrategia de limpieza por herramienta

La elección de cada herramienta responde a las características específicas de cada archivo, no a una preferencia arbitraria:

**Power Query (Excel)** — Se utilizó para los archivos `links` y `keywords`, de estructura plana y tamaño manejable, sin columnas anidadas. En estos casos, una limpieza visual y reproducible en Power Query resultó suficiente y eficiente.

**Python (pandas)** — Se utilizó para `movies_metadata` y `credits`, ya que ambos contienen columnas anidadas en formato de diccionario Python (por ejemplo, `genres`, `production_companies`, `cast` y `crew`). Estas estructuras requieren un parseo programático con `ast.literal_eval` para extraer y normalizar su contenido en tablas independientes, algo que las herramientas visuales no resuelven de forma confiable.

**SQL (PostgreSQL)** — Se utilizó para `ratings`, que contiene aproximadamente 26 millones de filas. Su volumen excede la capacidad práctica de Excel y de un flujo en memoria con pandas, por lo que se carga directamente en PostgreSQL y se procesa con consultas SQL.

---

## Modelo de datos

El proyecto utiliza un modelo relacional normalizado, compuesto por las siguientes tablas:

**Tabla principal:**
- `movies` — una fila por película (id, imdb_id, title, budget, revenue, release_date, runtime, popularity, vote_average, vote_count, original_language, status)

**Catálogos + tablas puente (relaciones muchos-a-muchos):**
- `genres` (catálogo) + `movie_genres` (puente)
- `production_companies` (catálogo) + `movie_production_companies` (puente)

**Tablas puente simples:**
- `movie_production_countries` (movie_id, country_iso, country_name)
- `movie_spoken_languages` (movie_id, language_iso, language_name)
- `movie_keywords` (movie_id, keyword)
- `movie_cast` (movie_id, actor_name, character_name, gender, cast_order)
- `movie_crew` (movie_id, name, job, department, gender)

**Tablas de enlace y valoración:**
- `links` (movie_id, imdb_id, tmdb_id)
- `ratings` (user_id, movie_id, rating, timestamp)

---

## Vistas SQL (métricas de análisis)

Se desarrollaron 10 vistas de análisis, organizadas en tres niveles:

### Contexto de confiabilidad (leer antes de interpretar ROI)
| Vista | Descripción |
|---|---|
| `v_cobertura_financiera_por_genero` | % de películas con budget y revenue disponibles por género |
| `v_cobertura_financiera_por_productora` | % de películas con budget y revenue disponibles por productora |

### Métricas base
| Vista | Descripción |
|---|---|
| `v_roi_general` | Top películas más y menos rentables (x_veces_invertido) |
| `v_roi_por_genero` | Rentabilidad promedio por género con película mejor y peor retorno |
| `v_roi_por_productora` | Rentabilidad promedio por compañía productora |
| `v_productoras_volumen_calidad` | Productoras con mayor volumen y mejor vote_average |

### Métricas diferenciadas
| Vista | Descripción |
|---|---|
| `v_evolucion_generos_por_decada` | Evolución de géneros por década (1895-2019) |
| `v_roi_por_actor_protagonico` | ROI de películas según el actor protagonista (cast_order = 0) |
| `v_colaboraciones_director_actor` | Duplas director-actor con 3+ colaboraciones |
| `v_roi_por_genero_y_decada` | Rentabilidad cruzada por género y época |
| `v_concentracion_mercado_productoras` | Concentración de mercado con % acumulado por productora |
| `v_consistencia_directores` | Consistencia de directores medida por desvío estándar de vote_average |

---

## Nota sobre el indicador x_veces_invertido

En las vistas de rentabilidad se utiliza `x_veces_invertido` en lugar de ROI porcentual.

**x_veces_invertido = revenue / budget**

Un valor de 15.3 significa que la película generó $15.3 por cada $1 de presupuesto invertido. **No es un porcentaje.** Se eligió este formato porque el ROI porcentual genera números de difícil interpretación cuando el presupuesto es muy bajo en relación a la recaudación.

---

## Hallazgo destacado: concentración de mercado

Las top 5 productoras — Warner Bros., Universal Pictures, Paramount Pictures, Twentieth Century Fox y Walt Disney Pictures — concentran el **51.3% del revenue total** registrado en el dataset. Más de la mitad del revenue está en solo 5 compañías, lo que refleja la alta concentración típica de industrias con grandes barreras de entrada (presupuestos de producción y distribución elevados).

Amblin Entertainment (productora de Steven Spielberg) aparece en el puesto 8 con solo 57 películas pero $16.9 mil millones acumulados — la mayor eficiencia por película entre las productoras con volumen significativo.

*Nota: estos porcentajes corresponden al subconjunto del dataset con datos financieros completos (budget ≥ $1M, revenue ≥ $1M), no a la industria cinematográfica en su totalidad.*

---

## Hallazgo destacado: consistencia entre vistas

Tobin Bell aparece como el segundo actor con mayor retorno promedio (15.3x en 6 películas como protagonista), impulsado principalmente por la saga *Saw*. Esto es consistente con la vista de rentabilidad por género, donde Horror es el segundo género más rentable (5.9x promedio). *Saw* en particular registra un retorno de aproximadamente 32x — un caso extremo de bajo presupuesto y alta recaudación que ilustra por qué Horror lidera en rentabilidad relativa.

---

## Limitaciones conocidas del dataset

### Datos financieros (budget y revenue)
- `budget`: 80.4% de valores en cero, convertidos a NULL (dato no informado, no presupuesto real de cero).
- `revenue`: 83.7% de valores en cero, convertidos a NULL por la misma razón.
- El análisis de ROI trabaja sobre el subconjunto con budget ≥ $1M y revenue ≥ $1M (4.633 películas, 10.2% del total).
- El revenue proviene de TMDB, una base de datos colaborativa. En validaciones manuales se detectaron casos donde el revenue registrado es significativamente menor al valor real reportado por otras fuentes, especialmente en producciones no anglosajonas o de distribución limitada. Los resultados de ROI deben interpretarse como tendencias relativas, no como cifras absolutas.

### Sesgo de cobertura financiera
Los géneros y productoras con mayor cobertura de datos financieros tienden a ser los de mayor presupuesto y distribución masiva. Los géneros independientes o de nicho tienen menor representación en el análisis de ROI. Las vistas `v_cobertura_financiera_por_genero` y `v_cobertura_financiera_por_productora` permiten evaluar este sesgo antes de interpretar los resultados.

### Cobertura de tablas puente
Las tablas puente tienen cobertura parcial:
- 31.6% de las películas no tienen keywords
- 26.1% no tienen productora registrada
- 13.8% no tienen país de producción
- 8.4% no tienen idioma registrado
- 5.4% no tienen géneros asignados
- 5.3% no tienen cast registrado

Todas las vistas que cruzan estas tablas usan LEFT JOIN para no excluir películas sin datos.

### Películas con múltiples géneros
Una misma película puede pertenecer a varios géneros simultáneamente. En las vistas que analizan por género, cada película se cuenta una vez por cada género asignado. El conteo de películas por género no representa un conteo único de películas.

### Registros descartados en limpieza
- 3 filas con datos corruptos (desplazamiento de columnas por error de escape en el CSV original)
- 17 filas duplicadas de forma exacta
- 13 filas con `id` repetido pero contenido divergente (se conservó la primera ocurrencia)
- 4 registros anteriores a 1895 (experimentos fotográficos del siglo XIX, no cine comercial)

### Vistas descartadas
**Comparación vote_average TMDB vs MovieLens** y **Comparación de fuentes de votación por género**: se descartaron por falta de validez metodológica. La asimetría en el volumen de votos por película entre ambas plataformas invalida la comparación. Casos como *Totally Blonde* (2 votos en TMDB vs 3.420 en MovieLens) ilustran que las diferencias reflejan tamaño de muestra, no sesgo real de audiencia.

---

## Estructura del repositorio

```
proyecto-movies/
├── datos_originales/       ← archivos originales de Kaggle (no modificados)
├── datos_limpios/          ← CSVs procesados y normalizados
├── scripts/                ← scripts Python de limpieza y diagnóstico
├── queries_sql/            ← scripts SQL de creación de tablas y vistas
├── docs/                   ← notas_metodologia.md
└── README.md
```

---

## Proyecto futuro

Modelo predictivo de ROI por actor y género usando los datos limpios de este proyecto como base de entrenamiento (Python, scikit-learn). Descartado del alcance actual para mantener el foco en SQL y visualización.

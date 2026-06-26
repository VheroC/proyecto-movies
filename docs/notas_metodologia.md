# Notas metodológicas — Proyecto Movies

Este documento registra las decisiones técnicas tomadas durante el proyecto, incluyendo el razonamiento detrás de cada elección. A diferencia del README (que muestra solo el resultado final), este documento muestra el proceso completo.

---

## movies_metadata.csv — Procesamiento y decisiones técnicas

### Herramienta utilizada
Se procesó con Python (pandas + ast.literal_eval), por las mismas razones que `credits.csv`: contiene columnas con estructuras anidadas en formato de diccionario Python (`genres`, `belongs_to_collection`, `production_companies`, `production_countries`, `spoken_languages`), que Power Query no interpreta de forma confiable.

### Diagnóstico inicial (sobre 45.466 filas originales)

| Hallazgo | Cantidad |
|---|---|
| Filas con `id` no numérico (corruptas) | 3 |
| Filas 100% duplicadas | 17 |
| Valores de `id` repetidos (antes de limpieza) | 30 |
| `budget` = 0 | 36.573 (80.4%) |
| `revenue` = 0 | 38.052 (83.7%) |

### Filas corruptas (3 registros)
Tres registros presentan el contenido desplazado una columna a la derecha: el campo `id` contiene una fecha (ej. `1997-08-20`) en lugar de un identificador numérico, y los campos siguientes también están corridos. La causa es un carácter sin escapar en un campo de texto del CSV original (probablemente `overview`). Representan el 0.0066% del total y no son recuperables de forma confiable. Se descartaron.

### IDs repetidos (13 grupos, 26 filas)
Tras eliminar las 3 filas corruptas y los 17 duplicados exactos, quedaron 13 valores de `id` que aparecen en 2 filas con contenido distinto. Se inspeccionaron manualmente los 13 grupos:

- En 11 de los 13 grupos, ambas filas son idénticas en todos los campos relevantes.
- En 2 grupos (`id` 10991 — "Pokémon: Spell of the Unknown" — y `id` 15028 — "Clockstoppers"), la única diferencia es `vote_count`, con una diferencia de 1 voto entre ambas versiones.

**Regla aplicada:** se conserva la primera ocurrencia (índice más bajo) de cada grupo. El impacto es una diferencia de 1 voto en 2 películas sobre 45.433 registros finales — estadísticamente insignificante.

**Alcance de la verificación:** esta verificación se realizó sobre los campos planos de `movies`. No se comparó el contenido de las columnas anidadas entre ambas filas de cada grupo repetido.

### Columnas anidadas — estructura confirmada

| Columna | Campos por elemento |
|---|---|
| `genres` | id, name |
| `production_companies` | name, id |
| `production_countries` | iso_3166_1, name |
| `spoken_languages` | iso_639_1, name |

`belongs_to_collection` se descartó completamente (90% de valores nulos).

### Decisiones de modelado

- **Genres y production_companies:** patrón catálogo + puente (los IDs venían en el dataset original).
- **Production_countries y spoken_languages:** puente simple con código ISO y nombre (sin catálogo separado).
- **Cast_order:** se renombró desde `orden` para evitar conflicto con la palabra reservada `ORDER` en SQL.
- **Columnas descartadas de movies:** original_title, overview, tagline, homepage, poster_path, adult, video, belongs_to_collection.
- **Status:** se conserva como herramienta de filtrado, no como variable de análisis. Permite distinguir películas Released con revenue = 0 (dato faltante) de películas no estrenadas con revenue = 0 (cero legítimo).

### Resultado del procesamiento

| Tabla generada | Filas |
|---|---|
| movies | 45.433 |
| genres | 20 |
| movie_genres | 91.015 |
| production_companies | 23.692 |
| movie_production_companies | 70.464 |
| movie_production_countries | 49.368 |
| movie_spoken_languages | 53.266 |

Verificación: 45.466 − 3 − 17 − 13 = 45.433 ✅

---

## credits.csv — Procesamiento y decisiones técnicas

### Herramienta utilizada
Python (pandas + ast.literal_eval). Las columnas `cast` y `crew` contienen listas de diccionarios Python con comillas simples — no son JSON estándar y no pueden parsearse con herramientas visuales de forma confiable.

### Problema detectado: parsing por comas
Un intento inicial de parseo por separación de comas falló por nombres con apóstrofes (ej. Kelly O'Connell). La solución fue `ast.literal_eval`, que interpreta la estructura como Python nativo sin depender de separadores de texto.

### Unificación de idioma en columnas
`movie_cast` se generó inicialmente con nombres de columnas en español (`nombre_actor`, `personaje`, `genero`, `orden`). Se corrigió con un script de renombrado para mantener consistencia con el resto del esquema en inglés.

### Resultado del procesamiento

| Tabla generada | Filas |
|---|---|
| movie_cast | 562.044 |
| movie_crew | 463.706 |

---

## Carga a PostgreSQL — decisiones técnicas

### Encoding
Al cargar los CSV se detectó un error de encoding (byte 0x81 en la fila 18607 de movies.csv, correspondiente a un título en griego). Se resolvió reescribiendo todos los CSV en UTF-8 con BOM (utf-8-sig) usando pandas con lectura en latin1. Los caracteres especiales (griego, cirílico, etc.) se conservaron correctamente.

**Excepción:** algunos nombres de productoras con caracteres especiales europeos (ej. "Pathé" → "PathAA©", "France 2 Cinéma" → "France 2 CinAA©ma") no se corrigieron completamente. Es un problema cosmético en nombres específicos que no afecta los cálculos. Se documenta como limitación conocida.

### Tipos de dato ajustados post-carga
- `vote_count` en tabla `movies`: cambiado de INTEGER a NUMERIC (venía como 5415.0 en el CSV).
- `tmdb_id` en tabla `links`: cambiado de INTEGER a NUMERIC (venía como 862.0 en el CSV).

### Separador de archivos
`links.csv` y `keywords.csv` usan punto y coma (;) como separador, no coma. Se especificó en el comando `\copy` con `DELIMITER ';'`.

---

## Filtros aplicados en vistas de ROI

### Decisión de filtros mínimos
Se aplicaron filtros de calidad a las vistas de rentabilidad tras detectar datos incorrectos en validación manual:

| Filtro | Valor | Razón |
|---|---|---|
| budget mínimo | $1.000.000 | Presupuestos menores casi siempre son placeholders o datos incorrectos |
| revenue mínimo | $1.000.000 | Revenues muy bajos con budgets altos detectados como incorrectos en validación |

**Validación:** se verificaron manualmente 2 registros contra fuentes externas (Google) con resultados consistentes. No se realizó una validación exhaustiva del dataset completo. El budget es generalmente confiable; el revenue tiende a estar subregistrado, especialmente en producciones no anglosajonas.

**Resultado:** 4.633 películas cumplen ambos filtros (10.2% del total de 45.433).

---

## Cobertura de tablas puente (verificada post-carga)

| Tabla | Películas sin datos | % |
|---|---|---|
| movie_keywords | 14.353 | 31.6% |
| movie_production_companies | 11.871 | 26.1% |
| movie_production_countries | 6.282 | 13.8% |
| movie_spoken_languages | 3.830 | 8.4% |
| movie_genres | 2.442 | 5.4% |
| movie_cast | 2.415 | 5.3% |
| movie_crew | 772 | 1.7% |

---

## Decisiones de diseño de vistas

### Indicador x_veces_invertido
Se eligió `revenue / budget` como indicador de rentabilidad en lugar del ROI porcentual clásico `(revenue - budget) / budget * 100`. El ROI porcentual genera números extremadamente grandes (ej. 65.284%) cuando el presupuesto es bajo en relación a la recaudación, lo que dificulta la interpretación. `x_veces_invertido` es más intuitivo: un valor de 15.3 significa que la película generó $15.3 por cada $1 invertido.

### Exclusión de actores-directores en colaboraciones
La vista `v_colaboraciones_director_actor` excluye los casos donde el director y el actor son la misma persona (actores-directores como Woody Allen, Clint Eastwood, Charlie Chaplin). Estas personas aparecían como sus propias "colaboraciones", lo que no tiene sentido analítico para medir duplas de trabajo.

### Filtro temporal en vistas por década
Se excluyen películas anteriores a 1895 (primer cine público, hermanos Lumière) y posteriores a 2019. Las 4 películas anteriores a 1895 en el dataset son experimentos fotográficos del siglo XIX (Sallie Gardner at a Gallop, Passage of Venus, Buffalo Running, Man Walking Around a Corner), no cine comercial. La década del 2020 se excluye por estar incompleta en el dataset.

### Vistas descartadas
**Comparación vote_average TMDB vs MovieLens** y **Comparación de fuentes de votación por género**: descartadas por falta de validez metodológica. La asimetría en el volumen de votos por película entre ambas plataformas invalida la comparación. El caso de *Totally Blonde* (2 votos en TMDB vs 3.420 en MovieLens) ilustra que las diferencias reflejan tamaño de muestra, no sesgo real de audiencia. Presentar esta comparación llevaría a conclusiones engañosas.

---

## Proyecto futuro

Modelo predictivo de ROI por actor y género (Python, scikit-learn), usando el dataset limpio de este proyecto como base de entrenamiento. Descartado del alcance actual para mantener el foco en SQL y visualización.

-- ============================================================
-- PROYECTO MOVIES - VISTAS DE ANÁLISIS
-- ============================================================


-- ============================================================
-- VISTA 12: Cobertura de datos financieros por género
-- Muestra qué % de películas de cada género tiene budget Y
-- revenue cargados. Permite evaluar la confiabilidad del ROI
-- antes de interpretarlo por género.
-- ============================================================
CREATE VIEW v_cobertura_financiera_por_genero AS
SELECT
    g.genre_name AS genero,
    COUNT(m.id) AS total_peliculas,
    COUNT(CASE WHEN m.budget IS NOT NULL AND m.revenue IS NOT NULL THEN 1 END) AS con_datos_financieros,
    ROUND(
        COUNT(CASE WHEN m.budget IS NOT NULL AND m.revenue IS NOT NULL THEN 1 END) * 100.0
        / COUNT(m.id), 1
    ) AS pct_cobertura
FROM movies m
JOIN movie_genres mg ON m.id = mg.movie_id
JOIN genres g ON mg.genre_id = g.genre_id
GROUP BY g.genre_name
ORDER BY pct_cobertura DESC;

-- ============================================================
-- VISTA 13: Cobertura de datos financieros por productora
-- Muestra qué porcentaje de películas de cada productora tiene
-- budget Y revenue disponibles. Confirma el sesgo de cobertura:
-- las grandes productoras tienen mayor proporción de datos
-- financieros que las independientes.
-- Solo incluye productoras con 5 o más películas en el dataset.
-- ============================================================
CREATE VIEW v_cobertura_financiera_por_productora AS
SELECT
    pc.company_name AS productora,
    COUNT(m.id) AS total_peliculas,
    COUNT(CASE WHEN m.budget IS NOT NULL AND m.revenue IS NOT NULL THEN 1 END) AS con_datos_financieros,
    ROUND(
        COUNT(CASE WHEN m.budget IS NOT NULL AND m.revenue IS NOT NULL THEN 1 END) * 100.0
        / COUNT(m.id), 1
    ) AS pct_cobertura
FROM movies m
JOIN movie_production_companies mpc ON m.id = mpc.movie_id
JOIN production_companies pc ON mpc.company_id = pc.company_id
GROUP BY pc.company_name
HAVING COUNT(m.id) >= 5
ORDER BY pct_cobertura DESC;

-- ============================================================
-- VISTA 1: ROI general — top películas más y menos rentables
-- Calcula el retorno sobre inversión como multiplicador:
-- x_veces_invertido = revenue / budget
-- NOTA: x_veces_invertido indica cuántas veces se recuperó
-- la inversión. Ejemplo: 15.3 significa que la película generó
-- $15.3 por cada $1 de presupuesto invertido. NO es un porcentaje.
-- Filtros aplicados:
--   - budget >= $1.000.000 (elimina presupuestos no representativos)
--   - revenue >= $1.000.000 (elimina datos incorrectos o incompletos
--     detectados en validación manual contra fuentes externas)
--   - ambos campos deben tener valor (no nulos)
-- Resultado: 4.633 películas (10.2% del dataset total).
-- Limitación: revenue proviene de TMDB (base colaborativa) y puede
-- contener valores incompletos, especialmente en producciones no
-- anglosajonas o de distribución limitada.
-- ============================================================
CREATE VIEW v_roi_general AS
SELECT
    id,
    title,
    release_date,
    budget,
    revenue,
    ROUND(revenue / budget, 1) AS x_veces_invertido,
    original_language,
    status
FROM movies
WHERE budget IS NOT NULL
  AND revenue IS NOT NULL
  AND budget >= 1000000
  AND revenue >= 1000000
ORDER BY x_veces_invertido DESC;

-- ============================================================
-- VISTA 2: Rentabilidad promedio por género
-- Calcula el promedio de x_veces_invertido por género, más la
-- película con mejor y peor retorno de cada género.
-- x_veces_invertido = revenue / budget (no es un porcentaje).
-- Mismos filtros que v_roi_general: budget >= $1M y
-- revenue >= $1M para consistencia y confiabilidad.
-- Solo géneros con al menos 10 películas con datos financieros.
-- ============================================================
CREATE VIEW v_roi_por_genero AS
WITH base AS (
    SELECT
        m.id,
        m.title,
        g.genre_name,
        ROUND(m.revenue / m.budget, 1) AS x_veces_invertido
    FROM movies m
    JOIN movie_genres mg ON m.id = mg.movie_id
    JOIN genres g ON mg.genre_id = g.genre_id
    WHERE m.budget >= 1000000
      AND m.revenue >= 1000000
      AND m.budget IS NOT NULL
      AND m.revenue IS NOT NULL
),
stats AS (
    SELECT
        genre_name AS genero,
        COUNT(id) AS total_peliculas,
        ROUND(AVG(x_veces_invertido), 1) AS x_veces_invertido_promedio,
        MIN(x_veces_invertido) AS peor_retorno,
        MAX(x_veces_invertido) AS mejor_retorno
    FROM base
    GROUP BY genre_name
    HAVING COUNT(id) >= 10
)
SELECT
    s.genero,
    s.total_peliculas,
    s.x_veces_invertido_promedio,
    s.peor_retorno,
    (SELECT title FROM base WHERE genre_name = s.genero 
     AND x_veces_invertido = s.peor_retorno LIMIT 1) AS pelicula_peor_retorno,
    s.mejor_retorno,
    (SELECT title FROM base WHERE genre_name = s.genero 
     AND x_veces_invertido = s.mejor_retorno LIMIT 1) AS pelicula_mejor_retorno
FROM stats s
ORDER BY s.x_veces_invertido_promedio DESC;

-- ============================================================
-- VISTA 3: ROI por compañía productora
-- Calcula el retorno promedio por compañía productora.
-- x_veces_invertido = revenue / budget (no es un porcentaje).
-- Mismos filtros que v_roi_general: budget >= $1M y
-- revenue >= $1M para consistencia y confiabilidad.
-- Solo productoras con al menos 10 películas con datos
-- financieros para que el promedio sea representativo.
-- Nota: una película puede tener varias productoras asociadas.
-- El retorno se asigna a cada productora participante.
-- ============================================================
CREATE VIEW v_roi_por_productora AS
WITH base AS (
    SELECT
        m.id,
        m.title,
        pc.company_name,
        ROUND(m.revenue / m.budget, 1) AS x_veces_invertido
    FROM movies m
    JOIN movie_production_companies mpc ON m.id = mpc.movie_id
    JOIN production_companies pc ON mpc.company_id = pc.company_id
    WHERE m.budget >= 1000000
      AND m.revenue >= 1000000
      AND m.budget IS NOT NULL
      AND m.revenue IS NOT NULL
),
stats AS (
    SELECT
        company_name AS productora,
        COUNT(id) AS total_peliculas,
        ROUND(AVG(x_veces_invertido), 1) AS x_veces_invertido_promedio,
        MIN(x_veces_invertido) AS peor_retorno,
        MAX(x_veces_invertido) AS mejor_retorno
    FROM base
    GROUP BY company_name
    HAVING COUNT(id) >= 10
)
SELECT
    s.productora,
    s.total_peliculas,
    s.x_veces_invertido_promedio,
    s.peor_retorno,
    (SELECT title FROM base WHERE company_name = s.productora
     AND x_veces_invertido = s.peor_retorno LIMIT 1) AS pelicula_peor_retorno,
    s.mejor_retorno,
    (SELECT title FROM base WHERE company_name = s.productora
     AND x_veces_invertido = s.mejor_retorno LIMIT 1) AS pelicula_mejor_retorno
FROM stats s
ORDER BY s.x_veces_invertido_promedio DESC;

-- ============================================================
-- VISTA 4: Productoras con más películas y mejor vote_average
-- Muestra las productoras con mayor volumen de producción y
-- su calidad promedio según vote_average de TMDB.
-- vote_average: escala de 0 a 10 (fuente: TMDB).
-- Solo productoras con al menos 10 películas en el dataset.
-- No requiere datos financieros — usa todas las películas
-- con vote_average disponible.
-- Incluye la película con mejor y peor vote_average por productora.
-- ============================================================
CREATE VIEW v_productoras_volumen_calidad AS
WITH base AS (
    SELECT
        m.id,
        m.title,
        pc.company_name,
        m.vote_average
    FROM movies m
    JOIN movie_production_companies mpc ON m.id = mpc.movie_id
    JOIN production_companies pc ON mpc.company_id = pc.company_id
    WHERE m.vote_average IS NOT NULL
      AND m.vote_average > 0
),
stats AS (
    SELECT
        company_name AS productora,
        COUNT(DISTINCT id) AS total_peliculas,
        ROUND(AVG(vote_average), 1) AS vote_average_promedio,
        MIN(vote_average) AS peor_vote,
        MAX(vote_average) AS mejor_vote
    FROM base
    GROUP BY company_name
    HAVING COUNT(DISTINCT id) >= 10
)
SELECT
    s.productora,
    s.total_peliculas,
    s.vote_average_promedio,
    s.peor_vote,
    (SELECT title FROM base WHERE company_name = s.productora
     AND vote_average = s.peor_vote LIMIT 1) AS pelicula_peor_vote,
    s.mejor_vote,
    (SELECT title FROM base WHERE company_name = s.productora
     AND vote_average = s.mejor_vote LIMIT 1) AS pelicula_mejor_vote
FROM stats s
ORDER BY s.total_peliculas DESC;

-- ============================================================
-- VISTA 5: Evolución de géneros por década
-- Muestra cuántas películas de cada género se produjeron
-- por década (agrupadas en bloques de 10 años).
-- Permite identificar tendencias: qué géneros crecieron
-- o cayeron a lo largo del tiempo.
-- Filtro: películas desde 1895 (primer cine público, Lumière)
-- hasta 2019 inclusive. La década del 2020 se excluye por
-- estar incompleta en el dataset.
-- Las 4 películas anteriores a 1895 son experimentos
-- fotográficos del siglo XIX, no cine comercial.
-- Se excluyen películas sin fecha de estreno.
-- ============================================================
CREATE VIEW v_evolucion_generos_por_decada AS
SELECT
    (FLOOR(EXTRACT(YEAR FROM m.release_date) / 10) * 10)::INTEGER AS decada,
    g.genre_name AS genero,
    COUNT(DISTINCT m.id) AS total_peliculas
FROM movies m
JOIN movie_genres mg ON m.id = mg.movie_id
JOIN genres g ON mg.genre_id = g.genre_id
WHERE m.release_date IS NOT NULL
  AND EXTRACT(YEAR FROM m.release_date) >= 1895
  AND EXTRACT(YEAR FROM m.release_date) < 2020
GROUP BY decada, g.genre_name
ORDER BY decada ASC, total_peliculas DESC;

-- ============================================================
-- VISTA 6: ROI por actor protagónico
-- Calcula el retorno promedio de las películas donde cada
-- actor fue protagonista (cast_order = 0 = primer crédito).
-- x_veces_invertido = revenue / budget (no es un porcentaje).
-- Mismos filtros que v_roi_general: budget >= $1M y
-- revenue >= $1M para consistencia y confiabilidad.
-- Solo actores con al menos 5 películas como protagonista
-- para que el promedio sea representativo.
-- ============================================================
CREATE VIEW v_roi_por_actor_protagonico AS
WITH base AS (
    SELECT
        mc.actor_name,
        m.title,
        ROUND(m.revenue / m.budget, 1) AS x_veces_invertido
    FROM movies m
    JOIN movie_cast mc ON m.id = mc.movie_id
    WHERE mc.cast_order = 0
      AND m.budget >= 1000000
      AND m.revenue >= 1000000
      AND m.budget IS NOT NULL
      AND m.revenue IS NOT NULL
),
stats AS (
    SELECT
        actor_name,
        COUNT(*) AS peliculas_como_protagonista,
        ROUND(AVG(x_veces_invertido), 1) AS x_veces_invertido_promedio,
        MIN(x_veces_invertido) AS peor_retorno,
        MAX(x_veces_invertido) AS mejor_retorno
    FROM base
    GROUP BY actor_name
    HAVING COUNT(*) >= 5
)
SELECT
    s.actor_name,
    s.peliculas_como_protagonista,
    s.x_veces_invertido_promedio,
    s.peor_retorno,
    (SELECT title FROM base WHERE actor_name = s.actor_name
     AND x_veces_invertido = s.peor_retorno LIMIT 1) AS pelicula_peor_retorno,
    s.mejor_retorno,
    (SELECT title FROM base WHERE actor_name = s.actor_name
     AND x_veces_invertido = s.mejor_retorno LIMIT 1) AS pelicula_mejor_retorno
FROM stats s
ORDER BY s.x_veces_invertido_promedio DESC;

-- ============================================================
-- VISTA 7: Colaboraciones recurrentes director-actor
-- Identifica duplas director-actor que trabajaron juntos
-- en más de una película.
-- Incluye el promedio de vote_average de sus colaboraciones
-- para evaluar si la dupla produce películas de calidad.
-- vote_average: escala de 0 a 10 (fuente: TMDB).
-- Solo duplas con al menos 3 colaboraciones.
-- Se excluyen los casos donde el director y el actor son la
-- misma persona (ej. actores-directores como Woody Allen,
-- Clint Eastwood), ya que no constituyen una dupla de
-- colaboración en sentido estricto.
-- ============================================================
CREATE VIEW v_colaboraciones_director_actor AS
SELECT
    cr.name AS director,
    mc.actor_name,
    COUNT(DISTINCT m.id) AS peliculas_juntos,
    ROUND(AVG(m.vote_average), 1) AS vote_average_promedio,
    MIN(m.release_date) AS primera_colaboracion,
    MAX(m.release_date) AS ultima_colaboracion
FROM movies m
JOIN movie_crew cr ON m.id = cr.movie_id
JOIN movie_cast mc ON m.id = mc.movie_id
WHERE cr.job = 'Director'
  AND m.vote_average IS NOT NULL
  AND m.vote_average > 0
  AND cr.name != mc.actor_name
GROUP BY cr.name, mc.actor_name
HAVING COUNT(DISTINCT m.id) >= 3
ORDER BY peliculas_juntos DESC, vote_average_promedio DESC;

-- ============================================================
-- VISTA 8: ROI por género y época (década)
-- Cruza rentabilidad (x_veces_invertido) con género y década.
-- Permite identificar qué géneros fueron más rentables en
-- cada época — por ejemplo, ¿el cine de acción de los 90
-- era más rentable que el de los 2000?
-- x_veces_invertido = revenue / budget (no es un porcentaje).
-- Mismos filtros financieros: budget >= $1M, revenue >= $1M.
-- Filtro temporal: 1895-2019 (igual que vista de evolución).
-- Solo combinaciones género-década con al menos 5 películas.
-- ============================================================
CREATE VIEW v_roi_por_genero_y_decada AS
SELECT
    (FLOOR(EXTRACT(YEAR FROM m.release_date) / 10) * 10)::INTEGER AS decada,
    g.genre_name AS genero,
    COUNT(DISTINCT m.id) AS total_peliculas,
    ROUND(AVG(m.revenue / m.budget), 1) AS x_veces_invertido_promedio
FROM movies m
JOIN movie_genres mg ON m.id = mg.movie_id
JOIN genres g ON mg.genre_id = g.genre_id
WHERE m.budget >= 1000000
  AND m.revenue >= 1000000
  AND m.budget IS NOT NULL
  AND m.revenue IS NOT NULL
  AND m.release_date IS NOT NULL
  AND EXTRACT(YEAR FROM m.release_date) >= 1895
  AND EXTRACT(YEAR FROM m.release_date) < 2020
GROUP BY decada, g.genre_name
HAVING COUNT(DISTINCT m.id) >= 5
ORDER BY decada ASC, x_veces_invertido_promedio DESC;

-- ============================================================
-- VISTA 9: Concentración de mercado por productora
-- Muestra qué porcentaje del revenue total del dataset
-- concentran las principales productoras, con porcentaje
-- acumulado para análisis de concentración de mercado.
-- Ejemplo de lectura: "las top 5 productoras concentran
-- el 51.3% del revenue total registrado en el dataset."
-- Mismos filtros financieros: budget >= $1M, revenue >= $1M.
-- IMPORTANTE: los porcentajes corresponden al subconjunto
-- con datos financieros completos, no a la industria total.
-- ============================================================
CREATE VIEW v_concentracion_mercado_productoras AS
WITH total AS (
    SELECT SUM(m.revenue) AS revenue_total
    FROM movies m
    WHERE m.budget >= 1000000
      AND m.revenue >= 1000000
      AND m.budget IS NOT NULL
      AND m.revenue IS NOT NULL
),
por_productora AS (
    SELECT
        pc.company_name AS productora,
        COUNT(DISTINCT m.id) AS total_peliculas,
        SUM(m.revenue) AS revenue_acumulado
    FROM movies m
    JOIN movie_production_companies mpc ON m.id = mpc.movie_id
    JOIN production_companies pc ON mpc.company_id = pc.company_id
    WHERE m.budget >= 1000000
      AND m.revenue >= 1000000
      AND m.budget IS NOT NULL
      AND m.revenue IS NOT NULL
    GROUP BY pc.company_name
),
con_pct AS (
    SELECT
        p.productora,
        p.total_peliculas,
        p.revenue_acumulado,
        ROUND(p.revenue_acumulado * 100.0 / t.revenue_total, 2) AS pct_mercado
    FROM por_productora p
    CROSS JOIN total t
)
SELECT
    productora,
    total_peliculas,
    revenue_acumulado,
    pct_mercado,
    ROUND(SUM(pct_mercado) OVER (
        ORDER BY revenue_acumulado DESC
    ), 2) AS pct_mercado_acumulado
FROM con_pct
ORDER BY revenue_acumulado DESC;

-- ============================================================
-- VISTA 10: Consistencia de directores 
-- Mide qué tan consistente es un director en la calidad de
-- sus películas usando el desvío estándar de vote_average.
-- CÓMO LEER EL DESVÍO ESTÁNDAR:
-- Un desvío bajo (cercano a 0) = director consistente.
-- Un desvío alto = director inconsistente.
-- Filtros aplicados:
--   - Películas desde 1950 en adelante
--   - Mínimo 10 películas dirigidas
-- vote_average: escala de 0 a 10 (fuente: TMDB).
-- Ordenado por menor desvío primero (más consistentes arriba).
-- ============================================================
CREATE VIEW v_consistencia_directores AS
WITH base AS (
    SELECT
        cr.name AS director,
        m.title,
        m.vote_average
    FROM movies m
    JOIN movie_crew cr ON m.id = cr.movie_id
    WHERE cr.job = 'Director'
      AND m.vote_average IS NOT NULL
      AND m.vote_average > 0
      AND EXTRACT(YEAR FROM m.release_date) >= 1950
),
stats AS (
    SELECT
        director,
        COUNT(*) AS total_peliculas,
        ROUND(AVG(vote_average), 1) AS vote_average_promedio,
        ROUND(STDDEV(vote_average)::NUMERIC, 2) AS desvio_estandar
    FROM base
    GROUP BY director
    HAVING COUNT(*) >= 10
)
SELECT
    director,
    total_peliculas,
    vote_average_promedio,
    desvio_estandar,
    (SELECT title FROM base WHERE director = s.director
     ORDER BY vote_average DESC LIMIT 1) AS mejor_pelicula,
    (SELECT title FROM base WHERE director = s.director
     ORDER BY vote_average ASC LIMIT 1) AS peor_pelicula
FROM stats s
ORDER BY desvio_estandar ASC, vote_average_promedio DESC;SELECT pg_get_viewdef('v_consistencia_directores', true);

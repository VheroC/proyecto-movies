# ============================================================
# PARSER COMPLETO - movies_metadata.csv
# Limpia, normaliza y genera las tablas finales para Postgres.
# Lee:    datos_originales/movies_metadata.csv
# Genera: 7 archivos CSV en datos_limpios/
# ============================================================

import pandas as pd
import ast

RUTA_ENTRADA = "datos_originales/movies_metadata.csv"
CARPETA_SALIDA = "datos_limpios/"

# ------------------------------------------------------------
# 1. LECTURA
# ------------------------------------------------------------
# Todo como texto, para no perder ni reinterpretar nada en la lectura.
df = pd.read_csv(RUTA_ENTRADA, dtype=str, low_memory=False)
print(f"Filas leídas del CSV original: {len(df)}")

# ------------------------------------------------------------
# 2. DESCARTAR FILAS CORRUPTAS (id no numérico)
# ------------------------------------------------------------
# 3 filas tienen el contenido desplazado de columna: en 'id' aparece
# una fecha en lugar de un número. No son recuperables, se descartan.
id_numerico = pd.to_numeric(df["id"], errors="coerce")
print(f"Filas corruptas descartadas (id no numérico): {id_numerico.isnull().sum()}")
df = df[id_numerico.notnull()].copy()

# ------------------------------------------------------------
# 3. ELIMINAR DUPLICADOS EXACTOS (todas las columnas iguales)
# ------------------------------------------------------------
filas_antes = len(df)
df = df.drop_duplicates().copy()
print(f"Duplicados exactos eliminados: {filas_antes - len(df)}")

# ------------------------------------------------------------
# 4. RESOLVER IDs REPETIDOS (mismo id, datos distintos)
# ------------------------------------------------------------
# Quedan 13 grupos donde el mismo id aparece 2 veces con datos
# levemente distintos (en 11 casos son idénticos; en 2 difiere
# vote_count por 1 voto). Regla acordada: conservar la primera
# fila de cada grupo (índice más bajo).
filas_antes = len(df)
df = df.drop_duplicates(subset="id", keep="first").copy()
print(f"Filas eliminadas por id repetido (se conservó la primera): {filas_antes - len(df)}")

# A esta altura todos los valores de 'id' son numéricos (ya filtramos
# los que no lo eran), así que convertimos sin riesgo a entero.
df["id"] = pd.to_numeric(df["id"]).astype(int)

# ------------------------------------------------------------
# 5. budget Y revenue: 0 -> NULL
# ------------------------------------------------------------
# Un budget/revenue en 0 casi siempre significa "dato no informado",
# no "costó/recaudó literalmente cero". Se reemplaza por NULL para
# no distorsionar promedios.
for col in ["budget", "revenue"]:
    df[col] = pd.to_numeric(df[col], errors="coerce")
    df[col] = df[col].replace(0, pd.NA)

# ------------------------------------------------------------
# 6. OTRAS COLUMNAS NUMÉRICAS
# ------------------------------------------------------------
# runtime, popularity, vote_average, vote_count -> numérico.
# errors="coerce" convierte lo no-convertible en NULL (el diagnóstico
# detectó 1 valor no convertible en popularity).
for col in ["runtime", "popularity", "vote_average", "vote_count"]:
    df[col] = pd.to_numeric(df[col], errors="coerce")

# ------------------------------------------------------------
# 7. TABLA movies (campos uno-por-película)
# ------------------------------------------------------------
columnas_movies = [
    "id", "imdb_id", "title", "budget", "revenue", "release_date",
    "runtime", "popularity", "vote_average", "vote_count",
    "original_language", "status",
]
movies = df[columnas_movies].copy()


# ------------------------------------------------------------
# 8. PARSEO DE COLUMNAS ANIDADAS
# ------------------------------------------------------------

def parsear(valor):
    """Convierte el texto '[{...}, {...}]' en una lista de diccionarios.
    Si está vacío, es NaN, o no se puede parsear, devuelve lista vacía:
    esa película simplemente no aporta filas a esa tabla."""
    if pd.isna(valor):
        return []
    try:
        resultado = ast.literal_eval(valor)
        if isinstance(resultado, list):
            return resultado
        return []
    except Exception:
        return []


# --- 8a. GENRES (catálogo + puente) ---
genres_catalogo = {}       # genre_id -> genre_name
movie_genres_filas = []    # (movie_id, genre_id)

for movie_id, valor in zip(df["id"], df["genres"]):
    for item in parsear(valor):
        gid = item.get("id")
        gname = item.get("name")
        if gid is None:
            continue
        genres_catalogo[gid] = gname
        movie_genres_filas.append((movie_id, gid))

genres = pd.DataFrame(
    list(genres_catalogo.items()), columns=["genre_id", "genre_name"]
)
movie_genres = pd.DataFrame(movie_genres_filas, columns=["movie_id", "genre_id"])


# --- 8b. PRODUCTION COMPANIES (catálogo + puente) ---
companies_catalogo = {}        # company_id -> company_name
movie_companies_filas = []     # (movie_id, company_id)

for movie_id, valor in zip(df["id"], df["production_companies"]):
    for item in parsear(valor):
        cid = item.get("id")
        cname = item.get("name")
        if cid is None:
            continue
        companies_catalogo[cid] = cname
        movie_companies_filas.append((movie_id, cid))

production_companies = pd.DataFrame(
    list(companies_catalogo.items()), columns=["company_id", "company_name"]
)
movie_production_companies = pd.DataFrame(
    movie_companies_filas, columns=["movie_id", "company_id"]
)


# --- 8c. PRODUCTION COUNTRIES (puente simple: iso + name) ---
movie_countries_filas = []  # (movie_id, country_iso, country_name)

for movie_id, valor in zip(df["id"], df["production_countries"]):
    for item in parsear(valor):
        movie_countries_filas.append(
            (movie_id, item.get("iso_3166_1"), item.get("name"))
        )

movie_production_countries = pd.DataFrame(
    movie_countries_filas, columns=["movie_id", "country_iso", "country_name"]
)


# --- 8d. SPOKEN LANGUAGES (puente simple: iso + name, sin traducir) ---
movie_languages_filas = []  # (movie_id, language_iso, language_name)

for movie_id, valor in zip(df["id"], df["spoken_languages"]):
    for item in parsear(valor):
        movie_languages_filas.append(
            (movie_id, item.get("iso_639_1"), item.get("name"))
        )

movie_spoken_languages = pd.DataFrame(
    movie_languages_filas, columns=["movie_id", "language_iso", "language_name"]
)


# ------------------------------------------------------------
# 9. GUARDAR EN datos_limpios/
# ------------------------------------------------------------
movies.to_csv(CARPETA_SALIDA + "movies.csv", index=False)
genres.to_csv(CARPETA_SALIDA + "genres.csv", index=False)
movie_genres.to_csv(CARPETA_SALIDA + "movie_genres.csv", index=False)
production_companies.to_csv(CARPETA_SALIDA + "production_companies.csv", index=False)
movie_production_companies.to_csv(CARPETA_SALIDA + "movie_production_companies.csv", index=False)
movie_production_countries.to_csv(CARPETA_SALIDA + "movie_production_countries.csv", index=False)
movie_spoken_languages.to_csv(CARPETA_SALIDA + "movie_spoken_languages.csv", index=False)


# ------------------------------------------------------------
# 10. RESUMEN FINAL
# ------------------------------------------------------------
print("=" * 60)
print("RESUMEN - filas por tabla generada")
print("=" * 60)
print(f"movies.csv:                      {len(movies)}")
print(f"genres.csv:                      {len(genres)}")
print(f"movie_genres.csv:                {len(movie_genres)}")
print(f"production_companies.csv:        {len(production_companies)}")
print(f"movie_production_companies.csv:  {len(movie_production_companies)}")
print(f"movie_production_countries.csv:  {len(movie_production_countries)}")
print(f"movie_spoken_languages.csv:      {len(movie_spoken_languages)}")
print("=" * 60)
print("LISTO. Archivos guardados en datos_limpios/")
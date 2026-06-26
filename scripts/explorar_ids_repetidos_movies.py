# ============================================================
# EXPLORACIÓN DE IDs REPETIDOS - movies_metadata.csv
# Solo lectura. No modifica ni guarda nada.
# Objetivo: mostrar lado a lado las filas que comparten el mismo
# 'id' pero tienen datos diferentes, para decidir con cuál quedarse.
# ============================================================

import pandas as pd

RUTA = "datos_originales/movies_metadata.csv"

df = pd.read_csv(RUTA, dtype=str, low_memory=False)

# --- Paso 1: descartamos las filas corruptas (id no numérico) ---
# Estas ya decidimos eliminarlas, así que no las queremos mezcladas acá.
id_num = pd.to_numeric(df["id"], errors="coerce")
df = df[id_num.notnull()].copy()

# --- Paso 2: eliminamos los duplicados 100% exactos ---
# Esos no son "conflicto", son copias idénticas. Nos quedamos con una.
df = df.drop_duplicates().copy()

# --- Paso 3: buscamos los id que TODAVÍA se repiten ---
# Si después de quitar los exactos un id sigue apareciendo 2+ veces,
# significa que hay filas con mismo id pero CONTENIDO DISTINTO.
conteo = df["id"].value_counts()
ids_repetidos = conteo[conteo > 1].index.tolist()

print(f"Cantidad de ids que se repiten con datos distintos: {len(ids_repetidos)}")
print("=" * 60)

# Columnas clave para comparar (las que importan para decidir).
# No mostramos las anidadas largas para que se pueda leer.
cols_comparar = ["id", "title", "release_date", "budget", "revenue",
                 "runtime", "vote_average", "vote_count", "status",
                 "original_language"]
# Por si alguna no existe, filtramos a las que realmente están
cols_comparar = [c for c in cols_comparar if c in df.columns]

# --- Paso 4: mostramos cada grupo de id repetido, fila contra fila ---
for movie_id in ids_repetidos:
    grupo = df[df["id"] == movie_id]
    print(f"\n### ID repetido: {movie_id}  ({len(grupo)} filas) ###")
    # .T transpone: pone los campos como filas y cada versión como columna,
    # así es fácil comparar campo por campo cuál tiene más datos.
    print(grupo[cols_comparar].T.to_string())
    # Contamos cuántos nulls tiene cada fila del grupo (en TODO el registro),
    # para ayudarte a ver cuál está más completa.
    print("\n  Nulls por fila (en todas las columnas del archivo):")
    for idx in grupo.index:
        n_nulls = grupo.loc[idx].isnull().sum()
        print(f"    fila índice {idx}: {n_nulls} nulls")
    print("-" * 60)

print("\n" + "=" * 60)
print("FIN")
print("=" * 60)
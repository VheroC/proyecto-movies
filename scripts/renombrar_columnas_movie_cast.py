# ============================================================
# RENOMBRAR COLUMNAS - movie_cast.csv
# Unifica el idioma de las columnas a inglés, consistente con
# movie_crew.csv y el resto de las tablas del proyecto.
# Lee y sobreescribe: datos_limpios/movie_cast.csv
# ============================================================

import pandas as pd

RUTA = "datos_limpios/movie_cast.csv"

df = pd.read_csv(RUTA)

print("Columnas antes:", df.columns.tolist())


df = df.rename(columns={
    "nombre_actor": "actor_name",
    "personaje": "character_name",
    "genero": "gender",
    "orden": "cast_order",
})

print("Columnas después:", df.columns.tolist())

df.to_csv(RUTA, index=False)
print("Listo. movie_cast.csv actualizado.")
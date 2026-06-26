# ============================================================
# SCRIPT DE DIAGNÓSTICO - movies_metadata.csv
# Objetivo: reportar el estado real del archivo antes de limpiar.
# ============================================================

import pandas as pd

# --- Configuración ---

RUTA = "datos_originales/movies_metadata.csv"

df = pd.read_csv(RUTA, dtype=str, low_memory=False)


# ============================================================
# 1. DIMENSIONES GENERALES
# ============================================================
print("=" * 60)
print("1. DIMENSIONES")
print("=" * 60)
print(f"Filas:    {df.shape[0]}")
print(f"Columnas: {df.shape[1]}")
print()
print("Nombres de columnas:")
for c in df.columns:
    print(f"  - {c}")
print()


# ============================================================
# 2. NULLS POR COLUMNA
# ============================================================
# Cuenta celdas vacías por columna y su porcentaje sobre el total de filas.
print("=" * 60)
print("2. NULLS POR COLUMNA")
print("=" * 60)
nulls = df.isnull().sum()
total = len(df)
resumen_nulls = pd.DataFrame({
    "nulls": nulls,
    "pct": (nulls / total * 100).round(2)
})
print(resumen_nulls.sort_values("nulls", ascending=False).to_string())
print()


# ============================================================
# 3. DUPLICADOS
# ============================================================
print("=" * 60)
print("3. DUPLICADOS")
print("=" * 60)

dup_completas = df.duplicated().sum()
print(f"Filas 100% duplicadas (todas las columnas): {dup_completas}")


if "id" in df.columns:
    dup_id = df["id"].duplicated().sum()
    print(f"Valores de 'id' repetidos: {dup_id}")
    if dup_id > 0:
        print("\n  IDs que aparecen más de una vez (primeros 20):")
        repetidos = df["id"].value_counts()
        repetidos = repetidos[repetidos > 1]
        print(repetidos.head(20).to_string())
else:
    print("ATENCION: no existe columna 'id' con ese nombre exacto.")
print()


# ============================================================
# 4. INTEGRIDAD DE 'id' (clave primaria candidata)
# ============================================================
# Detecta filas corruptas donde 'id' no es un número.
print("=" * 60)
print("4. INTEGRIDAD DE 'id'")
print("=" * 60)
if "id" in df.columns:
    id_num = pd.to_numeric(df["id"], errors="coerce")
    id_no_numericos = df[id_num.isnull()]
    print(f"Filas donde 'id' NO es numérico: {len(id_no_numericos)}")
    if len(id_no_numericos) > 0:
        print("\n  Ejemplos de esas filas:")
        cols_muestra = [c for c in ["id", "title", "release_date"] if c in df.columns]
        print(id_no_numericos[cols_muestra].head(10).to_string())
print()


# ============================================================
# 5. COLUMNAS NUMÉRICAS: valores no convertibles y ceros
# ============================================================
print("=" * 60)
print("5. COLUMNAS NUMÉRICAS: no convertibles y ceros")
print("=" * 60)
columnas_numericas = ["budget", "revenue", "runtime", "popularity",
                      "vote_average", "vote_count"]
for col in columnas_numericas:
    if col in df.columns:
        convertido = pd.to_numeric(df[col], errors="coerce")
        no_convertibles = convertido.isnull().sum() - df[col].isnull().sum()
        ceros = (convertido == 0).sum()
        print(f"\n  {col}:")
        print(f"    No convertibles a número: {no_convertibles}")
        print(f"    Valores en 0:             {ceros}")
    else:
        print(f"\n  {col}: (columna no encontrada)")
print()


# ============================================================
# 6. COLUMNAS BOOLEANAS Y STATUS: valores únicos
# ============================================================
print("=" * 60)
print("6. VALORES ÚNICOS EN COLUMNAS BOOLEANAS / STATUS")
print("=" * 60)
for col in ["adult", "video", "status"]:
    if col in df.columns:
        print(f"\n  {col} -> valores únicos:")
        print(df[col].value_counts(dropna=False).to_string())
print()


# ============================================================
# 7. FECHAS: release_date no parseable
# ============================================================
print("=" * 60)
print("7. FECHAS (release_date)")
print("=" * 60)
if "release_date" in df.columns:
    fechas = pd.to_datetime(df["release_date"], errors="coerce")
    no_fecha = fechas.isnull().sum() - df["release_date"].isnull().sum()
    print(f"Valores que NO son fecha válida (y no son null): {no_fecha}")
print()

print("=" * 60)
print("FIN DEL DIAGNÓSTICO")
print("=" * 60)
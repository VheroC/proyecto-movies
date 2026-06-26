# ============================================================
# EXPLORACIÓN DE COLUMNAS ANIDADAS - movies_metadata.csv
# Objetivo: ver un ejemplo real ya parseado de cada columna
# anidada, para confirmar qué campos contiene cada una.
# ============================================================

import pandas as pd
import ast  # ast.literal_eval interpreta el texto con formato de diccionario Python

RUTA = "datos_originales/movies_metadata.csv"

# Leemos solo 5 filas: alcanza para ver la estructura, no necesitamos las 45 mil.
df = pd.read_csv(RUTA, dtype=str, low_memory=False, nrows=5)

# Las cuatro columnas anidadas que vamos a procesar
columnas_anidadas = [
    "genres",
    "production_companies",
    "production_countries",
    "spoken_languages",
]

for col in columnas_anidadas:
    print("=" * 60)
    print(f"COLUMNA: {col}")
    print("=" * 60)

    # Mostramos las primeras filas tal cual están (texto crudo)
    for i in range(len(df)):
        valor_crudo = df[col].iloc[i]
        print(f"\n--- Fila {i} (texto crudo) ---")
        print(valor_crudo)

        # Intentamos parsearlo a lista de diccionarios
        try:
            parseado = ast.literal_eval(valor_crudo)
            print(f"--- Fila {i} (parseado) ---")
            print(parseado)
            # Si es una lista con elementos, mostramos qué campos tiene el primero
            if isinstance(parseado, list) and len(parseado) > 0:
                print(f"--- Campos del primer elemento: {list(parseado[0].keys())} ---")
        except Exception as e:
            print(f"  (no se pudo parsear: {e})")

    print()

print("=" * 60)
print("FIN DE LA EXPLORACIÓN")
print("=" * 60)
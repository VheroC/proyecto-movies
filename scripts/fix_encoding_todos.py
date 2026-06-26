import pandas as pd
import os

carpeta = "datos_limpios/"

archivos_coma = [f for f in os.listdir(carpeta) 
                 if f.endswith(".csv") and f not in ["Keywords.csv", "Links.csv"]]

archivos_puntocoma = ["Keywords.csv", "Links.csv"]

for archivo in archivos_coma:
    ruta = carpeta + archivo
    try:
        df = pd.read_csv(ruta, encoding="latin1")
        df.to_csv(ruta, index=False, encoding="utf-8-sig")
        print(f"✓ {archivo}")
    except Exception as e:
        print(f"✗ {archivo}: {e}")

for archivo in archivos_puntocoma:
    ruta = carpeta + archivo
    try:
        df = pd.read_csv(ruta, encoding="latin1", sep=";")
        df.to_csv(ruta, index=False, encoding="utf-8-sig", sep=";")
        print(f"✓ {archivo}")
    except Exception as e:
        print(f"✗ {archivo}: {e}")

print("Listo. Encoding corregido en todos los CSV.")
import pandas as pd

df = pd.read_csv('datos_originales/credits.csv', nrows=2)

print("Columnas encontradas:")
print(df.columns.tolist())
print()
print("Primera fila completa:")
print(df.iloc[0])
print()
print("Contenido de la columna 'cast' (primera fila):")
print(df['cast'].iloc[0])
print()
print("Contenido de la columna 'crew' (primera fila):")
print(df['crew'].iloc[0])
